import Foundation

public struct ReportInput: Sendable, Equatable {
    public let past: String
    public let present: String
    public let others: String?
    public let localeIdentifier: String

    public init(
        past: String,
        present: String,
        others: String? = nil,
        localeIdentifier: String = "zh-Hant"
    ) {
        self.past = past
        self.present = present
        self.others = others
        self.localeIdentifier = localeIdentifier
    }
}

public struct AxisComparison: Sendable, Equatable {
    public let axis: String
    public let past: String
    public let present: String
    public let others: String?

    public init(axis: String, past: String, present: String, others: String? = nil) {
        self.axis = axis
        self.past = past
        self.present = present
        self.others = others
    }
}

public struct ReportTimeSection: Sendable, Equatable {
    public let badgeText: String?
    public let summary: String?
    public let axisSentences: [String]
    public let trailing: String?
    public let narrative: String

    public init(
        badgeText: String? = nil,
        summary: String? = nil,
        axisSentences: [String] = [],
        trailing: String? = nil,
        narrative: String
    ) {
        self.badgeText = badgeText
        self.summary = summary
        self.axisSentences = axisSentences
        self.trailing = trailing
        self.narrative = narrative
    }
}

public struct ReportPerspectiveSection: Sendable, Equatable {
    public let isZeroDifference: Bool
    public let diffSentences: [String]
    public let closingQuote: String
    public let narrative: String

    public init(
        isZeroDifference: Bool,
        diffSentences: [String],
        closingQuote: String,
        narrative: String
    ) {
        self.isZeroDifference = isZeroDifference
        self.diffSentences = diffSentences
        self.closingQuote = closingQuote
        self.narrative = narrative
    }
}

public struct Report: Sendable, Equatable {
    public let past: String
    public let present: String
    public let others: String?
    public let summary: String
    public let sameTypeAnalysis: String?
    public let axes: [AxisComparison]
    public let time: ReportTimeSection
    public let perspective: ReportPerspectiveSection?

    public init(
        past: String,
        present: String,
        others: String? = nil,
        summary: String = "",
        sameTypeAnalysis: String? = nil,
        axes: [AxisComparison],
        time: ReportTimeSection,
        perspective: ReportPerspectiveSection? = nil
    ) {
        self.past = past
        self.present = present
        self.others = others
        self.summary = summary
        self.sameTypeAnalysis = sameTypeAnalysis
        self.axes = axes
        self.time = time
        self.perspective = perspective
    }
}
