import Foundation

/// 1 問を進める手順。SwiftUI を知らないので、テストで全部確かめられる。
public struct Player {
    public let problem: Problem
    public let session: ProblemSession

    public private(set) var index = 0
    public private(set) var answered: [String: Bool] = [:]
    public private(set) var skipped: Set<String> = []

    public init(problem: Problem, session: ProblemSession) {
        self.problem = problem
        self.session = session
    }

    public init(problem: Problem) throws {
        self.problem = problem
        self.session = try ProblemSession(problem: problem)
    }

    public struct Outcome {
        public var quiz: RuntimeQuiz?
        public var finished: Bool

        public init(quiz: RuntimeQuiz? = nil, finished: Bool = false) {
            self.quiz = quiz
            self.finished = finished
        }
    }

    public var steps: [TraceStep] { session.trace.steps }

    public var currentStep: TraceStep? {
        guard index >= 0, index < steps.count else { return nil }
        return steps[index]
    }

    public var previousStep: TraceStep? {
        guard index > 0, index - 1 < steps.count else { return nil }
        return steps[index - 1]
    }

    public var isFinished: Bool { currentStep?.isFinished ?? false }

    public var isAtEnd: Bool { index >= steps.count - 1 }

    public var progressText: String {
        guard !steps.isEmpty else { return "" }
        return "\(index + 1) / \(steps.count)"
    }

    public var answeredCount: Int { answered.count }
    public var correctCount: Int { answered.values.filter { $0 }.count }

    /// いまの位置にある、まだ答えていないクイズ。
    public var pendingQuiz: RuntimeQuiz? {
        guard index < steps.count else { return nil }
        return session.quizzes(at: index).first {
            answered[$0.id] == nil && !skipped.contains($0.id)
        }
    }

    /// 1 行進める。クイズがあれば返す。
    @discardableResult
    public mutating func forward() -> Outcome {
        guard !isAtEnd else {
            return Outcome(quiz: nil, finished: isFinished)
        }
        index += 1
        let quiz = pendingQuiz
        return Outcome(quiz: quiz, finished: isFinished)
    }

    public mutating func back() {
        guard index > 0 else { return }
        index -= 1
    }

    public mutating func restart() {
        index = 0
    }

    public mutating func jump(to newIndex: Int) {
        guard newIndex >= 0, newIndex < steps.count else { return }
        index = newIndex
    }

    @discardableResult
    public mutating func answer(_ quiz: RuntimeQuiz, option: String) -> Bool {
        if let existing = answered[quiz.id] { return existing }
        let correct = quiz.isCorrect(option)
        answered[quiz.id] = correct
        return correct
    }

    /// 答えずに閉じたとき。同じ位置で繰り返し出さない。
    public mutating func skip(_ quiz: RuntimeQuiz) {
        if answered[quiz.id] == nil {
            skipped.insert(quiz.id)
        }
    }

    /// もう一度解くとき（記録は消すが、解いた位置だけ戻す）。
    public mutating func rewind() {
        restart()
    }
}
