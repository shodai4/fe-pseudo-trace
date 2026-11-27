import Foundation

/// クイズで問う対象。
public enum Probe: Equatable {
    case value(String)
    case array(String)
    case count(String)
    case element(String, Int)

    public func text(in step: TraceStep) -> String? {
        switch self {
        case .value(let name):
            return step.value(of: name)?.quoted
        case .array(let name):
            return step.value(of: name)?.display
        case .count(let name):
            guard let elements = step.value(of: name)?.arrayElements else { return nil }
            return String(elements.count)
        case .element(let name, let index):
            guard let elements = step.value(of: name)?.arrayElements,
                  index >= 1, index <= elements.count else { return nil }
            return elements[index - 1].quoted
        }
    }
}

/// 実行の途中に差し込む確認クイズ。
///
/// 正解は書かない。指定の行に来たときの実際の値をそのまま正解にするので、
/// 問題データと実行結果がずれようがない（ずれたらテストが落ちる）。
public struct QuizSpec: Identifiable, Equatable {
    public var id: String
    /// この行に来たときに出す。
    public var atLine: Int
    /// その行に来た何回目か（1 から）。
    public var occurrence: Int
    public var question: String
    public var probe: Probe
    public var distractors: [String]
    public var explanation: String

    public init(
        id: String,
        atLine: Int,
        occurrence: Int = 1,
        question: String,
        probe: Probe,
        distractors: [String],
        explanation: String
    ) {
        self.id = id
        self.atLine = atLine
        self.occurrence = occurrence
        self.question = question
        self.probe = probe
        self.distractors = distractors
        self.explanation = explanation
    }
}

/// 実行の記録と結び付いたクイズ。
public struct RuntimeQuiz: Identifiable, Equatable {
    public var id: String
    public var spec: QuizSpec
    /// このステップに来たときに出題する。
    public var stepIndex: Int
    public var correctText: String
    public var options: [String]

    public init(id: String, spec: QuizSpec, stepIndex: Int, correctText: String, options: [String]) {
        self.id = id
        self.spec = spec
        self.stepIndex = stepIndex
        self.correctText = correctText
        self.options = options
    }

    public func isCorrect(_ option: String) -> Bool {
        option == correctText
    }
}

/// クイズの選択肢。正解を先頭に、紛らわしい値を混ぜ、id から決まる順に並べ替える。
public enum QuizBuilder {
    public static func build(spec: QuizSpec, stepIndex: Int, correct: String) -> RuntimeQuiz {
        var options: [String] = [correct]
        for candidate in spec.distractors where !options.contains(candidate) {
            options.append(candidate)
            if options.count == 4 { break }
        }
        let key = spec.id.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        if options.count > 1 {
            let shift = key % options.count
            options = Array(options[shift...] + options[..<shift])
        }
        return RuntimeQuiz(id: spec.id, spec: spec, stepIndex: stepIndex, correctText: correct, options: options)
    }
}

/// 解答の検算に使う期待値。テストが実際の実行結果と突き合わせる。
public enum Expectation: Equatable {
    case int(String, Int)
    case text(String, String)
    case element(String, Int, Int)
    case arrayOfInts(String, [Int])
    case sortedAscending(String)
    /// 関数を別の引数で呼んだときの戻り値（問題コードの外で確かめる）。
    case callResult(String, [Int], Int)
}

public struct Problem: Identifiable, Equatable {
    public var id: String
    public var number: Int
    public var title: String
    public var summary: String
    /// 1（基礎）〜3（応用）。
    public var difficulty: Int
    public var isFree: Bool
    public var tag: String
    public var source: String
    public var structures: [StructureSpec]
    public var quizzes: [QuizSpec]
    public var explanation: String
    /// 変数ウォッチに固定で出したい変数（宣言順の補助）。
    public var watchNames: [String]
    public var expectations: [Expectation]

    public init(
        id: String,
        number: Int,
        title: String,
        summary: String,
        difficulty: Int,
        isFree: Bool,
        tag: String,
        source: String,
        structures: [StructureSpec],
        quizzes: [QuizSpec],
        explanation: String,
        watchNames: [String],
        expectations: [Expectation]
    ) {
        self.id = id
        self.number = number
        self.title = title
        self.summary = summary
        self.difficulty = difficulty
        self.isFree = isFree
        self.tag = tag
        self.source = source
        self.structures = structures
        self.quizzes = quizzes
        self.explanation = explanation
        self.watchNames = watchNames
        self.expectations = expectations
    }

    public var codeLines: [String] {
        source.components(separatedBy: "\n")
    }

    /// 難易度の点（●○）。
    public var difficultyMark: String {
        String(repeating: "●", count: max(1, min(3, difficulty))) + String(repeating: "○", count: max(0, 3 - min(3, difficulty)))
    }
}

/// 問題を 1 つ実行して、ステップとクイズをそろえたもの。
public struct ProblemSession {
    public let problem: Problem
    public let trace: Trace
    public let quizzes: [RuntimeQuiz]
    public let quizErrors: [String]

    public init(problem: Problem) throws {
        self.problem = problem
        let trace = try Interpreter.trace(source: problem.source)
        self.trace = trace
        var built: [RuntimeQuiz] = []
        var errors: [String] = []
        for spec in problem.quizzes {
            guard let stepIndex = trace.stepIndex(line: spec.atLine, occurrence: spec.occurrence) else {
                errors.append("\(spec.id): \(spec.atLine) 行目（\(spec.occurrence) 回目）に到達しない")
                continue
            }
            guard let correct = spec.probe.text(in: trace.steps[stepIndex]) else {
                errors.append("\(spec.id): 問う値が取れない")
                continue
            }
            let quiz = QuizBuilder.build(spec: spec, stepIndex: stepIndex, correct: correct)
            if quiz.options.count < 2 {
                errors.append("\(spec.id): 選択肢が 1 つしかない")
            }
            built.append(quiz)
        }
        self.quizzes = built
        self.quizErrors = errors
    }

    public func quizzes(at stepIndex: Int) -> [RuntimeQuiz] {
        quizzes.filter { $0.stepIndex == stepIndex }
    }
}

public enum ProblemLibrary {
    public static let all: [Problem] = [
        // 基礎（無料）
        Basics.swap,
        Basics.maximum,
        Basics.linearSearch,
        Basics.prefixSum,
        // 応用（買い切り）
        Sorting.binarySearch,
        Sorting.bubble,
        Sorting.selection,
        Sorting.insertion,
        Sorting.quick,
        Structures.parentheses,
        Structures.rpn,
        Structures.queue,
        Structures.linkedList,
        Structures.treeDFS,
        Structures.treeBFS,
        Recursion.factorial,
        Recursion.euclid
    ]

    public static var free: [Problem] { all.filter(\.isFree) }
    public static var pro: [Problem] { all.filter { !$0.isFree } }

    public static func problem(id: String) -> Problem? {
        all.first { $0.id == id }
    }
}
