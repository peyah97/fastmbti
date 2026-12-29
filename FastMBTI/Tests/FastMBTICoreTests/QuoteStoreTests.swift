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

    func testTimelineDatesCover90ConsecutiveDays() {
        let cal = utcCalendar
        let dates = QuoteCycle.timelineDates(from: date(2026, 1, 1, 18), calendar: cal)
        XCTAssertEqual(dates.count, 90)
        XCTAssertEqual(Set(dates).count, 90)
        XCTAssertEqual(dates.first, cal.startOfDay(for: date(2026, 1, 1)))
        for (index, day) in dates.enumerated() {
            XCTAssertEqual(cal.dateComponents([.day], from: dates[0], to: day).day, index)
        }
    }

    func testTimelineNeedsResubmitBoundaries() {
        let cal = utcCalendar
        let submitted = date(2026, 1, 1)
        XCTAssertTrue(QuoteCycle.timelineNeedsResubmit(lastSubmitted: nil, now: submitted, calendar: cal))
        XCTAssertFalse(QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: submitted,
            now: cal.date(byAdding: .day, value: 89, to: submitted)!,
            calendar: cal))
        XCTAssertTrue(QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: submitted,
            now: cal.date(byAdding: .day, value: 90, to: submitted)!,
            calendar: cal))
        XCTAssertTrue(QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: submitted,
            now: cal.date(byAdding: .day, value: 120, to: submitted)!,
            calendar: cal))
        XCTAssertFalse(QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: submitted,
            now: cal.date(byAdding: .day, value: -5, to: submitted)!,
            calendar: cal))
    }

    func testTimelineNeedsResubmitOnLanguageGroupChange() {
        let cal = utcCalendar
        let submitted = date(2026, 1, 1)
        XCTAssertTrue(QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: submitted, now: submitted, calendar: cal,
            submittedLanguageIdentifier: "zh-Hant", currentLanguageIdentifier: "en-US"))
        XCTAssertTrue(QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: submitted, now: submitted, calendar: cal,
            submittedLanguageIdentifier: "en-US", currentLanguageIdentifier: "zh-Hant"))
        XCTAssertFalse(QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: submitted, now: submitted, calendar: cal,
            submittedLanguageIdentifier: "en-US", currentLanguageIdentifier: "en-GB"))
        XCTAssertFalse(QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: submitted, now: submitted, calendar: cal,
            submittedLanguageIdentifier: "zh-Hant", currentLanguageIdentifier: "zh-TW"))
    }

    func testHomeAndWidgetAcrossMidnightAndRestoredPresent() throws {
        let suite = "FastMBTICoreTests.Midnight.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let cal = Calendar.current
        let today = cal.startOfDay(for: date(2026, 1, 10))
        let tomorrow = try XCTUnwrap(cal.date(byAdding: .day, value: 1, to: today))
        let result = ContextResult(typeID: "INTJ", updatedAt: today)
        AppLanguageStore.set(.en, in: defaults)
        XCTAssertTrue(QuoteCycle.restorePresentIfNeeded(result, defaults: defaults))
        let widget = try XCTUnwrap(QuoteTimeline(context: .present, defaults: defaults) { store })
        let dates = QuoteCycle.timelineDates(from: today)
        XCTAssertEqual(widget.quote(for: tomorrow.addingTimeInterval(-1)), widget.quote(for: dates[0]))
        let sameType = ContextResult(typeID: "INTJ", updatedAt: tomorrow)
        XCTAssertFalse(QuoteCycle.restorePresentIfNeeded(sameType, defaults: defaults))
        let home = try XCTUnwrap(QuoteTimeline(context: .present, defaults: defaults) { store })
        XCTAssertEqual(home.quote(for: tomorrow), widget.quote(for: dates[1]))
        XCTAssertEqual(home.quote(for: tomorrow), store.quote(typeID: "INTJ", localeIdentifier: "en", dayIndex: 1))
        XCTAssertNotEqual(home.quote(for: tomorrow), widget.quote(for: dates[0]))
    }

    func testTimelineLoadsOnceAndSnapshotsLanguageAndType() throws {
        let suite = "FastMBTICoreTests.Timeline.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var loads = 0
        func load() -> QuoteStore {
            loads += 1
            return store
        }
        XCTAssertNil(QuoteTimeline(context: .present, defaults: defaults, load: load))
        XCTAssertEqual(loads, 0)
        let start = date(2026, 1, 1)
        AppLanguageStore.set(.en, in: defaults)
        QuoteCycle.record(typeID: "INTJ", context: .present, defaults: defaults, now: start)
        let timeline = try XCTUnwrap(QuoteTimeline(context: .present, defaults: defaults, load: load))
        AppLanguageStore.set(.zhHant, in: defaults)
        QuoteCycle.record(typeID: "INFP", context: .present, defaults: defaults, now: start)
        let dates = QuoteCycle.timelineDates(from: start)
        XCTAssertEqual(dates.map(timeline.quote(for:)), (0..<90).map {
            store.quote(typeID: "INTJ", localeIdentifier: "en", dayIndex: $0)
        })
        XCTAssertEqual(loads, 1)
        let next = try XCTUnwrap(QuoteTimeline(context: .present, defaults: defaults, load: load))
        XCTAssertEqual(next.quote(for: start), store.quote(typeID: "INFP", localeIdentifier: "zh-Hant", dayIndex: 0))
        XCTAssertEqual(loads, 2)
    }

    func testOnlyPresentRefreshesAndRecordsTimelineSubmission() throws {
        let suite = "FastMBTICoreTests.Refresh.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var kinds: [String] = []
        AppLanguageStore.set(.en, in: defaults)
        QuoteCycle.refreshTimeline(for: .present, now: date(2026, 1, 1), defaults: defaults,
                                   calendar: utcCalendar) { kinds.append($0) }
        AppLanguageStore.set(.zhHant, in: defaults)
        for context in [Context.past, .social] {
            QuoteCycle.refreshTimeline(for: context, now: date(2026, 2, 1), defaults: defaults,
                                       calendar: utcCalendar) { kinds.append($0) }
        }
        XCTAssertEqual(kinds, [Context.present.widgetKind])
        XCTAssertEqual(defaults.string(forKey: QuoteCycle.timelineLanguageKey), "en")
        XCTAssertEqual(
            defaults.object(forKey: QuoteCycle.timelineSubmittedKey) as? Date,
            utcCalendar.startOfDay(for: date(2026, 1, 1)))
    }

    func testAppLanguageStoreDefaultsFromDeviceThenPersists() throws {
        let suite = "FastMBTICoreTests.AppLanguage.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let deviceDefault: AppLanguage = Locale.current.identifier.hasPrefix("en") ? .en : .zhHant
        XCTAssertEqual(AppLanguageStore.current(in: defaults), deviceDefault)

        AppLanguageStore.set(.en, in: defaults)
        XCTAssertEqual(AppLanguageStore.current(in: defaults), .en)

        AppLanguageStore.set(.zhHant, in: defaults)
        XCTAssertEqual(AppLanguageStore.current(in: defaults), .zhHant)
    }

    func testTimelineQuoteWrapsAfter90Days() {
        let cal = utcCalendar
        let start = date(2026, 1, 1)
        let day0 = store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", date: start, cycleStart: start, calendar: cal)
        let day89 = store.quote(
            typeID: "INTJ", localeIdentifier: "zh-Hant",
            date: cal.date(byAdding: .day, value: 89, to: start)!,
            cycleStart: start, calendar: cal)
        let day90 = store.quote(
            typeID: "INTJ", localeIdentifier: "zh-Hant",
            date: cal.date(byAdding: .day, value: 90, to: start)!,
            cycleStart: start, calendar: cal)
        XCTAssertNotEqual(day89, day0)
        XCTAssertEqual(day90, day0)
    }

    func testAnchorDayIndexPreservedAcrossTimezones() {
        var taipei = Calendar(identifier: .gregorian)
        taipei.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        var losAngeles = Calendar(identifier: .gregorian)
        losAngeles.timeZone = TimeZone(secondsFromGMT: -8 * 3600)!

        let anchor = taipei.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: 0, minute: 30))!
        let nextDay = taipei.date(from: DateComponents(year: 2026, month: 3, day: 2, hour: 0, minute: 30))!
        let day90 = taipei.date(byAdding: .day, value: 90, to: anchor)!

        let quoteDay0 = store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", date: anchor, cycleStart: anchor, calendar: losAngeles)
        let quoteNextDay = store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", date: nextDay, cycleStart: anchor, calendar: losAngeles)
        let quoteDay90 = store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", date: day90, cycleStart: anchor, calendar: losAngeles)

        XCTAssertEqual(quoteDay0, store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", dayIndex: 0))
        XCTAssertEqual(quoteNextDay, store.quote(typeID: "INTJ", localeIdentifier: "zh-Hant", dayIndex: 1))
        XCTAssertEqual(quoteDay90, quoteDay0)
    }
}
