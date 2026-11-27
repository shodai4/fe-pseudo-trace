import FePseudoTraceCore
import SwiftUI
import UIKit

/// 演習の画面。コード・図解・変数を 1 画面に収め、下の帯で 1 行ずつ進める。
@MainActor
struct TraceView: View {
    let problem: Problem

    @EnvironmentObject private var pro: ProStore
    @EnvironmentObject private var progress: ProgressStore
    @StateObject private var model = TraceModel()
    @AppStorage("codeFontSize") private var codeFontSize: Double = 11.5
    @State private var showSettings = false

    private var unlocked: Bool { problem.isFree || pro.unlocked }

    var body: some View {
        Group {
            if !unlocked {
                ProLockedView(problem: problem)
            } else if let session = model.session {
                content(session)
            } else if let error = model.error {
                VStack(spacing: 10) {
                    Text("コードを読み込めませんでした")
                        .font(Theme.label(13, weight: .medium))
                        .foregroundStyle(Theme.ink)
                    Text(error)
                        .font(Theme.mono(10))
                        .foregroundStyle(Theme.inkSoft)
                        .multilineTextAlignment(.center)
                }
                .padding(30)
            } else {
                ProgressView()
                    .tint(Theme.accent)
            }
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.inkSoft)
                }
                .accessibilityLabel("設定")
            }
        }
        .task {
            model.onSolved = { id in progress.markSolved(id) }
            model.onQuizAnswered = { correct in progress.recordQuiz(correct: correct) }
            model.load(problem)
        }
        .onDisappear {
            model.stopPlay()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .sheet(item: $model.activeQuiz) { quiz in
            QuizSheet(model: model, quiz: quiz)
        }
    }

    // MARK: - 本体

    private func content(_ session: ProblemSession) -> some View {
        let steps = session.trace.steps
        let step = steps[min(model.index, steps.count - 1)]
        let previous = model.previousStep

        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                titleBlock(step)
                codeBlock(step)
                structureSection(step: step, previous: previous)
                watchSection(step)
                if model.isFinished {
                    finishBlock()
                }
                Color.clear.frame(height: 2)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 8)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ControlBar(model: model, total: steps.count)
        }
    }

    private func titleBlock(_ step: TraceStep) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(String(format: "%02d", problem.number))
                    .font(Theme.mono(10))
                    .foregroundStyle(Theme.inkFaint)
                Text(problem.title)
                    .font(Theme.label(17, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 4)
                Text(problem.difficultyMark)
                    .font(Theme.mono(7))
                    .tracking(1)
                    .foregroundStyle(Theme.inkFaint)
            }
            Text(problem.summary)
                .font(Theme.label(11))
                .foregroundStyle(Theme.inkSoft)
                .lineBreakStrategy(.pushOut)
        }
    }

    private func codeBlock(_ step: TraceStep) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("コード")
                    .font(Theme.mono(9))
                    .tracking(0.8)
                    .foregroundStyle(Theme.inkFaint)
                Spacer()
                if step.line > 0 {
                    Text("\(step.line) 行目")
                        .font(Theme.mono(9))
                        .foregroundStyle(Theme.accent)
                } else {
                    Text("終わり")
                        .font(Theme.mono(9))
                        .foregroundStyle(Theme.inkFaint)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 9)
            .padding(.bottom, 7)

            Hairline()

            CodePanel(
                lines: problem.codeLines,
                currentLine: step.line,
                fontSize: codeFontSize
            )
        }
        .background(Theme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Theme.hairline, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func structureSection(step: TraceStep, previous: TraceStep?) -> some View {
        if !problem.structures.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(problem.structures.count > 1 ? "図解" : problem.structures[0].title)
                        .font(Theme.mono(9))
                        .tracking(0.8)
                        .foregroundStyle(Theme.inkFaint)
                    Spacer()
                    if problem.structures.count > 1 {
                        Picker("図解", selection: $structureTab) {
                            ForEach(Array(problem.structures.enumerated()), id: \.offset) { pair in
                                Text(pair.element.title).tag(pair.offset)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 190)
                    }
                }
                .padding(.bottom, 7)

                StructurePanel(
                    spec: problem.structures[min(structureTab, problem.structures.count - 1)],
                    step: step,
                    previous: previous
                )
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Theme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Theme.hairline, lineWidth: 1)
            )
        }
    }

    private func watchSection(_ step: TraceStep) -> some View {
        WatchPanel(
            values: orderedWatch(step),
            changed: step.changed,
            stepID: step.id
        )
    }

    /// 問題ごとに決めた順で並べ、その後ろに残りを足す。
    private func orderedWatch(_ step: TraceStep) -> [NamedValue] {
        let all = step.watchList
        var result: [NamedValue] = []
        var used = Set<String>()
        for name in problem.watchNames {
            if let found = all.first(where: { $0.name == name }) {
                result.append(found)
                used.insert(name)
            }
        }
        for item in all where !used.contains(item.name) {
            result.append(item)
        }
        return result
    }

    private func finishBlock() -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionMark(text: "解説")
            Text(problem.explanation)
                .font(Theme.label(12))
                .foregroundStyle(Theme.ink.opacity(0.88))
                .lineSpacing(5)
                .lineBreakStrategy(.pushOut)
            HStack(spacing: 10) {
                Text("確認クイズ")
                    .font(Theme.mono(9))
                    .foregroundStyle(Theme.inkFaint)
                Text("\(model.correctCount) / \(model.answeredCount) 正解")
                    .font(Theme.mono(10))
                    .foregroundStyle(model.correctCount == model.answeredCount ? Theme.accent : Theme.inkSoft)
                Spacer()
            }
            .padding(.top, 2)
        }
        .padding(.top, 4)
    }

    @State private var structureTab = 0
}

