import GoogleMobileAds
import SwiftUI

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
}

struct AdBannerView: UIViewRepresentable {
    let adUnitID: String

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.rootViewController = Self.rootViewController
        banner.load(Request())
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
