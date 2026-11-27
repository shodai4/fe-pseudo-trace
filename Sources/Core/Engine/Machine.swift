import Foundation

/// 実行中に読んだ・書いた配列の要素。
public struct AccessRef: Hashable, Equatable {
    public var name: String
    public var index: Int

    public init(name: String, index: Int) {
        self.name = name
        self.index = index
    }
}

/// ステップに添える出来事。
public enum TraceEvent: Equatable {
    case call(name: String, args: [String])
    case ret(name: String, value: String?)
    case note(String)

    public var text: String {
        switch self {
        case .call(let name, let args):
            return "\(name)(\(args.joined(separator: ", "))) を呼び出した"
        case .ret(let name, let value):
            if let value {
                return "\(name) から \(value) が返った"
            }
            return "\(name) を抜けた"
        case .note(let text):
            return text
        }
    }
}

/// 実行の途中経過。値はすべて写し（過去のステップが動かないように）。
public struct FrameSnapshot: Identifiable, Equatable {
    public var id: Int
    public var name: String
    public var callLine: Int
    public var args: [NamedValue]
    public var locals: [NamedValue]
    public var returned: Value?

    public init(id: Int, name: String, callLine: Int, args: [NamedValue], locals: [NamedValue], returned: Value? = nil) {
        self.id = id
        self.name = name
        self.callLine = callLine
        self.args = args
        self.locals = locals
        self.returned = returned
    }
}

public struct TraceStep: Identifiable, Equatable {
    /// 0 から始まる通し番号。
    public var id: Int
    /// これから実行する行。0 は「終わった」。
    public var line: Int
    /// その行に来た回数（1 から）。
    public var occurrence: Int
    /// 外側から内側への呼び出しの積み上がり。
    public var frames: [FrameSnapshot]
    /// 大域変数（main の変数）。
    public var globals: [NamedValue]
    /// いま実行している関数の変数（main のときは空）。
    public var locals: [NamedValue]
    /// 直前の 1 文で値が変わった変数の名前。
    public var changed: [String]
    public var reads: [AccessRef]
    public var writes: [AccessRef]
    public var events: [TraceEvent]

    public var isFinished: Bool { line == 0 }

    public func value(of name: String) -> Value? {
        if let found = locals.first(where: { $0.name == name }) { return found.value }
        if let found = globals.first(where: { $0.name == name }) { return found.value }
        return nil
    }

    /// 変数ウォッチに出す並び。関数の中では、その関数の変数を先に。
    public var watchList: [NamedValue] {
        var result: [NamedValue] = []
        var seen = Set<String>()
        for item in locals {
            if seen.insert(item.name).inserted { result.append(item) }
        }
        for item in globals {
            if seen.insert(item.name).inserted { result.append(item) }
        }
        return result
    }

    public func isChanged(_ name: String) -> Bool {
        changed.contains(name)
    }

    public func wasWritten(name: String, index: Int) -> Bool {
        writes.contains(AccessRef(name: name, index: index))
    }

    public func wasRead(name: String, index: Int) -> Bool {
        reads.contains(AccessRef(name: name, index: index))
    }
}

/// 1 つの問題を最後まで実行した記録。
public struct Trace {
    public var program: Program
    public var steps: [TraceStep]
    public var error: String?
    public var completed: Bool

    public var last: TraceStep? { steps.last }
    public var count: Int { steps.count }

    /// 指定の行に k 回目に来たステップ。クイズの位置を決めるのに使う。
    public func stepIndex(line: Int, occurrence: Int) -> Int? {
        steps.first { $0.line == line && $0.occurrence == occurrence }?.id
    }

    public func finalValue(of name: String) -> Value? {
        guard let last else { return nil }
        if let found = last.globals.first(where: { $0.name == name }) { return found.value }
        return nil
    }
}

// MARK: - 実行

/// 擬似言語の実行機。
///
/// 1 文ごとに「これから実行する行」と、その時点の状態を記録する。
/// 関数呼び出しは値の評価の途中で入れ子に走らせ、その中の文も同じ記録へ積む。
final class Machine {
    private let program: Program
    private var frames: [RuntimeFrame] = []
    private var steps: [TraceStep] = []
    private var pendingEvents: [TraceEvent] = []
    private var readLog: [AccessRef] = []
    private var writeLog: [AccessRef] = []
    private var occurrenceByLine: [Int: Int] = [:]
    private var stepLimit: Int
    private var aborted = false

    init(program: Program, stepLimit: Int = 20000) {
        self.program = program
        self.stepLimit = stepLimit
    }

