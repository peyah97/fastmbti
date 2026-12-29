import WidgetKit
import SwiftUI
import FastMBTICore

/// Reads the widget appex copy of `Localizable.strings` for the in-app
/// language (`AppLanguageStore`), mirroring `ContextCopy` in the app:
/// `String(localized:locale:)` does not switch the strings table.
private enum WidgetCopy {
    private static var cachedLocalizationName: String?
    private static var cachedStrings: [String: String] = [:]

    static func string(_ key: String) -> String {
        let language = AppLanguageStore.current()
        let name = language.isEnglish ? "en" : "zh-Hant"
        if cachedLocalizationName != name {
            cachedLocalizationName = name
            cachedStrings =
                Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: name)
                    .flatMap { NSDictionary(contentsOfFile: $0) as? [String: String] } ?? [:]
        }
        if let value = cachedStrings[key] {
            return value
        }
        return String(localized: String.LocalizationValue(key), locale: language.locale)
    }
}

/// Mirrors the app's PaperTheme palette (cream / espresso / clay) so the
/// widget follows the same warm palette in light and dark appearance.
private enum WidgetTheme {
    private static let cream = UIColor(red: 250/255, green: 246/255, blue: 239/255, alpha: 1)
    private static let espresso = UIColor(red: 52/255, green: 45/255, blue: 39/255, alpha: 1)

    private static func adaptive(_ light: UIColor, _ dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }

    static let canvas = adaptive(cream, UIColor(red: 33/255, green: 30/255, blue: 28/255, alpha: 1))
    static let ink = adaptive(espresso, cream)
    static let muted = ink.opacity(0.74)
}

struct FastMBTIWidgetEntry: TimelineEntry {
    let date: Date
    let text: String
    let type: String
    let isFallback: Bool
}

struct FastMBTIWidgetProvider: TimelineProvider {
    let context: FastMBTICore.Context

    private func makeEntryBuilder() -> (Date) -> FastMBTIWidgetEntry {
        // The extension bundles quotes.json directly, without the SPM resource bundle.
        let timeline = QuoteTimeline(context: context, defaults: QuoteCycle.sharedDefaults()) {
            try QuoteStore.load(bundle: .main)
        }
        guard let timeline else {
            let fallback = WidgetCopy.string("ui.widget.fallback")
            return { date in
                FastMBTIWidgetEntry(date: date, text: fallback, type: "", isFallback: true)
            }
        }
        return { date in
            return FastMBTIWidgetEntry(
                date: date,
                text: timeline.quote(for: date),
                type: timeline.typeID,
                isFallback: false
            )
        }
    }

    func placeholder(in context: WidgetKit.TimelineProviderContext) -> FastMBTIWidgetEntry {
        FastMBTIWidgetEntry(date: Date(), text: WidgetCopy.string("ui.widget.placeholder"), type: "INTJ", isFallback: false)
    }

    func getSnapshot(in context: WidgetKit.TimelineProviderContext, completion: @escaping (FastMBTIWidgetEntry) -> Void) {
        let entry = makeEntryBuilder()
        completion(entry(Date()))
    }

    func getTimeline(in context: WidgetKit.TimelineProviderContext, completion: @escaping (Timeline<FastMBTIWidgetEntry>) -> Void) {
        let entries = QuoteCycle.timelineDates(from: Date()).map(makeEntryBuilder())
        completion(Timeline(entries: entries, policy: .after(entries.last?.date ?? Date())))
    }
}

struct FastMBTIWidgetView: View {
    @Environment(\.widgetFamily) private var family

    let entry: FastMBTIWidgetEntry

    private var quoteFontSize: CGFloat {
        family == .systemMedium ? 17 : 14
    }

    private var quoteLineLimit: Int {
        family == .systemMedium ? 3 : 4
    }

    var body: some View {
        ZStack {
            Text(entry.text)
                .font(.system(size: quoteFontSize, weight: .semibold))
                .foregroundStyle(WidgetTheme.ink)
                .minimumScaleFactor(0.75)
                .lineLimit(quoteLineLimit)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

            if !entry.type.isEmpty {
                VStack {
                    Text(entry.type)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(WidgetTheme.muted)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .widgetAccentable()
        .containerBackground(WidgetTheme.canvas, for: .widget)
        .modifier(WidgetFallbackLink(isFallback: entry.isFallback))
    }
}

/// Only untested-context fallbacks link into the app (picker root);
/// tested widgets keep the default tap behavior.
private struct WidgetFallbackLink: ViewModifier {
    let isFallback: Bool

    func body(content: Content) -> some View {
        if isFallback {
            content.widgetURL(WidgetAppLink.openApp)
        } else {
            content
        }
    }
}

private func widgetConfiguration(
    context: FastMBTICore.Context
) -> some WidgetConfiguration {
    StaticConfiguration(kind: context.widgetKind, provider: FastMBTIWidgetProvider(context: context)) { entry in
        FastMBTIWidgetView(entry: entry)
    }
    .configurationDisplayName(Text(verbatim: WidgetCopy.string("ui.widget.present.name")))
    .description(Text(verbatim: WidgetCopy.string("ui.widget.present.description")))
    .supportedFamilies([.systemSmall, .systemMedium])
}

struct FastMBTIWidgetPresent: Widget {
    var body: some WidgetConfiguration {
        widgetConfiguration(context: .present)
    }
}

@main
struct FastMBTIWidgetBundle: WidgetBundle {
    var body: some Widget {
        FastMBTIWidgetPresent()
    }
}

private let previewZHLongest = "朋友傳來說找不到開瓶器，我教他用打火機撬開。"
private let previewENLongest = "Repair promised today, so I dislike being watched closely."

#Preview("Small · zh longest", as: .systemSmall) {
    FastMBTIWidgetPresent()
} timeline: {
    FastMBTIWidgetEntry(date: Date(), text: previewZHLongest, type: "ISTP", isFallback: false)
}

#Preview("Small · en longest", as: .systemSmall) {
    FastMBTIWidgetPresent()
} timeline: {
    FastMBTIWidgetEntry(date: Date(), text: previewENLongest, type: "ISTP", isFallback: false)
}

#Preview("Small · fallback", as: .systemSmall) {
    FastMBTIWidgetPresent()
} timeline: {
    FastMBTIWidgetEntry(date: Date(), text: WidgetCopy.string("ui.widget.fallback"), type: "", isFallback: true)
}

#Preview("Medium · zh longest", as: .systemMedium) {
    FastMBTIWidgetPresent()
} timeline: {
    FastMBTIWidgetEntry(date: Date(), text: previewZHLongest, type: "ISTP", isFallback: false)
}

#Preview("Medium · en longest", as: .systemMedium) {
    FastMBTIWidgetPresent()
} timeline: {
    FastMBTIWidgetEntry(date: Date(), text: previewENLongest, type: "ISTP", isFallback: false)
}
