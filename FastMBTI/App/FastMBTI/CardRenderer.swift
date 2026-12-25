import UIKit
import FastMBTICore

/// Minimal on-device 4:5 card: type letters plus localized title and quote.
/// Replace with the 16 approved master images when they are ready.
enum CardRenderer {
    static func render(typeID: String, title: String, text: String, context: String) -> UIImage {
        let size = CGSize(width: 1080, height: 1350)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor(red: 0.06, green: 0.07, blue: 0.12, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            UIColor.systemYellow.setFill()
            ctx.fill(CGRect(x: 108, y: 108, width: 120, height: 8))

            draw(context, in: CGRect(x: 108, y: 150, width: 864, height: 60),
                 font: .systemFont(ofSize: 36, weight: .semibold), color: .lightGray)
            draw(typeID, in: CGRect(x: 108, y: 230, width: 864, height: 260),
                 font: .systemFont(ofSize: 180, weight: .black), color: .white)
            draw(title, in: CGRect(x: 108, y: 540, width: 864, height: 140),
                 font: .boldSystemFont(ofSize: 56), color: .systemYellow)
            draw(text, in: CGRect(x: 108, y: 710, width: 864, height: 420),
                 font: .systemFont(ofSize: 42), color: .white)
            drawLogoTile(in: CGRect(x: 844, y: 1156, width: 128, height: 128))
            draw("fast mbti", in: CGRect(x: 108, y: 1240, width: 864, height: 50),
                 font: .systemFont(ofSize: 30, weight: .medium), color: .lightGray)
        }
    }

    private static func drawLogoTile(in rect: CGRect) {
        guard let logo = UIImage(named: "Logo") else { return }
        UIBezierPath(roundedRect: rect, cornerRadius: 26).addClip()
        // Logo is now a transparent cutout; inset so the figure fills the tile.
        logo.draw(in: rect.insetBy(dx: rect.width * 0.1, dy: rect.height * 0.1))
    }

    static func reportFileName(past: String, present: String, others: String?) -> String {
        if let others {
            return "fastmbti-\(past)-\(present)-\(others).png"
        }
        return "fastmbti-\(past)-\(present).png"
    }

    /// Dynamic-height report export: width 1080, single image, height capped
    /// at ~4000px by shrinking fonts (never paginates).
    static func renderReport(report: Report, isUnlocked: Bool) -> UIImage {
        for scale in [1.0, 0.9, 0.8, 0.7] {
            let layout = reportLayout(report: report, scale: scale, isUnlocked: isUnlocked)
            if layout.totalHeight <= 4000 {
                return drawReport(report: report, layout: layout, scale: scale, isUnlocked: isUnlocked)
            }
        }
        let layout = reportLayout(report: report, scale: 0.7, isUnlocked: isUnlocked)
        return drawReport(report: report, layout: layout, scale: 0.7, isUnlocked: isUnlocked)
    }

    private struct ReportLayout {
        var totalHeight: CGFloat
        var blockHeights: [CGFloat]
        var timelineHeight: CGFloat
    }

    private static func reportParagraphs(report: Report, isUnlocked: Bool) -> [String] {
        var paragraphs: [String] = []
        if let badge = report.time.badgeText {
            paragraphs.append(badge)
        }
        // Locked export mirrors the on-screen preview: lead only, never the
        // per-axis or perspective text an ad unlock is supposed to gate.
        guard isUnlocked else {
            if let summary = report.time.summary {
                paragraphs.append(summary)
            } else if report.time.axisSentences.isEmpty {
                paragraphs.append(report.time.narrative)
            }
            return paragraphs
        }
        if let summary = report.time.summary {
            paragraphs.append(summary)
        }
        if report.time.axisSentences.isEmpty {
            // Zero-change narrative is the whole time section; it must not be
            // dropped just because a perspective section also exists.
            paragraphs.append(report.time.narrative)
        } else {
            paragraphs.append(contentsOf: report.time.axisSentences)
        }
        if let trailing = report.time.trailing {
            paragraphs.append(trailing)
        }
        if let perspective = report.perspective {
            paragraphs.append(perspective.narrative)
        }
        return paragraphs
    }

