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
        XCTAssertEqual(Set(zh.sameType.analyses.keys), Set(en.sameType.analyses.keys))
    }

    func testSummaryTwoOfThreeComparesPastAndPresentInBothLocales() throws {
        for locale in ["zh-Hant", "en"] {
            let same = try ReportEngine.generate(past: "INTJ", present: "INTJ", localeIdentifier: locale)
            let diff = try ReportEngine.generate(past: "INTJ", present: "ENTJ", localeIdentifier: locale)
            XCTAssertNil(same.perspective)
            XCTAssertFalse(same.summary.isEmpty, locale)
            XCTAssertFalse(diff.summary.isEmpty, locale)
            XCTAssertNotEqual(same.summary, diff.summary, locale)
            XCTAssertTrue(diff.summary.contains("INTJ"), locale)
            XCTAssertTrue(diff.summary.contains("ENTJ"), locale)
            let label = locale == "en" ? "How you get your energy" : "社交與精力流向"
            XCTAssertTrue(diff.summary.contains(label), "\(locale): \(diff.summary)")
            XCTAssertFalse(diff.summary.contains("{"), "\(locale): \(diff.summary)")
        }
    }

    func testSummaryThreeOfThreeCoversAllFourComparisonCases() throws {
        let cases: [(past: String, present: String, others: String)] = [
            ("INTJ", "INTJ", "INTJ"), // all same
            ("INTJ", "INTJ", "ENFP"), // past == present, third view differs
            ("INTJ", "ENFP", "ENFP"), // past differs, third view == present
            ("INTJ", "ENFP", "ISTP")  // both comparisons differ
        ]
        for locale in ["zh-Hant", "en"] {
            var summaries: [String] = []
            for c in cases {
                let two = try ReportEngine.generate(
                    past: c.past, present: c.present, localeIdentifier: locale
                )
                let three = try ReportEngine.generate(
                    past: c.past, present: c.present, others: c.others, localeIdentifier: locale
                )
                XCTAssertTrue(three.summary.hasPrefix(two.summary), "\(locale) \(c)")
                XCTAssertGreaterThan(three.summary.count, two.summary.count, "\(locale) \(c)")
                XCTAssertTrue(three.summary.contains(c.others), "\(locale) \(c): \(three.summary)")
                XCTAssertFalse(three.summary.contains("\n"), "\(locale) \(c)")
                XCTAssertFalse(three.summary.contains("{"), "\(locale) \(c): \(three.summary)")
                summaries.append(three.summary)
            }
            XCTAssertEqual(Set(summaries).count, 4, "\(locale): four cases must differ")
        }
    }

    func testSummaryAllThreeSameStaysSameAcrossLocalesOnlyLanguageChanges() throws {
        for locale in ["zh-Hant", "en"] {
            let report = try ReportEngine.generate(
                past: "INTJ", present: "INTJ", others: "INTJ", localeIdentifier: locale
            )
            XCTAssertTrue(report.summary.contains("INTJ"), locale)
            let keyword = locale == "en" ? "all three views" : "三個視角"
            XCTAssertTrue(report.summary.contains(keyword), "\(locale): \(report.summary)")
        }
    }

    func testSameTypeAnalysisIsTypeSpecificInBothLocales() throws {
        let types = ["INTJ", "INTP", "ENTJ", "ENTP", "INFJ", "INFP", "ENFJ", "ENFP",
                     "ISTJ", "ISFJ", "ESTJ", "ESFJ", "ISTP", "ISFP", "ESTP", "ESFP"]
        for locale in ["zh-Hant", "en"] {
            var analyses: [String] = []
            for type in types {
                let report = try ReportEngine.generate(past: type, present: type, localeIdentifier: locale)
                let analysis = try XCTUnwrap(report.sameTypeAnalysis, "\(locale) \(type)")
                XCTAssertTrue(analysis.contains(type), "\(locale) \(type): \(analysis)")
                XCTAssertFalse(analysis.contains("{"), "\(locale) \(type)")
                analyses.append(analysis)
            }
            XCTAssertEqual(Set(analyses).count, types.count, "\(locale): 16 types must read differently")

            let diff = try ReportEngine.generate(past: "INTJ", present: "ENTJ", localeIdentifier: locale)
            XCTAssertNil(diff.sameTypeAnalysis, "\(locale): different types have no same-type analysis")
        }
    }

    func testSameTypeAnalysisFallsBackWhenTypeMissing() throws {
        let zh = try ReportEngine.loadTemplates(localeIdentifier: "zh-Hant")
        let damaged = ReportTemplates(
            meta: zh.meta,
            zeroChange: zh.zeroChange,
            multiShift: zh.multiShift,
            perspectiveSection: zh.perspectiveSection,
            summary: zh.summary,
            sameType: ReportSameTypeTemplates(fallback: zh.sameType.fallback, analyses: [:]),
            axisTransitions: zh.axisTransitions
        )
        let report = try ReportEngine.generate(
            input: ReportInput(past: "INTJ", present: "INTJ", localeIdentifier: "zh-Hant"),
            templates: damaged
        )
        let analysis = try XCTUnwrap(report.sameTypeAnalysis)
        XCTAssertTrue(analysis.contains("INTJ"))
        XCTAssertFalse(analysis.contains("{"))
    }

    func testUnlockedContentAddsReadingForSameAndDifferentTypes() throws {
        // 2/3 and 3/3, same-type and different-type: unlocking must add text
        // beyond the free summary (2/3 same-type cannot rely on the third view).
        let cases: [(past: String, present: String, others: String?)] = [
            ("INTJ", "INTJ", nil),
            ("INTJ", "INTJ", "ENFP"),
            ("INTJ", "ENTJ", nil),
            ("INTJ", "ENTJ", "ESFP")
        ]
        for locale in ["zh-Hant", "en"] {
            for c in cases {
                let report = try ReportEngine.generate(
                    past: c.past, present: c.present, others: c.others, localeIdentifier: locale
                )
                let free = report.summary
                var unlocked: [String] = []
                if report.time.axisSentences.isEmpty {
                    unlocked.append(report.time.narrative)
                } else {
                    unlocked.append(contentsOf: report.time.axisSentences)
                }
                if let sameType = report.sameTypeAnalysis { unlocked.append(sameType) }
                if let trailing = report.time.trailing { unlocked.append(trailing) }
                if let perspective = report.perspective { unlocked.append(perspective.narrative) }
                XCTAssertFalse(free.isEmpty, "\(locale) \(c)")
                XCTAssertFalse(unlocked.isEmpty, "\(locale) \(c)")
                XCTAssertFalse(unlocked.contains(free), "\(locale) \(c): free summary is not the unlocked reading")
                XCTAssertTrue(unlocked.allSatisfy { !$0.isEmpty && !$0.contains("{") }, "\(locale) \(c)")
                if c.past == c.present {
                    XCTAssertNotNil(report.sameTypeAnalysis, "\(locale) \(c)")
                } else {
                    XCTAssertNil(report.sameTypeAnalysis, "\(locale) \(c)")
                }
            }
        }
    }

    func testThirdStepDoesNotChangeTimeNarrative() throws {
        let two = try ReportEngine.generate(past: "INTJ", present: "ENFP", localeIdentifier: "zh-Hant")
        let three = try ReportEngine.generate(past: "INTJ", present: "ENFP", others: "ENTJ", localeIdentifier: "zh-Hant")
        XCTAssertEqual(two.time, three.time)
    }

    func testAllEightTimeDirectionsProduceSentences() throws {
        // Each pair differs on exactly one axis, covering all 8 directionKeys.
        let pairs: [(past: String, present: String)] = [
            ("ENTJ", "INTJ"), ("INTJ", "ENTJ"), // EI both ways
            ("ISTJ", "INTJ"), ("INTJ", "ISTJ"), // SN both ways
            ("INFJ", "INTJ"), ("INTJ", "INFJ"), // TF both ways
            ("INTP", "INTJ"), ("INTJ", "INTP")  // JP both ways
        ]
        for pair in pairs {
            let report = try ReportEngine.generate(past: pair.past, present: pair.present, localeIdentifier: "zh-Hant")
            XCTAssertEqual(report.time.axisSentences.count, 1, "\(pair.past)->\(pair.present)")
            XCTAssertFalse(report.time.axisSentences.first?.isEmpty ?? true, "\(pair.past)->\(pair.present) empty sentence")
        }
    }

    func testPerspectiveReverseDirectionsProduceSentences() throws {
        let forward = try ReportEngine.generate(past: "INTJ", present: "ENTJ", others: "INTJ", localeIdentifier: "zh-Hant")
        XCTAssertFalse(forward.perspective!.diffSentences.isEmpty)
        XCTAssertTrue(forward.perspective!.diffSentences.allSatisfy { !$0.isEmpty })
        let reverse = try ReportEngine.generate(past: "ENTJ", present: "INTJ", others: "ENTJ", localeIdentifier: "en")
        XCTAssertFalse(reverse.perspective!.diffSentences.isEmpty)
        XCTAssertTrue(reverse.perspective!.diffSentences.allSatisfy { !$0.isEmpty })
    }

    func testMissingTransitionFallsBackToFirstTemplate() throws {
        let zh = try ReportEngine.loadTemplates(localeIdentifier: "zh-Hant")
        var transitions = zh.axisTransitions
        transitions.removeValue(forKey: "I_TO_E")
        let damaged = ReportTemplates(
            meta: zh.meta,
            zeroChange: zh.zeroChange,
            multiShift: zh.multiShift,
            perspectiveSection: zh.perspectiveSection,
            summary: zh.summary,
            sameType: zh.sameType,
            axisTransitions: transitions
        )
        let report = try ReportEngine.generate(
            input: ReportInput(past: "INTJ", present: "ENTJ", localeIdentifier: "zh-Hant"),
            templates: damaged
        )
        XCTAssertEqual(report.time.axisSentences.count, 1)
        XCTAssertFalse(report.time.axisSentences.first?.isEmpty ?? true)
    }

    func testZeroChangeWithEmptyTemplatesDoesNotCrash() throws {
        let zh = try ReportEngine.loadTemplates(localeIdentifier: "zh-Hant")
        let damaged = ReportTemplates(
            meta: zh.meta,
            zeroChange: ReportZeroChange(badgeText: zh.zeroChange.badgeText, templates: []),
            multiShift: zh.multiShift,
            perspectiveSection: zh.perspectiveSection,
            summary: zh.summary,
            sameType: zh.sameType,
            axisTransitions: zh.axisTransitions
        )
        let report = try ReportEngine.generate(
            input: ReportInput(past: "INTJ", present: "INTJ", others: "ENTJ", localeIdentifier: "zh-Hant"),
            templates: damaged
        )
        XCTAssertTrue(report.time.narrative.contains("INTJ"))
        XCTAssertFalse(report.perspective!.diffSentences.isEmpty)
    }
}
