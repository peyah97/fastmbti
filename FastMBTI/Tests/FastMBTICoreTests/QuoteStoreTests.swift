import XCTest
@testable import FastMBTICore

final class QuoteStoreTests: XCTestCase {
    private var store: QuoteStore!

    override func setUpWithError() throws {
        store = try QuoteStore.load()
        clearCycleKeys()
    }

    override func tearDownWithError() throws {
        clearCycleKeys()
    }

    private func clearCycleKeys() {
        for context in Context.allCases {
            UserDefaults.standard.removeObject(forKey: QuoteCycle.typeKey(for: context))
            UserDefaults.standard.removeObject(forKey: QuoteCycle.startKey(for: context))
        }
    }

    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        utcCalendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    func testBundledQuotesContainAll16Types90EachLanguage() throws {
        XCTAssertEqual(store.byType.count, 16)
        for (type, langs) in store.byType {
            XCTAssertEqual(langs["zh"]?.count, 90, type)
            XCTAssertEqual(langs["en"]?.count, 90, type)
            XCTAssertTrue((langs["zh"] ?? []).allSatisfy { !$0.isEmpty }, type)
            XCTAssertTrue((langs["en"] ?? []).allSatisfy { !$0.isEmpty }, type)
        }
    }

    func testDayIndexCyclesEvery90Days() {
        XCTAssertEqual(
            store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", dayIndex: 90),
            store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", dayIndex: 0)
        )
        XCTAssertEqual(
            store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", dayIndex: -1),
            store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", dayIndex: 89)
        )
        XCTAssertNotEqual(
            store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", dayIndex: 0),
            store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", dayIndex: 1)
        )
    }

    func testLocaleSelectionAndFallback() {
        XCTAssertEqual(
            store.quote(typeID: "INTJ", localeIdentifier: "en-US", dayIndex: 0),
            store.byType["INTJ"]?["en"]?[0]
        )
        XCTAssertEqual(
            store.quote(typeID: "INTJ", localeIdentifier: "fr-FR", dayIndex: 0),
            store.byType["INTJ"]?["zh"]?[0]
        )
        // 型別缺漏保底：排序第一型（ENFJ）zh 第一句，Widget 不空白。
        XCTAssertEqual(
            store.quote(typeID: "XXXX", localeIdentifier: "en-US", dayIndex: 0),
            store.byType["ENFJ"]?["zh"]?[0]
        )
        XCTAssertEqual(
            QuoteStore.empty.quote(typeID: "INTJ", localeIdentifier: "en-US", dayIndex: 0),
            "今天先不要當好人。"
        )
    }

    func testDateAnchorComputesDayIndex() {
        let start = date(2026, 1, 1)
        let day1 = date(2026, 1, 2)
        let day90 = utcCalendar.date(byAdding: .day, value: 90, to: start)!
        XCTAssertEqual(
            store.quote(typeID: "ENFP", localeIdentifier: "zh-Hant", date: day1, cycleStart: start, calendar: utcCalendar),
            store.quote(typeID: "ENFP", localeIdentifier: "zh-Hant", dayIndex: 1)
        )
        XCTAssertEqual(
            store.quote(typeID: "ENFP", localeIdentifier: "zh-Hant", date: day90, cycleStart: start, calendar: utcCalendar),
            store.quote(typeID: "ENFP", localeIdentifier: "zh-Hant", dayIndex: 0)
        )
    }

    func testRecordResetsAnchorOnlyOnTypeChangePerContext() {
        let defaults = UserDefaults.standard
        let cal = utcCalendar
        QuoteCycle.record(typeID: "INTJ", context: .present, defaults: defaults, now: date(2026, 1, 1, 18), calendar: cal)
        XCTAssertEqual(QuoteCycle.current(in: defaults, context: .present)?.typeID, "INTJ")
        XCTAssertEqual(QuoteCycle.current(in: defaults, context: .present)?.startDate, cal.startOfDay(for: date(2026, 1, 1)))
        XCTAssertNil(QuoteCycle.current(in: defaults, context: .past))

        QuoteCycle.record(typeID: "INTJ", context: .present, defaults: defaults, now: date(2026, 1, 11, 9), calendar: cal)
        XCTAssertEqual(QuoteCycle.current(in: defaults, context: .present)?.startDate, cal.startOfDay(for: date(2026, 1, 1)))

        QuoteCycle.record(typeID: "ENFP", context: .present, defaults: defaults, now: date(2026, 2, 1, 9), calendar: cal)
        XCTAssertEqual(QuoteCycle.current(in: defaults, context: .present)?.typeID, "ENFP")
        XCTAssertEqual(QuoteCycle.current(in: defaults, context: .present)?.startDate, cal.startOfDay(for: date(2026, 2, 1)))

        // 脈絡隔離：past 寫入不影響 present 錨點。
        QuoteCycle.record(typeID: "ISTJ", context: .past, defaults: defaults, now: date(2026, 2, 3, 9), calendar: cal)
        XCTAssertEqual(QuoteCycle.current(in: defaults, context: .past)?.startDate, cal.startOfDay(for: date(2026, 2, 3)))
        XCTAssertEqual(QuoteCycle.current(in: defaults, context: .present)?.startDate, cal.startOfDay(for: date(2026, 2, 1)))
    }

    func testRecordHealsMissingAnchorForSameType() {
        let defaults = UserDefaults.standard
        let cal = utcCalendar
        defaults.set("INTJ", forKey: QuoteCycle.typeKey(for: .social))
        defaults.removeObject(forKey: QuoteCycle.startKey(for: .social))
        XCTAssertNil(QuoteCycle.current(in: defaults, context: .social))

        QuoteCycle.record(typeID: "INTJ", context: .social, defaults: defaults, now: date(2026, 3, 5, 9), calendar: cal)

        XCTAssertEqual(QuoteCycle.current(in: defaults, context: .social)?.typeID, "INTJ")
        XCTAssertEqual(QuoteCycle.current(in: defaults, context: .social)?.startDate, cal.startOfDay(for: date(2026, 3, 5)))
    }
}