/// 下の帯。戻る・進む・再生と速さ。
@MainActor
struct ControlBar: View {
    @ObservedObject var model: TraceModel
    let total: Int

    var body: some View {
        VStack(spacing: 0) {
            Hairline()
            VStack(spacing: 0) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Theme.hairline)
                        Rectangle()
                            .fill(Theme.accent.opacity(0.55))
                            .frame(width: max(0, geo.size.width * ratio))
                    }
                }
                .frame(height: 1.5)

                HStack(spacing: 0) {
                    iconButton("backward.end.fill") { model.restart() }
                        .disabled(model.index == 0)

                    iconButton("chevron.left") { model.back() }
                        .disabled(model.index == 0)

                    Button {
                        model.togglePlay()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Theme.accent)
                                .frame(width: 46, height: 46)
                            Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.paper)
                                .offset(x: model.isPlaying ? 0 : 1.5)
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 18)
                    .accessibilityLabel(model.isPlaying ? "一時停止" : "自動再生")

                    iconButton("chevron.right") { model.forward() }
                        .disabled(model.index >= total - 1)

                    Text(model.progressText)
                        .font(Theme.mono(9))
                        .foregroundStyle(Theme.inkFaint)
                        .frame(maxWidth: .infinity, alignment: .trailing)

                    Menu {
                        ForEach([0.25, 0.5, 0.7, 1.1, 1.6], id: \.self) { value in
                            Button {
                                model.speed = value
                            } label: {
                                HStack {
                                    Text(String(format: "%.2f 秒", value))
                                    if abs(model.speed - value) < 0.001 {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        Text(String(format: "%.2f×", model.speed))
                            .font(Theme.mono(9))
                            .foregroundStyle(Theme.inkSoft)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(Theme.hairline, lineWidth: 1)
                            )
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
            .background(Theme.panel)
        }
    }

    private var ratio: Double {
        guard total > 1 else { return 0 }
        return Double(model.index) / Double(total - 1)
    }

    private func iconButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14))
                .foregroundStyle(Theme.inkSoft)
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// 応用問題が閉じているときの画面。
@MainActor
struct ProLockedView: View {
    let problem: Problem

    @EnvironmentObject private var pro: ProStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(String(format: "%02d", problem.number))
                    .font(Theme.mono(10))
                    .foregroundStyle(Theme.inkFaint)
                Text(problem.title)
                    .font(Theme.serif(26))
                    .foregroundStyle(Theme.ink)
                Text(problem.summary)
                    .font(Theme.label(12))
                    .foregroundStyle(Theme.inkSoft)
                    .lineSpacing(4)
                    .lineBreakStrategy(.pushOut)

                Hairline().padding(.vertical, 6)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Pro で開くもの")
                        .font(Theme.mono(9))
                        .tracking(0.8)
                        .foregroundStyle(Theme.inkFaint)
                    bullet("応用 \(ProblemLibrary.pro.count) 問のステップ実行と図解")
                    bullet("すべての問題の解説")
                    bullet("広告なし")
                }

                if pro.canPurchase {
                    Button {
                        Task { await pro.purchase() }
                    } label: {
                        HStack {
                            Text("Pro を買う")
                                .font(Theme.label(13, weight: .medium))
                            Spacer()
                            if let price = pro.displayPrice {
                                Text(price)
                                    .font(Theme.mono(12))
                            }
                        }
                        .foregroundStyle(Theme.paper)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .background(Theme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(pro.isPurchasing)
                } else if pro.isPro {
                    Text("購入済みです。")
                        .font(Theme.label(12))
                        .foregroundStyle(Theme.accent)
                } else {
                    Text("いまは商品情報を取得できません。通信のあと、もう一度お試しください。")
                        .font(Theme.label(11))
                        .foregroundStyle(Theme.inkSoft)
                        .lineSpacing(4)
                        .lineBreakStrategy(.pushOut)
                }

                Button("購入を復元") {
                    Task { await pro.restore() }
                }
                .font(Theme.label(11))
                .foregroundStyle(Theme.accent)

                if let message = pro.message {
                    Text(message)
                        .font(Theme.label(11))
                        .foregroundStyle(Theme.inkSoft)
                }

                Text("TestFlight で試すときは、設定の「Pro プレビュー」を入れれば全問が開きます。")
                    .font(Theme.label(10))
                    .foregroundStyle(Theme.inkFaint)
                    .lineSpacing(4)
                    .lineBreakStrategy(.pushOut)
                    .padding(.top, 6)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.paper.ignoresSafeArea())
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Rectangle()
                .fill(Theme.accent)
                .frame(width: 3, height: 3)
                .padding(.top, 6)
            Text(text)
                .font(Theme.label(11))
                .foregroundStyle(Theme.ink.opacity(0.85))
                .lineBreakStrategy(.pushOut)
        }
    }
}
