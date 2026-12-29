import Foundation
import PassKit
import UIKit

enum WalletAddResult: Equatable {
    case added
    case notReady
    case networkError
    case failed
}

enum ArtworkLoadError: Error {
    case notReady
    case networkUnavailable
    case failed
}

/// Fetches a signed .pkpass from the pass Worker and presents the system
/// Add-to-Wallet flow. Pass signing stays server-side (secrets never ship
/// in the app); the app only forwards combo + name + date.
@MainActor
enum WalletService {
    private static var presenter: PassPresenter?
    private static let artworkCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 8
        return cache
    }()

    static func addPass(combo: String, name: String) async -> WalletAddResult {
        let endpoint = "https://fastmbti-pass-worker.xiaopp970201.workers.dev/sign"
        guard let url = URL(string: endpoint) else { return .failed }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: [
            "combo": combo,
            "name": name,
            "generatedAt": Date().formatted(.iso8601.year().month().day()),
        ])

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            return .networkError
        }

        guard let http = response as? HTTPURLResponse else { return .failed }
        if http.statusCode == 502,
           let body = String(data: data, encoding: .utf8),
           body.contains("NOT_FOUND") {
            return .notReady
        }
        guard http.statusCode == 200, let pass = try? PKPass(data: data) else {
            return .failed
        }

        guard let presenter = topmostViewController(),
              let addController = PKAddPassesViewController(pass: pass) else { return .failed }
        let delegate = PassPresenter()
        self.presenter = delegate
        addController.delegate = delegate
        presenter.present(addController, animated: true)
        return .added
    }

    /// Fetches the master artwork for a combo via the signing Worker's
    /// /artwork endpoint — the same CloudKit record the Worker packages
    /// into the pass — so the generated-card preview/saved image matches
    /// the Wallet card face. (Direct CloudKit fetches from the app proved
    /// unreliable without a signed-in iCloud account; the Worker reads
    /// with the server-to-server key.)
    static func artworkImage(combo: String) async -> Result<UIImage, ArtworkLoadError> {
        if let cached = artworkCache.object(forKey: combo as NSString) {
            return .success(cached)
        }
        var components = URLComponents(string: "https://fastmbti-pass-worker.xiaopp970201.workers.dev/artwork")
        components?.queryItems = [URLQueryItem(name: "combo", value: combo)]
        guard let url = components?.url else { return .failure(.failed) }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(from: url)
        } catch {
            return .failure(.networkUnavailable)
        }
        guard let http = response as? HTTPURLResponse else { return .failure(.failed) }
        if http.statusCode == 404 { return .failure(.notReady) }
        guard http.statusCode == 200, let image = UIImage(data: data) else {
            return .failure(.failed)
        }
        artworkCache.setObject(image, forKey: combo as NSString)
        return .success(image)
    }

    private static func topmostViewController() -> UIViewController? {
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
        guard let window = windows.first(where: { $0.isKeyWindow }) ?? windows.first,
              var top = window.rootViewController else { return nil }
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
}

private final class PassPresenter: NSObject, PKAddPassesViewControllerDelegate {
    func addPassesViewController(_ controller: PKAddPassesViewController,
                                   didFinishAdding pass: PKPass?) {
        controller.dismiss(animated: true)
    }
}
