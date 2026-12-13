import XCTest
@testable import FastMBTICore

final class QuoteStoreTests: XCTestCase {
    private var store: QuoteStore!

    override func setUpWithError() throws {
        store = try QuoteStore.load()
        UserDefaults.standard.removeObject(forKey: QuoteCycle.typeKey)
        UserDefaults.standard.removeObject(forKey: QuoteCycle.startKey)
    }

    override func tearDownWithError() throws {
        UserDefaults.standard.removeObject(forKey: QuoteCycle.typeKey)
        UserDefaults.standard.removeObject(forKey: QuoteCycle.startKey)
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

    func testRecordResetsAnchorOnlyOnTypeChange() {
        let defaults = UserDefaults.standard
        let cal = utcCalendar
        QuoteCycle.record(typeID: "INTJ", defaults: defaults, now: date(2026, 1, 1, 18), calendar: cal)
        XCTAssertEqual(QuoteCycle.current(in: defaults)?.typeID, "INTJ")
        XCTAssertEqual(QuoteCycle.current(in: defaults)?.startDate, cal.startOfDay(for: date(2026, 1, 1)))

        QuoteCycle.record(typeID: "INTJ", defaults: defaults, now: date(2026, 1, 11, 9), calendar: cal)
        XCTAssertEqual(QuoteCycle.current(in: defaults)?.startDate, cal.startOfDay(for: date(2026, 1, 1)))

        QuoteCycle.record(typeID: "ENFP", defaults: defaults, now: date(2026, 2, 1, 9), calendar: cal)
        XCTAssertEqual(QuoteCycle.current(in: defaults)?.typeID, "ENFP")
        XCTAssertEqual(QuoteCycle.current(in: defaults)?.startDate, cal.startOfDay(for: date(2026, 2, 1)))
    }
}
