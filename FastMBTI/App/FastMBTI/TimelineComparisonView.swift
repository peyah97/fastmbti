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
    @ScaledMetric(relativeTo: .caption) private var scaledColumnWidth: CGFloat = 48
    private var columnWidth: CGFloat { min(max(scaledColumnWidth, 52), 104) }
    private let axisWidth: CGFloat = 132

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                comparison(stacked: false)
                comparison(stacked: true)
            }

            if let badge = report.time.badgeText {
                Text(badge)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(PaperTheme.accent.opacity(0.12), in: Capsule())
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

    private func comparison(stacked: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 0) {
                if !stacked { Color.clear.frame(width: axisWidth, height: 1) }
                columnTitle("ui.report.col.past")
                Spacer(minLength: stacked ? 0 : 16)
                columnTitle("ui.report.col.present")
                Spacer(minLength: stacked ? 0 : 16)
                columnTitle("ui.report.col.others")
            }
            ForEach(report.axes, id: \.axis) { axis in
                axisRow(axis, stacked: stacked)
            }
        }
    }

    private func columnTitle(_ key: String) -> some View {
        ViewThatFits(in: .horizontal) {
            Text(ContextCopy.string(key))
                .font(.caption.weight(.semibold))
                .fixedSize()
            // Keep the fallback inside the same column as the node below it.
            Text(ContextCopy.string(key))
                .font(.caption.weight(.semibold))
                .minimumScaleFactor(0.65)
                .frame(maxWidth: .infinity)
                .fixedSize(horizontal: false, vertical: true)
        }
            .foregroundStyle(PaperTheme.muted)
            .frame(width: columnWidth)
            .multilineTextAlignment(.center)
            .accessibilityIdentifier("timeline.\(key)")
    }

    @ViewBuilder
    private func axisRow(_ axis: AxisComparison, stacked: Bool) -> some View {
        if highlightableAxes.contains(axis.axis) {
            Button {
                onAxisTap?(axis.axis)
            } label: {
                axisRowContent(axis, stacked: stacked)
            }
            .buttonStyle(.plain)
            .id(axis.id)
            .accessibilityIdentifier("timeline.axis.\(axis.axis)")
        } else {
            axisRowContent(axis, stacked: stacked)
                .accessibilityElement(children: .contain)
                .id(axis.id)
                .accessibilityIdentifier("timeline.axis.\(axis.axis)")
        }
    }

    private func axisRowContent(_ axis: AxisComparison, stacked: Bool) -> some View {
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 0))
        return layout {
            Text(axisLabel(axis.axis))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(PaperTheme.ink)
                .frame(width: stacked ? nil : axisWidth, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
            comparisonNodes(axis)
        }
    }

    private func comparisonNodes(_ axis: AxisComparison) -> some View {
        let timeDiff = axis.past != axis.present
        let perspDiff = axis.others != nil && axis.present != axis.others

        // Reserve the same edge insets as the titles, leaving the full gap
        // between the circles for connectors even at accessibility sizes.
        return HStack(spacing: 4) {
                node(axis.past, differs: timeDiff,
                     label: "\(ContextCopy.string("ui.report.col.past")) \(axis.past), \(axis.axis)")

                Connector(changed: timeDiff, dashed: false)
                    .frame(maxWidth: .infinity)

                node(axis.present,
                     label: "\(ContextCopy.string("ui.report.col.present")) \(axis.present), \(axis.axis)")

                Connector(changed: perspDiff, dashed: perspDiff)
                    .frame(maxWidth: .infinity)

                if let others = axis.others {
                    node(others, differs: perspDiff,
                         label: "\(ContextCopy.string("ui.report.col.others")) \(others), \(axis.axis)")
                } else {
                    node("?", dashedBorder: true,
                         label: "\(ContextCopy.string("ui.report.col.others")) ?, \(axis.axis)")
                }
        }
        .padding(.horizontal, (columnWidth - nodeSize) / 2)
    }

    private func node(_ letter: String, differs: Bool = false, dashedBorder: Bool = false, label: String) -> some View {
        ZStack {
            if dashedBorder {
                Circle().fill(Color.clear)
                Circle()
                    .strokeBorder(PaperTheme.muted, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            } else {
                Circle().fill(PaperTheme.ink.opacity(0.06))
            }
            Text(letter)
                .font(.system(size: 16, weight: .bold))
                .underline(differs)
                .foregroundStyle(differs ? PaperTheme.accent : PaperTheme.ink)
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
        changed ? PaperTheme.accent : PaperTheme.ink.opacity(0.3)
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
