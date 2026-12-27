import SwiftUI
import FastMBTICore

/// On-device report sheet: 4x3 timeline on top, narrative below.
/// Locked (free, not ad-unlocked) shows timeline + lead sentence only.
struct DeviceReportView: View {
    let report: Report
    let isUnlocked: Bool
    let store: StoreManager
    let onUnlockAd: () -> Void
    let onSavePhoto: () -> Void
    let onClose: () -> Void
    var onStartOthers: (() -> Void)?

    private enum AISheet: Identifiable {
        case purchase, form, report(AIReport)
        var id: String {
            switch self {
            case .purchase: return "purchase"
            case .form: return "form"
            case .report: return "report"
            }
        }
    }

    @State private var highlightedAxis: String?
    @State private var aiSheet: AISheet?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let templates: ReportTemplates?

    init(
        report: Report,
        isUnlocked: Bool,
        store: StoreManager,
        onUnlockAd: @escaping () -> Void,
        onSavePhoto: @escaping () -> Void,
        onClose: @escaping () -> Void,
        onStartOthers: (() -> Void)? = nil
    ) {
        self.report = report
        self.isUnlocked = isUnlocked
        self.store = store
        self.onUnlockAd = onUnlockAd
        self.onSavePhoto = onSavePhoto
        self.onClose = onClose
        self.onStartOthers = onStartOthers
        let locale = AppLanguageStore.current().rawValue
        self.templates = try? ReportEngine.loadTemplates(localeIdentifier: locale)
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        TimelineComparisonView(
                            report: report,
                            axisLabels: templates?.meta.axisLabels ?? [:],
                            highlightableAxes: isUnlocked
                                ? Set(detailedSentences.map(\.axis)).union(perspectiveDiffAxes)
                                : [],
                            onAxisTap: { axis in
                                let target = detailedSentences.contains { $0.axis == axis }
                                    ? "axis-detail-\(axis)"
                                    : "axis-perspective-\(axis)"
                                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
                                    proxy.scrollTo(target, anchor: .top)
                                }
                                highlightedAxis = axis
                                Task { @MainActor in
                                    try? await Task.sleep(nanoseconds: 1_600_000_000)
                                    if highlightedAxis == axis { highlightedAxis = nil }
                                }
                            },
                            onLockedOthersTap: onStartOthers.map { start in
                                { start() }
                            }
                        )

                        leadText

                        if isUnlocked {
                            unlockedSections
                        } else {
                            lockedBox
                        }

                        if isUnlocked {
                            saveSection
                        }

                        aiSection

