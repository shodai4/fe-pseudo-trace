import XCTest
@testable import FePseudoTraceCore

/// 問題データそのものの点検。ここが通れば、17 問すべてで
/// 「コード・実行結果・期待値・クイズの正解」が食い違っていない。
final class LibraryTests: XCTestCase {
    func testEveryProblemPassesChecker() {
        for problem in ProblemLibrary.all {
            XCTAssertEqual(ProblemChecker.check(problem), [], "問題 \(problem.number) \(problem.title)")
        }
    }

    func testLibraryComposition() {
        XCTAssertEqual(ProblemChecker.checkLibrary(), [])
        XCTAssertEqual(ProblemLibrary.free.count, 4)
        XCTAssertGreaterThanOrEqual(ProblemLibrary.pro.count, 8)
        XCTAssertGreaterThanOrEqual(ProblemLibrary.all.count, 12)
        XCTAssertEqual(Set(ProblemLibrary.all.map(\.id)).count, ProblemLibrary.all.count)
        XCTAssertEqual(ProblemLibrary.all.map(\.number), Array(1...ProblemLibrary.all.count))
    }

    func testEachProblemHasEnoughQuizzesAndStructures() {
        for problem in ProblemLibrary.all {
            XCTAssertGreaterThanOrEqual(problem.quizzes.count, 2, problem.id)
            XCTAssertFalse(problem.structures.isEmpty, problem.id)
            XCTAssertFalse(problem.explanation.isEmpty, problem.id)
            XCTAssertFalse(problem.summary.isEmpty, problem.id)
        }
    }

    func testCodeIsReadableWithinPhoneWidth() {
        for problem in ProblemLibrary.all {
            for (index, line) in problem.codeLines.enumerated() {
                let width = CodeMetrics.width(line)
                XCTAssertLessThanOrEqual(width, ProblemChecker.maxLineWidth, "\(problem.id) \(index + 1) 行目: \(line)")
            }
        }
    }

    func testQuizzesResolveToRealSteps() {
        for problem in ProblemLibrary.all {
            guard let session = try? ProblemSession(problem: problem) else {
                XCTFail("組み立てられない: \(problem.id)")
                continue
            }
            XCTAssertEqual(session.quizErrors, [], problem.id)
            for quiz in session.quizzes {
                let step = session.trace.steps[quiz.stepIndex]
                XCTAssertEqual(step.line, quiz.spec.atLine, "\(quiz.id)")
                let minimum = (quiz.correctText == "true" || quiz.correctText == "false") ? 2 : 3
                XCTAssertGreaterThanOrEqual(quiz.options.count, minimum, quiz.id)
                XCTAssertLessThanOrEqual(quiz.options.count, 4, quiz.id)
                XCTAssertEqual(Set(quiz.options).count, quiz.options.count, quiz.id)
                XCTAssertTrue(quiz.options.contains(quiz.correctText), quiz.id)
                XCTAssertFalse(quiz.spec.question.isEmpty, quiz.id)
                XCTAssertGreaterThanOrEqual(quiz.spec.explanation.count, 10, quiz.id)
            }
        }
    }

    func testQuizAnswerMatchesStateAtCheckpoint() throws {
        // クイズの正解が、その時点の実際の値と一致していること（作り直しても同じ）。
        for problem in ProblemLibrary.all {
            let session = try ProblemSession(problem: problem)
            for quiz in session.quizzes {
                let step = session.trace.steps[quiz.stepIndex]
                let actual = quiz.spec.probe.text(in: step)
                XCTAssertEqual(actual, quiz.correctText, "\(quiz.id)")
            }
        }
    }

    func testFreeProblemsAreFirstFour() {
        XCTAssertEqual(ProblemLibrary.free.map(\.number), [1, 2, 3, 4])
        XCTAssertTrue(ProblemLibrary.free.allSatisfy { $0.isFree })
        XCTAssertTrue(ProblemLibrary.pro.allSatisfy { !$0.isFree })
    }

    func testKnownAnswers() throws {
        func value(_ id: String, _ name: String) throws -> String? {
            let problem = try XCTUnwrap(ProblemLibrary.problem(id: id))
            return try Interpreter.trace(source: problem.source).finalValue(of: name)?.display
        }
        XCTAssertEqual(try value("quick", "a"), "{2, 3, 4, 7, 9}")
        XCTAssertEqual(try value("tree-dfs", "order"), "{1, 3, 6, 8, 10, 14, 0}")
        XCTAssertEqual(try value("tree-bfs", "order"), "{8, 3, 10, 1, 6, 14, 0}")
        XCTAssertEqual(try value("factorial", "答え"), "120")
        XCTAssertEqual(try value("euclid", "答え"), "6")
        XCTAssertEqual(try value("parentheses", "ok"), "false")
    }

    /// 点検そのものが働くか（わざと壊すと、ちゃんと落ちる）。
    func testCheckerCatchesBrokenData() throws {
        var broken = try XCTUnwrap(ProblemLibrary.problem(id: "bubble"))
        broken.expectations = [.arrayOfInts("a", [8, 5, 3, 1])]
        XCTAssertFalse(ProblemChecker.check(broken).isEmpty)

        var badQuiz = try XCTUnwrap(ProblemLibrary.problem(id: "swap"))
        badQuiz.quizzes = [
            QuizSpec(
                id: "bad",
                atLine: 99,
                question: "届かない行",
                probe: .value("a"),
                distractors: ["x"],
                explanation: "これは届かない位置なので、点検で落ちるはず。"
            )
        ]
        XCTAssertFalse(ProblemChecker.check(badQuiz).isEmpty)

        var longLine = try XCTUnwrap(ProblemLibrary.problem(id: "swap"))
        longLine.source = "整数型の配列: a ← {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13}\n整数型: t"
        XCTAssertFalse(ProblemChecker.check(longLine).isEmpty)
    }
}
