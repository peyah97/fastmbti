import Foundation
import StoreKit

/// StoreKit 2 source of truth for the single non-consumable Pro bundle.
/// `ads_removed` in LocalDataStore is only a launch-time cache.
@MainActor
public final class StoreManager: ObservableObject {
    public enum PurchaseStatus: Equatable {
        case idle
        case loading
        case purchased
        case cancelled
        case failed(String)
        case restoreFailed(String)
    }

    public enum StoreError: Error {
        case unverifiedTransaction
        case productUnavailable
    }

    public static let productID = "com.fastmbti.remove_ads"

    @Published public private(set) var isPro = false
    /// Latest verified non-revoked transaction id for the Pro product.
    /// Sent to the AI report Worker for App Store Server API verification.
    @Published public private(set) var transactionId: String?
    @Published public private(set) var product: Product?
    @Published public private(set) var status: PurchaseStatus = .idle

    private var forceProForTesting: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-uiTestForcePro")
        #else
        false
        #endif
    }

    private let store: LocalDataStore
    private var updatesTask: Task<Void, Never>?

    public init(store: LocalDataStore = LocalDataStore()) {
        self.store = store
        isPro = store.loadAdsRemovedCache()
        if forceProForTesting {
            isPro = true
            transactionId = "ui-test-transaction"
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    /// Call once on app launch. Entitlements win over the cached flag.
    public func start() async {
        await loadProduct()
        await refreshEntitlements()
        listenForUpdates()
    }

    public func loadProduct() async {
        status = .loading
        do {
            product = try await Product.products(for: [Self.productID]).first
        } catch {
            status = .failed(error.localizedDescription)
        }
        if case .loading = status { status = .idle }
    }

    public func purchase() async {
        if product == nil { await loadProduct() }
        guard let product else {
            status = .failed(StoreError.productUnavailable.localizedDescription)
            return
        }

        status = .loading
        do {
            switch try await product.purchase() {
            case .success(let verification):
                let transaction = try verify(verification)
                apply(transaction)
                await transaction.finish()
                status = .purchased
            case .userCancelled:
                status = .cancelled
            case .pending:
                // Ask to Buy / payment pending: entitlement arrives via updates.
                status = .idle
            @unknown default:
                status = .idle
            }
        } catch {
            status = .failed(error.localizedDescription)
        }
    }

    /// `AppStore.sync()` + currentEntitlements: the documented restore flow.
    public func restore() async {
        status = .loading
        do {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-uiTestRestoreFailure") {
                throw URLError(.notConnectedToInternet)
            }
            #endif
            try await AppStore.sync()
            await refreshEntitlements()
            status = isPro ? .purchased : .idle
        } catch StoreKitError.userCancelled {
            status = .cancelled
        } catch {
            status = .restoreFailed(error.localizedDescription)
        }
    }

    /// Non-consumable: any verified, non-revoked transaction is the truth.
    public func refreshEntitlements() async {
        if forceProForTesting {
            isPro = true
            transactionId = "ui-test-transaction"
            return
        }
        var entitled = false
        var latestTransactionId: String?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  transaction.productID == Self.productID,
                  transaction.revocationDate == nil else { continue }
            entitled = true
            latestTransactionId = String(transaction.id)
        }
        isPro = entitled
        transactionId = entitled ? latestTransactionId : nil
        store.saveAdsRemovedCache(entitled)
    }

    private func apply(_ transaction: Transaction) {
        guard transaction.productID == Self.productID,
              transaction.revocationDate == nil else { return }
        isPro = true
        transactionId = String(transaction.id)
        store.saveAdsRemovedCache(true)
    }

    private func listenForUpdates() {
        updatesTask?.cancel()
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                // purchase() finishes its own transaction; don't finish here so
                // transactions created outside this manager aren't double-finished.
                guard transaction.productID == Self.productID else { continue }
                await self?.refreshEntitlements()
            }
        }
    }

    private func verify(_ result: VerificationResult<Transaction>) throws -> Transaction {
        switch result {
        case .verified(let transaction):
            return transaction
        case .unverified:
            throw StoreError.unverifiedTransaction
        }
    }
}

extension StoreManager.StoreError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .unverifiedTransaction:
            return "The purchase could not be verified."
        case .productUnavailable:
            return "The product is unavailable."
        }
    }
}
