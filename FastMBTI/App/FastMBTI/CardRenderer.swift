import UIKit
import FastMBTICore

/// On-device report export rendering (1080 wide). Generated-card artwork
/// comes from the CloudKit master images (WalletService.artworkImage).
enum CardRenderer {

    static func reportFileName(past: String, present: String, others: String?) -> String {
        if let others {
            return "fastmbti-\(past)-\(present)-\(others).png"
        }
        return "fastmbti-\(past)-\(present).png"
    }

    /// Composes the generated card: master artwork overlaid with the result
    /// type letters and localized title at the bottom. Wallet passes keep the
    /// untouched artwork (signing Worker packages the original master image).
    static func renderGeneratedCard(artwork: UIImage, typeID: String, title: String) -> UIImage {
        let size = artwork.size
        guard size.width > 0, size.height > 0 else { return artwork }
        let format = UIGraphicsImageRendererFormat()
        format.scale = artwork.scale
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            artwork.draw(in: CGRect(origin: .zero, size: size))

            let cg = ctx.cgContext
            let gradientTop = size.height * 0.55
            let colors = [
                UIColor.clear.cgColor,
                UIColor.black.withAlphaComponent(0.35).cgColor,
                UIColor.black.withAlphaComponent(0.78).cgColor
            ] as CFArray
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.5, 1]
            ) {
                cg.saveGState()
                cg.clip(to: CGRect(
                    x: 0,
                    y: gradientTop,
                    width: size.width,
                    height: size.height - gradientTop
                ))
                cg.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: gradientTop),
                    end: CGPoint(x: 0, y: size.height),
                    options: []
                )
                cg.restoreGState()
            }

            let typeFont = roundedFont(size: size.width * 0.135, weight: .black)
            let titleFont = roundedFont(size: size.width * 0.052, weight: .semibold)
            let marginX = size.width * 0.075
            let bottomInset = size.height * 0.06
            let spacing = size.width * 0.012
            let typeHeight = ceil(typeFont.lineHeight)
            let titleHeight = ceil(titleFont.lineHeight)
            let typeRect = CGRect(
                x: marginX,
                y: size.height - bottomInset - typeHeight - spacing - titleHeight,
                width: size.width - marginX * 2,
                height: typeHeight
            )
            let titleRect = CGRect(
                x: marginX,
                y: typeRect.maxY + spacing,
                width: size.width - marginX * 2,
                height: titleHeight
            )

            let shadow = NSShadow()
            shadow.shadowColor = UIColor.black.withAlphaComponent(0.45)
            shadow.shadowOffset = CGSize(width: 0, height: size.width * 0.004)
            shadow.shadowBlurRadius = size.width * 0.012
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .left
            paragraph.lineBreakMode = .byTruncatingTail
            let typeAttributes: [NSAttributedString.Key: Any] = [
                .font: typeFont,
                .foregroundColor: UIColor.white,
                .shadow: shadow,
                .paragraphStyle: paragraph
            ]
            var titleAttributes = typeAttributes
            titleAttributes[.font] = titleFont
            (typeID as NSString).draw(in: typeRect, withAttributes: typeAttributes)
            (title as NSString).draw(in: titleRect, withAttributes: titleAttributes)
        }
    }

    private static func roundedFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
        return UIFont(descriptor: descriptor, size: size)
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
        if !report.summary.isEmpty {
            paragraphs.append(report.summary)
        }
        // Locked export mirrors the on-screen preview: summary only, never
        // the per-axis or perspective text an ad unlock is supposed to gate.
        guard isUnlocked else { return paragraphs }
        if report.time.axisSentences.isEmpty {
            // Zero-change narrative is the whole time section; it must not be
            // dropped just because a perspective section also exists.
            paragraphs.append(report.time.narrative)
        } else {
            paragraphs.append(contentsOf: report.time.axisSentences)
        }
        if let sameType = report.sameTypeAnalysis, !sameType.isEmpty {
            paragraphs.append(sameType)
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
            PaperTheme.cream.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            let margin: CGFloat = 108
            let width: CGFloat = 1080 - margin * 2
            var y: CGFloat = 108 * scale

            PaperTheme.clay.setFill()
            ctx.fill(CGRect(x: margin, y: y, width: 120, height: 8))
            y += 42 * scale

            drawTypeHeader(
                report: report,
                in: CGRect(x: margin, y: y, width: width, height: 90 * scale),
                font: .systemFont(ofSize: 64 * scale, weight: .black)
            )
            y += 126 * scale

            y = drawTimeline(report: report, x: margin, y: y, width: width, scale: scale) + 36 * scale

            let bodyFont = UIFont.systemFont(ofSize: 42 * scale)
            for (index, text) in reportParagraphs(report: report, isUnlocked: isUnlocked).enumerated() {
                let height = layout.blockHeights[index]
                draw(text, in: CGRect(x: margin, y: y, width: width, height: height),
                     font: bodyFont, color: PaperTheme.espresso, lineSpacing: 8 * scale)
                y += height + 36 * scale
            }
        }
    }

    /// Header type string mirrors the on-screen rule: compare every type
    /// against the present one per axis; only differing letters are clay
    /// and underlined, matching letters and the present type stay espresso.
    private static func drawTypeHeader(report: Report, in rect: CGRect, font: UIFont) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byTruncatingTail
        let base: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: PaperTheme.espresso,
            .paragraphStyle: paragraph
        ]
        var accent = base
        accent[.foregroundColor] = PaperTheme.clay
        accent[.underlineStyle] = NSUnderlineStyle.single.rawValue

        let result = NSMutableAttributedString()
        let groups = [report.past, report.present] + (report.others.map { [$0] } ?? [])
        for (groupIndex, type) in groups.enumerated() {
            if groupIndex > 0 {
                result.append(NSAttributedString(string: " → ", attributes: base))
            }
            let isPresent = groupIndex == 1
            let letters = Array(type)
            let presentLetters = Array(report.present)
            for (letterIndex, letter) in letters.enumerated() {
                let differs = !isPresent
                    && letterIndex < presentLetters.count
                    && letter != presentLetters[letterIndex]
                result.append(NSAttributedString(
                    string: String(letter),
                    attributes: differs ? accent : base
                ))
            }
        }
        result.draw(in: rect)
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
                 font: headerFont, color: PaperTheme.espresso, alignment: .center)
        }
        cursorY += 48 * scale
        for axis in report.axes {
            let timeDiff = axis.past != axis.present
            let perspDiff = axis.others != nil && axis.present != axis.others
            let label = axisLabels[axis.axis].map { "\(axis.axis) \($0)" } ?? axis.axis
            draw(label, in: CGRect(x: x, y: cursorY + 8 * scale, width: labelWidth - 16 * scale, height: 80 * scale),
                 font: .systemFont(ofSize: 34 * scale, weight: .medium), color: PaperTheme.espresso)
            let letters = [axis.past, axis.present, axis.others ?? "?"]
            let differences = [timeDiff, false, perspDiff]
            for (index, centerX) in centersX.enumerated() {
                if index > 0 {
                    let changed = index == 1 ? timeDiff : perspDiff
                    let color = changed ? PaperTheme.clay : PaperTheme.espresso.withAlphaComponent(0.3)
                    drawConnector(fromX: centersX[index - 1] + nodeDiameter / 2, toX: centerX - nodeDiameter / 2,
                                  y: cursorY + nodeDiameter / 2, color: color, dashed: index == 2 && perspDiff)
                }
                drawNode(letter: letters[index], centerX: centerX, centerY: cursorY + nodeDiameter / 2,
                         diameter: nodeDiameter, differs: differences[index], scale: scale)
            }
            cursorY += 96 * scale
        }
        return cursorY
    }

    private static func drawNode(letter: String, centerX: CGFloat, centerY: CGFloat, diameter: CGFloat, differs: Bool, scale: CGFloat) {
        let rect = CGRect(x: centerX - diameter / 2, y: centerY - diameter / 2, width: diameter, height: diameter)
        if letter == "?" {
            let border = UIBezierPath(ovalIn: rect)
            border.lineWidth = 3 * scale
            PaperTheme.espresso.withAlphaComponent(0.5).setStroke()
            border.stroke()
        } else {
            PaperTheme.espresso.withAlphaComponent(0.05).setFill()
            UIBezierPath(ovalIn: rect).fill()
        }
        let font = UIFont.systemFont(ofSize: 34 * scale, weight: .bold)
        let textRect = CGRect(x: rect.minX, y: centerY - font.lineHeight / 2, width: diameter, height: diameter)
        draw(letter, in: textRect, font: font, color: differs ? PaperTheme.clay : PaperTheme.espresso,
             alignment: .center, underline: differs)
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

    private static func draw(_ string: String, in rect: CGRect, font: UIFont, color: UIColor, lineSpacing: CGFloat = 0, alignment: NSTextAlignment = .left, underline: Bool = false) {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byWordWrapping
        style.lineSpacing = lineSpacing
        style.alignment = alignment
        (string as NSString).draw(in: rect, withAttributes: [
            .font: font,
            .foregroundColor: color,
            .underlineStyle: underline ? NSUnderlineStyle.single.rawValue : 0,
            .paragraphStyle: style
        ])
    }
}
