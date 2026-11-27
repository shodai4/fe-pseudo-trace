import XCTest
@testable import FePseudoTraceCore

/// 擬似言語の実行機の基本動作。
final class EngineTests: XCTestCase {
    private func run(_ source: String) throws -> Trace {
        let trace = try Interpreter.trace(source: source)
        if let error = trace.error {
            XCTFail("実行エラー: \(error)")
        }
        return trace
    }

    func testArithmeticPrecedence() throws {
        let trace = try run("""
        整数型: a ← 2 + 3 × 4
        整数型: b ← (2 + 3) × 4
        整数型: c ← 7 ÷ 2
        整数型: d ← 7 mod 2
        整数型: e ← 7 - 2 - 1
        """)
        XCTAssertEqual(trace.finalValue(of: "a")?.intValue, 14)
        XCTAssertEqual(trace.finalValue(of: "b")?.intValue, 20)
        XCTAssertEqual(trace.finalValue(of: "c")?.intValue, 3)
        XCTAssertEqual(trace.finalValue(of: "d")?.intValue, 1)
        XCTAssertEqual(trace.finalValue(of: "e")?.intValue, 4)
    }

    func testArrayIndexStartsAtOne() throws {
        let trace = try run("""
        整数型の配列: a ← {10, 20, 30}
        整数型: x ← a[1]
        整数型: n ← a の要素数
        """)
        XCTAssertEqual(trace.finalValue(of: "x")?.intValue, 10)
        XCTAssertEqual(trace.finalValue(of: "n")?.intValue, 3)
    }

    func testOutOfRangeIsReported() throws {
        let trace = try Interpreter.trace(source: """
        整数型の配列: a ← {1, 2}
        整数型: x ← a[3]
        """)
        XCTAssertNotNil(trace.error)
        XCTAssertTrue(trace.error?.contains("範囲の外") == true)
    }

    func testIfElseIf() throws {
        let trace = try run("""
        整数型: n ← 0
        if (n > 0)
            n ← 1
        elseif (n = 0)
            n ← 2
        else
            n ← 3
        endif
        """)
        XCTAssertEqual(trace.finalValue(of: "n")?.intValue, 2)
    }

    func testWhileLoop() throws {
        let trace = try run("""
        整数型: i ← 1
        整数型: s ← 0
        while (i ≦ 4)
            s ← s + i
            i ← i + 1
        endwhile
        """)
        XCTAssertEqual(trace.finalValue(of: "s")?.intValue, 10)
        XCTAssertEqual(trace.finalValue(of: "i")?.intValue, 5)
    }

    func testForLoopCountsUpAndDown() throws {
        let trace = try run("""
        整数型: i, n ← 0
        for (i を 1 から 3 まで 1 ずつ増やす)
            n ← n + i
        endfor
        整数型: j, m ← 0
        for (j を 3 から 1 まで 1 ずつ減らす)
            m ← m + j
        endfor
        """)
        XCTAssertEqual(trace.finalValue(of: "n")?.intValue, 6)
        XCTAssertEqual(trace.finalValue(of: "m")?.intValue, 6)
    }

    func testEmptyForLoopDoesNotRun() throws {
        let trace = try run("""
        整数型: i, n ← 0
        for (i を 2 から 1 まで 1 ずつ増やす)
            n ← n + 1
        endfor
        """)
        XCTAssertEqual(trace.finalValue(of: "n")?.intValue, 0)
    }

    func testFunctionCallAndReturn() throws {
        let trace = try run("""
        ○整数型: twice(整数型: x)
            return x × 2
        endfunction
        整数型: y ← twice(21)
        """)
        XCTAssertEqual(trace.finalValue(of: "y")?.intValue, 42)
    }

    func testArrayParameterIsSharedWithCaller() throws {
        let trace = try run("""
        ○: fill(整数型の配列: a)
            a[1] ← 99
        endfunction
        整数型の配列: b ← {0, 0}
        fill(b)
        """)
        XCTAssertEqual(trace.finalValue(of: "b")?.display, "{99, 0}")
    }

