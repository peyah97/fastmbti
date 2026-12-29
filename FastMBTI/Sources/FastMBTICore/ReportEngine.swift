import Foundation

public struct ReportTemplate: Codable, Sendable, Equatable {
    public let id: String
    public let angle: String?
    public let text: String
}

public struct ReportZeroChange: Codable, Sendable, Equatable {
    public let badgeText: String
    public let templates: [ReportTemplate]
}

public struct ReportMultiShift: Codable, Sendable, Equatable {
    public let maxDetailedAxes: Int
    public let badgeText: [String: String]
    public let summaryTemplates: [String: [ReportTemplate]]
    public let trailingTemplates: [String: ReportTemplate]
}

public struct ReportPerspectiveTemplates: Codable, Sendable, Equatable {
    public let zeroDiffText: String
    public let closingQuotes: [ReportTemplate]
}

public struct ReportSummaryTemplates: Codable, Sendable, Equatable {
    public let timeSame: String
    public let timeDiff: String
    public let allSame: String
    public let timeSamePerspectiveDiff: String
    public let perspectiveSame: String
    public let bothDiff: String
}

public struct ReportSameTypeTemplates: Codable, Sendable, Equatable {
    public let fallback: String
    public let analyses: [String: String]
}

public struct ReportAxisTransition: Codable, Sendable, Equatable {
    public let axis: String
    public let from: String
    public let to: String
    public let headline: String
    public let timeShiftTemplates: [ReportTemplate]
    public let perspectiveDiffText: String
}

public struct ReportTemplates: Codable, Sendable, Equatable {
    public let meta: ReportMeta
    public let zeroChange: ReportZeroChange
    public let multiShift: ReportMultiShift
    public let perspectiveSection: ReportPerspectiveTemplates
    public let summary: ReportSummaryTemplates
    public let sameType: ReportSameTypeTemplates
    public let axisTransitions: [String: ReportAxisTransition]

    public struct ReportMeta: Codable, Sendable, Equatable {
        public let version: String
        public let axesOrder: [String]
        public let priorityOrderForMultiShift: [String]
        public let axisLabels: [String: String]
    }
}

public enum ReportEngineError: Error, Sendable {
    case templateNotFound(locale: String)
    case invalidTemplate(String)
}

public enum ReportEngine {
    public static func diffAxes(past: String, present: String, axesOrder: [String] = ["EI", "SN", "TF", "JP"]) -> [String] {
        axesOrder.filter { axis in
            guard let pastLetter = letter(past, axis: axis),
                  let presentLetter = letter(present, axis: axis) else { return false }
            return pastLetter != presentLetter
        }
    }

