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
    var onBack: (() -> Void)? = nil

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var backAngle: Double = 0
    @State private var frontAngle: Double = -90
    @State private var showsFront = false
    @State private var previewImage: UIImage?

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
                HStack(alignment: .center, spacing: 8) {
                    if let onBack {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left")
                                .font(.headline)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(ContextCopy.string("ui.context.back", locale: locale))
                        .accessibilityIdentifier("result.back")
                    }

                    Text(ContextCopy.string(context.titleKey, locale: locale))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(PaperTheme.muted)
                        .accessibilityIdentifier("result.contextTitle")

                    Spacer(minLength: 8)

                    Text(ContextCopy.progress(completedCount, locale: locale))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(PaperTheme.muted)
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
                    .foregroundStyle(PaperTheme.muted)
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
                .fill(PaperTheme.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(PaperTheme.ink.opacity(0.18), lineWidth: 1.5)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 24)
        .padding(.bottom, 16)
    }

    private var cardBack: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(PaperTheme.surface)
            if let previewImage {
                if isUnlocked || store.isPro {
                    artworkImage(previewImage)
                } else {
                    lockedArtworkPreview(previewImage)
                }
            } else {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 210, height: 210)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(PaperTheme.ink.opacity(0.18), lineWidth: 1.5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal)
        .padding(.bottom)
        .padding(.top, 24)
        .accessibilityHidden(true)
        .task(id: result.id) {
            await loadPreviewArtwork()
        }
    }

    private func artworkImage(_ image: UIImage) -> some View {
        GeometryReader { geometry in
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
        }
    }

    /// Locked cover shows only the upper part of the character, fading into
    /// the paper; the full card stays behind the rewarded unlock.
    private func lockedArtworkPreview(_ image: UIImage) -> some View {
        artworkImage(image)
            .mask {
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.5),
                        .init(color: .clear, location: 0.7)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .overlay(alignment: .bottom) {
                Image(systemName: "lock.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(PaperTheme.muted)
                    .padding(.bottom, 28)
            }
    }

    private func loadPreviewArtwork() async {
        guard previewImage == nil else { return }
        guard case .success(let image) = await WalletService.artworkImage(combo: result.id) else { return }
        guard !Task.isCancelled else { return }
        previewImage = image
    }

    @ViewBuilder
    private var actions: some View {
        // Up to 5 buttons: a horizontal row squeezes labels into vertical
        // strips at default sizes, so always stack vertically.
        VStack(spacing: 10) {
            actionButtons
        }
    }

    /// Stage hierarchy: 1/3 continues to past, 2/3 continues to how others
    /// see you while keeping the preliminary report entry, and 3/3 opens the
    /// full comparison report. Card, Pro, and retake stay secondary.
    @ViewBuilder
    private var actionButtons: some View {
        if completedCount >= 3, showsReport, let onViewReport {
            primaryReportButton(onViewReport)
        } else if let nextContext, let onContinue {
            primaryContinueButton(nextContext: nextContext, action: onContinue)
        }

        if completedCount < 3, showsReport, let onViewReport {
            secondaryReportButton(onViewReport)
        }

        generateCardButton
            .buttonStyle(.borderless)
            .accessibilityIdentifier("result.generateCard")

        if store.isPro {
            Label(ContextCopy.string("ui.pro.purchased"), systemImage: "checkmark.seal.fill")
                .font(.footnote)
                .foregroundStyle(PaperTheme.accent)
                .accessibilityIdentifier("result.pro")
        } else {
            Button(action: openPurchase) {
                VStack(spacing: 3) {
                    Text(ContextCopy.string("ui.pro.short", locale: locale))
                        .font(.subheadline.weight(.semibold))
                    Text(ContextCopy.string("ui.pro.entryDetail", locale: locale))
                        .font(.caption)
                        .foregroundStyle(PaperTheme.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderless)
            .accessibilityIdentifier("result.openPurchase")
        }

        Button(action: retake) {
            Text(ContextCopy.string("ui.context.retake"))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderless)
        .accessibilityIdentifier("result.retake")
    }

    private func primaryReportButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(ContextCopy.string("ui.report.view"))
                .frame(maxWidth: .infinity)
                .foregroundStyle(PaperTheme.onAccent)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("result.viewReport")
    }

    private func primaryContinueButton(nextContext: Context, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(
                String(
                    format: ContextCopy.string("ui.result.continueNext", locale: locale),
                    ContextCopy.string(nextContext.titleKey, locale: locale)
                )
            )
            .frame(maxWidth: .infinity)
            .foregroundStyle(PaperTheme.onAccent)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("result.continueNext")
    }

    private func secondaryReportButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(ContextCopy.string("ui.report.view"))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("result.viewReport")
    }

    private var generateCardButton: some View {
        Button(action: generateCard) {
            Text(ContextCopy.string(
                (isUnlocked || store.isPro) ? "ui.card.generate" : "ui.card.generate.ad"
            ))
            .frame(maxWidth: .infinity)
        }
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
