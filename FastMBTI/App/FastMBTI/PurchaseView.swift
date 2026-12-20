import SwiftUI
import FastMBTICore

struct PurchaseView: View {
    @ObservedObject var store: StoreManager
    let dismiss: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var restoreMessage: String?

    private var features: [String] {
        var result = ["ui.pro.feature.no_ads"]
        if AppModel.reportEnabledLocales.contains(AppLanguageStore.current().rawValue) {
            result.append("ui.pro.feature.report")
            result.append("ui.pro.feature.ai")
        }
        result.append("ui.pro.feature.types")
        return result
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 8) {
                        Text(ContextCopy.string("ui.pro.title"))
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                        Text(ContextCopy.string("ui.pro.subtitle"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(features, id: \.self) { key in
                            Label(ContextCopy.string(key), systemImage: "checkmark.circle.fill")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    priceRow

                    VStack(spacing: 10) {
                        if store.isPro {
                            Label(ContextCopy.string("ui.pro.purchased"), systemImage: "checkmark.seal.fill")
                                .foregroundStyle(.green)
                                .accessibilityIdentifier("pro.purchased")
                        } else {
                            Button {
                                Task { await store.purchase() }
                            } label: {
                                Text(ContextCopy.string("ui.pro.buy"))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(store.product == nil || store.status == .loading)
                            .accessibilityIdentifier("pro.buy")
                        }

                        Button(ContextCopy.string("ui.pro.restore")) {
                            Task {
                                await store.restore()
                                restoreMessage = ContextCopy.string(
                                    store.isPro ? "ui.pro.restored" : "ui.pro.restore_empty"
                                )
                            }
                        }
                        .buttonStyle(.bordered)
                        .disabled(store.status == .loading)
                        .accessibilityIdentifier("pro.restore")

                        if let restoreMessage {
                            Text(restoreMessage)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("pro.restoreMessage")
                        }
                        if case .failed = store.status {
                            Text(ContextCopy.string("ui.pro.failed"))
                                .font(.footnote)
                                .foregroundStyle(.red)
                                .accessibilityIdentifier("pro.error")
                        }
                    }

                    Text(ContextCopy.string("ui.pro.note"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle(ContextCopy.string("ui.pro.short"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(ContextCopy.string("ui.close")) { dismiss() }
                        .accessibilityIdentifier("pro.close")
                }
            }
        }
    }

    private var priceRow: some View {
        Text(store.product?.displayPrice ?? ContextCopy.string("ui.pro.price.unavailable"))
            .font(dynamicTypeSize.isAccessibilitySize ? .headline : .title3)
            .accessibilityIdentifier("pro.price")
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(.quaternary, in: .rect(cornerRadius: 12))
    }
}

#Preview("zh-Hant") {
    PurchaseView(store: StoreManager(), dismiss: {})
        .environment(\.locale, Locale(identifier: "zh-Hant"))
}

#Preview("en") {
    PurchaseView(store: StoreManager(), dismiss: {})
        .environment(\.locale, Locale(identifier: "en"))
}