    // MARK: 実行の枠

    private final class RuntimeFrame {
        let name: String
        let callLine: Int
        var args: [NamedValue]
        var vars: [String: Value]
        var order: [String]
        var contexts: [RuntimeContext] = []
        var returnValue: Value?

        init(name: String, callLine: Int, args: [NamedValue]) {
            self.name = name
            self.callLine = callLine
            self.args = args
            self.vars = [:]
            self.order = []
            for arg in args {
                vars[arg.name] = arg.value
                order.append(arg.name)
            }
        }
    }

    private final class RuntimeContext {
        enum Kind {
            case block([Stmt])
            case whileLoop(condition: Expr, body: [Stmt])
            case forLoop(variable: String, from: Expr, to: Expr, step: Int, body: [Stmt])
        }

        let kind: Kind
        var pc: Int = 0
        /// while / for で「これから条件（または更新）を見るところ」か。
        var atCheck: Bool = true
        var started: Bool = false
        var start: Int = 0
        var end: Int = 0

        init(kind: Kind) {
            self.kind = kind
        }
    }

    // MARK: 入口

    func run() -> Trace {
        let mainFrame = RuntimeFrame(name: "main", callLine: 0, args: [])
        mainFrame.contexts.append(RuntimeContext(kind: .block(program.main)))
        frames = [mainFrame]
        var failure: String?
        do {
            try runMain()
        } catch let e as PseudoError {
            failure = e.description
        } catch {
            failure = "予期しない失敗: \(error)"
        }
        if frames.isEmpty {
            frames = [RuntimeFrame(name: "main", callLine: 0, args: [])]
        }
        emitStep(line: 0)
        let completed = failure == nil && !aborted
        return Trace(program: program, steps: recomputeChanges(steps), error: failure, completed: completed)
    }

    private func runMain() throws {
        while true {
            guard let stmt = try nextStatement() else { break }
            emitStep(line: stmt.line)
            try execute(stmt)
            if aborted {
                throw PseudoError.limit("ステップが多すぎる（\(stepLimit) を超えた）。終わらない繰り返しがないか見直すこと。")
            }
        }
    }

    /// いまの枠（一番内側の関数）で次に実行する文。
    /// 枠の文が尽きたら nil（関数の終わり）。
    private func nextStatement() throws -> Stmt? {
        while true {
            guard let frame = frames.last else { return nil }
            guard let context = frame.contexts.last else { return nil }
            switch context.kind {
            case .block(let stmts):
                if context.pc < stmts.count {
                    let stmt = stmts[context.pc]
                    context.pc += 1
                    return stmt
                }
                frame.contexts.removeLast()

            case .whileLoop(let condition, let body):
                if !context.atCheck {
                    if context.pc < body.count {
                        let stmt = body[context.pc]
                        context.pc += 1
                        return stmt
                    }
                    context.atCheck = true
                    context.pc = 0
                }
                let value = try evaluate(condition)
                if value.boolValue == true {
                    context.atCheck = false
                    context.pc = 0
                } else {
                    frame.contexts.removeLast()
                }

            case .forLoop(let variable, let from, let to, let step, let body):
                if !context.atCheck {
                    if context.pc < body.count {
                        let stmt = body[context.pc]
                        context.pc += 1
                        return stmt
                    }
                    context.atCheck = true
                    context.pc = 0
                }
                if !context.started {
                    guard let s = try evaluate(from).intValue, let e = try evaluate(to).intValue else {
                        throw PseudoError.runtime(line: 0, message: "for の範囲が整数でない")
                    }
                    context.start = s
                    context.end = e
                    context.started = true
                    setVariable(variable, .int(s))
                } else {
                    let current = lookup(variable)?.intValue ?? context.start
                    setVariable(variable, .int(current + step))
                }
                let now = lookup(variable)?.intValue ?? context.start
                let insideStart = step > 0 ? (context.start <= context.end) : (context.start >= context.end)
                let continues = step > 0 ? (now <= context.end) : (now >= context.end)
                if insideStart && continues {
                    context.atCheck = false
                    context.pc = 0
                } else {
                    frame.contexts.removeLast()
                }
            }
        }
    }

    // MARK: 文の実行

