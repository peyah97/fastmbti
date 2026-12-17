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
            let en = Locale.current.identifier.hasPrefix("en")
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
                localeIdentifier: Locale.current.identifier,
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
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let entries = (0..<8).map { entry(for: cal.date(byAdding: .day, value: $0, to: today) ?? today) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct FastMBTIWidgetView: View {
    let entry: FastMBTIWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("today's meme")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(entry.text)
                .font(.system(size: 14, weight: .semibold))
                .minimumScaleFactor(0.8)
                .lineLimit(3)
            Text(entry.type)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(entry.date, style: .date)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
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
    .description("每天一句，陪你認識自己的型。")
    .supportedFamilies([.systemSmall, .accessoryRectangular])
}

struct FastMBTIWidgetPast: Widget {
    var body: some WidgetConfiguration {
        widgetConfiguration(displayName: "以前的你", context: .past)
    }
}

struct FastMBTIWidgetPresent: Widget {
    var body: some WidgetConfiguration {
        widgetConfiguration(displayName: "現在的你", context: .present)
    }
}

struct FastMBTIWidgetSocial: Widget {
    var body: some WidgetConfiguration {
        widgetConfiguration(displayName: "別人眼中的你", context: .social)
    }
}

@main
struct FastMBTIWidgetBundle: WidgetBundle {
    var body: some Widget {
        FastMBTIWidgetPast()
        FastMBTIWidgetPresent()
        FastMBTIWidgetSocial()
    }
}
