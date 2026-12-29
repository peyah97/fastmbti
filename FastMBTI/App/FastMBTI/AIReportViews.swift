import SwiftUI
import CoreText
import FastMBTICore

// MARK: - Form

struct AIReportFormView: View {
    let past: String
    let present: String
    let others: String?
    let store: StoreManager
    var onGenerated: (AIReport) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var jobKey: String?
    @State private var ageCode: String?
    @State private var lifeKey: String?
    @State private var interestKey: String?
    @State private var satisfaction: Int?
    @State private var consideringKey: String?
    @State private var isGenerating = false
    @State private var showConsent = false
    @State private var errorMessage: String?

    private let dataStore = LocalDataStore()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    pickerSection(
                        titleKey: "ui.ai.field.jobTitle",
                        selection: $jobKey,
                        options: Self.jobOptions
                    )
                    pickerSection(
                        titleKey: "ui.ai.field.ageRange",
                        selection: $ageCode,
                        options: Self.ageOptions
                    )
                    pickerSection(
                        titleKey: "ui.ai.field.lifeStatus",
                        selection: $lifeKey,
                        options: Self.lifeOptions
                    )
                    pickerSection(
                        titleKey: "ui.ai.field.interests",
                        selection: $interestKey,
                        options: Self.interestOptions
                    )
                    Section {
                        Picker(ContextCopy.string("ui.ai.field.satisfaction"), selection: $satisfaction) {
                            Text(ContextCopy.string("ui.ai.none")).tag(nil as Int?)
                            ForEach(1...5, id: \.self) { value in
                                Text(ContextCopy.string("ui.ai.sat.\(value)")).tag(Optional(value))
                            }
                        }
                        .accessibilityIdentifier("ai.form.satisfaction")
                    }
                    pickerSection(
                        titleKey: "ui.ai.field.considering",
                        selection: $consideringKey,
                        options: Self.consideringOptions
                    )
                } footer: {
                    Text(ContextCopy.string("ui.ai.hintOnce"))
                }
                .listRowBackground(PaperTheme.surface)

                Section {
                    Button(action: generateTapped) {
                        HStack {
                            if isGenerating { ProgressView() }
                            Text(isGenerating
                                 ? ContextCopy.string("ui.ai.generating")
                                 : ContextCopy.string("ui.ai.generate"))
                        }
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(PaperTheme.onAccent)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isGenerating)
                    .accessibilityIdentifier("ai.form.generate")
                }
                .listRowBackground(PaperTheme.surface)
            }
            .scrollContentBackground(.hidden)
            .paperScreen()
            .navigationTitle(ContextCopy.string("ui.ai.open"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(ContextCopy.string("ui.close")) { dismiss() }
                }
            }
            .alert(
                Text(ContextCopy.string("ui.ai.consentTitle")),
                isPresented: $showConsent
            ) {
                Button(ContextCopy.string("ui.ai.consentAgree")) {
                    dataStore.saveAIReportConsent(true)
                    Task { await generate() }
                }
                Button(ContextCopy.string("ui.ai.consentCancel"), role: .cancel) {}
            } message: {
                Text(ContextCopy.string("ui.ai.consentMessage"))
            }
            .alert(
                Text(ContextCopy.string("ui.ai.open")),
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button(ContextCopy.string("ui.close"), role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .accessibilityIdentifier("ai.form")
        }
    }

    private func pickerSection(
        titleKey: String,
        selection: Binding<String?>,
        options: [(value: String, labelKey: String)]
    ) -> some View {
        Section {
            Picker(ContextCopy.string(titleKey), selection: selection) {
                Text(ContextCopy.string("ui.ai.none")).tag(nil as String?)
                ForEach(options, id: \.value) { option in
                    Text(ContextCopy.string(option.labelKey)).tag(Optional(option.value))
                }
            }
        }
    }

    private func generateTapped() {
        if dataStore.loadAIReportConsent() {
            Task { await generate() }
        } else {
            showConsent = true
        }
    }

    private func generate() async {
        guard let transactionId = store.transactionId else {
            errorMessage = ContextCopy.string("ui.ai.unauthorized")
            return
        }
        isGenerating = true
        defer { isGenerating = false }

        let locale = AppLanguageStore.current().rawValue
        let clientVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let input = AIReportInput(
            past: past,
            present: present,
            others: others,
            jobTitle: jobKey.map { ContextCopy.string($0) },
            ageRange: ageCode,
            lifeStatus: lifeKey.map { ContextCopy.string($0) },
            interests: interestKey.map { ContextCopy.string($0) },
            jobSatisfaction: satisfaction,
            consideringJobChange: consideringKey,
            locale: locale,
            clientVersion: clientVersion,
            transactionId: transactionId
        )
        switch await AIReportService.generate(input: input) {
        case .success(let report):
            onGenerated(report)
        case .failure(let error):
            switch error {
            case .unauthorized:
                errorMessage = ContextCopy.string("ui.ai.unauthorized")
            case .busy:
                errorMessage = ContextCopy.string("ui.ai.busy")
            case .network:
                errorMessage = ContextCopy.string("ui.wallet.networkError")
            case .failed:
                errorMessage = ContextCopy.string("ui.ai.failed")
            }
        }
    }

    private static let jobOptions: [(value: String, labelKey: String)] = [
        ("ui.ai.job.student", "ui.ai.job.student"), ("ui.ai.job.office", "ui.ai.job.office"),
        ("ui.ai.job.engineer", "ui.ai.job.engineer"), ("ui.ai.job.product", "ui.ai.job.product"),
        ("ui.ai.job.education", "ui.ai.job.education"), ("ui.ai.job.healthcare", "ui.ai.job.healthcare"),
        ("ui.ai.job.sales", "ui.ai.job.sales"), ("ui.ai.job.founder", "ui.ai.job.founder"),
        ("ui.ai.job.freelancer", "ui.ai.job.freelancer"), ("ui.ai.job.retired", "ui.ai.job.retired"),
        ("ui.ai.job.other", "ui.ai.job.other"),
    ]
    private static let ageOptions: [(value: String, labelKey: String)] = [
        ("under-18", "ui.ai.age.under18"), ("18-24", "ui.ai.age.18-24"), ("25-34", "ui.ai.age.25-34"),
        ("35-44", "ui.ai.age.35-44"), ("45-54", "ui.ai.age.45-54"), ("55+", "ui.ai.age.55+"),
    ]
    private static let lifeOptions: [(value: String, labelKey: String)] = [
        ("ui.ai.life.moved", "ui.ai.life.moved"), ("ui.ai.life.newjob", "ui.ai.life.newjob"),
        ("ui.ai.life.stable", "ui.ai.life.stable"), ("ui.ai.life.busy", "ui.ai.life.busy"),
        ("ui.ai.life.care", "ui.ai.life.care"), ("ui.ai.life.jobhunt", "ui.ai.life.jobhunt"),
        ("ui.ai.life.retired", "ui.ai.life.retired"), ("ui.ai.life.other", "ui.ai.life.other"),
    ]
    private static let interestOptions: [(value: String, labelKey: String)] = [
        ("ui.ai.interest.reading", "ui.ai.interest.reading"), ("ui.ai.interest.hiking", "ui.ai.interest.hiking"),
        ("ui.ai.interest.writing", "ui.ai.interest.writing"), ("ui.ai.interest.tech", "ui.ai.interest.tech"),
        ("ui.ai.interest.sports", "ui.ai.interest.sports"), ("ui.ai.interest.music", "ui.ai.interest.music"),
        ("ui.ai.interest.travel", "ui.ai.interest.travel"), ("ui.ai.interest.cooking", "ui.ai.interest.cooking"),
        ("ui.ai.interest.gaming", "ui.ai.interest.gaming"), ("ui.ai.interest.other", "ui.ai.interest.other"),
    ]
    private static let consideringOptions: [(value: String, labelKey: String)] = [
        ("yes", "ui.ai.consider.yes"), ("no", "ui.ai.consider.no"), ("unsure", "ui.ai.consider.unsure"),
    ]
}