    private func execute(_ stmt: Stmt) throws {
        switch stmt {
        case .declare(let type, let isArray, let items, let line):
            for item in items {
                if isArray {
                    if let initial = item.initial {
                        let value = try evaluate(initial)
                        guard case .array = value else {
                            throw PseudoError.runtime(line: line, message: "配列に配列以外を入れようとした")
                        }
                        setVariable(item.name, value)
                    } else {
                        setVariable(item.name, .array(ArrayValue()))
                    }
                } else {
                    var value = type.zero
                    if let initial = item.initial {
                        value = coerce(try evaluate(initial), to: type)
                    }
                    setVariable(item.name, value)
                }
            }

        case .assign(let target, let valueExpr, let line):
            let value = try evaluate(valueExpr)
            switch target {
            case .variable(let name):
                if lookupInCurrentFrame(name) != nil {
                    setVariable(name, value)
                } else if frames.count > 1, lookupInMain(name) != nil {
                    setVariableInMain(name, value)
                } else {
                    throw PseudoError.runtime(line: line, message: "宣言していない変数 \(name) に代入した")
                }
            case .element(let name, let indexExpr):
                guard let box = arrayBox(name) else {
                    throw PseudoError.runtime(line: line, message: "\(name) は配列ではない")
                }
                guard let index = try evaluate(indexExpr).intValue else {
                    throw PseudoError.runtime(line: line, message: "添字が整数でない")
                }
                guard index >= 1 && index <= box.elements.count else {
                    throw PseudoError.runtime(line: line, message: "\(name)[\(index)] は範囲の外（要素数 \(box.elements.count)）")
                }
                writeLog.append(AccessRef(name: name, index: index))
                box.elements[index - 1] = value
            }

        case .ifStmt(let branches, let elseBody, _):
            var taken: [Stmt]?
            for branch in branches {
                if try evaluate(branch.condition).boolValue == true {
                    taken = branch.body
                    break
                }
            }
            if taken == nil { taken = elseBody }
            if let body = taken, !body.isEmpty {
                frames.last?.contexts.append(RuntimeContext(kind: .block(body)))
            }

        case .whileStmt(let condition, let body, _):
            let context = RuntimeContext(kind: .whileLoop(condition: condition, body: body))
            context.atCheck = true
            frames.last?.contexts.append(context)

        case .forStmt(let variable, let from, let to, let step, let body, _):
            let context = RuntimeContext(kind: .forLoop(variable: variable, from: from, to: to, step: step, body: body))
            context.atCheck = true
            context.started = false
            frames.last?.contexts.append(context)

        case .returnStmt(let expr, _):
            let value = expr == nil ? .undefined : try evaluate(expr!)
            guard let frame = frames.last else { return }
            frame.returnValue = value
            frame.contexts.removeAll()

        case .callStmt(let call, let line):
            guard case .call(let name, let args) = call else {
                throw PseudoError.runtime(line: line, message: "呼び出しではない式を文として実行した")
            }
            _ = try invoke(name: name, argExprs: args, line: line)
        }
    }

    /// 関数を最後まで走らせ、戻り値を返す。
    @discardableResult
    private func invoke(name: String, argExprs: [Expr], line: Int) throws -> Value {
        guard let function = program.function(named: name) else {
            throw PseudoError.runtime(line: line, message: "\(name) という関数はない")
        }
        guard argExprs.count == function.params.count else {
            throw PseudoError.runtime(line: line, message: "\(name) の引数の数が合わない")
        }
        guard frames.count < 64 else {
            throw PseudoError.limit("呼び出しが深すぎる（64 段を超えた）")
        }

        var args: [NamedValue] = []
        for (index, param) in function.params.enumerated() {
            let value = try evaluate(argExprs[index])
            if param.isArray && !value.isArray {
                throw PseudoError.runtime(line: line, message: "\(param.name) に配列を渡すはず")
            }
            args.append(NamedValue(param.name, value))
        }

        let frame = RuntimeFrame(name: function.name, callLine: line, args: args)
        frame.contexts.append(RuntimeContext(kind: .block(function.body)))
        frames.append(frame)
        pendingEvents.append(.call(name: function.name, args: args.map { "\($0.name) = \($0.value.display)" }))

        // 関数の中を、通常の実行と同じように 1 文ずつ進める
        while true {
            guard let stmt = try nextStatement() else { break }
            emitStep(line: stmt.line)
            try execute(stmt)
            if aborted {
                throw PseudoError.limit("ステップが多すぎる（\(stepLimit) を超えた）。終わらない繰り返しがないか見直すこと。")
            }
        }
        let value = frame.returnValue ?? .undefined
        if frames.last === frame {
            frames.removeLast()
        }
        pendingEvents.append(.ret(name: frame.name, value: value == .undefined ? nil : value.display))
        return value
    }

    // MARK: 変数

