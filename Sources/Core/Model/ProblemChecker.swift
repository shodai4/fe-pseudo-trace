import Foundation

/// 問題データの自己点検。
///
/// 問題文・コード・期待値・クイズの位置を、実際に実行した結果と突き合わせる。
/// ここが通らなければ、説明と実行が食い違っているということ。
public enum ProblemChecker {
    public static let maxLineWidth = 300.0
    public static let maxLineLength = 48
    public static let minimumQuizCount = 2

    public static func check(_ problem: Problem) -> [String] {
        var issues: [String] = []

        let trace: Trace
        do {
            trace = try Interpreter.trace(source: problem.source, stepLimit: 40000)
        } catch {
            return ["読み込みに失敗: \(error)"]
        }
        if let error = trace.error {
            issues.append("実行エラー: \(error)")
        }
        if !trace.completed && trace.error == nil {
            issues.append("最後まで実行されていない")
        }
        if trace.steps.count < 4 {
            issues.append("ステップが少なすぎる（\(trace.steps.count)）")
        }

        // 期待値
        for expectation in problem.expectations {
            issues += verify(expectation, problem: problem, trace: trace)
        }

        // クイズ
        do {
            let session = try ProblemSession(problem: problem)
            issues += session.quizErrors
            for quiz in session.quizzes {
                let minimum = (quiz.correctText == "true" || quiz.correctText == "false") ? 2 : 3
                if quiz.options.count < minimum {
                    issues.append("\(quiz.id): 選択肢が足りない（\(quiz.options.count)）")
                }
                if Set(quiz.options).count != quiz.options.count {
                    issues.append("\(quiz.id): 選択肢が重複している")
                }
                if !quiz.options.contains(quiz.correctText) {
                    issues.append("\(quiz.id): 正解が選択肢にない")
                }
                if quiz.spec.explanation.count < 10 {
                    issues.append("\(quiz.id): 解説が短い")
                }
                if !(0..<trace.steps.count).contains(quiz.stepIndex) {
                    issues.append("\(quiz.id): 位置が範囲外")
                }
            }
            if problem.quizzes.count < minimumQuizCount {
                issues.append("クイズが \(minimumQuizCount) 問未満")
            }
        } catch {
            issues.append("クイズの組み立てに失敗: \(error)")
        }

        // コード行の幅（1 行が長すぎると、スマホで折り返して読みにくい）
        for (index, line) in problem.codeLines.enumerated() {
            let width = CodeMetrics.width(line)
            if width > maxLineWidth || line.count > maxLineLength {
                issues.append(
                    "\(index + 1) 行目が幅 \(Int(width))pt・\(line.count) 文字で広すぎる: \(line)"
                )
            }
        }

        // 図解の指定が実在するか
        if problem.structures.isEmpty {
            issues.append("図解の指定がない")
        }
        for spec in problem.structures {
            let names = [spec.body, spec.top, spec.front, spec.rear, spec.head, spec.root,
                         spec.values, spec.next, spec.left, spec.right, spec.order].compactMap { $0 }
            for name in names {
                if trace.finalValue(of: name) == nil && trace.steps.first?.value(of: name) == nil {
                    issues.append("図解の変数 \(name) が見つからない")
                }
            }
        }
        return issues
    }

    private static func verify(_ expectation: Expectation, problem: Problem, trace: Trace) -> [String] {
        switch expectation {
        case .int(let name, let expected):
            guard let value = trace.finalValue(of: name)?.intValue else {
                return ["期待値: \(name) が最後に存在しない"]
            }
            return value == expected ? [] : ["期待値: \(name) は \(expected) のはずが \(value)"]

        case .text(let name, let expected):
            guard let value = trace.finalValue(of: name) else {
                return ["期待値: \(name) が最後に存在しない"]
            }
            return value.display == expected ? [] : ["期待値: \(name) は \(expected) のはずが \(value.display)"]

        case .element(let name, let index, let expected):
            guard let elements = trace.finalValue(of: name)?.arrayElements,
                  index >= 1, index <= elements.count else {
                return ["期待値: \(name)[\(index)] が最後に存在しない"]
            }
            let value = elements[index - 1].intValue
            return value == expected ? [] : ["期待値: \(name)[\(index)] は \(expected) のはずが \(value.map(String.init) ?? "nil")"]

        case .arrayOfInts(let name, let expected):
            guard let elements = trace.finalValue(of: name)?.arrayElements else {
                return ["期待値: \(name) が最後に存在しない"]
            }
            let actual = elements.compactMap { $0.intValue }
            return actual == expected ? [] : ["期待値: \(name) は \(expected) のはずが \(actual)"]

        case .sortedAscending(let name):
            guard let elements = trace.finalValue(of: name)?.arrayElements else {
                return ["期待値: \(name) が最後に存在しない"]
            }
            let actual = elements.compactMap { $0.intValue }
            let sorted = actual.sorted()
            return actual == sorted ? [] : ["期待値: \(name) が昇順でない \(actual)"]

        case .callResult(let name, let args, let expected):
            let call = "\(name)(\(args.map(String.init).joined(separator: ", ")))"
            let source = problem.source + "\n整数型: __result ← \(call)"
            guard let trace = try? Interpreter.trace(source: source, stepLimit: 40000) else {
                return ["期待値: \(call) を実行できない"]
            }
            if let error = trace.error {
                return ["期待値: \(call) が失敗（\(error)）"]
            }
            guard let value = trace.finalValue(of: "__result")?.intValue else {
                return ["期待値: \(call) の戻り値がない"]
            }
            return value == expected ? [] : ["期待値: \(call) は \(expected) のはずが \(value)"]
        }
    }

    /// 問題一式の点検。id の重複や、無料・応用の数も見る。
    public static func checkLibrary() -> [String] {
        var issues: [String] = []
        let all = ProblemLibrary.all
        var seen = Set<String>()
        for problem in all {
            if !seen.insert(problem.id).inserted {
                issues.append("id が重複: \(problem.id)")
            }
            for issue in check(problem) {
                issues.append("[\(problem.id)] \(issue)")
            }
        }
        if ProblemLibrary.free.count != 4 {
            issues.append("無料の問題が 4 問でない（\(ProblemLibrary.free.count)）")
        }
        if ProblemLibrary.pro.count < 8 {
            issues.append("応用の問題が 8 問未満（\(ProblemLibrary.pro.count)）")
        }
        if all.count < 12 {
            issues.append("問題が 12 問未満（\(all.count)）")
        }
        let numbers = all.map(\.number).sorted()
        if numbers != Array(1...all.count) {
            issues.append("通し番号が 1 から連続していない: \(numbers)")
        }
        return issues
    }
}