                        Text(ContextCopy.string("ui.disclaimer"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .padding(20)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityIdentifier("report")
            }
            .navigationTitle(ContextCopy.string("ui.report.view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(ContextCopy.string("ui.close"), action: onClose)
                        .accessibilityIdentifier("report.close")
                }
            }
            .sheet(item: $aiSheet) { sheet in
                switch sheet {
                case .purchase:
                    PurchaseView(store: store) { aiSheet = nil }
                case .form:
                    AIReportFormView(
                        past: report.past,
                        present: report.present,
                        others: report.others,
                        store: store,
                        onGenerated: { aiSheet = .report($0) }
                    )
                case .report(let aiReport):
                    AIReportView(
                        report: aiReport,
                        past: report.past,
                        present: report.present,
                        others: report.others
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var leadText: some View {
        if let leadContent {
            Text(leadContent)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("report.lead")
        }
    }

    /// Lead = summary, or the zero-change narrative (which is itself a
    /// summary). 1-2 change reports have no summary, so no lead is shown:
    /// the first per-axis sentence stays behind the unlock, locked or not
    /// (unlocked it appears once, in its axis section below).
    private var leadContent: String? {
        if let summary = report.time.summary {
            return summary
        }
        if report.time.axisSentences.isEmpty {
            return report.time.narrative
        }
        return nil
    }

    // MARK: - Unlocked

    @ViewBuilder
    private var unlockedSections: some View {
        ForEach(detailedSentences, id: \.axis) { item in
            VStack(alignment: .leading, spacing: 6) {
                if let headline = headline(for: item.axis) {
                    Text(headline)
                        .font(.headline)
                }
                Text(item.sentence)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .background(
                highlightedAxis == item.axis ? Color.yellow.opacity(0.35) : Color.secondary.opacity(0.08),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .id("axis-detail-\(item.axis)")
            .accessibilityIdentifier("report.axis.\(item.axis)")
        }

        if let trailing = report.time.trailing {
            Text(trailing)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("report.trailing")
        }

        if let perspective = report.perspective {
            VStack(alignment: .leading, spacing: 8) {
                // Identifier on the heading only: on the container it
                // propagates to every child and overwrites the per-axis
                // `report.perspective.<axis>` identifiers below.
                Text(ContextCopy.string(Context.social.titleKey))
                    .font(.headline)
                    .accessibilityIdentifier("report.perspective")
                if perspective.isZeroDifference {
                    Text(perspective.narrative)
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    // Per-axis sections so a timeline tap can scroll to the
                    // matching perspective sentence, not just the lump text.
                    ForEach(Array(zip(perspectiveDiffAxes, perspective.diffSentences)), id: \.0) { axis, sentence in
                        VStack(alignment: .leading, spacing: 6) {
                            if let headline = headline(from: report.present, to: report.others ?? "", axis: axis) {
                                Text(headline)
                                    .font(.headline)
                            }
                            Text(sentence)
                                .font(.body)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12)
                        .background(
                            highlightedAxis == axis ? Color.yellow.opacity(0.35) : Color.secondary.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                        .id("axis-perspective-\(axis)")
                        .accessibilityIdentifier("report.perspective.\(axis)")
                    }
                    if !perspective.closingQuote.isEmpty {
                        Text(perspective.closingQuote)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var detailedSentences: [(axis: String, sentence: String)] {
        let changed = ReportEngine.diffAxes(past: report.past, present: report.present)
        let sentences = report.time.axisSentences
        guard !changed.isEmpty, !sentences.isEmpty else { return [] }
        if changed.count <= 2 {
            return Array(zip(changed, sentences))
        }
        let priority = templates?.meta.priorityOrderForMultiShift ?? ["TF", "EI", "JP", "SN"]
        let detailed = changed
            .sorted { (priority.firstIndex(of: $0) ?? .max) < (priority.firstIndex(of: $1) ?? .max) }
            .prefix(templates?.multiShift.maxDetailedAxes ?? 2)
        return Array(zip(detailed, sentences))
    }

    private var perspectiveDiffAxes: [String] {
        guard let others = report.others else { return [] }
        return ReportEngine.diffAxes(past: report.present, present: others)
    }

    private func headline(for axis: String) -> String? {
        guard let comparison = report.axes.first(where: { $0.axis == axis }) else { return nil }
        return headline(from: comparison.past, to: comparison.present, axis: axis)
    }

    private func headline(from: String, to: String, axis: String) -> String? {
        guard let templates,
              let fromLetter = ReportEngine.letter(from, axis: axis),
              let toLetter = ReportEngine.letter(to, axis: axis) else { return nil }
        return templates.axisTransitions["\(fromLetter)_TO_\(toLetter)"]?.headline
    }

    // MARK: - Locked / save

    private var aiSection: some View {
        Button {
            aiSheet = store.isPro ? .form : .purchase
        } label: {
            Text(ContextCopy.string("ui.ai.open"))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("report.aiOpen")
    }

    private var lockedBox: some View {
        VStack(spacing: 12) {
            Label(ContextCopy.string("ui.report.lockedDetail"), systemImage: "lock.fill")
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)

            Button(action: onUnlockAd) {
                Text(ContextCopy.string("ui.report.unlockAd"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("report.unlockAd")

            Text(ContextCopy.string("ui.report.unlockHint"))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var saveSection: some View {
        VStack(spacing: 8) {
            Button(action: onSavePhoto) {
                Text(ContextCopy.string("ui.report.savePhoto"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("report.savePhoto")

            Text(ContextCopy.string("ui.report.retakeNote"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

#Preview("DeviceReport · en") {
    DeviceReportView(
        report: try! ReportEngine.generate(past: "INTJ", present: "ENFP", others: "ISTP", localeIdentifier: "en"),
        isUnlocked: true,
        store: StoreManager(),
        onUnlockAd: {},
        onSavePhoto: {},
        onClose: {}
    )
    .environment(\.locale, Locale(identifier: "en"))
}

#Preview("DeviceReport · zh-Hant") {
    DeviceReportView(
        report: try! ReportEngine.generate(past: "INTJ", present: "ENFP", others: "ISTP", localeIdentifier: "zh-Hant"),
        isUnlocked: true,
        store: StoreManager(),
        onUnlockAd: {},
        onSavePhoto: {},
        onClose: {}
    )
    .environment(\.locale, Locale(identifier: "zh-Hant"))
}
