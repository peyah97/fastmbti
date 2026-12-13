import WidgetKit
import SwiftUI
import FastMBTICore

struct FastMBTIWidgetEntry: TimelineEntry {
    let date: Date
    let text: String
    let type: String
}

struct FastMBTIWidgetProvider: TimelineProvider {
    private func entry(for date: Date) -> FastMBTIWidgetEntry {
        guard let current = QuoteCycle.current(in: QuoteCycle.sharedDefaults()) else {
            let en = Locale.current.identifier.hasPrefix("en")
            return FastMBTIWidgetEntry(
                date: date,
                text: en ? "Finish the quiz for a quote a day." : "完成測驗後，每天一句等你。",
                type: ""
            )
        }
        let store = (try? QuoteStore.load()) ?? .empty
        return FastMBTIWidgetEntry(
            date: date,
            text: store.quote(
                typeID: current.typeID,
                localeIdentifier: Locale.current.identifier,
                date: date,
                cycleStart: current.startDate
            ),
            type: current.typeID
        )
    }

    func placeholder(in context: WidgetKit.TimelineProviderContext) -> FastMBTIWidgetEntry {
        FastMBTIWidgetEntry(date: Date(), text: "今天先不要當好人。", type: "INTJ")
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
    }
}

struct FastMBTIWidget: Widget {
    let kind: String = "FastMBTIWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FastMBTIWidgetProvider()) { entry in
            FastMBTIWidgetView(entry: entry)
        }
        .configurationDisplayName("today's meme")
        .description("每天一句，陪你認識自己的型。")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}

@main
struct FastMBTIWidgetBundle: WidgetBundle {
    var body: some Widget {
        FastMBTIWidget()
    }
}
