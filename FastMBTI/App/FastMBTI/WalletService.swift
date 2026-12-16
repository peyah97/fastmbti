import Foundation
import PassKit
import UIKit

enum WalletAddResult: Equatable {
    case added
    case notReady
    case networkError
    case failed
}

/// Fetches a signed .pkpass from the pass Worker and presents the system
/// Add-to-Wallet flow. Pass signing stays server-side (secrets never ship
/// in the app); the app only forwards combo + name + date.
@MainActor
enum WalletService {
    private static var presenter: PassPresenter?

    static func addPass(combo: String, name: String) async -> WalletAddResult {
        let endpoint = "https://fastmbti-pass-worker.xiaopp970201.workers.dev/sign"
        guard let url = URL(string: endpoint) else { return .failed }

        let dateFormatter = DateFormatter()
        dateFormatter.calendar = Calendar(identifier: .gregorian)
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateFormat = "yyyy-MM-dd"

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: [
            "combo": combo,
            "name": name,
            "generatedAt": dateFormatter.string(from: Date()),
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
