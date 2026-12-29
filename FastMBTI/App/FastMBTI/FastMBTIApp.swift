import SwiftUI
import WidgetKit
import FastMBTICore

@main
struct FastMBTIApp: App {
    init() {
        WidgetTimelineRefresh.refreshIfStaleOnLaunch()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

enum WidgetTimelineRefresh {
    static func reload(for context: Context, now: Date = Date()) {
        QuoteCycle.refreshTimeline(for: context, now: now, defaults: QuoteCycle.sharedDefaults()) { kind in
            WidgetCenter.shared.reloadTimelines(ofKind: kind)
        }
    }

    static func refreshIfStaleOnLaunch(now: Date = Date()) {
        let defaults = QuoteCycle.sharedDefaults()
        let last = defaults.object(forKey: QuoteCycle.timelineSubmittedKey) as? Date
        let submittedLanguage = defaults.string(forKey: QuoteCycle.timelineLanguageKey)
        guard QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: last, now: now,
            submittedLanguageIdentifier: submittedLanguage) else { return }
        reload(for: .present, now: now)
    }
}
