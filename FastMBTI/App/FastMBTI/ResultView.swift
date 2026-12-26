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
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var backAngle: Double = 0
    @State private var frontAngle: Double = -90
    @State private var showsFront = false

    private var flipDisabled: Bool {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uiTestDisableAnimations") {
            return true
        }
        #endif
        return reduceMotion
    }

    var body: some View {
        if flipDisabled {
            frontContent
        } else {
            ZStack {
                // Two-phase physical flip: back rotates 0→90°, faces swap
                // while edge-on (invisible instant), front rotates -90°→0°.
                // No opacity anywhere — a real card flip, no crossfade.
                if showsFront {
                    frontContent
                        .rotation3DEffect(.degrees(frontAngle), axis: (x: 0, y: 1, z: 0))
                } else {
                    cardBack
                        .rotation3DEffect(.degrees(backAngle), axis: (x: 0, y: 1, z: 0))
                        .accessibilityHidden(true)
                }
            }
            .task {
                // Hold the cover first, then flip in two halves. The face
                // swap happens outside any animation transaction so it
                // cannot crossfade.
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 0.6)) {
                    backAngle = 90
                }
                try? await Task.sleep(for: .milliseconds(600))
                guard !Task.isCancelled else { return }
                showsFront = true
                withAnimation(.easeInOut(duration: 0.6)) {
                    frontAngle = 0
                }
            }
        }
    }

    private var frontContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(ContextCopy.string(context.titleKey, locale: locale))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("result.contextTitle")

                    Spacer(minLength: 8)

                    Text(ContextCopy.progress(completedCount, locale: locale))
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
                    Text(ContextCopy.string(result.titleKey, locale: locale))
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)

                    Text(ContextCopy.string(result.titleKey, locale: locale))
                        .font(.headline)
                        .multilineTextAlignment(.center)
                }

                Text(ContextCopy.string(result.textKey, locale: locale))
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(ContextCopy.string(result.analysisKey, locale: locale))
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("result.analysis")

                Text(ContextCopy.string("ui.disclaimer", locale: locale))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("result.disclaimer")

                actions
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(.systemBackground))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1.5)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 24)
        .padding(.bottom, 16)
    }

    private var cardBack: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(.systemBackground))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1.5)
                }

            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(width: 210, height: 210)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal)
        .padding(.bottom)
        .padding(.top, 24)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var actions: some View {
        // Up to 5 buttons: a horizontal row squeezes labels into vertical
        // strips at default sizes, so always stack vertically.
        VStack(spacing: 10) {
            actionButtons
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
                        format: ContextCopy.string("ui.result.continueNext", locale: locale),
                        ContextCopy.string(nextContext.titleKey, locale: locale)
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
