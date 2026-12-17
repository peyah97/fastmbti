import GoogleMobileAds
import SwiftUI
import WidgetKit
import FastMBTICore

@main
struct FastMBTIApp: App {
    init() {
        MobileAds.shared.start(completionHandler: nil)
        WidgetTimelineRefresh.refreshIfStaleOnLaunch()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

enum WidgetTimelineRefresh {
    static func refreshIfStaleOnLaunch(now: Date = Date()) {
        let defaults = QuoteCycle.sharedDefaults()
        let last = defaults.object(forKey: QuoteCycle.timelineSubmittedKey) as? Date
        let submittedLanguage = defaults.string(forKey: QuoteCycle.timelineLanguageKey)
        guard QuoteCycle.timelineNeedsResubmit(
            lastSubmitted: last, now: now,
            submittedLanguageIdentifier: submittedLanguage) else { return }
        WidgetCenter.shared.reloadTimelines(ofKind: Context.present.widgetKind)
        QuoteCycle.recordTimelineSubmission(now: now, defaults: defaults)
    }
}
