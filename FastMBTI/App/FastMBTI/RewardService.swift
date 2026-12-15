import GoogleMobileAds
import SwiftUI

/// Loads and presents the single rewarded ad. Two consecutive failures unlock
/// the card without an ad, per spec.md §1 (grace unlock).
@MainActor
final class RewardService: NSObject, ObservableObject {
    private var rewardedAd: RewardedAd?
    private var isLoading = false
    private var consecutiveFailures = 0
    private var pendingFailure: (() -> Void)?

    func loadAdIfNeeded() async {
        guard rewardedAd == nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let ad = try await RewardedAd.load(
                with: AdMobConfig.rewardedUnitID,
                request: Request()
            )
            ad.fullScreenContentDelegate = self
            rewardedAd = ad
        } catch {
            // Do not count here: showAd() runs right after loadAdIfNeeded()
            // in the same user tap and counts the missing ad once. Counting
            // both places made a single offline tap trigger the grace unlock.
        }
    }

    func showAd(onReward: @escaping () -> Void, onFailure: @escaping () -> Void) {
        pendingFailure = onFailure
        guard let rewardedAd else {
            noteFailure()
            triggerFailureIfNeeded()
            return
        }
        rewardedAd.present(from: nil) { [weak self] in
            Task { @MainActor in
                self?.consecutiveFailures = 0
                self?.pendingFailure = nil
                onReward()
            }
        }
    }

    private func noteFailure() {
        consecutiveFailures += 1
    }

    private func triggerFailureIfNeeded() {
        guard consecutiveFailures >= 2 else { return }
        let handler = pendingFailure
        pendingFailure = nil
        consecutiveFailures = 0
        handler?()
    }
}

extension RewardService: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in
            self.rewardedAd = nil
            self.pendingFailure = nil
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
