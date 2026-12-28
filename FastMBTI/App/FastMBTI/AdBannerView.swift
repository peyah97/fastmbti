import GoogleMobileAds
import SwiftUI
import UserMessagingPlatform

@MainActor
@Observable
final class AdConsent {
    static let shared = AdConsent()
    private init() {}

    private var requested = false
    private var updateSucceeded = false
    private var startedAds = false
    private(set) var busy = false
    private(set) var requiresOptions = false
    private(set) var canRequestAds = false
    private(set) var revision = 0
    var optionsError = false

    func updateOnce() async {
        guard !requested else { return }
        requested = true
        busy = true
        let parameters = RequestParameters()
        #if DEBUG
        let debug = DebugSettings()
        switch ProcessInfo.processInfo.environment["UMP_REGION"] {
        case "EEA": debug.geography = .EEA
        case "US": debug.geography = .regulatedUSState
        case "OTHER": debug.geography = .other
        default: break
        }
        var testIDs: [String] = []
        if let testID = ProcessInfo.processInfo.environment["UMP_TEST_ID"], !testID.isEmpty {
            testIDs.append(testID)
        }
        if let idfv = UIDevice.current.identifierForVendor?.uuidString.uppercased() {
            testIDs.append(idfv)
        }
        if !testIDs.isEmpty { debug.testDeviceIdentifiers = testIDs }
        parameters.debugSettings = debug
        #endif
        do {
            try await ConsentInformation.shared.requestConsentInfoUpdate(with: parameters)
            try await ConsentForm.loadAndPresentIfRequired(from: nil)
            updateSucceeded = true
        } catch {
            // A cached result may belong to another App ID (Debug vs Release).
            #if DEBUG
            NSLog("UMP update: %@", error.localizedDescription)
            #endif
        }
        finish()
    }

    func showOptions() async {
        guard requiresOptions, !busy else { return }
        busy = true
        canRequestAds = false
        revision += 1
        defer { finish() }
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: nil)
        } catch {
            optionsError = true
        }
    }

    private func finish() {
        let info = ConsentInformation.shared
        requiresOptions = info.privacyOptionsRequirementStatus == .required
        canRequestAds = updateSucceeded && info.canRequestAds
        busy = false
        #if DEBUG
        NSLog("UMP canRequestAds=\(canRequestAds) requiresOptions=\(requiresOptions)")
        #endif
        guard canRequestAds, !startedAds else { return }
        startedAds = true
        MobileAds.shared.requestConfiguration.maxAdContentRating = .general
        MobileAds.shared.start(completionHandler: nil)
    }
}

/// Debug uses Google's test unit; Release uses the live unit from ids.md §7.
enum AdMobConfig {
    static var bannerUnitID: String {
        #if DEBUG
        "ca-app-pub-3940256099942544/2934735716"
        #else
        "ca-app-pub-9603007011739375/9237993394"
        #endif
    }

    static var rewardedUnitID: String {
        #if DEBUG
        "ca-app-pub-3940256099942544/1712485313"
        #else
        "ca-app-pub-9603007011739375/4323423117"
        #endif
    }

    static let bannerHeight: CGFloat = 50

    static func request() -> Request {
        let request = Request()
        let extras = Extras()
        extras.additionalParameters = ["npa": "1"]
        request.register(extras)
        return request
    }
}

struct AdBannerView: UIViewRepresentable {
    let adUnitID: String

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.rootViewController = Self.rootViewController
        banner.load(AdMobConfig.request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}

    private static var rootViewController: UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
    }
}
