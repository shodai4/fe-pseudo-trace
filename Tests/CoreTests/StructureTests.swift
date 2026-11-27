import XCTest
@testable import FePseudoTraceCore

/// 図解（配列・スタック・キュー・連結リスト・木・再帰）の組み立て。
final class StructureTests: XCTestCase {
    private func session(_ id: String) throws -> ProblemSession {
        try ProblemSession(problem: try XCTUnwrap(ProblemLibrary.problem(id: id)))
    }

    func testArrayModelUsesOneBasedIndex() throws {
        let session = try session("maximum")
        let spec = session.problem.structures[0]
        let start = session.trace.steps.first { $0.line == 6 }!
        let model = try XCTUnwrap(StructureBuilder.arrayModel(spec: spec, step: start))
        XCTAssertEqual(model.cells.map(\.index), [1, 2, 3, 4, 5])
        XCTAssertEqual(model.cells.map(\.text), ["4", "9", "2", "9", "5"])
        XCTAssertTrue(model.showIndex)
    }

    func testArrayHighlightsWrittenCell() throws {
        let session = try session("swap")
        let spec = session.problem.structures[0]
        let model = session.trace.steps.compactMap { StructureBuilder.arrayModel(spec: spec, step: $0) }
        let written = model.flatMap(\.cells).filter(\.written)
        XCTAssertFalse(written.isEmpty)
    }

    func testStackPushAndPop() throws {
        let session = try session("parentheses")
        let spec = session.problem.structures[0]
        let models = session.trace.steps.enumerated().compactMap { index, step in
            StructureBuilder.stackModel(spec: spec, step: step, previous: index > 0 ? session.trace.steps[index - 1] : nil)
        }
        XCTAssertTrue(models.contains { $0.isPush })
        XCTAssertTrue(models.contains { $0.isPop })
        let first = try XCTUnwrap(models.first)
        XCTAssertEqual(first.topIndex, 0)
        XCTAssertEqual(first.cells.count, 1)
    }

    func testQueueModelTracksFrontAndRear() throws {
        let session = try session("queue")
        let spec = session.problem.structures[0]
        let models = session.trace.steps.enumerated().compactMap { index, step in
            StructureBuilder.queueModel(spec: spec, step: step, previous: index > 0 ? session.trace.steps[index - 1] : nil)
        }
        XCTAssertTrue(models.contains { $0.isEnqueue })
        XCTAssertTrue(models.contains { $0.isDequeue })
        let last = try XCTUnwrap(models.last)
        XCTAssertEqual(last.frontIndex, 3)
        XCTAssertEqual(last.rearIndex, 4)
        XCTAssertEqual(last.cells.map(\.index), [3, 4])
        XCTAssertEqual(last.cells.map(\.text), ["30", "40"])
    }

    func testLinkedListOrderAndDetachedNode() throws {
        let session = try session("linked-list")
        let spec = session.problem.structures[0]
        let last = try XCTUnwrap(StructureBuilder.listModel(spec: spec, step: session.trace.steps.last!))
        XCTAssertEqual(last.headText, "4")
        let linked = last.nodes.filter { !$0.isDetached }.map(\.valueText)
        XCTAssertEqual(linked, ["44", "11", "33"])
        XCTAssertTrue(last.nodes.contains { $0.isDetached })
    }

    func testTreeLayoutIsOrdered() throws {
        let session = try session("tree-dfs")
        let spec = session.problem.structures[0]
        let model = try XCTUnwrap(StructureBuilder.treeModel(spec: spec, step: session.trace.steps.last!))
        XCTAssertEqual(model.nodes.map(\.valueText), ["1", "3", "6", "8", "10", "14"])
        XCTAssertEqual(model.nodes.map(\.column), [0, 1, 2, 3, 4, 5])
        XCTAssertEqual(model.edges.count, 5)
        XCTAssertEqual(model.depth, 2)
        XCTAssertEqual(model.columns, 6)
    }