    private static func reportLayout(report: Report, scale: CGFloat, isUnlocked: Bool) -> ReportLayout {
        let margin: CGFloat = 108
        let width: CGFloat = 1080 - margin * 2
        let bodyFont = UIFont.systemFont(ofSize: 42 * scale)
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineBreakMode = .byWordWrapping
        paragraphStyle.lineSpacing = 8 * scale
        var heights: [CGFloat] = []
        for text in reportParagraphs(report: report, isUnlocked: isUnlocked) {
            let bounds = (text as NSString).boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: .usesLineFragmentOrigin,
                attributes: [.font: bodyFont, .paragraphStyle: paragraphStyle],
                context: nil
            )
            heights.append(bounds.height)
        }
        let timeline = CGFloat(report.axes.count) * 96 * scale + 72 * scale + 24
        let header: CGFloat = 320 * scale
        let spacing = CGFloat(max(heights.count - 1, 0)) * 36 * scale
        let total = header + timeline + heights.reduce(0, +) + spacing + 160 * scale
        return ReportLayout(totalHeight: total, blockHeights: heights, timelineHeight: timeline)
    }

    private static func drawReport(report: Report, layout: ReportLayout, scale: CGFloat, isUnlocked: Bool) -> UIImage {
        let size = CGSize(width: 1080, height: layout.totalHeight)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor(red: 0.06, green: 0.07, blue: 0.12, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            let margin: CGFloat = 108
            let width: CGFloat = 1080 - margin * 2
            var y: CGFloat = 108 * scale

            UIColor.systemYellow.setFill()
            ctx.fill(CGRect(x: margin, y: y, width: 120, height: 8))
            y += 42 * scale

            draw("\(report.past) → \(report.present)" + (report.others.map { " → \($0)" } ?? ""),
                 in: CGRect(x: margin, y: y, width: width, height: 90 * scale),
                 font: .systemFont(ofSize: 64 * scale, weight: .black), color: .white)
            y += 126 * scale

            y = drawTimeline(report: report, x: margin, y: y, width: width, scale: scale) + 36 * scale

            let bodyFont = UIFont.systemFont(ofSize: 42 * scale)
            for (index, text) in reportParagraphs(report: report, isUnlocked: isUnlocked).enumerated() {
                let height = layout.blockHeights[index]
                draw(text, in: CGRect(x: margin, y: y, width: width, height: height),
                     font: bodyFont, color: .white, lineSpacing: 8 * scale)
                y += height + 36 * scale
            }
        }
    }

    private static func drawTimeline(report: Report, x: CGFloat, y: CGFloat, width: CGFloat, scale: CGFloat) -> CGFloat {
        var cursorY = y
        let nodeDiameter: CGFloat = 64 * scale
        // Axis labels (code + name) and column headers mirror the on-screen
        // timeline; a saved photo must be readable without the app.
        let locale = AppLanguageStore.current().rawValue
        let axisLabels = (try? ReportEngine.loadTemplates(localeIdentifier: locale))?.meta.axisLabels ?? [:]
        let labelWidth: CGFloat = 330 * scale
        let nodesX = x + labelWidth
        let nodesWidth = width - labelWidth
        let centersX = [nodesX + nodeDiameter / 2, nodesX + nodesWidth / 2, nodesX + nodesWidth - nodeDiameter / 2]
        let columnTitles = [
            ContextCopy.string("ui.report.col.past"),
            ContextCopy.string("ui.report.col.present"),
            ContextCopy.string("ui.report.col.others")
        ]
        let headerFont = UIFont.systemFont(ofSize: 30 * scale, weight: .semibold)
        for (index, centerX) in centersX.enumerated() {
            draw(columnTitles[index],
                 in: CGRect(x: centerX - 70 * scale, y: cursorY, width: 140 * scale, height: 40 * scale),
                 font: headerFont, color: .lightGray, alignment: .center)
        }
        cursorY += 48 * scale
        for axis in report.axes {
            let timeDiff = axis.past != axis.present
            let perspDiff = axis.others != nil && axis.present != axis.others
            let label = axisLabels[axis.axis].map { "\(axis.axis) \($0)" } ?? axis.axis
            draw(label, in: CGRect(x: x, y: cursorY + 8 * scale, width: labelWidth - 16 * scale, height: 80 * scale),
                 font: .systemFont(ofSize: 34 * scale, weight: .medium), color: .white)
            let letters = [axis.past, axis.present, axis.others ?? "?"]
            let fills: [UIColor] = [
                timeDiff ? .systemYellow : .darkGray,
                timeDiff ? .systemYellow : (perspDiff ? .systemBlue : .darkGray),
                axis.others == nil ? .clear : (perspDiff ? .systemBlue : .darkGray)
            ]
            // White on systemYellow is unreadable; dark text on yellow fills.
            let textColors: [UIColor] = [
                timeDiff ? .black : .white,
                timeDiff ? .black : .white,
                axis.others == nil ? .lightGray : .white
            ]
            for (index, centerX) in centersX.enumerated() {
                if index > 0 {
                    let changed = index == 1 ? timeDiff : perspDiff
                    let color: UIColor = axis.others == nil && index == 2 ? .darkGray : (changed ? (index == 1 ? .systemYellow : .systemBlue) : .darkGray)
                    drawConnector(fromX: centersX[index - 1] + nodeDiameter / 2, toX: centerX - nodeDiameter / 2,
                                  y: cursorY + nodeDiameter / 2, color: color, dashed: index == 2 && perspDiff)
                }
                drawNode(letter: letters[index], centerX: centerX, centerY: cursorY + nodeDiameter / 2,
                         diameter: nodeDiameter, fill: fills[index], textColor: textColors[index], scale: scale)
            }
            cursorY += 96 * scale
        }
        return cursorY
    }

    private static func drawNode(letter: String, centerX: CGFloat, centerY: CGFloat, diameter: CGFloat, fill: UIColor, textColor: UIColor, scale: CGFloat) {
        let rect = CGRect(x: centerX - diameter / 2, y: centerY - diameter / 2, width: diameter, height: diameter)
        fill.setFill()
        UIBezierPath(ovalIn: rect).fill()
        if fill == .clear {
            let border = UIBezierPath(ovalIn: rect)
            border.lineWidth = 3 * scale
            UIColor.gray.setStroke()
            border.stroke()
        }
        draw(letter, in: rect, font: .systemFont(ofSize: 34 * scale, weight: .bold), color: textColor)
    }

    private static func drawConnector(fromX: CGFloat, toX: CGFloat, y: CGFloat, color: UIColor, dashed: Bool) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: fromX, y: y))
        path.addLine(to: CGPoint(x: toX, y: y))
        path.lineWidth = 4
        if dashed { path.setLineDash([10, 8], count: 2, phase: 0) }
        color.setStroke()
        path.stroke()
    }

    private static func draw(_ string: String, in rect: CGRect, font: UIFont, color: UIColor, lineSpacing: CGFloat = 0, alignment: NSTextAlignment = .left) {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byWordWrapping
        style.lineSpacing = lineSpacing
        style.alignment = alignment
        (string as NSString).draw(in: rect, withAttributes: [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style
        ])
    }
}
