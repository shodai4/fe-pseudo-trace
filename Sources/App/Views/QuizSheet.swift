import FePseudoTraceCore
import SwiftUI
import UIKit

/// 途中で出す確認クイズ。正解はその時点の実行結果から作られる。
@MainActor
struct QuizSheet: View {
    @ObservedObject var model: TraceModel
    let quiz: RuntimeQuiz

    @State private var selected: String?

    private var answered: Bool { selected != nil }
    private var isCorrect: Bool { selected == quiz.correctText }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("確認")
                    .font(Theme.mono(9))
                    .tracking(1)
                    .foregroundStyle(Theme.inkFaint)
                Spacer()
                Text("\(quiz.spec.atLine) 行目")
                    .font(Theme.mono(9))
                    .foregroundStyle(Theme.inkFaint)
            }
            .padding(.bottom, 12)

            Text(quiz.spec.question)
                .font(Theme.label(15, weight: .medium))
                .foregroundStyle(Theme.ink)
                .lineSpacing(4)
                .lineBreakStrategy(.pushOut)
                .padding(.bottom, 16)

            VStack(spacing: 8) {
                ForEach(quiz.options, id: \.self) { option in
                    optionButton(option)
                }
            }

            if answered {
                VStack(alignment: .leading, spacing: 6) {
                    Text(isCorrect ? "正解" : "ちがう")
                        .font(Theme.mono(10, weight: .medium))
                        .foregroundStyle(isCorrect ? Theme.correct : Theme.wrong)
                    if !isCorrect {
                        Text("正しくは \(quiz.correctText)。")
                            .font(Theme.label(11))
                            .foregroundStyle(Theme.inkSoft)
                    }
                    Text(quiz.spec.explanation)
                        .font(Theme.label(11))
                        .foregroundStyle(Theme.ink.opacity(0.8))
                        .lineSpacing(4)
                        .lineBreakStrategy(.pushOut)
                }
                .padding(.top, 14)
            }

            Spacer(minLength: 8)

            Button {
                model.dismiss(quiz)
            } label: {
                Text(answered ? "閉じる" : "あとで")
                    .font(Theme.label(12, weight: .medium))
                    .foregroundStyle(Theme.paper)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Theme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(Theme.paper)
        .presentationDetents([.height(answered ? 430 : 340), .medium])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(false)
    }

    private func optionButton(_ option: String) -> some View {
        let isPicked = selected == option
        let showsCorrect = answered && option == quiz.correctText
        let showsWrong = answered && isPicked && !isCorrect

        return Button {
            guard selected == nil else { return }
            selected = option
            model.answer(quiz, option: option)
        } label: {
            HStack(alignment: .top, spacing: 8) {
                Text(option)
                    .font(Theme.mono(12))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                if showsCorrect {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.correct)
                } else if showsWrong {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.wrong)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                showsCorrect ? Theme.correct.opacity(0.12)
                    : (showsWrong ? Theme.wrong.opacity(0.10) : Theme.panelDeep)
            )
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(showsCorrect || showsWrong ? Color.clear : Theme.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(answered)
    }
}