    private func lookup(_ name: String) -> Value? {
        if let value = frames.last?.vars[name] { return value }
        if let value = frames.first?.vars[name] { return value }
        return nil
    }

    private func lookupInCurrentFrame(_ name: String) -> Value? {
        frames.last?.vars[name]
    }

    private func lookupInMain(_ name: String) -> Value? {
        frames.first?.vars[name]
    }

    private func arrayBox(_ name: String) -> ArrayValue? {
        if case .array(let box)? = frames.last?.vars[name] { return box }
        if case .array(let box)? = frames.first?.vars[name] { return box }
        return nil
    }

    private func setVariable(_ name: String, _ value: Value) {
        guard let frame = frames.last else { return }
        if frame.vars[name] == nil {
            frame.order.append(name)
        }
        frame.vars[name] = value
    }

    private func setVariableInMain(_ name: String, _ value: Value) {
        guard let frame = frames.first else { return }
        if frame.vars[name] == nil {
            frame.order.append(name)
        }
        frame.vars[name] = value
    }

    // MARK: 評価

    private func evaluate(_ expr: Expr) throws -> Value {
        switch expr {
        case .integer(let v):
            return .int(v)
        case .real(let v):
            return .double(v)
        case .string(let v):
            return .string(v)
        case .boolean(let v):
            return .bool(v)

        case .variable(let name):
            guard let value = lookup(name) else {
                throw PseudoError.runtime(line: 0, message: "宣言していない変数 \(name) を読んだ")
            }
            return value

        case .element(let name, let indexExpr):
            guard let box = arrayBox(name) else {
                throw PseudoError.runtime(line: 0, message: "\(name) は配列ではない")
            }
            guard let index = try evaluate(indexExpr).intValue else {
                throw PseudoError.runtime(line: 0, message: "添字が整数でない")
            }
            guard index >= 1 && index <= box.elements.count else {
                throw PseudoError.runtime(line: 0, message: "\(name)[\(index)] は範囲の外（要素数 \(box.elements.count)）")
            }
            readLog.append(AccessRef(name: name, index: index))
            return box.elements[index - 1]

        case .count(let name):
            guard let box = arrayBox(name) else {
                throw PseudoError.runtime(line: 0, message: "\(name) は配列ではない")
            }
            return .int(box.elements.count)

        case .arrayLiteral(let exprs):
            return .array(ArrayValue(try exprs.map { try evaluate($0) }))

        case .unary(let op, let inner):
            let value = try evaluate(inner)
            switch op {
            case "-":
                if case .double(let d) = value { return .double(-d) }
                guard let i = value.intValue else {
                    throw PseudoError.runtime(line: 0, message: "符号を付けられない値")
                }
                return .int(-i)
            case "not":
                return .bool(!(value.boolValue ?? false))
            default:
                throw PseudoError.runtime(line: 0, message: "知らない単項演算子 \(op)")
            }

        case .binary(let op, let leftExpr, let rightExpr):
            if op == "and" {
                let left = try evaluate(leftExpr)
                if left.boolValue != true { return .bool(false) }
                return .bool(try evaluate(rightExpr).boolValue == true)
            }
            if op == "or" {
                let left = try evaluate(leftExpr)
                if left.boolValue == true { return .bool(true) }
                return .bool(try evaluate(rightExpr).boolValue == true)
            }
            let left = try evaluate(leftExpr)
            let right = try evaluate(rightExpr)
            return try apply(op, left, right)

        case .call(let name, let args):
            return try invoke(name: name, argExprs: args, line: 0)
        }
    }

    private func apply(_ op: String, _ left: Value, _ right: Value) throws -> Value {
        switch op {
        case "=":
            return .bool(left == right)
        case "≠":
            return .bool(left != right)
        case "<", ">", "≦", "≧":
            if case .string(let a) = left, case .string(let b) = right {
                switch op {
                case "<": return .bool(a < b)
                case ">": return .bool(a > b)
                case "≦": return .bool(a <= b)
                default: return .bool(a >= b)
                }
            }
            let a = try numberOf(left)
            let b = try numberOf(right)
            switch op {
            case "<": return .bool(a < b)
            case ">": return .bool(a > b)
            case "≦": return .bool(a <= b)
            default: return .bool(a >= b)
            }
        case "+":
            if case .string(let a) = left, case .string(let b) = right {
                return .string(a + b)
            }
            return numeric(left, right, { $0 + $1 }, { $0 + $1 })
        case "-":
            return numeric(left, right, { $0 - $1 }, { $0 - $1 })
        case "×":
            return numeric(left, right, { $0 * $1 }, { $0 * $1 })
        case "÷":
            if case .int(let a) = left, case .int(let b) = right {
                guard b != 0 else { throw PseudoError.runtime(line: 0, message: "0 で割った") }
                return .int(a / b)
            }
            let a = try numberOf(left), b = try numberOf(right)
            guard b != 0 else { throw PseudoError.runtime(line: 0, message: "0 で割った") }
            return .double(a / b)
        case "mod":
            guard let a = left.intValue, let b = right.intValue else {
                throw PseudoError.runtime(line: 0, message: "mod は整数どうしで使う")
            }
            guard b != 0 else { throw PseudoError.runtime(line: 0, message: "0 で割った") }
            return .int(a % b)
        default:
            throw PseudoError.runtime(line: 0, message: "知らない演算子 \(op)")
        }
    }

