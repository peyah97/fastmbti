import StoreKit
import StoreKitTest
import XCTest

/// Drives the local `FastMBTI.storekit` configuration headlessly.
/// The scheme's StoreKit option only applies when Xcode launches the app;
/// `SKTestSession` is what makes this reproducible from `xcodebuild test`.
final class StoreKitFlowTests: XCTestCase {
    private static let productID = "com.fastmbti.remove_ads"

    private var session: SKTestSession!

    override func setUpWithError() throws {
        let bundle = Bundle(for: StoreKitFlowTests.self)
        guard let url = bundle.url(forResource: "FastMBTI", withExtension: "storekit")
                ?? Bundle.main.url(forResource: "FastMBTI", withExtension: "storekit") else {
            throw XCTSkip("FastMBTI.storekit is not bundled in the test target")
        }
        session = try SKTestSession(contentsOf: url)
        session.disableDialogs = true
        session.clearTransactions()
    }

    override func tearDown() {
        session = nil
        super.tearDown()
    }

    func testProductLoadsFromLocalConfiguration() async throws {
        let products = try await Product.products(for: [Self.productID])
        XCTAssertEqual(products.map(\.id), [Self.productID])
        XCTAssertEqual(products.first?.type, .nonConsumable)
    }

    func testPurchaseAndFreshInstallState() async throws {
        let initiallyEntitled = await isEntitled()
        XCTAssertFalse(initiallyEntitled)

        let transaction = try await session.buyProduct(identifier: Self.productID)
        XCTAssertEqual(transaction.productID, Self.productID)
        // SKTestSession updates the simulated server, but on the iOS 26
        // simulator Transaction.currentEntitlements only reflects the new
        // purchase after the app syncs with the store.
        try await AppStore.sync()
        let afterPurchase = await isEntitled()
        XCTAssertTrue(afterPurchase)

        // clearTransactions() drops the simulated server's transactions too, so this
        // is only a fresh-install state check. A real "buy → delete app → reinstall →
        // Restore" run needs the Apple sandbox account (see todolist.md §7).
        session.clearTransactions()
        let afterClear = await isEntitled()
        XCTAssertFalse(afterClear)

        try await AppStore.sync()
        let afterSync = await isEntitled()
        XCTAssertFalse(afterSync)
    }

    private func isEntitled() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                return true
            }
        }
        return false
    }
}
