import FePseudoTraceCore
import Foundation
import StoreKit
import SwiftUI

/// 買い切りの Pro。
///
/// - 商品 ID: `com.shodai4.fepseudotrace.pro`（App Store Connect に登録する）
/// - 商品が登録されるまでは購入の導線を出さない。
/// - TestFlight で全問を試せるよう、設定に「Pro プレビュー」を置く。
@MainActor
final class ProStore: ObservableObject {
    static let productID = "com.shodai4.fepseudotrace.pro"
    private static let defaultsKey = "proUnlocked"
    private static let previewKey = "proPreview"

    @Published private(set) var isPro: Bool
    @Published private(set) var product: Product?
    @Published private(set) var message: String?
    @Published private(set) var isPurchasing = false
    @Published var previewEnabled: Bool {
        didSet { UserDefaults.standard.set(previewEnabled, forKey: Self.previewKey) }
    }

    /// 応用問題と全解説が開いているか。
    var unlocked: Bool { isPro || previewEnabled }

    init() {
        isPro = UserDefaults.standard.bool(forKey: Self.defaultsKey)
        previewEnabled = UserDefaults.standard.bool(forKey: Self.previewKey)
    }

    /// 権利の確認と商品情報の取得。起動時に 1 回呼ぶ。
    func load() async {
        await refreshEntitlements()
        product = try? await Product.products(for: [Self.productID]).first
    }

    /// 商品が登録されていて、まだ買っていないときだけ購入の導線を出す。
    var canPurchase: Bool { product != nil && !isPro }

    var displayPrice: String? { product?.displayPrice }

    func purchase() async {
        guard let product, !isPurchasing else { return }
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    setPro(true)
                    message = nil
                } else {
                    message = "購入を確認できませんでした。"
                }
            case .userCancelled:
                message = nil
            case .pending:
                message = "購入の承認待ちです。"
            @unknown default:
                message = nil
            }
        } catch {
            message = "購入できませんでした。時間をおいてお試しください。"
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    private func refreshEntitlements() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        setPro(unlocked)
    }

    private func setPro(_ value: Bool) {
        isPro = value
        UserDefaults.standard.set(value, forKey: Self.defaultsKey)
    }
}

/// 解いた問題とクイズの成績。端末の中だけに残す。
@MainActor
final class ProgressStore: ObservableObject {
    private static let solvedKey = "solvedProblems"
    private static let askedKey = "quizAsked"
    private static let correctKey = "quizCorrect"

    @Published private(set) var solved: Set<String>
    @Published private(set) var quizAsked: Int
    @Published private(set) var quizCorrect: Int

    init() {
        solved = Set(UserDefaults.standard.stringArray(forKey: Self.solvedKey) ?? [])
        quizAsked = UserDefaults.standard.integer(forKey: Self.askedKey)
        quizCorrect = UserDefaults.standard.integer(forKey: Self.correctKey)
    }

    var solvedCount: Int { solved.count }

    func markSolved(_ id: String) {
        guard !solved.contains(id) else { return }
        solved.insert(id)
        UserDefaults.standard.set(Array(solved), forKey: Self.solvedKey)
    }

    func recordQuiz(correct: Bool) {
        quizAsked += 1
        if correct { quizCorrect += 1 }
        UserDefaults.standard.set(quizAsked, forKey: Self.askedKey)
        UserDefaults.standard.set(quizCorrect, forKey: Self.correctKey)
    }

    func reset() {
        solved = []
        quizAsked = 0
        quizCorrect = 0
        UserDefaults.standard.removeObject(forKey: Self.solvedKey)
        UserDefaults.standard.removeObject(forKey: Self.askedKey)
        UserDefaults.standard.removeObject(forKey: Self.correctKey)
    }
}
