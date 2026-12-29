import GoogleMobileAds
import SwiftUI

/// Card and report requests share the consecutive-failure policy in spec.md §1.
@MainActor
final class RewardService: NSObject, ObservableObject {
    enum Outcome {
        case rewarded, graceUnlock, cancelled, unavailable, timedOut
    }

    private var rewardedAd: RewardedAd?
    private var loadTask: Task<Void, Never>?
    private var timeoutTask: Task<Void, Never>?
    private var completion: ((Outcome) -> Void)?
    private var earnedReward = false
    private var consecutiveFailures = 0

    func request(_ completion: @escaping (Outcome) -> Void) {
        guard self.completion == nil else {
            completion(.unavailable)
            return
        }
        self.completion = completion
        var timeout: Duration = .seconds(15)
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uiTestAdTimeout") {
            timeout = .seconds(1)
        }
        #endif
        timeoutTask = Task { @MainActor in
            do { try await Task.sleep(for: timeout) } catch { return }
            guard !Task.isCancelled else { return }
            finish(.timedOut)
        }
        loadTask = Task { @MainActor in
            guard !Task.isCancelled else { return }
            #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-uiTestAdTimeout") { return }
            if arguments.contains("-uiTestAdUnavailable") {
                finish(.unavailable)
                return
            }
            #endif
            let consent = AdConsent.shared
            guard consent.canRequestAds else {
                finish(.unavailable)
                return
            }
            let revision = consent.revision
            let ad = try? await RewardedAd.load(
                with: AdMobConfig.rewardedUnitID, request: AdMobConfig.request()
            )
            // The SDK may return after timeout, cancellation or a new retry.
            guard !Task.isCancelled else { return }
            guard let ad, consent.canRequestAds, consent.revision == revision else {
                finish(.unavailable)
                return
            }
            present(ad)
        }
    }

    private func present(_ ad: RewardedAd) {
        timeoutTask?.cancel()
        timeoutTask = nil
        loadTask = nil
        rewardedAd = ad
        ad.fullScreenContentDelegate = self
        ad.present(from: nil) { [weak self, weak ad] in
            guard let self, let ad, self.rewardedAd === ad else { return }
            // Wait for dismissal before presenting a new sheet.
            self.earnedReward = true
        }
    }

    func cancelLoad() {
        guard loadTask != nil else { return }
        stopLoading()
        completion = nil
    }

    private func stopLoading() {
        timeoutTask?.cancel()
        timeoutTask = nil
        loadTask?.cancel()
        loadTask = nil
    }

    private func finish(_ outcome: Outcome) {
        guard let handler = completion else { return }
        completion = nil
        stopLoading()
        rewardedAd = nil
        earnedReward = false
        switch outcome {
        case .unavailable, .timedOut:
            consecutiveFailures += 1
            if consecutiveFailures >= 2 {
                consecutiveFailures = 0
                handler(.graceUnlock)
                return
            }
        case .cancelled, .rewarded, .graceUnlock:
            consecutiveFailures = 0
        }
        handler(outcome)
    }
}

extension RewardService: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        let id = ObjectIdentifier(ad as AnyObject)
        Task { @MainActor in
            guard let current = self.rewardedAd, ObjectIdentifier(current) == id else { return }
            self.finish(self.earnedReward ? .rewarded : .cancelled)
        }
    }

    nonisolated func ad(
        _ ad: FullScreenPresentingAd,
        didFailToPresentFullScreenContentWithError error: Error
    ) {
        let id = ObjectIdentifier(ad as AnyObject)
        Task { @MainActor in
            guard let current = self.rewardedAd, ObjectIdentifier(current) == id else { return }
            self.finish(.unavailable)
        }
    }
}
