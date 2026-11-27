import FePseudoTraceCore
import SwiftUI
import UIKit

/// 問題の一覧。基礎 4 問は無料、応用は買い切りで開く。
@MainActor
struct ProblemListView: View {
    @EnvironmentObject private var pro: ProStore
    @EnvironmentObject private var progress: ProgressStore

    @State private var showSettings = false
    @State private var showNotation = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    section(title: "基礎", caption: "4 問・無料", problems: ProblemLibrary.free)
                    section(title: "応用", caption: "\(ProblemLibrary.pro.count) 問・Pro", problems: ProblemLibrary.pro)
                    footer
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(Theme.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: String.self) { id in
                if let problem = ProblemLibrary.problem(id: id) {
                    TraceView(problem: problem)
                } else {
                    Text("問題が見つかりません")
                        .font(Theme.label(12))
                        .foregroundStyle(Theme.inkSoft)
                }
            }
            .safeAreaInset(edge: .bottom) {
                AdStrip()
            }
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
        }
        .tint(Theme.accent)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showNotation) {
            NotationSheet()
        }
    }

    // MARK: - 見出し

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("科目Bトレース")
                .font(Theme.serif(30, weight: .regular))
                .foregroundStyle(Theme.ink)

            Text("擬似言語を、1 行ずつ。")
                .font(Theme.label(12))
                .foregroundStyle(Theme.inkSoft)

            HStack(spacing: 0) {
                stat(value: "\(progress.solvedCount)", unit: " / \(ProblemLibrary.all.count) 問",
                     label: "解いた")
                Rectangle()
                    .fill(Theme.hairline)
                    .frame(width: 1, height: 26)
                    .padding(.horizontal, 16)
                stat(value: "\(progress.quizCorrect)", unit: " / \(progress.quizAsked)",
                     label: "クイズ正解")
                Spacer(minLength: 0)
            }
            .padding(.top, 4)

            Text("基本情報技術者・科目 B の擬似言語を、行ごとに実行して確かめる。")
                .font(Theme.label(11))
                .foregroundStyle(Theme.inkFaint)
                .lineSpacing(3)
                .lineBreakStrategy(.pushOut)
                .padding(.top, 2)
        }
        .padding(.top, 12)
        .padding(.bottom, 22)
    }

    private func stat(value: String, unit: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(Theme.mono(17, weight: .medium))
                    .foregroundStyle(Theme.ink)
                Text(unit)
                    .font(Theme.mono(10))
                    .foregroundStyle(Theme.inkFaint)
            }
            Text(label)
                .font(Theme.label(9))
                .foregroundStyle(Theme.inkFaint)
        }
    }

    // MARK: - 節

    private func section(title: String, caption: String, problems: [Problem]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(Theme.mono(9))
                    .tracking(1.2)
                    .foregroundStyle(Theme.inkFaint)
                Spacer()
                Text(caption)
                    .font(Theme.mono(9))
                    .foregroundStyle(Theme.inkFaint)
            }
            .padding(.bottom, 6)

            Hairline()

            VStack(spacing: 0) {
                ForEach(problems) { problem in
                    NavigationLink(value: problem.id) {
                        ProblemRow(
                            problem: problem,
                            isSolved: progress.solved.contains(problem.id),
                            isLocked: !problem.isFree && !pro.unlocked
                        )
                    }
                    .buttonStyle(.plain)
                    if problem.id != problems.last?.id {
                        Hairline().padding(.leading, 30)
                    }
                }
            }
        }
        .padding(.bottom, 26)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Hairline()
            Text("問題とコードは、このアプリのために書き下ろしたオリジナルです。IPA の過去問・公開サンプル問題の文面は使っていません。")
                .font(Theme.label(10))
                .foregroundStyle(Theme.inkFaint)
                .lineSpacing(4)
                .lineBreakStrategy(.pushOut)
            Button {
                showNotation = true
            } label: {
                Text("この擬似言語の記法")
                    .font(Theme.label(11))
                    .foregroundStyle(Theme.accent)
            }
            .padding(.top, 2)
        }
        .padding(.top, 6)
    }
}

/// 一覧の 1 行。
@MainActor
struct ProblemRow: View {
    let problem: Problem
    let isSolved: Bool
    let isLocked: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(String(format: "%02d", problem.number))
                .font(Theme.mono(10))
                .foregroundStyle(Theme.inkFaint)
                .padding(.top, 3)

            VStack(alignment: .leading, spacing: 3) {
                Text(problem.title)
                    .font(Theme.label(14, weight: .medium))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(problem.summary)
                    .font(Theme.label(11))
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)
                    .lineBreakStrategy(.pushOut)
            }

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 5) {
                if isLocked {
                    Image(systemName: "lock")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.inkFaint)
                } else if isSolved {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }
                Text(problem.difficultyMark)
                    .font(Theme.mono(7))
                    .tracking(1)
                    .foregroundStyle(Theme.inkFaint)
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }
}