    public static func loadTemplates(localeIdentifier: String) throws -> ReportTemplates {
        let resourceName: String
        if localeIdentifier.hasPrefix("en") {
            resourceName = "reportTemplates.en"
        } else {
            resourceName = "reportTemplates"
        }
        guard let url = Bundle.module.url(forResource: resourceName, withExtension: "json") else {
            throw ReportEngineError.templateNotFound(locale: localeIdentifier)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(ReportTemplates.self, from: data)
    }

    public static func generate(
        past: String,
        present: String,
        others: String? = nil,
        localeIdentifier: String = "zh-Hant"
    ) throws -> Report {
        try generate(input: ReportInput(past: past, present: present, others: others, localeIdentifier: localeIdentifier))
    }

    public static func generate(input: ReportInput) throws -> Report {
        let templates = try loadTemplates(localeIdentifier: input.localeIdentifier)
        return try generate(input: input, templates: templates)
    }

    /// Internal overload so tests can inject damaged templates and verify
    /// the missing-template fallback instead of only the bundled JSON.
    static func generate(input: ReportInput, templates: ReportTemplates) throws -> Report {
        let meta = templates.meta
        let axesOrder = meta.axesOrder
        let past = input.past.uppercased()
        let present = input.present.uppercased()
        let others = input.others?.uppercased()

        let changed = diffAxes(past: past, present: present, axesOrder: axesOrder)

        let axes = axesOrder.map { axis in
            AxisComparison(
                axis: axis,
                past: letter(past, axis: axis) ?? "",
                present: letter(present, axis: axis) ?? "",
                others: others.flatMap { letter($0, axis: axis) }
            )
        }

        let time = buildTimeSection(
            past: past,
            present: present,
            changed: changed,
            templates: templates,
            localeIdentifier: input.localeIdentifier
        )

        let perspective: ReportPerspectiveSection? = others.map { value in
            buildPerspectiveSection(
                present: present,
                others: value,
                axesOrder: axesOrder,
                templates: templates,
                localeIdentifier: input.localeIdentifier
            )
        }

        let summary = buildSummary(
            past: past,
            present: present,
            others: others,
            templates: templates,
            localeIdentifier: input.localeIdentifier
        )

        let sameTypeAnalysis: String? = past == present
            ? buildSameTypeAnalysis(present: present, templates: templates)
            : nil

        return Report(
            past: past,
            present: present,
            others: others,
            summary: summary,
            sameTypeAnalysis: sameTypeAnalysis,
            axes: axes,
            time: time,
            perspective: perspective
        )
    }

    // MARK: - Same type

    /// Type-specific paragraph shown only after the report is unlocked
    /// (ad or Pro). Free players see only the same-type summary sentence.
    private static func buildSameTypeAnalysis(
        present: String,
        templates: ReportTemplates
    ) -> String {
        let template = templates.sameType.analyses[present] ?? templates.sameType.fallback
        return applyPlaceholders(template, values: ["past": present, "present": present])
    }

    // MARK: - Summary

    /// One paragraph for both 2/3 and 3/3 reports. The 2/3 summary compares
    /// past with present; completing the third context appends the
    /// self-estimated "how others see you" comparison to the same paragraph.
    private static func buildSummary(
        past: String,
        present: String,
        others: String?,
        templates: ReportTemplates,
        localeIdentifier: String
    ) -> String {
        let meta = templates.meta
        let axesOrder = meta.axesOrder
        let isEnglish = localeIdentifier.hasPrefix("en")
        let timeDiffAxes = diffAxes(past: past, present: present, axesOrder: axesOrder)
        let timeChanged = !timeDiffAxes.isEmpty

        var values = [
            "past": past,
            "present": present,
            "changedCount": String(timeDiffAxes.count),
            "changedLabels": joinLabels(
                timeDiffAxes.map { meta.axisLabels[$0] ?? $0 },
                localeIdentifier: localeIdentifier
            )
        ]

        let baseTemplate = timeChanged ? templates.summary.timeDiff : templates.summary.timeSame
        let base = applyPlaceholders(baseTemplate, values: values)
        guard let others else { return base }

        let perspectiveAxes = diffAxes(past: present, present: others, axesOrder: axesOrder)
        let perspectiveChanged = !perspectiveAxes.isEmpty
        values["others"] = others
        values["perspCount"] = String(perspectiveAxes.count)
        values["perspLabels"] = joinLabels(
            perspectiveAxes.map { meta.axisLabels[$0] ?? $0 },
            localeIdentifier: localeIdentifier
        )

        let additionTemplate: String
        switch (timeChanged, perspectiveChanged) {
        case (false, false):
            additionTemplate = templates.summary.allSame
        case (false, true):
            additionTemplate = templates.summary.timeSamePerspectiveDiff
        case (true, false):
            additionTemplate = templates.summary.perspectiveSame
        case (true, true):
            additionTemplate = templates.summary.bothDiff
        }
        let addition = applyPlaceholders(additionTemplate, values: values)
        return base + (isEnglish ? " " : "") + addition
    }

    // MARK: - Time

    private static func buildTimeSection(
        past: String,
        present: String,
        changed: [String],
        templates: ReportTemplates,
        localeIdentifier: String
    ) -> ReportTimeSection {
        let meta = templates.meta
        let axesOrder = meta.axesOrder
        let seed = stableHash(past + present)
        let count = changed.count

        if count == 0 {
            let templateText = templates.zeroChange.templates.first.map { _ in
                templates.zeroChange.templates[Int(seed % UInt64(templates.zeroChange.templates.count))].text
            } ?? (localeIdentifier.hasPrefix("en")
                ? "From {past} back then to {present} now, none of your four core dimensions changed."
                : "從以前的 {past} 到現在的 {present}，你的 4 個核心維度一個都沒變。")
            let text = applyPlaceholders(templateText, values: ["past": past, "present": present])
            return ReportTimeSection(
                badgeText: templates.zeroChange.badgeText,
                summary: nil,
                axisSentences: [],
                trailing: nil,
                narrative: text
            )
        }

        if count <= 2 {
            let sentences = changed.map { axis in
                timeShift(for: axis, past: past, present: present, seed: seed, templates: templates)
            }
            return ReportTimeSection(
                badgeText: nil,
                summary: nil,
                axisSentences: sentences,
                trailing: nil,
                narrative: sentences.joined(separator: "\n\n")
            )
        }

        let badge = templates.multiShift.badgeText[String(count)]
        let summaryTemplates = templates.multiShift.summaryTemplates[String(count)] ?? []
        let summaryTemplate = summaryTemplates.isEmpty ? nil : summaryTemplates[Int(seed % UInt64(summaryTemplates.count))]
        let summaryText = summaryTemplate.map { applyPlaceholders($0.text, values: ["past": past, "present": present]) }

        let detailed = changed
            .sorted { priorityIndex($0, templates: templates) < priorityIndex($1, templates: templates) }
            .prefix(templates.multiShift.maxDetailedAxes)
        let detailedAxes = Array(detailed)
        let sentences = detailedAxes.map { axis in
            timeShift(for: axis, past: past, present: present, seed: seed, templates: templates)
        }

        let remaining = changed
            .filter { !detailedAxes.contains($0) }
            .sorted { axesOrder.firstIndex(of: $0) ?? 0 < axesOrder.firstIndex(of: $1) ?? 0 }
        let remainingLabels = joinLabels(remaining.map { meta.axisLabels[$0] ?? $0 }, localeIdentifier: localeIdentifier)
        let trailingKey = String(remaining.count)
        let trailingTemplate = templates.multiShift.trailingTemplates[trailingKey]
        let trailingText = trailingTemplate.map { applyPlaceholders($0.text, values: ["remainingLabels": remainingLabels]) }

        var parts: [String] = []
        if let summaryText { parts.append(summaryText) }
        parts.append(contentsOf: sentences)
        if let trailingText { parts.append(trailingText) }

        return ReportTimeSection(
            badgeText: badge,
            summary: summaryText,
            axisSentences: sentences,
            trailing: trailingText,
            narrative: parts.joined(separator: "\n\n")
        )
    }

    private static func timeShift(for axis: String, past: String, present: String, seed: UInt64, templates: ReportTemplates) -> String {
        guard let from = letter(past, axis: axis),
              let to = letter(present, axis: axis) else { return "" }
        let key = "\(from)_TO_\(to)"
        // Missing-template fallback (spec §五.6): first template of this
        // transition, else of the first transition in sorted-key order,
        // else the zero-change template, else empty.
        let list = templates.axisTransitions[key]?.timeShiftTemplates
            ?? templates.axisTransitions[templates.axisTransitions.keys.sorted().first ?? ""]?.timeShiftTemplates
            ?? templates.zeroChange.templates
        guard !list.isEmpty else { return "" }
        let index = Int(stableHash(String(seed) + axis) % UInt64(list.count))
        return list[index].text
    }

    private static func fallbackPerspectiveText(templates: ReportTemplates) -> String {
        templates.axisTransitions[templates.axisTransitions.keys.sorted().first ?? ""]?.perspectiveDiffText
            ?? templates.perspectiveSection.zeroDiffText
    }

    // MARK: - Perspective

    private static func buildPerspectiveSection(
        present: String,
        others: String,
        axesOrder: [String],
        templates: ReportTemplates,
        localeIdentifier: String
    ) -> ReportPerspectiveSection {
        let diffAxes = diffAxes(past: present, present: others, axesOrder: axesOrder)
        let seed = stableHash(present + others)
        let isZero = diffAxes.isEmpty

        let diffSentences: [String]
        if isZero {
            diffSentences = []
        } else {
            diffSentences = diffAxes.map { axis in
                guard let from = letter(present, axis: axis),
                      let to = letter(others, axis: axis) else { return "" }
                let key = "\(from)_TO_\(to)"
                return templates.axisTransitions[key]?.perspectiveDiffText
                    ?? fallbackPerspectiveText(templates: templates)
            }
        }

        let zeroText = applyPlaceholders(
            templates.perspectiveSection.zeroDiffText,
            values: ["present": present, "others": others]
        )

        let closingQuotes = templates.perspectiveSection.closingQuotes
        let closing = closingQuotes.isEmpty ? "" : closingQuotes[Int(seed % UInt64(closingQuotes.count))].text

        let body: String
        if isZero {
            body = zeroText
        } else {
            body = diffSentences.joined(separator: "\n\n")
        }

        let narrative: String
        if closing.isEmpty {
            narrative = body
        } else {
            narrative = body + "\n\n" + closing
        }

        return ReportPerspectiveSection(
            isZeroDifference: isZero,
            diffSentences: diffSentences,
            closingQuote: closing,
            narrative: narrative
        )
    }

    // MARK: - Helpers

    public static func letter(_ typeID: String, axis: String) -> String? {
        let axes = ["EI", "SN", "TF", "JP"]
        guard let index = axes.firstIndex(of: axis), typeID.count >= 4 else { return nil }
        let chars = Array(typeID.uppercased())
        return String(chars[index])
    }

    private static func priorityIndex(_ axis: String, templates: ReportTemplates) -> Int {
        templates.meta.priorityOrderForMultiShift.firstIndex(of: axis) ?? Int.max
    }

    private static func applyPlaceholders(_ text: String, values: [String: String]) -> String {
        var result = text
        for (key, value) in values {
            result = result.replacingOccurrences(of: "{\(key)}", with: value)
        }
        return result
    }

    private static func joinLabels(_ labels: [String], localeIdentifier: String) -> String {
        if labels.count <= 1 {
            return labels.first ?? ""
        }
        let isEnglish = localeIdentifier.hasPrefix("en")
        if labels.count == 2 {
            return isEnglish
                ? labels[0] + " and " + labels[1]
                : labels[0] + "和" + labels[1]
        }
        if isEnglish {
            return labels.dropLast().joined(separator: ", ") + ", and " + (labels.last ?? "")
        }
        return labels.dropLast().joined(separator: "、") + "和" + (labels.last ?? "")
    }

    private static func stableHash(_ string: String) -> UInt64 {
        var hash: UInt64 = 5381
        for byte in string.utf8 {
            hash = hash &* 33 &+ UInt64(byte)
        }
        return hash
    }
}
