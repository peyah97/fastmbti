import GoogleMobileAds
import SwiftUI

/// Loads and presents the single rewarded ad. Two consecutive failures unlock
/// the card without an ad, per spec.md §1 (grace unlock).
@MainActor
final class RewardService: NSObject, ObservableObject {
    private var rewardedAd: RewardedAd?
    private var adRevision: Int?
    private var loadID: UUID?
    private var consecutiveFailures = 0
    private var pendingFailure: (() -> Void)?
    private var pendingDismiss: (() -> Void)?

    /// Only the current request may present an ad or count a load failure.
    func loadAdIfNeeded() async -> Bool {
        let consent = AdConsent.shared
        let revision = consent.revision
        if adRevision != revision || !consent.canRequestAds { rewardedAd = nil }
        // Use the existing missing-ad path once per tap, without an SDK request.
        guard consent.canRequestAds else { return !Task.isCancelled }
        guard rewardedAd == nil else { return true }
        // A retry can supersede a timed-out SDK request still in flight.
        let id = UUID()
        loadID = id
        defer { if loadID == id { loadID = nil } }
        do {
            let ad = try await RewardedAd.load(
                with: AdMobConfig.rewardedUnitID,
                request: AdMobConfig.request()
            )
            guard !Task.isCancelled, loadID == id else { return false }
            guard consent.canRequestAds, consent.revision == revision else { return true }
            ad.fullScreenContentDelegate = self
            adRevision = revision
            rewardedAd = ad
        } catch {
            // Do not count here: showAd() runs right after loadAdIfNeeded()
            // in the same user tap and counts the missing ad once. Counting
            // both places made a single offline tap trigger the grace unlock.
        }
        return loadID == id && !Task.isCancelled
    }

    func showAd(
        onReward: @escaping () -> Void,
        onFailure: @escaping () -> Void,
        onCancel: (() -> Void)? = nil
    ) {
        pendingFailure = onFailure
        pendingDismiss = onCancel
        guard AdConsent.shared.canRequestAds, adRevision == AdConsent.shared.revision,
              let rewardedAd else {
            noteFailure()
            triggerFailureIfNeeded()
            return
        }
        rewardedAd.present(from: nil) { [weak self] in
            Task { @MainActor in
                self?.consecutiveFailures = 0
                self?.pendingFailure = nil
                // A new sheet must wait until the full-screen ad is gone.
                if onCancel != nil {
                    self?.pendingDismiss = onReward
                } else {
                    onReward()
                }
            }
        }
    }

    private func noteFailure() {
        consecutiveFailures += 1
    }

    private func triggerFailureIfNeeded() {
        let graceUnlock = consecutiveFailures >= 2
        let handler = graceUnlock ? pendingFailure : pendingDismiss
        pendingFailure = nil
        pendingDismiss = nil
        if graceUnlock { consecutiveFailures = 0 }
        handler?()
    }
}

extension RewardService: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in
            self.rewardedAd = nil
            self.pendingFailure = nil
            let handler = self.pendingDismiss
            self.pendingDismiss = nil
            handler?()
        }
    }

    nonisolated func ad(
        _ ad: FullScreenPresentingAd,
        didFailToPresentFullScreenContentWithError error: Error
    ) {
        Task { @MainActor in
            self.rewardedAd = nil
            self.noteFailure()
            self.triggerFailureIfNeeded()
        }
    }
}
