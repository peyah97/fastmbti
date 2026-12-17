import WidgetKit
import SwiftUI
import FastMBTICore

struct FastMBTIWidgetEntry: TimelineEntry {
    let date: Date
    let text: String
    let type: String
    let isFallback: Bool
}

struct FastMBTIWidgetProvider: TimelineProvider {
    let context: FastMBTICore.Context

    private func entry(for date: Date) -> FastMBTIWidgetEntry {
        guard let current = QuoteCycle.current(in: QuoteCycle.sharedDefaults(), context: context) else {
            let en = AppLanguageStore.current().isEnglish
            return FastMBTIWidgetEntry(
                date: date,
                text: en ? "Finish the quiz for a quote a day." : "完成測驗後，每天一句等你。",
                type: "",
                isFallback: true
            )
        }
        // Appex contains no SPM resource bundle (Bundle.module would
        // fatalError); quotes.json is copied into the appex Resources.
        let store = (try? QuoteStore.load(bundle: .main)) ?? .empty
        return FastMBTIWidgetEntry(
            date: date,
            text: store.quote(
                typeID: current.typeID,
                localeIdentifier: AppLanguageStore.current().rawValue,
                date: date,
                cycleStart: current.startDate
            ),
            type: current.typeID,
            isFallback: false
        )
    }

    func placeholder(in context: WidgetKit.TimelineProviderContext) -> FastMBTIWidgetEntry {
        FastMBTIWidgetEntry(date: Date(), text: "今天先不要當好人。", type: "INTJ", isFallback: false)
    }

    func getSnapshot(in context: WidgetKit.TimelineProviderContext, completion: @escaping (FastMBTIWidgetEntry) -> Void) {
        completion(entry(for: Date()))
    }

    func getTimeline(in context: WidgetKit.TimelineProviderContext, completion: @escaping (Timeline<FastMBTIWidgetEntry>) -> Void) {
        let entries = QuoteCycle.timelineDates(from: Date()).map { entry(for: $0) }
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
                .minimumScaleFactor(0.75)
                .lineLimit(quoteLineLimit)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

            if !entry.type.isEmpty {
                VStack {
                    Text(entry.type)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .widgetAccentable()
        .containerBackground(.fill.tertiary, for: .widget)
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
    displayName: LocalizedStringKey,
    context: FastMBTICore.Context
) -> some WidgetConfiguration {
    StaticConfiguration(kind: context.widgetKind, provider: FastMBTIWidgetProvider(context: context)) { entry in
        FastMBTIWidgetView(entry: entry)
    }
    .configurationDisplayName(displayName)
    .description(AppLanguageStore.current().isEnglish
        ? "A quote a day, from your current lens."
        : "每天一句，陪你認識自己的型。")
    .supportedFamilies([.systemSmall, .systemMedium])
}

struct FastMBTIWidgetPresent: Widget {
    var body: some WidgetConfiguration {
        widgetConfiguration(
            displayName: AppLanguageStore.current().isEnglish ? "Present You" : "現在的你",
            context: .present)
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
    FastMBTIWidgetEntry(date: Date(), text: "完成測驗後，每天一句等你。", type: "", isFallback: true)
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
