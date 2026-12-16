import XCTest
@testable import FastMBTICore

final class LocalDataStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var store: LocalDataStore!

    override func setUpWithError() throws {
        suiteName = "LocalDataStoreTests.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        store = LocalDataStore(defaults: defaults)
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testContextResultsRoundTripKeepsLatestPerContext() {
        var results = ContextResults()
        results.record("INTJ", for: .past, at: Date(timeIntervalSince1970: 10))
        results.record("ENFP", for: .present, at: Date(timeIntervalSince1970: 20))
        results.record("INTJ", for: .social, at: Date(timeIntervalSince1970: 30))

        store.saveContextResults(results)
        let loaded = store.loadContextResults()

        XCTAssertEqual(loaded, results)
        XCTAssertEqual(loaded.completedCount, 3)
        XCTAssertEqual(loaded[.present]?.typeID, "ENFP")
    }

    func testContextResultsEncodeWithRawValueKeys() throws {
        var results = ContextResults()
        results.record("INTJ", for: .past)
        results.record("INTJ", for: .present)
        results.record("INTJ", for: .social)

        let data = try JSONEncoder().encode(results)
        let json = try XCTUnwrap(String(data: data, encoding: .utf8))

        XCTAssertTrue(json.contains("\"past\""))
        XCTAssertTrue(json.contains("\"present\""))
        XCTAssertTrue(json.contains("\"social\""))
    }

    func testQuizProgressRoundTripAndClear() {
        let progress = QuizProgress(context: .social, currentID: "rules")
        store.saveQuizProgress(progress)
        XCTAssertEqual(store.loadQuizProgress(), progress)

        store.clearQuizProgress()
        XCTAssertNil(store.loadQuizProgress())
    }

    func testQuizVersionChangeClearsProgressButKeepsResults() {
        var results = ContextResults()
        results.record("INTJ", for: .present)
        store.saveContextResults(results)
        store.saveQuizProgress(QuizProgress(context: .past, currentID: "social"))

        store.prepareForLaunch()

        XCTAssertNil(store.loadQuizProgress())
        XCTAssertEqual(store.loadContextResults(), results)
        XCTAssertEqual(store.loadQuizVersion(), LocalDataStore.currentQuizVersion)
    }

    func testQuizVersionMatchKeepsProgress() {
        store.saveQuizVersion(LocalDataStore.currentQuizVersion)
        let progress = QuizProgress(context: .past, currentID: "social")
        store.saveQuizProgress(progress)

        store.prepareForLaunch()

        XCTAssertEqual(store.loadQuizProgress(), progress)
    }

    func testUnlockedAndWalletTypesRoundTrip() {
        store.saveUnlockedTypes(["INTJ", "ENFP"])
        store.saveWalletAddedTypes(["ENFP"])

        XCTAssertEqual(store.loadUnlockedTypes(), ["INTJ", "ENFP"])
        XCTAssertEqual(store.loadWalletAddedTypes(), ["ENFP"])
    }

    func testAdsRemovedIsOnlyACacheValue() {
        XCTAssertFalse(store.loadAdsRemovedCache())
        store.saveAdsRemovedCache(true)
        XCTAssertTrue(store.loadAdsRemovedCache())
    }

    func testUnlockedReportsRoundTripByPairKey() {
        store.saveUnlockedReports(["INTJ-ENFP"])

        XCTAssertEqual(store.loadUnlockedReports(), ["INTJ-ENFP"])
    }

    func testAIReportConsentRoundTrip() {
        XCTAssertFalse(store.loadAIReportConsent())
        store.saveAIReportConsent(true)
        XCTAssertTrue(store.loadAIReportConsent())
    }

    func testResetAllRemovesLocalData() {
        var results = ContextResults()
        results.record("INTJ", for: .present)
        store.saveContextResults(results)
        store.saveQuizProgress(QuizProgress(context: .present, currentID: "social"))
        store.saveUnlockedTypes(["INTJ"])
        store.saveUnlockedReports(["INTJ-ENFP"])
        store.saveAIReportConsent(true)

        store.resetAll()

        XCTAssertEqual(store.loadContextResults(), ContextResults())
        XCTAssertNil(store.loadQuizProgress())
        XCTAssertEqual(store.loadUnlockedTypes(), [])
        XCTAssertEqual(store.loadUnlockedReports(), [])
        XCTAssertFalse(store.loadAIReportConsent())
        XCTAssertEqual(store.loadQuizVersion(), 0)
    }
}
