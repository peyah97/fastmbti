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

/// 90 天循環錨點：App 於測驗完成時寫入 App Group，Widget 讀取計算當日句。
/// 同型別重複完成不重置；型別變更才重置 anchor 至當日。
public enum QuoteCycle {
    public static let appGroupID = "group.app.fastmbti.ios"
    public static let typeKey = "quoteTypeID"
    public static let startKey = "quoteCycleStartDate"

    public static func sharedDefaults() -> UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    public static func record(
        typeID: String,
        defaults: UserDefaults,
        now: Date = Date(),
        calendar: Calendar = .current
    ) {
        guard defaults.string(forKey: typeKey) != typeID else { return }
        defaults.set(typeID, forKey: typeKey)
        defaults.set(calendar.startOfDay(for: now), forKey: startKey)
    }

    public static func current(in defaults: UserDefaults) -> (typeID: String, startDate: Date)? {
        guard let typeID = defaults.string(forKey: typeKey),
              let startDate = defaults.object(forKey: startKey) as? Date else {
            return nil
        }
        return (typeID, startDate)
    }
}
