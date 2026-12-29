import Foundation

public enum QuoteStoreError: Error {
    case resourceNotFound
}

/// v10 句子庫：16 型 × 90 句（zh/en），index = dayIndex（0…89，90 天循環）。
/// 資料由 `scripts/export_quotes_v10.py` 自 `gen_*_v10*.py` 匯出，勿手改 JSON。
public struct QuoteStore: Sendable {
    public let byType: [String: [String: [String]]]

    public static let empty = QuoteStore(byType: [:])

    public init(byType: [String: [String: [String]]]) {
        self.byType = byType
    }

    public init(data: Data) throws {
        byType = try JSONDecoder().decode([String: [String: [String]]].self, from: data)
    }

    public static func load(bundle: Bundle? = nil) throws -> QuoteStore {
        let bundle = bundle ?? .module
        guard let url = bundle.url(forResource: "quotes", withExtension: "json") else {
            throw QuoteStoreError.resourceNotFound
        }
        return try QuoteStore(data: Data(contentsOf: url))
    }

    private func sentences(typeID: String, localeIdentifier: String) -> [String] {
        let lang = localeIdentifier.hasPrefix("en") ? "en" : "zh"
        if let list = byType[typeID]?[lang], !list.isEmpty { return list }
        if let list = byType[typeID]?["zh"], !list.isEmpty { return list }
        // 型別缺漏保底：排序後第一型 zh 第一句；整庫皆空才回佔位句，確保 Widget 不空白。
        if let firstType = byType.keys.sorted().first,
           let list = byType[firstType]?["zh"], !list.isEmpty {
            return list
        }
        return ["今天先不要當好人。"]
    }

    public func quote(typeID: String, localeIdentifier: String, dayIndex: Int) -> String {
        let list = sentences(typeID: typeID, localeIdentifier: localeIdentifier)
        let idx = ((dayIndex % list.count) + list.count) % list.count
        return list[idx]
    }

    public func quote(
        typeID: String,
        localeIdentifier: String,
        date: Date,
        cycleStart: Date,
        calendar: Calendar = .current
    ) -> String {
        let dayIndex = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: cycleStart),
            to: calendar.startOfDay(for: date)
        ).day ?? 0
        return quote(typeID: typeID, localeIdentifier: localeIdentifier, dayIndex: dayIndex)
    }
}

/// Snapshot the inputs once per WidgetKit request, before iterating over dates.
public struct QuoteTimeline {
    public let typeID: String
    private let startDate: Date
    private let language: String
    private let store: QuoteStore

    public init?(context: Context, defaults: UserDefaults, load: () throws -> QuoteStore) {
        guard let current = QuoteCycle.current(in: defaults, context: context) else { return nil }
        typeID = current.typeID
        startDate = current.startDate
        language = AppLanguageStore.current(in: defaults).rawValue
        store = (try? load()) ?? .empty
    }

    public func quote(for date: Date) -> String {
        store.quote(typeID: typeID, localeIdentifier: language, date: date, cycleStart: startDate)
    }
}

/// 90 天循環錨點：App 於測驗完成時依脈絡（present/past/social）寫入 App Group；
/// v1 widget 只讀 present（其他脈絡鍵保留給 App／後續版本）。同脈絡同型別重複完成不重置；該脈絡型別變更才重置 anchor。
public enum QuoteCycle {
    public static let appGroupID = "group.app.fastmbti.ios"

    public static func typeKey(for context: Context) -> String { "quoteTypeID.\(context.rawValue)" }
    public static func startKey(for context: Context) -> String { "quoteCycleStartDate.\(context.rawValue)" }

    public static func sharedDefaults() -> UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    public static func record(
        typeID: String,
        context: Context,
        defaults: UserDefaults,
        now: Date = Date(),
        calendar: Calendar = .current
    ) {
        let existingType = defaults.string(forKey: typeKey(for: context))
        let existingStart = defaults.object(forKey: startKey(for: context)) as? Date
        guard !(existingType == typeID && existingStart != nil) else { return }
        defaults.set(typeID, forKey: typeKey(for: context))
        defaults.set(calendar.startOfDay(for: now), forKey: startKey(for: context))
    }