    func testRecursionBuildsFrames() throws {
        let trace = try run("""
        ○整数型: fact(整数型: n)
            if (n ≦ 1)
                return 1
            endif
            return n × fact(n - 1)
        endfunction
        整数型: r ← fact(3)
        """)
        XCTAssertEqual(trace.finalValue(of: "r")?.intValue, 6)
        let deepest = trace.steps.map { $0.frames.count }.max() ?? 0
        XCTAssertEqual(deepest, 4)
        let names = trace.steps.flatMap { $0.frames.map(\.name) }
        XCTAssertTrue(names.contains("fact"))
    }

    func testSnapshotsDoNotChangeLater() throws {
        let trace = try run("""
        整数型の配列: a ← {1, 2}
        整数型: i
        for (i を 1 から 2 まで 1 ずつ増やす)
            a[i] ← a[i] × 10
        endfor
        """)
        let earlyStep = try XCTUnwrap(trace.steps.first { $0.value(of: "a") != nil })
        let early = earlyStep.value(of: "a")?.display
        let late = trace.steps.last?.value(of: "a")?.display
        XCTAssertEqual(early, "{1, 2}")
        XCTAssertEqual(late, "{10, 20}")
        // 後の実行が、前の記録を書き換えていないこと
        XCTAssertEqual(earlyStep.value(of: "a")?.display, "{1, 2}")
    }

    func testChangedNamesAreDetected() throws {
        let trace = try run("""
        整数型の配列: a ← {1, 2}
        a[1] ← 5
        """)
        let last = try XCTUnwrap(trace.steps.last)
        XCTAssertTrue(last.changed.contains("a"))
        XCTAssertTrue(last.writes.contains(AccessRef(name: "a", index: 1)))
    }

    func testLineOccurrenceCounting() throws {
        let trace = try run("""
        整数型: i, n ← 0
        for (i を 1 から 3 まで 1 ずつ増やす)
            n ← n + 1
        endfor
        """)
        let bodySteps = trace.steps.filter { $0.line == 3 }
        XCTAssertEqual(bodySteps.map(\.occurrence), [1, 2, 3])
    }

    func testRunawayLoopIsStopped() throws {
        let trace = try Interpreter.trace(source: """
        整数型: i ← 0
        while (i ≧ 0)
            i ← i + 1
        endwhile
        """, stepLimit: 500)
        XCTAssertNotNil(trace.error)
        XCTAssertTrue(trace.error?.contains("多すぎる") == true)
    }

    func testUndeclaredVariableIsReported() throws {
        let trace = try Interpreter.trace(source: "整数型: a ← b + 1")
        XCTAssertNotNil(trace.error)
    }

    func testDivisionByZeroIsReported() throws {
        let trace = try Interpreter.trace(source: """
        整数型: a ← 4
        整数型: b ← a ÷ 0
        """)
        XCTAssertNotNil(trace.error)
        XCTAssertTrue(trace.error?.contains("0 で割った") == true)
    }

    func testBooleanOperatorsShortCircuit() throws {
        let trace = try run("""
        整数型の配列: a ← {5}
        論理型: r ← false and a[9] = 1
        論理型: s ← true or a[9] = 1
        """)
        XCTAssertEqual(trace.finalValue(of: "r")?.display, "false")
        XCTAssertEqual(trace.finalValue(of: "s")?.display, "true")
    }

    func testStringConcatenation() throws {
        let trace = try run("""
        文字列型: a ← "ab"
        文字列型: b ← a + "c"
        """)
        XCTAssertEqual(trace.finalValue(of: "b")?.display, "abc")
    }

    func testStepStartsWithFirstStatement() throws {
        let trace = try run("""
        整数型: a ← 1
        整数型: b ← 2
        """)
        XCTAssertEqual(trace.steps.first?.line, 1)
        XCTAssertTrue(trace.steps.first?.globals.isEmpty == true)
        XCTAssertEqual(trace.steps.last?.isFinished, true)
    }
}
