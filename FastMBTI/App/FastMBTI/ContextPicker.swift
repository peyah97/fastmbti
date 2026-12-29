import SwiftUI
import FastMBTICore

enum ContextCopy {
    /// Follows the in-app language selection (set from AppModel).
    static var locale: Locale = .current

    private static var cachedStringsByName: [String: [String: String]] = [:]

    static func string(_ key: String) -> String {
        string(key, locale: locale)
    }

    static func string(_ key: String, locale: Locale) -> String {
        // NOTE: String(localized:locale:) does not switch the strings
        // table (verified: zh-Hant still returns en), so read the
        // selected locale's Localizable.strings directly.
        let name = locale.language.languageCode?.identifier == "zh" ? "zh-Hant" : "en"
        if cachedStringsByName[name] == nil {
            cachedStringsByName[name] =
                Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: name)
                    .flatMap { NSDictionary(contentsOfFile: $0) as? [String: String] } ?? [:]
        }
        if let value = cachedStringsByName[name]?[key] {
            return value
        }
        return String(localized: String.LocalizationValue(key), locale: locale)
    }

    static func progress(_ count: Int) -> String {
        progress(count, locale: locale)
    }

    static func progress(_ count: Int, locale: Locale) -> String {
        string("ui.context.progress", locale: locale)
            .replacingOccurrences(of: "%@", with: count.formatted(.number.locale(locale)))
    }

    static func step(_ stepValue: Int) -> String {
        step(stepValue, locale: locale)
    }

    static func step(_ stepValue: Int, locale: Locale) -> String {
        string("ui.context.step", locale: locale)
            .replacingOccurrences(of: "%@", with: stepValue.formatted(.number.locale(locale)))
    }
}

struct RouteNodeFrameKey: PreferenceKey {
    static var defaultValue: [Context: CGRect] = [:]

    static func reduce(value: inout [Context: CGRect], nextValue: () -> [Context: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct ResultTypeFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .null

    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if !next.isNull {
            value = next
        }
    }
}

struct ContextPicker: View {
    let model: AppModel
    let onStart: (Context) -> Void
    let onContinue: (Context) -> Void
    let onRestart: (Context) -> Void
    let onViewResult: (Context) -> Void
    let onRetake: (Context) -> Void
    var onViewReport: (() -> Void)? = nil
    var onOpenWidgetGuide: (() -> Void)? = nil

    private var showsOverview: Bool { model.completedCount == Context.allCases.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if showsOverview {
                    Text(ContextCopy.string("ui.home.overview", locale: model.appLanguage.locale))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("context.overview")
                } else {
                    hero
                }
                languagePicker
                ContextRoute(results: model.results, active: model.active?.context)
                if showsOverview, let present = model.results[.present] {
                    DailyQuoteCard(present: present, language: model.appLanguage)
                    reportButton
                }

                VStack(spacing: 12) {
                    ForEach(visibleContexts) { context in
                        contextCard(context)
                    }
                }

                if !showsOverview { reportButton }

                if let onOpenWidgetGuide, model.results[.present] != nil {
                    Button(action: onOpenWidgetGuide) {
                        Label(ContextCopy.string("ui.widget.guide.open"), systemImage: "square.grid.2x2")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("context.widgetGuide")
                }

                if AdConsent.shared.requiresOptions {
                    Button(ContextCopy.string("ui.ad.privacy")) {
                        Task { await AdConsent.shared.showOptions() }
                    }
                    .disabled(AdConsent.shared.busy)
                    .accessibilityIdentifier("context.adPrivacy")
                    .alert(ContextCopy.string("ui.ad.privacyError"),
                           isPresented: Bindable(AdConsent.shared).optionsError) {}
                }
                footer
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 28)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .accessibilityIdentifier("context.picker")
    }

    /// Progressive reveal: a context card appears only once every earlier
    /// context in `allCases` order is completed (present always visible).
    private var visibleContexts: [Context] {
        Context.allCases.filter { context in
            guard let index = Context.allCases.firstIndex(of: context) else { return false }
            return Context.allCases[..<index].allSatisfy { model.results[$0] != nil }
                || model.results[context] != nil
                || model.active?.context == context
        }
    }