// MARK: - Report page

struct AIReportView: View {
    let report: AIReport
    let past: String
    let present: String
    let others: String?

    @Environment(\.dismiss) private var dismiss
    @State private var pdfURL: URL?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(report.title)
                        .font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)

                    section(titleKey: "ui.ai.sec.migration", text: report.migrationNarrative)
                    section(titleKey: "ui.ai.sec.tendencies", text: report.currentTendencies)
                    section(titleKey: "ui.ai.sec.jobFit", text: report.jobFitAnalysis)
                    if let perspective = report.perspectiveGap {
                        section(titleKey: "ui.ai.sec.perspective", text: perspective)
                    }
                    listSection(titleKey: "ui.ai.sec.strengths", items: report.strengths)
                    listSection(titleKey: "ui.ai.sec.growth", items: report.growthEdges)
                    listSection(titleKey: "ui.ai.sec.advice", items: report.advice)

                    Text(report.disclaimer)
                        .font(.footnote)
                        .foregroundStyle(PaperTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)

                    if let generatedAt = report.generatedAt {
                        Text(generatedAt)
                            .font(.caption2)
                            .foregroundStyle(PaperTheme.muted)
                    }
                }
                .padding(20)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .paperScreen()
            .navigationTitle(ContextCopy.string("ui.ai.open"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        if let pdfURL {
                            ShareLink(item: pdfURL) {
                                Text(ContextCopy.string("ui.ai.savePDF"))
                            }
                            .accessibilityIdentifier("ai.report.savePDF")
                        }
                        Button(ContextCopy.string("ui.close")) { dismiss() }
                            .accessibilityIdentifier("ai.report.close")
                    }
                }
            }
            .accessibilityIdentifier("ai.report")
            .task {
                pdfURL = AIReportPDFRenderer.render(report: report, past: past, present: present, others: others)
            }
        }
    }

    private func section(titleKey: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ContextCopy.string(titleKey)).font(.headline)
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func listSection(titleKey: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ContextCopy.string(titleKey)).font(.headline)
            ForEach(items, id: \.self) { item in
                Text(verbatim: "• \(item)")
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - PDF export (multi-page, A4)

enum AIReportPDFRenderer {
    static func render(report: AIReport, past: String, present: String, others: String?) -> URL? {
        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842)
        let margin: CGFloat = 48
        let contentWidth = pageRect.width - margin * 2
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let titleFont = UIFont.systemFont(ofSize: 26, weight: .bold)
        let headingFont = UIFont.systemFont(ofSize: 19, weight: .bold)
        let bodyFont = UIFont.systemFont(ofSize: 14)

        let data = renderer.pdfData { context in
            context.beginPage()
            var y = margin

            func newPageIfNeeded(height: CGFloat) {
                if y + height > pageRect.height - margin {
                    context.beginPage()
                    y = margin
                }
            }
            func drawParagraph(_ text: String, font: UIFont, spacingAfter: CGFloat) {
                for rawLine in text.components(separatedBy: "\n\n") {
                    for line in wrappedLines(rawLine, font: font, width: contentWidth) {
                        let lh = line.size(withAttributes: [.font: font]).height + 4
                        newPageIfNeeded(height: lh)
                        line.draw(at: CGPoint(x: margin, y: y), withAttributes: [.font: font])
                        y += lh
                    }
                    y += spacingAfter
                }
            }
            func section(title: String, body: String) {
                drawParagraph(title, font: headingFont, spacingAfter: 6)
                drawParagraph(body, font: bodyFont, spacingAfter: 18)
            }
            func bulletSection(title: String, items: [String]) {
                drawParagraph(title, font: headingFont, spacingAfter: 6)
                for item in items {
                    drawParagraph("• \(item)", font: bodyFont, spacingAfter: 4)
                }
                y += 14
            }

            drawParagraph(report.title, font: titleFont, spacingAfter: 18)
            section(title: ContextCopy.string("ui.ai.sec.migration"), body: report.migrationNarrative)
            section(title: ContextCopy.string("ui.ai.sec.tendencies"), body: report.currentTendencies)
            section(title: ContextCopy.string("ui.ai.sec.jobFit"), body: report.jobFitAnalysis)
            if let perspective = report.perspectiveGap {
                section(title: ContextCopy.string("ui.ai.sec.perspective"), body: perspective)
            }
            bulletSection(title: ContextCopy.string("ui.ai.sec.strengths"), items: report.strengths)
            bulletSection(title: ContextCopy.string("ui.ai.sec.growth"), items: report.growthEdges)
            bulletSection(title: ContextCopy.string("ui.ai.sec.advice"), items: report.advice)
            drawParagraph(report.disclaimer, font: UIFont.systemFont(ofSize: 11), spacingAfter: 12)
        }

        let fileName = others.map { "fastmbti-ai-\(past)-\(present)-\($0).pdf" }
            ?? "fastmbti-ai-\(past)-\(present).pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func wrappedLines(_ text: String, font: UIFont, width: CGFloat) -> [String] {
        var lines: [String] = []
        let attributes: [NSAttributedString.Key: Any] = [.font: font]
        for paragraph in text.components(separatedBy: "\n") {
            let ns = paragraph as NSString
            guard ns.length > 0 else {
                lines.append("")
                continue
            }
            let attributed = NSAttributedString(string: paragraph, attributes: attributes)
            let typesetter = CTTypesetterCreateWithAttributedString(attributed)
            var start = 0
            while start < ns.length {
                let length = CTTypesetterSuggestLineBreak(typesetter, start, Double(width))
                guard length > 0 else { break }
                let line = ns.substring(with: NSRange(location: start, length: length))
                lines.append(line.trimmingCharacters(in: .newlines))
                start += length
            }
        }
        return lines
    }
}