    private func numberOf(_ value: Value) throws -> Double {
        switch value {
        case .int(let v): return Double(v)
        case .double(let v): return v
        default: throw PseudoError.runtime(line: 0, message: "数値ではない値で計算した")
        }
    }

    private func numeric(_ left: Value, _ right: Value, _ doubleOp: (Double, Double) -> Double, _ intOp: (Int, Int) -> Int) -> Value {
        if case .int(let a) = left, case .int(let b) = right {
            return .int(intOp(a, b))
        }
        let a: Double = { if case .double(let d) = left { return d }; return Double(left.intValue ?? 0) }()
        let b: Double = { if case .double(let d) = right { return d }; return Double(right.intValue ?? 0) }()
        return .double(doubleOp(a, b))
    }

    private func coerce(_ value: Value, to type: VarType) -> Value {
        switch type {
        case .int:
            if let i = value.intValue { return .int(i) }
            return .int(0)
        case .double:
            if case .double(let d) = value { return .double(d) }
            return .double(Double(value.intValue ?? 0))
        case .string:
            return .string(value.display)
        case .bool:
            return .bool(value.boolValue ?? false)
        }
    }

    // MARK: 記録

    private func emitStep(line: Int) {
        guard !aborted else { return }
        if steps.count >= stepLimit {
            aborted = true
            return
        }
        occurrenceByLine[line, default: 0] += 1

        var frameSnapshots: [FrameSnapshot] = []
        for (index, frame) in frames.enumerated() {
            let locals = frame.order.map { NamedValue($0, (frame.vars[$0] ?? .undefined).deepCopy()) }
            frameSnapshots.append(
                FrameSnapshot(
                    id: index,
                    name: frame.name,
                    callLine: frame.callLine,
                    args: frame.args.map { NamedValue($0.name, $0.value.deepCopy()) },
                    locals: locals,
                    returned: frame.returnValue?.deepCopy()
                )
            )
        }
        let globals = frameSnapshots.first?.locals ?? []
        let locals = frameSnapshots.count > 1 ? frameSnapshots[frameSnapshots.count - 1].locals : []

        steps.append(
            TraceStep(
                id: steps.count,
                line: line,
                occurrence: occurrenceByLine[line] ?? 1,
                frames: frameSnapshots,
                globals: globals,
                locals: locals,
                changed: [],
                reads: readLog,
                writes: writeLog,
                events: pendingEvents
            )
        )
        readLog.removeAll()
        writeLog.removeAll()
        pendingEvents.removeAll()
    }

    /// 直前のステップとの差から、変わった変数の名前を埋める。
    private func recomputeChanges(_ input: [TraceStep]) -> [TraceStep] {
        guard !input.isEmpty else { return input }
        var result = input
        for i in 1..<result.count {
            let before = dictionary(of: input[i - 1])
            let after = dictionary(of: input[i])
            var changed: [String] = []
            var seen = Set<String>()
            for (name, value) in after where before[name] != value {
                if seen.insert(name).inserted { changed.append(name) }
            }
            result[i].changed = changed
        }
        return result
    }

    private func dictionary(of step: TraceStep) -> [String: Value] {
        var map: [String: Value] = [:]
        for item in step.globals { map[item.name] = item.value }
        for item in step.locals { map[item.name] = item.value }
        return map
    }
}

public enum Interpreter {
    /// 問題のコードを実行して、ステップの記録を返す。
    public static func trace(source: String, stepLimit: Int = 20000) throws -> Trace {
        let program = try Parser.parse(source)
        let machine = Machine(program: program, stepLimit: stepLimit)
        var trace = machine.run()
        if trace.steps.count >= stepLimit && trace.error == nil {
            trace.error = "ステップが多すぎる（\(stepLimit) を超えた）"
        }
        return trace
    }
}
