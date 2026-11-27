# 科目Bトレース（fe-pseudo-trace）

基本情報技術者試験 科目 B の擬似言語を、1 行ずつ実行して確かめる iOS アプリ。
コードの行と、変数・配列・スタック・キュー・連結リスト・二分木・再帰呼び出しの図を、
1 画面で同時に見ながらトレースできる。

- Bundle ID: `com.shodai4.fepseudotrace`
- 表示名: 科目Bトレース
- App 内課金: `com.shodai4.fepseudotrace.pro`（買い切り・応用 13 問と全解説）
- 対応: iPhone / iOS 17.0 以上 / 縦向き

## 構成

```
Sources/Core/            擬似言語の字句解析・構文解析・実行・図解の計算（SwiftUI 非依存）
  Language/              字句（Lexer）・構文（Parser）・値（Value）
  Engine/                ステップ実行（Machine）・記録（Trace）
  Model/                 問題・クイズ・図解モデル・自己点検・プレイヤー
  Problems/              17 問（基礎 4・応用 13）
Sources/App/             SwiftUI（一覧・演習・図解・クイズ・設定）
Tests/CoreTests/         エンジン／問題データ／図解／プレイヤーのテスト
Resources/               Info.plist・プライバシー申告・AppIcon・StoreKit 設定
docs/                    GitHub Pages（紹介・プライバシー・サポート・規約・提出用メタデータ）
scripts/                 TestFlight 配信・アイコン生成・構文点検
```

`Sources/Core` は Swift Package（`Package.swift`）としてもビルドでき、Xcode が無い環境でも
`swift test` で中身を検証できる。iOS アプリ側は XcodeGen（`project.yml`）で
`FePseudoTraceCore.framework` とアプリの 2 ターゲットを生成する。

## ビルド

```bash
brew install xcodegen
xcodegen generate
open FePseudoTrace.xcodeproj
```

Xcode でスキーム `FePseudoTrace` を選び、実機または Simulator で実行する。
`Resources/FePseudoTrace.storekit` をスキームの StoreKit Configuration に設定すると、
購入の流れを Xcode 上で試せる。TestFlight では設定の「Pro プレビュー」で全問が開く。

## テスト

```bash
swift test                 # Linux でも動く（Core のみ）
python3 scripts/check-syntax.py   # Swift の構文点検（tree-sitter）
```

テストが見ているもの:

- 実行機: 演算子の優先順位、1 始まりの添字、if/while/for、関数、配列の参照渡し、再帰のフレーム、スナップショットの不変性、無限ループの停止
- 問題データ: 全 17 問の実行が最後まで通り、期待値（並び・最大値・探索結果・再帰の戻り値）と一致する
- クイズ: 位置が実在し、正解がその時点の実際の値と一致し、選択肢が重複しない
- 図解: 添字・スタックの積み下ろし・キューの先頭と末尾・連結リストの並び・木の通りがけ順の位置・再帰の段数
- プレイヤー: 進む・戻る・クイズの一度だけ表示・答え済みの扱い・完走時の通知
- レイアウト: コード各行の推定幅が 300pt 以下（スマホで折り返さない）

## 擬似言語の記法

問題コードは IPA 科目 B の表記に合わせている。使える範囲は `docs/index.html` ではなく
アプリ内の「この擬似言語の記法」にまとめてある。要点だけ:

```
整数型: n ← 5
整数型の配列: a ← {4, 1, 7}
if (a[1] > a[2]) … elseif … else … endif
while (i ≦ n) … endwhile
for (i を 1 から n まで 1 ずつ増やす) … endfor
○整数型: f(整数型: x) … return x … endfunction
```

紙面では字下げで示される関数の終わりだけ、`endfunction` と書く。
式は `+ - × ÷ mod`、比較は `= ≠ < > ≦ ≧`、論理は `and or not`。

## 問題を足すとき

1. `Sources/Core/Problems/` に `Problem` を書く（コードは上の記法、1 行 300pt 以内）。
2. `ProblemLibrary.all` に加え、通し番号を振る。
3. クイズは `atLine`（その行に来たとき）と `occurrence`（何回目か）で位置を決める。
   正解は書かない。その時点の実際の値を `Probe`（`.value` / `.element` / `.array` / `.count`）で指す。
4. `swift test` を回す。`ProblemChecker` が、到達しないクイズ・食い違う期待値・広すぎる行を見つける。

問題・コード・解説はすべて書き下ろしのオリジナル。IPA の過去問や公開サンプル問題の文面は使わない。

## 配信

`.github/workflows/ios-build.yml` が test → build → testflight の順に動く。
TestFlight には `scripts/ci-testflight.sh` が、App Store Connect API キーで署名・書き出し・アップロードする。
必要な Secrets は `APP_STORE_CONNECT_KEY_ID` / `APP_STORE_CONNECT_ISSUER_ID` /
`APP_STORE_CONNECT_PRIVATE_KEY`（p8 の中身）/ `APPLE_TEAM_ID`。
