import XCTest
@testable import FePseudoTraceCore

/// 画面の「進む・戻る・クイズ」の流れ。
final class PlayerTests: XCTestCase {
    private func player(_ id: String) throws -> Player {
        try Player(problem: try XCTUnwrap(ProblemLibrary.problem(id: id)))
    }

    func testForwardWalksToTheEnd() throws {
        var player = try player("swap")
        var quizCount = 0
        var guardCount = 0
        while !player.isFinished && guardCount < 200 {
            guardCount += 1
            let outcome = player.forward()
            if outcome.quiz != nil { quizCount += 1 }
        }
        XCTAssertTrue(player.isFinished)
        XCTAssertEqual(player.index, player.steps.count - 1)
        XCTAssertGreaterThan(quizCount, 0)
        XCTAssertEqual(guardCount, player.steps.count - 1)
    }

    func testQuizAppearsOnceAtItsStep() throws {
        var player = try player("swap")
        let quiz = try XCTUnwrap(player.session.quizzes.first)
        var shown: [String] = []
        // クイズの位置まで進め、進んだ先で出るクイズを集める
        while player.index < quiz.stepIndex {
            if let offered = player.forward().quiz {
                shown.append(offered.id)
            }
        }
        XCTAssertTrue(shown.contains(quiz.id))
        XCTAssertEqual(player.pendingQuiz?.id, quiz.id)
    }

    func testAnsweringKeepsQuizFromReappearing() throws {
        var player = try player("swap")
        let quiz = try XCTUnwrap(player.session.quizzes.first)
        while player.index < quiz.stepIndex {
            _ = player.forward()
        }
        XCTAssertEqual(player.pendingQuiz?.id, quiz.id)
        XCTAssertTrue(player.answer(quiz, option: quiz.correctText))
        XCTAssertEqual(player.correctCount, 1)
        XCTAssertEqual(player.answeredCount, 1)
        XCTAssertNil(player.pendingQuiz)
        // 戻ってきても、答え済みなら出ない
        player.back()
        player.forward()
        XCTAssertNil(player.pendingQuiz)
    }

    func testWrongAnswerIsRecorded() throws {
        var player = try player("swap")
        let quiz = try XCTUnwrap(player.session.quizzes.first)
        let wrong = try XCTUnwrap(quiz.options.first { $0 != quiz.correctText })
        XCTAssertFalse(player.answer(quiz, option: wrong))
        XCTAssertEqual(player.correctCount, 0)
        XCTAssertEqual(player.answeredCount, 1)
        // 二度目は受け付けない
        XCTAssertFalse(player.answer(quiz, option: quiz.correctText))
        XCTAssertEqual(player.answeredCount, 1)
    }

    func testSkippingKeepsQuizQuiet() throws {
        var player = try player("swap")
        let quiz = try XCTUnwrap(player.session.quizzes.first)
        while player.index < quiz.stepIndex {
            _ = player.forward()
        }
        player.skip(quiz)
        XCTAssertNil(player.pendingQuiz)
        player.back()
        player.forward()
        XCTAssertNil(player.pendingQuiz)
    }

    func testRestartKeepsAnswers() throws {
        var player = try player("swap")
        let quiz = try XCTUnwrap(player.session.quizzes.first)
        while player.index < quiz.stepIndex {
            _ = player.forward()
        }
        _ = player.answer(quiz, option: quiz.correctText)
        player.restart()
        XCTAssertEqual(player.index, 0)
        XCTAssertEqual(player.correctCount, 1)
        XCTAssertFalse(player.isFinished)
    }

    func testBackStopsAtZero() throws {
        var player = try player("swap")
        player.back()
        XCTAssertEqual(player.index, 0)
        _ = player.forward()
        _ = player.forward()
        player.back()
        XCTAssertEqual(player.index, 1)
    }

    func testProgressAndStepAccess() throws {
        var player = try player("swap")
        XCTAssertEqual(player.progressText, "1 / \(player.steps.count)")
        XCTAssertEqual(player.currentStep?.line, 1)
        XCTAssertNil(player.previousStep)
        _ = player.forward()
        XCTAssertEqual(player.previousStep?.line, 1)
    }

    func testEveryQuizIsReachableWhileWalking() throws {
        for problem in ProblemLibrary.all {
            var player = try Player(problem: problem)
            var seen = Set<String>()
            var guardCount = 0
            while guardCount < 500 {
                guardCount += 1
                if let quiz = player.pendingQuiz {
                    seen.insert(quiz.id)
                    _ = player.answer(quiz, option: quiz.correctText)
                }
                if player.isFinished { break }
                _ = player.forward()
            }
            XCTAssertEqual(seen.count, player.session.quizzes.count, problem.id)
            XCTAssertEqual(player.correctCount, player.session.quizzes.count, problem.id)
        }
    }
}
