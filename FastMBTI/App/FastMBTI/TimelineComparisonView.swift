import SwiftUI
import FastMBTICore

/// 4 axes x 3 contexts grid: past -> present -> others per axis.
struct TimelineComparisonView: View {
    let report: Report
    let axisLabels: [String: String]
    /// Axes that have a detail section to scroll to. Rows outside this set
    /// render as plain content instead of dead buttons.
    var highlightableAxes: Set<String> = []
    var onAxisTap: ((String) -> Void)?
    var onLockedOthersTap: (() -> Void)?

    private let nodeSize: CGFloat = 36

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            headerRow

            ForEach(report.axes, id: \.axis) { axis in
                axisRow(axis)
            }

            if let badge = report.time.badgeText {
                Text(badge)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.yellow.opacity(0.35), in: Capsule())
                    .accessibilityIdentifier("timeline.badge")
            }

            if report.others == nil, let onLockedOthersTap {
                Button(action: onLockedOthersTap) {
                    Text(ContextCopy.string("ui.report.unlockOthers"))
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("timeline.unlockOthers")
            }
        }
    }

    private var headerRow: some View {
        HStack(spacing: 8) {
            Color.clear.frame(width: 148)
            columnTitle("ui.report.col.past")
            connectorSpace
            columnTitle("ui.report.col.present")
            connectorSpace
            columnTitle("ui.report.col.others")
        }
    }

    private func columnTitle(_ key: String) -> some View {
        Text(ContextCopy.string(key))
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .frame(width: nodeSize)
            .multilineTextAlignment(.center)
    }

    private var connectorSpace: some View {
        Color.clear.frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func axisRow(_ axis: AxisComparison) -> some View {
        if highlightableAxes.contains(axis.axis) {
            Button {
                onAxisTap?(axis.axis)
            } label: {
                axisRowContent(axis)
            }
            .buttonStyle(.plain)
            .id(axis.id)
            .accessibilityIdentifier("timeline.axis.\(axis.axis)")
        } else {
            axisRowContent(axis)
                .accessibilityElement(children: .contain)
                .id(axis.id)
                .accessibilityIdentifier("timeline.axis.\(axis.axis)")
        }
    }

    private func axisRowContent(_ axis: AxisComparison) -> some View {
        let timeDiff = axis.past != axis.present
        let perspDiff = axis.others != nil && axis.present != axis.others

        return HStack(spacing: 8) {
                Text(axisLabel(axis.axis))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .frame(width: 148, alignment: .leading)
                    .multilineTextAlignment(.leading)

                node(axis.past, fill: timeDiff ? Color.yellow : Color.secondary.opacity(0.25),
                     label: "\(ContextCopy.string("ui.report.col.past")) \(axis.past), \(axis.axis)")

                Connector(changed: timeDiff, dashed: false)
                    .frame(maxWidth: .infinity)

                node(axis.present, fill: nodeFillPresent(timeDiff: timeDiff, perspDiff: perspDiff),
                     dashedBorder: false,
                     label: "\(ContextCopy.string("ui.report.col.present")) \(axis.present), \(axis.axis)")

                Connector(changed: perspDiff, dashed: perspDiff)
                    .frame(maxWidth: .infinity)

                if let others = axis.others {
                    node(others, fill: perspDiff ? Color.blue.opacity(0.55) : Color.secondary.opacity(0.25),
                         label: "\(ContextCopy.string("ui.report.col.others")) \(others), \(axis.axis)")
                } else {
                    node("?", fill: .clear, dashedBorder: true,
                         label: "\(ContextCopy.string("ui.report.col.others")) ?, \(axis.axis)")
                }
        }
    }

    private func nodeFillPresent(timeDiff: Bool, perspDiff: Bool) -> Color {
        if timeDiff { return .yellow }
        if perspDiff { return .blue.opacity(0.55) }
        return Color.secondary.opacity(0.25)
    }

    private func node(_ letter: String, fill: Color, dashedBorder: Bool = false, label: String) -> some View {
        ZStack {
            Circle().fill(fill)
            if dashedBorder {
                Circle()
                    .strokeBorder(Color.secondary.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            }
            Text(letter)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.primary)
        }
        .frame(width: nodeSize, height: nodeSize)
        .accessibilityLabel(Text(label))
    }

    private func axisLabel(_ axis: String) -> String {
        if let label = axisLabels[axis] {
            return "\(axis) \(label)"
        }
        return axis
    }
}

private struct Connector: View {
    let changed: Bool
    let dashed: Bool

    var body: some View {
        // Size the path from the actual frame: a hardcoded 200pt endpoint
        // drew past the connector slot and overran the screen edge.
        GeometryReader { geometry in
            Path { path in
                path.move(to: CGPoint(x: 0, y: geometry.size.height / 2))
                path.addLine(to: CGPoint(x: geometry.size.width, y: geometry.size.height / 2))
            }
            .stroke(color, style: StrokeStyle(lineWidth: changed ? 3 : 1.5, dash: dashed ? [5, 4] : []))
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }

    private var color: Color {
        if !changed { return .secondary.opacity(0.45) }
        return dashed ? .blue : Color.yellow
    }
}

private extension AxisComparison {
    /// Distinct from the detail-section ids (`axis-detail-<axis>` /
    /// `axis-perspective-<axis>`) scrolled to on tap.
    var id: String { "timeline-axis-\(axis)" }
}

#Preview("Timeline · en") {
    TimelineComparisonView(
        report: try! ReportEngine.generate(past: "INTJ", present: "ENFP", others: "ISTP", localeIdentifier: "en"),
        axisLabels: (try! ReportEngine.loadTemplates(localeIdentifier: "en")).meta.axisLabels
    )
    .environment(\.locale, Locale(identifier: "en"))
    .padding()
}

#Preview("Timeline · zh-Hant") {
    TimelineComparisonView(
        report: try! ReportEngine.generate(past: "INTJ", present: "ENFP", others: "ISTP", localeIdentifier: "zh-Hant"),
        axisLabels: (try! ReportEngine.loadTemplates(localeIdentifier: "zh-Hant")).meta.axisLabels
    )
    .environment(\.locale, Locale(identifier: "zh-Hant"))
    .padding()
}