#Preview("AIReportForm · en") {
    AIReportFormView(past: "INTJ", present: "ENFP", others: "ISTP", store: StoreManager(), onGenerated: { _ in })
        .environment(\.locale, Locale(identifier: "en"))
}

#Preview("AIReportForm · zh-Hant") {
    AIReportFormView(past: "INTJ", present: "ENFP", others: "ISTP", store: StoreManager(), onGenerated: { _ in })
        .environment(\.locale, Locale(identifier: "zh-Hant"))
}

#Preview("AIReport · en") {
    AIReportView(
        report: AIReport(
            reportId: nil,
            title: "Sample AI report",
            migrationNarrative: "Sample migration narrative for preview.",
            currentTendencies: "Sample current tendencies for preview.",
            jobFitAnalysis: "Sample job-fit analysis for preview.",
            perspectiveGap: "Sample perspective gap for preview.",
            strengths: ["Sample strength one", "Sample strength two"],
            growthEdges: ["Sample growth edge one"],
            advice: ["Sample advice one", "Sample advice two"],
            disclaimer: "Sample disclaimer for preview.",
            generatedAt: nil,
            cached: nil
        ),
        past: "INTJ",
        present: "ENFP",
        others: "ISTP"
    )
    .environment(\.locale, Locale(identifier: "en"))
}

#Preview("AIReport · zh-Hant") {
    AIReportView(
        report: AIReport(
            reportId: nil,
            title: "範例 AI 報告",
            migrationNarrative: "預覽用遷移敘事範例。",
            currentTendencies: "預覽用當前傾向範例。",
            jobFitAnalysis: "預覽用工作匹配分析範例。",
            perspectiveGap: "預覽用他人視角範例。",
            strengths: ["範例優勢一", "範例優勢二"],
            growthEdges: ["範例成長邊界一"],
            advice: ["範例建議一", "範例建議二"],
            disclaimer: "預覽用免責範例。",
            generatedAt: nil,
            cached: nil
        ),
        past: "INTJ",
        present: "ENFP",
        others: "ISTP"
    )
    .environment(\.locale, Locale(identifier: "zh-Hant"))
}
