import SwiftUI
import FastMBTICore

struct QuizView: View {
    let engine: QuizEngine
    let context: Context
    let step: Int?
    let back: () -> Void
    let answer: (Int) -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 24) {
            header

            if let node = engine.currentNode {
                ViewThatFits {
                    Text(ContextCopy.string(node.questionKey, locale: locale))
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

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
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("option.\(index)")
                    }
                }
            }
        }
        .padding(.horizontal)
        .padding(.bottom)
        .padding(.top, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 8) {
            Button(action: back) {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(ContextCopy.string("ui.context.back", locale: locale))
            .accessibilityIdentifier("quiz.back")

            VStack(spacing: 4) {
                Text(ContextCopy.string(context.titleKey, locale: locale))
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(stepText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("quiz.contextStep")
            }
            .frame(maxWidth: .infinity)

            Color.clear
                .frame(width: 44, height: 44)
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
        back: {},
        answer: { _ in }
    )
    .environment(\.locale, Locale(identifier: "en"))
}

#Preview("zh-Hant") {
    QuizView(
        engine: try! QuizEngine(tree: QuizTree.load()),
        context: .present,
        step: 1,
        back: {},
        answer: { _ in }
    )
    .environment(\.locale, Locale(identifier: "zh-Hant"))
}
