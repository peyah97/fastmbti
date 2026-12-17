import Foundation

/// One of the three lenses the same quiz is played through.
public enum Context: String, CaseIterable, Codable, Hashable, Sendable, Identifiable {
    case present
    case past
    case social

    public var id: String { rawValue }

    public var titleKey: String { "ui.context.\(rawValue).title" }
    public var blurbKey: String { "ui.context.\(rawValue).blurb" }

    /// WidgetKit `StaticConfiguration` kind; also the `reloadTimelines(ofKind:)` key.
    public var widgetKind: String {
        switch self {
        case .past: return "FastMBTIWidgetPast"
        case .present: return "FastMBTIWidgetPresent"
        case .social: return "FastMBTIWidgetSocial"
        }
    }
}

public struct ContextResult: Codable, Hashable, Sendable {
    public let typeID: String
    public let updatedAt: Date

    public init(typeID: String, updatedAt: Date = .now) {
        self.typeID = typeID
        self.updatedAt = updatedAt
    }
}

public struct ContextResults: Codable, Equatable, Sendable {
    public private(set) var values: [Context: ContextResult]

    public init(_ values: [Context: ContextResult] = [:]) {
        self.values = values
    }

    public var completedCount: Int { values.count }

    public subscript(context: Context) -> ContextResult? {
        values[context]
    }

    public mutating func record(_ typeID: String, for context: Context, at date: Date = .now) {
        values[context] = ContextResult(typeID: typeID, updatedAt: date)
    }
}

extension ContextResults {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode([String: ContextResult].self)
        var values: [Context: ContextResult] = [:]
        for (key, value) in raw {
            guard let context = Context(rawValue: key) else { continue }
            values[context] = value
        }
        self.values = values
    }

    public func encode(to encoder: Encoder) throws {
        let raw = Dictionary(uniqueKeysWithValues: values.map { ($0.key.rawValue, $0.value) })
        var container = encoder.singleValueContainer()
        try container.encode(raw)
    }
}
