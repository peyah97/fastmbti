import XCTest
@testable import FastMBTICore

final class ContextTests: XCTestCase {
    func testContextRawValuesMatchWidgetKeys() {
        XCTAssertEqual(Context.allCases.map(\.rawValue), ["present", "past", "social"])
    }

    func testWidgetKindsMatchStaticConfigurationKinds() {
        XCTAssertEqual(Context.past.widgetKind, "FastMBTIWidgetPast")
        XCTAssertEqual(Context.present.widgetKind, "FastMBTIWidgetPresent")
        XCTAssertEqual(Context.social.widgetKind, "FastMBTIWidgetSocial")
        XCTAssertEqual(Set(Context.allCases.map(\.widgetKind)).count, Context.allCases.count)
    }

    func testContextResultsKeepLatestResultPerContext() {
        var results = ContextResults()
        results.record("INTJ", for: .present, at: Date(timeIntervalSince1970: 1))
        XCTAssertEqual(results.completedCount, 1)
        XCTAssertEqual(results[.present]?.typeID, "INTJ")

        results.record("ENFP", for: .present, at: Date(timeIntervalSince1970: 2))
        XCTAssertEqual(results.completedCount, 1)
        XCTAssertEqual(results[.present]?.typeID, "ENFP")
        XCTAssertNil(results[.past])
    }

    func testSameTypeAcrossAllContextsCountsAsThreeCompleted() {
        var results = ContextResults()
        for context in Context.allCases {
            results.record("INTJ", for: context)
        }
        XCTAssertEqual(results.completedCount, 3)
        XCTAssertTrue(Context.allCases.allSatisfy { results[$0]?.typeID == "INTJ" })
    }

    func testQuizEngineCanResumeAtNode() throws {
        let tree = try QuizTree.load()
        let engine = try QuizEngine(tree: tree, startingAt: "social")
        XCTAssertEqual(engine.currentID, "social")
        XCTAssertEqual(engine.currentNode?.id, "social")
    }

    func testQuizEngineRejectsUnknownStart() throws {
        let tree = try QuizTree.load()
        XCTAssertThrowsError(try QuizEngine(tree: tree, startingAt: "missing"))
    }
}
