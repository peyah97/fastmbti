import Foundation

public struct QuizProgress: Codable, Equatable, Sendable {
    public let context: Context
    public let currentID: String

    public let path: [String]?

    public init(context: Context, currentID: String, path: [String]? = nil) {
        self.context = context
        self.currentID = currentID
        self.path = path
    }
}

public final class LocalDataStore {
    public enum Key {
        public static let contextResults = "contextResults"
        public static let quizProgress = "quiz_progress"
        public static let quizVersion = "quizVersion"
        public static let contextIntroPlayed = "contextIntroPlayed"
        public static let unlockedTypes = "unlockedTypes"
        public static let walletAddedTypes = "walletAddedTypes"
        public static let adsRemoved = "ads_removed"
        public static let hasViewedReport = "hasViewedReport"
        public static let unlockedReports = "unlockedReports"
        public static let aiReportConsentV1 = "aiReportConsentV1"
    }

    public static let currentQuizVersion = 1

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func loadContextResults() -> ContextResults {
        guard let data = defaults.data(forKey: Key.contextResults),
              let results = try? decoder.decode(ContextResults.self, from: data) else {
            return ContextResults()
        }
        return results
    }

    public func saveContextResults(_ results: ContextResults) {
        guard let data = try? encoder.encode(results) else { return }
        defaults.set(data, forKey: Key.contextResults)
    }

    public func loadQuizProgress() -> QuizProgress? {
        guard let data = defaults.data(forKey: Key.quizProgress) else { return nil }
        return try? decoder.decode(QuizProgress.self, from: data)
    }

    public func saveQuizProgress(_ progress: QuizProgress) {
        guard let data = try? encoder.encode(progress) else { return }
        defaults.set(data, forKey: Key.quizProgress)
    }

    public func clearQuizProgress() {
        defaults.removeObject(forKey: Key.quizProgress)
    }

    public func loadUnlockedTypes() -> Set<String> {
        Set(defaults.stringArray(forKey: Key.unlockedTypes) ?? [])
    }

    public func saveUnlockedTypes(_ types: Set<String>) {
        defaults.set(types.sorted(), forKey: Key.unlockedTypes)
    }

    public func loadWalletAddedTypes() -> Set<String> {
        Set(defaults.stringArray(forKey: Key.walletAddedTypes) ?? [])
    }

    public func saveWalletAddedTypes(_ types: Set<String>) {
        defaults.set(types.sorted(), forKey: Key.walletAddedTypes)
    }

    /// Cache only. StoreKit `currentEntitlements` is the source of truth.
    public func loadAdsRemovedCache() -> Bool {
        defaults.bool(forKey: Key.adsRemoved)
    }

    public func saveAdsRemovedCache(_ value: Bool) {
        defaults.set(value, forKey: Key.adsRemoved)
    }

    /// Keys are `past-present` type pairs: unlocking the pair also covers the
    /// perspective layer that appears after the third context completes.
    public func loadUnlockedReports() -> Set<String> {
        Set(defaults.stringArray(forKey: Key.unlockedReports) ?? [])
    }

    public func saveUnlockedReports(_ keys: Set<String>) {
        defaults.set(keys.sorted(), forKey: Key.unlockedReports)
    }

    public func loadHasViewedReport() -> Bool {
        defaults.bool(forKey: Key.hasViewedReport)
    }

    public func saveHasViewedReport(_ value: Bool) {
        defaults.set(value, forKey: Key.hasViewedReport)
    }

    public func loadAIReportConsent() -> Bool {
        defaults.bool(forKey: Key.aiReportConsentV1)
    }

    public func saveAIReportConsent(_ value: Bool) {
        defaults.set(value, forKey: Key.aiReportConsentV1)
    }

    public func loadQuizVersion() -> Int {
        defaults.integer(forKey: Key.quizVersion)
    }

    public func saveQuizVersion(_ version: Int) {
        defaults.set(version, forKey: Key.quizVersion)
    }

    /// Clears only resumable progress when the quiz structure changes.
    public func prepareForLaunch() {
        guard loadQuizVersion() != Self.currentQuizVersion else { return }
        clearQuizProgress()
        saveQuizVersion(Self.currentQuizVersion)
    }

    public func resetAll() {
        let keys = [
            Key.contextResults,
            Key.quizProgress,
            Key.quizVersion,
            Key.contextIntroPlayed,
            Key.unlockedTypes,
            Key.walletAddedTypes,
            Key.adsRemoved,
            Key.hasViewedReport,
            Key.unlockedReports,
            Key.aiReportConsentV1
        ]
        for key in keys {
            defaults.removeObject(forKey: key)
        }
    }
}