    func testTreeShowsTraversalOrder() throws {
        let session = try session("tree-bfs")
        let spec = session.problem.structures[0]
        let last = try XCTUnwrap(StructureBuilder.treeModel(spec: spec, step: session.trace.steps.last!))
        XCTAssertEqual(last.orderText, "8 → 3 → 10 → 1 → 6 → 14")
    }

    func testRecursionModelShowsFrames() throws {
        let session = try session("factorial")
        let spec = session.problem.structures[0]
        let deepest = session.trace.steps.max { $0.frames.count < $1.frames.count }!
        let model = StructureBuilder.recursionModel(spec: spec, step: deepest)
        XCTAssertEqual(model.frames.count, deepest.frames.count)
        XCTAssertEqual(model.frames.first?.name, "main")
        XCTAssertEqual(model.frames.last?.name, "fact")
        XCTAssertEqual(model.frames.last?.detail, "n = 1")
        XCTAssertTrue(model.caption.contains("段"))
        XCTAssertTrue(model.frames.last?.isActive == true)
    }

    func testAllStructureKindsBuild() throws {
        var kinds = Set<StructureKind>()
        for problem in ProblemLibrary.all {
            let session = try ProblemSession(problem: problem)
            for spec in problem.structures {
                kinds.insert(spec.kind)
                // 変数がまだ宣言されていない最初のステップは、図解なしが正しい。
                for step in session.trace.steps {
                    switch spec.kind {
                    case .array:
                        _ = StructureBuilder.arrayModel(spec: spec, step: step)
                    case .stack:
                        _ = StructureBuilder.stackModel(spec: spec, step: step)
                    case .queue:
                        _ = StructureBuilder.queueModel(spec: spec, step: step)
                    case .linkedList:
                        _ = StructureBuilder.listModel(spec: spec, step: step)
                    case .tree:
                        _ = StructureBuilder.treeModel(spec: spec, step: step)
                    case .recursion:
                        _ = StructureBuilder.recursionModel(spec: spec, step: step)
                    }
                    if step.isFinished {
                        let built: Bool
                        switch spec.kind {
                        case .array: built = StructureBuilder.arrayModel(spec: spec, step: step) != nil
                        case .stack: built = StructureBuilder.stackModel(spec: spec, step: step) != nil
                        case .queue: built = StructureBuilder.queueModel(spec: spec, step: step) != nil
                        case .linkedList: built = StructureBuilder.listModel(spec: spec, step: step) != nil
                        case .tree: built = StructureBuilder.treeModel(spec: spec, step: step) != nil
                        case .recursion: built = true
                        }
                        XCTAssertTrue(built, "\(problem.id) の \(spec.title) が最後に組み立てられない")
                    }
                }
            }
        }
        XCTAssertEqual(kinds, [.array, .stack, .queue, .linkedList, .tree, .recursion])
    }

    func testEmptyStackAndQueueDoNotCrash() throws {
        let trace = try Interpreter.trace(source: """
        整数型の配列: st ← {0, 0}
        整数型: top ← 0
        整数型の配列: q ← {0, 0}
        整数型: front ← 1
        整数型: rear ← 0
        """)
        let stackSpec = StructureSpec(kind: .stack, title: "st", body: "st", top: "top")
        let queueSpec = StructureSpec(kind: .queue, title: "q", body: "q", front: "front", rear: "rear")
        let step = try XCTUnwrap(trace.steps.last)
        let stack = try XCTUnwrap(StructureBuilder.stackModel(spec: stackSpec, step: step))
        XCTAssertEqual(stack.topIndex, 0)
        XCTAssertEqual(stack.cells.count, 1)
        let queue = try XCTUnwrap(StructureBuilder.queueModel(spec: queueSpec, step: step))
        XCTAssertEqual(queue.cells.count, 0)
        XCTAssertTrue(queue.caption.contains("空"))
    }
}
