import SwiftUI
import FastMBTICore

struct ResultView: View {
    let result: ResultType
    let context: Context
    let completedCount: Int
    let store: StoreManager
    var nextContext: Context?
    var onContinue: (() -> Void)?
    var showsReport: Bool = false
    var onViewReport: (() -> Void)?
    let retake: () -> Void
    let openPurchase: () -> Void
    let generateCard: () -> Void
    let isUnlocked: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(ContextCopy.string(context.titleKey))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("result.contextTitle")

                Spacer(minLength: 8)

                Text(ContextCopy.progress(completedCount))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("result.contextProgress")
            }

            Text(result.id)
                .font(.system(size: 56, weight: .black, design: .rounded))
                .accessibilityIdentifier("result.\(result.id)")
                .background {
                    GeometryReader { geometry in
                        Color.clear.preference(
                            key: ResultTypeFrameKey.self,
                            value: geometry.frame(in: .named("root"))
                        )
                    }
                }

            ViewThatFits {
                Text(String(localized: String.LocalizationValue(result.titleKey)))
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)

                Text(String(localized: String.LocalizationValue(result.titleKey)))
                    .font(.headline)
                    .multilineTextAlignment(.center)
            }

            Text(String(localized: String.LocalizationValue(result.textKey)))
                .font(.body)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text(String(localized: "ui.disclaimer"))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("result.disclaimer")

            actions
        }
        .padding(.horizontal)
        .padding(.bottom)
        .padding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private var actions: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 10) {
                actionButtons
            }
        } else {
            HStack(spacing: 12) {
                actionButtons
            }
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        Button(action: generateCard) {
            Text(ContextCopy.string(
                (isUnlocked || store.isPro) ? "ui.card.generate" : "ui.card.generate.ad"
            ))
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("result.generateCard")

        if store.isPro {
            Label(ContextCopy.string("ui.pro.purchased"), systemImage: "checkmark.seal.fill")
                .font(.footnote)
                .foregroundStyle(.green)
                .accessibilityIdentifier("result.pro")
        } else {
            Button(action: openPurchase) {
                Text(ContextCopy.string("ui.pro.short"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("result.openPurchase")
        }

        if let nextContext, let onContinue {
            Button(action: onContinue) {
                Text(
                    String(
                        format: ContextCopy.string("ui.result.continueNext"),
                        ContextCopy.string(nextContext.titleKey)
                    )
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("result.continueNext")
        }

        if showsReport, let onViewReport {
            Button(action: onViewReport) {
                Text(ContextCopy.string("ui.report.view"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("result.viewReport")
        }

        Button(action: retake) {
            Text(ContextCopy.string("ui.context.retake"))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("result.retake")
    }
}

#Preview("en") {
    ResultView(
        result: try! QuizTree.load().result(id: "INTJ")!,
        context: .present,
        completedCount: 1,
        store: StoreManager(),
        retake: {},
        openPurchase: {},
        generateCard: {},
        isUnlocked: false
    )
    .environment(\.locale, Locale(identifier: "en"))
}

#Preview("zh-Hant") {
    ResultView(
        result: try! QuizTree.load().result(id: "INTJ")!,
        context: .present,
        completedCount: 1,
        store: StoreManager(),
        retake: {},
        openPurchase: {},
        generateCard: {},
        isUnlocked: false
    )
    .environment(\.locale, Locale(identifier: "zh-Hant"))
}