    @ViewBuilder
    private var reportButton: some View {
        if model.completedCount >= 2, model.isReportEnabled, let onViewReport {
            Button(action: onViewReport) {
                Text(ContextCopy.string("ui.report.view"))
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(PaperTheme.onAccent)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("context.viewReport")
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(ContextCopy.string("ui.context.hero"))
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            Text(ContextCopy.string("ui.context.subtitle"))
                .font(.subheadline)
                .foregroundStyle(PaperTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var languagePicker: some View {
        Picker(selection: Binding(
            get: { model.appLanguage },
            set: { model.appLanguage = $0 }), label: EmptyView()) {
            Text(verbatim: "繁體中文").tag(AppLanguage.zhHant)
            Text(verbatim: "English").tag(AppLanguage.en)
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("context.language")
    }

    private var footer: some View {
        VStack(spacing: 6) {
            Text(ContextCopy.progress(model.completedCount))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(PaperTheme.muted)
                .accessibilityIdentifier("context.progress")

            Text(ContextCopy.string("ui.disclaimer"))
                .font(.caption2)
                .foregroundStyle(PaperTheme.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("context.disclaimer")
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func contextCard(_ context: Context) -> some View {
        let result = model.results[context]
        let type = result.flatMap { model.tree?.result(id: $0.typeID) }
        let inProgress = model.active?.context == context
        let retesting = inProgress && result != nil

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(ContextCopy.string(context.titleKey))
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 8)

                if inProgress {
                    statusBadge(
                        ContextCopy.string(retesting ? "ui.context.status.retesting" : "ui.context.status.in_progress"),
                        highlighted: true
                    )
                } else if result == nil {
                    statusBadge(ContextCopy.string("ui.context.not_tested"), highlighted: false)
                }
            }

            if let result, let type {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    PaperTheme.typeLabel(result.typeID, present: model.results[.present]?.typeID)
                        .font(.system(size: 36, weight: .black, design: .rounded))
                        .accessibilityIdentifier("context.\(context.rawValue).type")

                    Text(ContextCopy.string(type.titleKey))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(PaperTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text(ContextCopy.string(context.blurbKey))
                    .font(.subheadline)
                    .foregroundStyle(PaperTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 10) {
                primaryButton(
                    for: context,
                    inProgress: inProgress,
                    hasResult: result != nil,
                    isFocused: isFocused(context, inProgress: inProgress)
                )

                if let secondaryLabel = secondaryLabel(inProgress: inProgress, hasResult: result != nil) {
                    Button {
                        secondaryAction(for: context, inProgress: inProgress)
                    } label: {
                        Text(secondaryLabel)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("context.\(context.rawValue).secondary")
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PaperTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            let focused = inProgress || isFocused(context, inProgress: inProgress)
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    focused ? PaperTheme.accent : PaperTheme.ink.opacity(0.14),
                    lineWidth: focused ? 1.5 : 1
                )
        }
    }

    /// Only the next action stands out: the perspective in progress, else
    /// the first perspective not yet completed (Start / Continue).
    private func isFocused(_ context: Context, inProgress: Bool) -> Bool {
        if inProgress { return true }
        if let active = model.active?.context { return active == context }
        guard model.results[context] == nil else { return false }
        return Context.allCases.first { model.results[$0] == nil } == context
    }

    @ViewBuilder
    private func primaryButton(
        for context: Context,
        inProgress: Bool,
        hasResult: Bool,
        isFocused: Bool
    ) -> some View {
        if isFocused {
            Button {
                primaryAction(for: context, inProgress: inProgress, hasResult: hasResult)
            } label: {
                Text(primaryLabel(inProgress: inProgress, hasResult: hasResult))
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(PaperTheme.onAccent)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("context.\(context.rawValue).primary")
        } else {
            Button {
                primaryAction(for: context, inProgress: inProgress, hasResult: hasResult)
            } label: {
                Text(primaryLabel(inProgress: inProgress, hasResult: hasResult))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("context.\(context.rawValue).primary")
        }
    }

    private func statusBadge(_ text: String, highlighted: Bool) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(highlighted ? PaperTheme.accent : PaperTheme.muted)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                highlighted ? PaperTheme.accent.opacity(0.1) : PaperTheme.ink.opacity(0.06),
                in: Capsule()
            )
    }

    private func primaryAction(for context: Context, inProgress: Bool, hasResult: Bool) {
        if inProgress {
            onContinue(context)
        } else if hasResult {
            onViewResult(context)
        } else {
            onStart(context)
        }
    }

    private func secondaryAction(for context: Context, inProgress: Bool) {
        if inProgress {
            onRestart(context)
        } else {
            onRetake(context)
        }
    }

    private func primaryLabel(inProgress: Bool, hasResult: Bool) -> String {
        if inProgress {
            return ContextCopy.string("ui.context.continue")
        }
        if hasResult {
            return ContextCopy.string("ui.context.view_result")
        }
        return ContextCopy.string("ui.context.start")
    }

    private func secondaryLabel(inProgress: Bool, hasResult: Bool) -> String? {
        if inProgress {
            return ContextCopy.string("ui.context.restart")
        }
        if hasResult {
            return ContextCopy.string("ui.context.retake")
        }
        return nil
    }
}

private struct DailyQuoteCard: View {
    let present: ContextResult
    let language: AppLanguage
    @Environment(\.scenePhase) private var scenePhase
    @State private var quote: String?
    private static let store = (try? QuoteStore.load()) ?? .empty

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(ContextCopy.string("ui.home.daily", locale: language.locale)
                .replacingOccurrences(of: "%@", with: present.typeID), systemImage: "quote.opening")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PaperTheme.accent)
            if let quote {
                Text(verbatim: quote)
                    .font(.system(.title3, design: .serif, weight: .medium))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("context.dailyQuote")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PaperTheme.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 20))
        .onChange(of: language, initial: true) { refresh() }
        .onChange(of: present) { refresh() }
        .onChange(of: scenePhase) { if scenePhase == .active { refresh() } }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            refresh()
        }
    }

    private func refresh() {
        let timeline = QuoteTimeline(context: .present, defaults: QuoteCycle.sharedDefaults()) { Self.store }
        quote = timeline?.quote(for: Date())
    }
}

private struct ContextRoute: View {
    let results: ContextResults
    let active: Context?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            let lineColor = PaperTheme.ink.opacity(0.2)
            ForEach(Array(Context.allCases.enumerated()), id: \.offset) { index, context in
                let isComplete = results[context] != nil
                let isActive = active == context
                VStack(spacing: 8) {
                    ZStack {
                        HStack(spacing: 0) {
                            Rectangle()
                                .fill(index == 0 ? Color.clear : lineColor)
                                .frame(height: 2)
                            Color.clear.frame(width: 24)
                            Rectangle()
                                .fill(index == Context.allCases.count - 1 ? Color.clear : lineColor)
                                .frame(height: 2)
                        }
                        RouteNode(isComplete: isComplete, isActive: isActive)
                            .background {
                                GeometryReader { geometry in
                                    Color.clear.preference(
                                        key: RouteNodeFrameKey.self,
                                        value: [context: geometry.frame(in: .named("root"))]
                                    )
                                }
                            }
                    }
                    .frame(height: 24)

                    Text(ContextCopy.string(context.titleKey))
                        .font(.caption.weight(isComplete || isActive ? .semibold : .regular))
                        .foregroundStyle(isComplete || isActive ? PaperTheme.ink : PaperTheme.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("context.route.\(context.rawValue)")
                    if results.completedCount == Context.allCases.count, let result = results[context] {
                        PaperTheme.typeLabel(result.typeID, present: results[.present]?.typeID)
                            .font(.system(.headline, design: .rounded, weight: .bold))
                            .minimumScaleFactor(0.65)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("context.overview.\(context.rawValue)")
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 8)
    }
}

private struct RouteNode: View {
    let isComplete: Bool
    let isActive: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(isComplete ? PaperTheme.accent : PaperTheme.ink.opacity(0.25))
                .frame(width: 10, height: 10)

            if isActive {
                Circle()
                    .stroke(PaperTheme.accent.opacity(0.7), lineWidth: 1.5)
                    .frame(width: 20, height: 20)
            }
        }
        .frame(width: 24, height: 24)
    }
}

struct WidgetGuideView: View {
    let dismiss: () -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(ContextCopy.string("ui.widget.guide.intro", locale: locale))
                        .font(.subheadline)
                        .foregroundStyle(PaperTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)

                    stepRow(1, "ui.widget.guide.step1")
                    stepRow(2, "ui.widget.guide.step2")
                    stepRow(3, "ui.widget.guide.step3")

                    Text(ContextCopy.string("ui.widget.guide.note", locale: locale))
                        .font(.footnote)
                        .foregroundStyle(PaperTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
                .padding(20)
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .paperScreen()
            .navigationTitle(ContextCopy.string("ui.widget.guide.title", locale: locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(ContextCopy.string("ui.close", locale: locale)) { dismiss() }
                        .accessibilityIdentifier("widgetGuide.close")
                }
            }
        }
    }

    private func stepRow(_ number: Int, _ key: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(number.formatted(.number.locale(locale)))
                .font(.footnote.bold())
                .foregroundStyle(PaperTheme.onAccent)
                .frame(width: 24, height: 24)
                .background(Circle().fill(PaperTheme.accent))

            Text(ContextCopy.string(key, locale: locale))
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("en") {
    ContextPicker(
        model: AppModel(),
        onStart: { _ in },
        onContinue: { _ in },
        onRestart: { _ in },
        onViewResult: { _ in },
        onRetake: { _ in }
    )
    .environment(\.locale, Locale(identifier: "en"))
}

#Preview("zh-Hant") {
    ContextPicker(
        model: AppModel(),
        onStart: { _ in },
        onContinue: { _ in },
        onRestart: { _ in },
        onViewResult: { _ in },
        onRetake: { _ in }
    )
    .environment(\.locale, Locale(identifier: "zh-Hant"))
}

#Preview("WidgetGuide · en") {
    WidgetGuideView(dismiss: {})
        .environment(\.locale, Locale(identifier: "en"))
}

#Preview("WidgetGuide · zh-Hant") {
    WidgetGuideView(dismiss: {})
        .environment(\.locale, Locale(identifier: "zh-Hant"))
}
