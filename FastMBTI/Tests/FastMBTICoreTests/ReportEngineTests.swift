import XCTest
import Foundation
@testable import FastMBTICore

final class ReportEngineTests: XCTestCase {
    func testZeroChangeNarrative() throws {
        let report = try ReportEngine.generate(past: "INTJ", present: "INTJ", localeIdentifier: "zh-Hant")
        XCTAssertEqual(report.time.badgeText, "底色一致 · 0 維變化")
        XCTAssertTrue(report.time.narrative.contains("INTJ"))
        XCTAssertTrue(report.time.axisSentences.isEmpty)
    }

    func testOneChange() throws {
        let report = try ReportEngine.generate(past: "INTJ", present: "ENTJ", localeIdentifier: "zh-Hant")
        XCTAssertEqual(report.time.axisSentences.count, 1)
        XCTAssertNil(report.time.badgeText)
    }

    func testTwoChangePriorityAndRemainingNone() throws {
        let report = try ReportEngine.generate(past: "INTJ", present: "ENFJ", localeIdentifier: "zh-Hant")
        // EI and TF changed? INTJ -> ENFJ: E? I->E, N same? INTJ: I N T J; ENFJ: E N F J => EI, TF changed =2
        XCTAssertEqual(report.time.axisSentences.count, 2)
    }

    func testThreeChangeSummaryAndTrailing() throws {
        let report = try ReportEngine.generate(past: "INTJ", present: "ENFP", localeIdentifier: "zh-Hant")
        // INTJ -> ENFP: I->E, N same? I N T J vs E N F P => EI, TF, JP =3
        XCTAssertEqual(report.time.badgeText, "3/4 維轉向")
        XCTAssertNotNil(report.time.summary)
        XCTAssertEqual(report.time.axisSentences.count, 2)
        XCTAssertNotNil(report.time.trailing)
        XCTAssertTrue(report.time.trailing!.contains("安排生活"))
    }

    func testFourChange() throws {
        let report = try ReportEngine.generate(past: "INTJ", present: "ESFP", localeIdentifier: "zh-Hant")
        XCTAssertEqual(report.time.badgeText, "4/4 維全換頻道")
        XCTAssertEqual(report.time.axisSentences.count, 2)
        XCTAssertNotNil(report.time.trailing)
    }

    func testDeterminism() throws {
        let a = try ReportEngine.generate(past: "INTJ", present: "ENFP", localeIdentifier: "zh-Hant")
        let b = try ReportEngine.generate(past: "INTJ", present: "ENFP", localeIdentifier: "zh-Hant")
        XCTAssertEqual(a, b)
    }

    func testPerspectiveZeroDifference() throws {
        let report = try ReportEngine.generate(past: "INTJ", present: "ENTJ", others: "ENTJ", localeIdentifier: "zh-Hant")
        XCTAssertNotNil(report.perspective)
        XCTAssertTrue(report.perspective!.isZeroDifference)
    }

    func testPerspectiveDiff() throws {
        let report = try ReportEngine.generate(past: "INTJ", present: "ENTJ", others: "INFP", localeIdentifier: "zh-Hant")
        XCTAssertFalse(report.perspective!.isZeroDifference)
        XCTAssertFalse(report.perspective!.diffSentences.isEmpty)
    }

    func testEnglishConnectors() throws {
        let report = try ReportEngine.generate(past: "INTJ", present: "ESFP", others: "ENFP", localeIdentifier: "en")
        XCTAssertNotNil(report.time.trailing)
        // trailing for 2 remaining should use " and "
        XCTAssertTrue(report.time.trailing!.contains(" and ") || !report.time.trailing!.contains("、"))
    }

    func testIdParity() throws {
        let zh = try ReportEngine.loadTemplates(localeIdentifier: "zh-Hant")
        let en = try ReportEngine.loadTemplates(localeIdentifier: "en")
        XCTAssertEqual(Set(zh.zeroChange.templates.map(\.id)), Set(en.zeroChange.templates.map(\.id)))
        XCTAssertEqual(Set(zh.multiShift.summaryTemplates["3"]?.map(\.id) ?? []), Set(en.multiShift.summaryTemplates["3"]?.map(\.id) ?? []))
        XCTAssertEqual(Set(zh.multiShift.summaryTemplates["4"]?.map(\.id) ?? []), Set(en.multiShift.summaryTemplates["4"]?.map(\.id) ?? []))
        XCTAssertEqual(Set(zh.multiShift.trailingTemplates.keys), Set(en.multiShift.trailingTemplates.keys))
        XCTAssertEqual(Set(zh.axisTransitions.keys), Set(en.axisTransitions.keys))
        for key in zh.axisTransitions.keys {
            XCTAssertEqual(Set(zh.axisTransitions[key]!.timeShiftTemplates.map(\.id)), Set(en.axisTransitions[key]!.timeShiftTemplates.map(\.id)))
        }
        XCTAssertEqual(Set(zh.perspectiveSection.closingQuotes.map(\.id)), Set(en.perspectiveSection.closingQuotes.map(\.id)))
    }

    func testThirdStepDoesNotChangeTimeNarrative() throws {
        let two = try ReportEngine.generate(past: "INTJ", present: "ENFP", localeIdentifier: "zh-Hant")
        let three = try ReportEngine.generate(past: "INTJ", present: "ENFP", others: "ENTJ", localeIdentifier: "zh-Hant")
        XCTAssertEqual(two.time, three.time)
    }
}
