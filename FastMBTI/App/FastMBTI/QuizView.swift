import FastMBTICore
import SwiftUI

struct QuizView: View {
    let engine: QuizEngine
    let context: Context
    let step: Int?
    let home: () -> Void
    let previous: () -> Void
    let answer: (Int) -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                if let node = engine.currentNode {
                    question(node)
                }
            }
            .padding()
        }
        .scrollBounceBehavior(.basedOnSize)
        .id(engine.currentID)
        .paperScreen()
    }

    @ViewBuilder
    private func question(_ node: QuizNode) -> some View {
        // A vertical ScrollView proposes unlimited height; choose by line width.
        ViewThatFits(in: .horizontal) {
            Text(ContextCopy.string(node.questionKey, locale: locale))
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .fixedSize()

            Text(ContextCopy.string(node.questionKey, locale: locale))
                .font(.title.bold())
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }

        VStack(spacing: 12) {
            ForEach(node.options.indices, id: \.self) { index in
                Button {
                    answer(index)
                } label: {
                    Text(ContextCopy.string(node.options[index].labelKey, locale: locale))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(PaperTheme.onAccent)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("option.\(index)")
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            HStack {
                Button(action: home) {
                    Label(ContextCopy.string("ui.quiz.home", locale: locale), systemImage: "house")
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier("quiz.back")
                Spacer()
                Button(action: previous) {
                    Label(ContextCopy.string("ui.quiz.previous", locale: locale), systemImage: "chevron.left")
                        .frame(minHeight: 44)
                }
                .disabled(!engine.canGoBack)
                .accessibilityIdentifier("quiz.previous")
            }
            .font(.subheadline.weight(.medium))
            .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 4) {
                Text(ContextCopy.string(context.titleKey, locale: locale))
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(stepText)
                    .font(.caption)
                    .foregroundStyle(PaperTheme.muted)
                    .accessibilityIdentifier("quiz.contextStep")
                if let count = engine.answeredCount {
                    Text(
                        ContextCopy.string("ui.quiz.answered", locale: locale)
                            .replacingOccurrences(of: "%@", with: count.formatted(.number.locale(locale)))
                    )
                    .font(.subheadline.monospacedDigit())
                    .accessibilityIdentifier("quiz.answered")
                }
            }
            .frame(maxWidth: .infinity)

        }
    }

    private var stepText: String {
        if let step {
            return ContextCopy.step(step, locale: locale)
        }
        return ContextCopy.string("ui.context.retake", locale: locale)
    }
}

#Preview("en") {
    QuizView(
        engine: try! QuizEngine(tree: QuizTree.load()),
        context: .present,
        step: 1,
        home: {},
        previous: {},
        answer: { _ in }
    )
    .environment(\.locale, Locale(identifier: "en"))
}

#Preview("zh-Hant") {
    QuizView(
        engine: try! QuizEngine(tree: QuizTree.load()),
        context: .present,
        step: 1,
        home: {},
        previous: {},
        answer: { _ in }
    )
    .environment(\.locale, Locale(identifier: "zh-Hant"))
}
