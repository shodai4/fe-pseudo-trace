// swift-tools-version:5.9
import PackageDescription

// 擬似言語の解析・実行・図解の計算部分だけを抜き出した Swift Package。
// SwiftUI に依存しないので、macOS / Linux のどちらでも `swift test` で検証できる。
// iOS アプリ本体（project.yml）は同じ Sources/Core を取り込む。
let package = Package(
    name: "FePseudoTraceCore",
    platforms: [.macOS(.v13), .iOS(.v17)],
    products: [
        .library(name: "FePseudoTraceCore", targets: ["FePseudoTraceCore"])
    ],
    targets: [
        .target(
            name: "FePseudoTraceCore",
            path: "Sources/Core"
        ),
        .testTarget(
            name: "FePseudoTraceCoreTests",
            dependencies: ["FePseudoTraceCore"],
            path: "Tests/CoreTests"
        )
    ]
)
