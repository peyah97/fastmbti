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
                            .foregroundStyle(PaperTheme.muted)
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
                                .foregroundStyle(PaperTheme.accent)
                                .accessibilityIdentifier("pro.purchased")
                        } else {
                            Button {
                                restoreMessage = nil
                                Task { await store.purchase() }
                            } label: {
                                Text(ContextCopy.string("ui.pro.buy"))
                                    .frame(maxWidth: .infinity)
                                    .foregroundStyle(PaperTheme.onAccent)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(store.product == nil || store.status == .loading)
                            .accessibilityIdentifier("pro.buy")
                        }

                        Button(ContextCopy.string("ui.pro.restore")) {
                            restoreMessage = nil
                            Task {
                                await store.restore()
                                switch store.status {
                                case .purchased: restoreMessage = ContextCopy.string("ui.pro.restored")
                                case .idle: restoreMessage = ContextCopy.string("ui.pro.restore_empty")
                                default: break
                                }
                            }
                        }
                        .buttonStyle(.bordered)
                        .disabled(store.status == .loading)
                        .accessibilityIdentifier("pro.restore")

                        if let restoreMessage {
                            Text(restoreMessage)
                                .font(.footnote)
                                .foregroundStyle(PaperTheme.muted)
                                .accessibilityIdentifier("pro.restoreMessage")
                        }
                        if case .restoreFailed = store.status {
                            Text(ContextCopy.string("ui.pro.restore_failed"))
                                .font(.footnote)
                                .foregroundStyle(PaperTheme.accent)
                                .accessibilityIdentifier("pro.restoreError")
                        } else if case .failed = store.status {
                            Text(ContextCopy.string("ui.pro.failed"))
                                .font(.footnote)
                                .foregroundStyle(PaperTheme.accent)
                                .accessibilityIdentifier("pro.error")
                        }
                    }

                    Text(ContextCopy.string("ui.pro.note"))
                        .font(.footnote)
                        .foregroundStyle(PaperTheme.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .paperScreen()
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
            .background(PaperTheme.ink.opacity(0.07), in: .rect(cornerRadius: 12))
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
