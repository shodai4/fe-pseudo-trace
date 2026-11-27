import FePseudoTraceCore
import Foundation
import SwiftUI

/// 画面のための状態。進む・戻る・クイズの差し込みは Core の `Player` が持ち、
/// ここは再生のタイマーと表示用の写しだけを持つ。
@MainActor
final class TraceModel: ObservableObject {
    @Published private(set) var session: ProblemSession?
    @Published private(set) var index = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var error: String?
    @Published private(set) var answeredCount = 0
    @Published private(set) var correctCount = 0
    @Published var activeQuiz: RuntimeQuiz?
    @Published var speed: Double {
        didSet { UserDefaults.standard.set(speed, forKey: "playbackSpeed") }
    }

    /// 最後まで進んだとき、クイズに答えたときに知らせる。
    var onSolved: ((String) -> Void)?
    var onQuizAnswered: ((Bool) -> Void)?

    private var player: Player?
    private var problem: Problem?
    private var playTask: Task<Void, Never>?

    init() {
        let stored = UserDefaults.standard.double(forKey: "playbackSpeed")
        speed = stored > 0 ? stored : 0.7
    }

    deinit {
        playTask?.cancel()
    }

    var currentStep: TraceStep? { player?.currentStep }
    var previousStep: TraceStep? { player?.previousStep }
    var isFinished: Bool { player?.isFinished ?? false }
    var progressText: String { player?.progressText ?? "" }
    var stepCount: Int { player?.steps.count ?? 0 }

    // MARK: - 読み込み

    func load(_ problem: Problem) {
        guard self.problem?.id != problem.id || player == nil else { return }
        stopPlay()
        self.problem = problem
        activeQuiz = nil
        do {
            let session = try ProblemSession(problem: problem)
            let player = Player(problem: problem, session: session)
            self.player = player
            self.session = session
            self.index = player.index
            self.answeredCount = player.answeredCount
            self.correctCount = player.correctCount
            self.error = session.trace.error
        } catch {
            self.player = nil
            self.session = nil
            self.error = "コードを読み込めませんでした。\(error)"
        }
    }

    // MARK: - 進む・戻る

    func forward() {
        guard var player = self.player else { return }
        stopPlay()
        let outcome = player.forward()
        self.player = player
        sync()
        if let quiz = outcome.quiz {
            activeQuiz = quiz
        }
        if outcome.finished, let id = problem?.id {
            onSolved?(id)
        }
    }

    func back() {
        guard var player = self.player else { return }
        stopPlay()
        player.back()
        self.player = player
        activeQuiz = nil
        sync()
    }

    func restart() {
        guard var player = self.player else { return }
        stopPlay()
        player.restart()
        self.player = player
        activeQuiz = nil
        sync()
    }

    // MARK: - 再生

    func togglePlay() {
        if isPlaying {
            stopPlay()
        } else {
            startPlay()
        }
    }

    private func startPlay() {
        guard let player, !player.isAtEnd else { return }
        isPlaying = true
        playTask?.cancel()
        playTask = Task { [weak self] in
            while true {
                guard let self, self.isPlaying else { return }
                let interval = self.speed
                try? await Task.sleep(nanoseconds: UInt64(max(0.05, interval) * 1_000_000_000))
                if Task.isCancelled { return }
                guard let current = self.player, !current.isAtEnd else {
                    self.isPlaying = false
                    return
                }
                self.forward()
                if self.activeQuiz != nil || self.isFinished {
                    self.isPlaying = false
                    return
                }
            }
        }
    }

    func stopPlay() {
        isPlaying = false
        playTask?.cancel()
        playTask = nil
    }

    // MARK: - クイズ

    func answer(_ quiz: RuntimeQuiz, option: String) {
        guard var player = self.player else { return }
        let correct = player.answer(quiz, option: option)
        self.player = player
        sync()
        onQuizAnswered?(correct)
    }

    func dismiss(_ quiz: RuntimeQuiz) {
        if var player = self.player {
            player.skip(quiz)
            self.player = player
            sync()
        }
        activeQuiz = nil
    }

    func closeQuiz() {
        activeQuiz = nil
    }

    private func sync() {
        guard let player else { return }
        index = player.index
        answeredCount = player.answeredCount
        correctCount = player.correctCount
    }
}