    public static func current(in defaults: UserDefaults, context: Context) -> (typeID: String, startDate: Date)? {
        guard let typeID = defaults.string(forKey: typeKey(for: context)),
              let startDate = defaults.object(forKey: startKey(for: context)) as? Date else {
            return nil
        }
        return (typeID, startDate)
    }

    /// Restore a missing App Group record without resetting an existing same-type cycle.
    public static func restorePresentIfNeeded(_ result: ContextResult, defaults: UserDefaults) -> Bool {
        guard current(in: defaults, context: .present)?.typeID != result.typeID else { return false }
        record(typeID: result.typeID, context: .present, defaults: defaults, now: result.updatedAt)
        return true
    }

    /// Number of days submitted per timeline (v10 quote cycle).
    public static let timelineDayCount = 90

    public static let timelineSubmittedKey = "widgetTimelineSubmittedDate"

    public static let timelineLanguageKey = "widgetTimelineLanguageIdentifier"

    /// Consecutive local-midnight dates starting today, for timeline entries.
    public static func timelineDates(
        from date: Date,
        dayCount: Int = timelineDayCount,
        calendar: Calendar = .current
    ) -> [Date] {
        let start = calendar.startOfDay(for: date)
        return (0..<dayCount).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    /// True when no submission exists, the submitted window (dayCount days
    /// starting at lastSubmitted) has elapsed, or the language group
    /// (en vs non-en, matching quote selection) changed since submission.
    public static func timelineNeedsResubmit(
        lastSubmitted: Date?,
        now: Date,
        dayCount: Int = timelineDayCount,
        calendar: Calendar = .current,
        submittedLanguageIdentifier: String? = nil,
        currentLanguageIdentifier: String = AppLanguageStore.current().rawValue
    ) -> Bool {
        guard let lastSubmitted else { return true }
        if let submittedLanguageIdentifier {
            let wasEnglish = submittedLanguageIdentifier.hasPrefix("en")
            let isEnglish = currentLanguageIdentifier.hasPrefix("en")
            if wasEnglish != isEnglish { return true }
        }
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: lastSubmitted),
            to: calendar.startOfDay(for: now)
        ).day ?? 0
        return days >= dayCount
    }

    public static func refreshTimeline(
        for context: Context,
        now: Date = Date(),
        defaults: UserDefaults,
        calendar: Calendar = .current,
        reload: (String) -> Void
    ) {
        guard context == .present else { return }
        reload(context.widgetKind)
        defaults.set(calendar.startOfDay(for: now), forKey: timelineSubmittedKey)
        defaults.set(AppLanguageStore.current(in: defaults).rawValue, forKey: timelineLanguageKey)
    }
}

/// In-app language preference (not the device language once set).
/// Stored in the App Group so the widget extension follows the same choice.
public enum AppLanguage: String, CaseIterable, Sendable {
    case zhHant = "zh-Hant"
    case en

    public var locale: Locale { Locale(identifier: rawValue) }
    public var isEnglish: Bool { rawValue.hasPrefix("en") }
}

public enum AppLanguageStore {
    public static let key = "appLanguagePreference"

    /// Stored preference; before first set, defaults from the device language.
    public static func current(in defaults: UserDefaults = QuoteCycle.sharedDefaults()) -> AppLanguage {
        if let raw = defaults.string(forKey: key), let language = AppLanguage(rawValue: raw) {
            return language
        }
        return Locale.current.identifier.hasPrefix("en") ? .en : .zhHant
    }

    public static func set(_ language: AppLanguage, in defaults: UserDefaults = QuoteCycle.sharedDefaults()) {
        defaults.set(language.rawValue, forKey: key)
    }
}

/// Untested-context fallback widgets link here; the `fastmbti` scheme is
/// registered in the app Info.plist and opens the app at the context picker.
public enum WidgetAppLink {
    public static let openApp = URL(string: "fastmbti://")!
}
