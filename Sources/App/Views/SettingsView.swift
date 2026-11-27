import FePseudoTraceCore
import SwiftUI
import UIKit

@MainActor
struct SettingsView: View {
    @EnvironmentObject private var pro: ProStore
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss

    @AppStorage("codeFontSize") private var codeFontSize: Double = 11.5
    @State private var showNotation = false
    @State private var showReset = false

    private var version: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short)（\(build)）"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if pro.isPro {
                        Label("Pro 購入済み", systemImage: "checkmark.seal")
                            .font(Theme.label(12))
                    } else if pro.canPurchase {
                        Button {
                            Task { await pro.purchase() }
                        } label: {
                            HStack {
                                Text("Pro を買う")
                                    .font(Theme.label(13, weight: .medium))
                                Spacer()
                                if let price = pro.displayPrice {
                                    Text(price).font(Theme.mono(12))
                                }
                            }
                        }
                    } else {
                        Text("商品情報を取得できませんでした。通信のあと、もう一度お試しください。")
                            .font(Theme.label(11))
                            .foregroundStyle(Theme.inkSoft)
                    }
                    Button("購入を復元") {
                        Task { await pro.restore() }
                    }
                    .font(Theme.label(12))
                    Toggle("Pro プレビュー", isOn: $pro.previewEnabled)
                        .font(Theme.label(12))
                } header: {
                    Text("Pro")
                } footer: {
                    Text("応用 \(ProblemLibrary.pro.count) 問と、すべての解説が開きます。Pro プレビューは TestFlight で全問を確かめるための切り替えです。")
                        .font(Theme.label(10))
                }

                Section("表示") {
                    Picker("コードの文字", selection: $codeFontSize) {
                        Text("小").tag(10.5)
                        Text("中").tag(11.5)
                        Text("大").tag(13.0)
                    }
                    .pickerStyle(.segmented)
                }

                Section("擬似言語") {
                    Button {
                        showNotation = true
                    } label: {
                        HStack {
                            Text("この擬似言語の記法")
                                .font(Theme.label(12))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.inkFaint)
                        }
                    }
                }

                Section("学習の記録") {
                    LabeledContent("解いた問題") {
                        Text("\(progress.solvedCount) / \(ProblemLibrary.all.count)")
                            .font(Theme.mono(11))
                    }
                    LabeledContent("確認クイズ") {
                        Text("\(progress.quizCorrect) / \(progress.quizAsked) 正解")
                            .font(Theme.mono(11))
                    }
                    Button("記録を消す") {
                        showReset = true
                    }
                    .font(Theme.label(12))
                    .foregroundStyle(Theme.wrong)
                }

                Section {
                    LabeledContent("バージョン") {
                        Text(version).font(Theme.mono(11))
                    }
                    if let privacy = URL(string: "https://shodai4.github.io/fe-pseudo-trace/privacy.html") {
                        Link("プライバシー", destination: privacy)
                            .font(Theme.label(12))
                    }
                    if let support = URL(string: "https://shodai4.github.io/fe-pseudo-trace/support.html") {
                        Link("サポート", destination: support)
                            .font(Theme.label(12))
                    }
                    if let terms = URL(string: "https://shodai4.github.io/fe-pseudo-trace/terms.html") {
                        Link("利用規約", destination: terms)
                            .font(Theme.label(12))
                    }
                } header: {
                    Text("このアプリ")
                } footer: {
                    Text("問題とコードはすべてこのアプリのために書き下ろしたオリジナルです。記録は端末の中だけに残ります。")
                        .font(Theme.label(10))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                        .font(Theme.label(12))
                }
            }
            .sheet(isPresented: $showNotation) {
                NotationSheet()
            }
            .alert("記録を消しますか", isPresented: $showReset) {
                Button("消す", role: .destructive) { progress.reset() }
                Button("やめる", role: .cancel) {}
            } message: {
                Text("解いた問題とクイズの成績が消えます。問題とコードはそのままです。")
            }
            .tint(Theme.accent)
        }
    }
}

/// このアプリで使う擬似言語の記法。IPA 科目 B の表記に合わせている。
@MainActor
struct NotationSheet: View {
    @Environment(\.dismiss) private var dismiss

    private struct NotationRow: Identifiable {
        let id = UUID()
        let title: String
        let example: String
        let note: String
    }

    private var rows: [NotationRow] {
        [
            NotationRow(title: "型と宣言",
                example: "整数型: n ← 3",
                note: "整数型・実数型・文字列型・論理型。複数は「整数型: i, j」と書ける。"),
            NotationRow(title: "配列",
                example: "整数型の配列: a ← {4, 1, 7}",
                note: "添字は 1 から。要素数は「a の要素数」。"),
            NotationRow(title: "代入",
                example: "a[i] ← a[i + 1]",
                note: "右を評価してから左へ入れる。配列は関数へ参照渡し。"),
            NotationRow(title: "条件分岐",
                example: "if (a > b) … elseif … else … endif",
                note: "比較は = ≠ < > ≦ ≧。and・or・not でつなぐ。"),
            NotationRow(title: "繰り返し",
                example: "while (i ≦ n) … endwhile",
                note: "for (i を 1 から n まで 1 ずつ増やす) … endfor も使う。"),
            NotationRow(title: "関数",
                example: "○整数型: f(整数型: x)",
                note: "戻り値の型を書く。終わりは endfunction。return で返す。"),
            NotationRow(title: "演算",
                example: "7 ÷ 2 は 3、7 mod 2 は 1",
                note: "÷ は整数どうしなら切り捨ての割り算。"),
            NotationRow(title: "この画面の操作",
                example: "変数・配列の色は、直前の行で動いた所",
                note: "再生の速さは下の帯の右端。クイズは要所で出る。")
        ]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("問題のコードは、基本情報技術者 科目 B の擬似言語の書き方に合わせています。紙面では字下げで示される関数の終わりだけ、この画面では endfunction と書きます。")
                        .font(Theme.label(11))
                        .foregroundStyle(Theme.inkSoft)
                        .lineSpacing(4)
                        .lineBreakStrategy(.pushOut)

                    ForEach(rows) { row in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(row.title)
                                .font(Theme.mono(9))
                                .tracking(0.8)
                                .foregroundStyle(Theme.inkFaint)
                            Text(row.example)
                                .font(Theme.mono(11))
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 7)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.panelDeep)
                                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                            Text(row.note)
                                .font(Theme.label(11))
                                .foregroundStyle(Theme.ink.opacity(0.78))
                                .lineSpacing(3)
                                .lineBreakStrategy(.pushOut)
                        }
                    }
                }
                .padding(20)
            }
            .background(Theme.paper)
            .navigationTitle("記法")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                        .font(Theme.label(12))
                }
            }
            .tint(Theme.accent)
        }
    }
}
