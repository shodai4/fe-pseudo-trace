import Foundation

/// 式。
public indirect enum Expr: Equatable {
    case integer(Int)
    case real(Double)
    case string(String)
    case boolean(Bool)
    case variable(String)
    case element(name: String, index: Expr)
    case binary(String, Expr, Expr)
    case unary(String, Expr)
    case call(name: String, args: [Expr])
    case arrayLiteral([Expr])
    case count(name: String)
}

/// 代入先。
public enum AssignTarget: Equatable {
    case variable(String)
    case element(name: String, index: Expr)
}

/// 同じ型でまとめて宣言するときの 1 つ分（`整数型: i, j`）。
public struct DeclItem: Equatable {
    public var name: String
    public var initial: Expr?

    public init(name: String, initial: Expr? = nil) {
        self.name = name
        self.initial = initial
    }
}

/// 文。
public indirect enum Stmt: Equatable {
    case declare(type: VarType, isArray: Bool, items: [DeclItem], line: Int)
    case assign(target: AssignTarget, value: Expr, line: Int)
    case ifStmt(branches: [IfBranch], elseBody: [Stmt]?, line: Int)
    case whileStmt(condition: Expr, body: [Stmt], line: Int)
    case forStmt(variable: String, from: Expr, to: Expr, step: Int, body: [Stmt], line: Int)
    case returnStmt(Expr?, line: Int)
    case callStmt(call: Expr, line: Int)

    public var line: Int {
        switch self {
        case .declare(_, _, _, let line),
             .assign(_, _, let line),
             .ifStmt(_, _, let line),
             .whileStmt(_, _, let line),
             .forStmt(_, _, _, _, _, let line),
             .returnStmt(_, let line),
             .callStmt(_, let line):
            return line
        }
    }
}

public struct IfBranch: Equatable {
    public var condition: Expr
    public var body: [Stmt]
}

public struct FunctionDef: Equatable {
    public var name: String
    public var returnType: VarType?
    public var params: [Param]
    public var body: [Stmt]
    public var line: Int
}

public struct Param: Equatable {
    public var name: String
    public var type: VarType
    public var isArray: Bool
}

public struct Program: Equatable {
    public var functions: [FunctionDef]
    public var main: [Stmt]
    public var lines: [String]
    public var mainStartLine: Int

    public func function(named name: String) -> FunctionDef? {
        functions.first { $0.name == name }
    }
}

/// 行指向の構文解析。
///
/// IPA 科目 B の表記に合わせて、`if (…) … endif`、`while (…) … endwhile`、
/// `for (i を 1 から n まで 1 ずつ増やす) … endfor` を使う。
/// 関数の終わりだけは `endfunction` で示す（紙面では字下げで示される部分）。
public struct Parser {
    private var tokens: [Token]
    private var position = 0
    private let sourceLines: [String]

    public init(source: String) throws {
        self.tokens = try Lexer.tokenize(source)
        self.sourceLines = source.components(separatedBy: "\n")
    }

    public static func parse(_ source: String) throws -> Program {
        var parser = try Parser(source: source)
        return try parser.parseProgram()
    }

    // MARK: - 読み進め

    private var current: Token { tokens[min(position, tokens.count - 1)] }

    private func peek(_ offset: Int) -> Token {
        tokens[min(max(position + offset, 0), tokens.count - 1)]
    }

    private mutating func advance() -> Token {
        let token = current
        if position < tokens.count { position += 1 }
        return token
    }

    private mutating func skipNewlines() {
        while current.isNewline { position += 1 }
    }

    private func checkSymbol(_ s: String) -> Bool {
        current.symbolText == s
    }

    private func checkIdentifier(_ s: String) -> Bool {
        current.identifierText == s
    }

    private mutating func expectSymbol(_ s: String) throws {
        guard checkSymbol(s) else {
            throw PseudoError.syntax(line: current.line, message: "「\(s)」があるはず（いまは「\(current.text)」）")
        }
        position += 1
    }

    private mutating func expectIdentifier(_ s: String) throws {
        guard checkIdentifier(s) else {
            throw PseudoError.syntax(line: current.line, message: "「\(s)」があるはず（いまは「\(current.text)」）")
        }
        position += 1
    }

    private mutating func expectName() throws -> String {
        guard let name = current.identifierText else {
            throw PseudoError.syntax(line: current.line, message: "名前があるはず（いまは「\(current.text)」）")
        }
        position += 1
        return name
    }

    /// 行末。改行は 1 つだけ飲む（空行は呼び出し側の skipNewlines がまとめて飛ばす）。
    private mutating func expectEndOfLine() throws {
        if current.isNewline {
            position += 1
            return
        }
        if current.isEnd { return }
        throw PseudoError.syntax(line: current.line, message: "行末のはず（いまは「\(current.text)」）")
    }

    private mutating func consumeNewlineIfPresent() {
        if current.isNewline { position += 1 }
    }

    // MARK: - プログラム

    private mutating func parseProgram() throws -> Program {
        var functions: [FunctionDef] = []
        var main: [Stmt] = []
        var mainStart = 0

        skipNewlines()
        while !current.isEnd {
            if checkSymbol("○") {
                functions.append(try parseFunction())
            } else {
                if mainStart == 0 { mainStart = current.line }
                main.append(try parseStatement())
            }
            skipNewlines()
        }
        if mainStart == 0 { mainStart = 1 }
        return Program(functions: functions, main: main, lines: sourceLines, mainStartLine: mainStart)
    }

    private mutating func parseFunction() throws -> FunctionDef {
        let start = advance() // ○
        var returnType: VarType?
        if checkSymbol(":") {
            advance()
        } else {
            let typeName = try expectName()
            guard let (type, isArray) = VarType.parse(typeName) else {
                throw PseudoError.syntax(line: start.line, message: "戻り値の型として読めない: \(typeName)")
            }
            guard !isArray else {
                throw PseudoError.syntax(line: start.line, message: "戻り値に配列は使わない")
            }
            returnType = type
            try expectSymbol(":")
        }
        let name = try expectName()
        try expectSymbol("(")

        var params: [Param] = []
        while !checkSymbol(")") {
            let typeName = try expectName()
            guard let (type, isArray) = VarType.parse(typeName) else {
                throw PseudoError.syntax(line: current.line, message: "引数の型として読めない: \(typeName)")
            }
            try expectSymbol(":")
            while true {
                let paramName = try expectName()
                params.append(Param(name: paramName, type: type, isArray: isArray))
                if checkSymbol(",") {
                    // 次の名前が「型:」で始まるなら、型の指定に戻る
                    if let nextName = peek(1).identifierText,
                       VarType.parse(nextName) != nil,
                       peek(2).symbolText == ":" {
                        advance()
                        break
                    }
                    advance()
                    continue
                }
                break
            }
        }
        try expectSymbol(")")
        try expectEndOfLine()

        var body: [Stmt] = []
        skipNewlines()
        while !checkIdentifier("endfunction") {
            if current.isEnd {
                throw PseudoError.syntax(line: start.line, message: "\(name) の endfunction がない")
            }
            body.append(try parseStatement())
            skipNewlines()
        }
        advance() // endfunction
        consumeNewlineIfPresent()
        return FunctionDef(name: name, returnType: returnType, params: params, body: body, line: start.line)
    }

    // MARK: - 文

    private mutating func parseStatement() throws -> Stmt {
        let line = current.line

        if let name = current.identifierText {
            switch name {
            case "if":
                return try parseIf()
            case "while":
                return try parseWhile()
            case "for":
                return try parseFor()
            case "return":
                advance()
                if current.isNewline || current.isEnd {
                    consumeNewlineIfPresent()
                    return .returnStmt(nil, line: line)
                }
                let value = try parseExpression()
                try expectEndOfLine()
                return .returnStmt(value, line: line)
            case "endif", "endwhile", "endfor", "endfunction", "else", "elseif":
                throw PseudoError.syntax(line: line, message: "対応する始まりのない「\(name)」")
            default:
                break
            }

            if let (type, isArray) = VarType.parse(name) {
                advance()
                try expectSymbol(":")
                var items: [DeclItem] = []
                while true {
                    let variable = try expectName()
                    var initial: Expr?
                    if checkSymbol("←") {
                        advance()
                        initial = try parseExpression()
                    }
                    items.append(DeclItem(name: variable, initial: initial))
                    if checkSymbol(",") {
                        advance()
                        continue
                    }
                    break
                }
                try expectEndOfLine()
                return .declare(type: type, isArray: isArray, items: items, line: line)
            }
        }

        let target = try parsePrimaryForAssignment()
        if checkSymbol("←") {
            advance()
            let value = try parseExpression()
            try expectEndOfLine()
            switch target {
            case .variable(let name):
                return .assign(target: .variable(name), value: value, line: line)
            case .element(let name, let index):
                return .assign(target: .element(name: name, index: index), value: value, line: line)
            case .call:
                throw PseudoError.syntax(line: line, message: "呼び出しの結果には代入できない")
            }
        }
        if case .call(let expr) = target {
            try expectEndOfLine()
            return .callStmt(call: expr, line: line)
        }
        throw PseudoError.syntax(line: line, message: "代入（←）か、手続きの呼び出しがあるはず")
    }

    private enum AssignmentParse {
        case variable(String)
        case element(name: String, index: Expr)
        case call(Expr)
    }

    private mutating func parsePrimaryForAssignment() throws -> AssignmentParse {
        guard let name = current.identifierText else {
            throw PseudoError.syntax(line: current.line, message: "変数名があるはず（いまは「\(current.text)」）")
        }
        advance()
        if checkSymbol("(") {
            advance()
            var args: [Expr] = []
            if !checkSymbol(")") {
                while true {
                    args.append(try parseExpression())
                    if checkSymbol(",") {
                        advance()
                        continue
                    }
                    break
                }
            }
            try expectSymbol(")")
            return .call(.call(name: name, args: args))
        }
        if checkSymbol("[") {
            advance()
            var indices: [Expr] = [try parseExpression()]
            while checkSymbol(",") {
                advance()
                indices.append(try parseExpression())
            }
            try expectSymbol("]")
            guard indices.count == 1 else {
                throw PseudoError.syntax(line: current.line, message: "配列は 1 次元だけ扱う")
            }
            return .element(name: name, index: indices[0])
        }
        return .variable(name)
    }

    private mutating func parseBlock(until terminators: Set<String>) throws -> [Stmt] {
        var body: [Stmt] = []
        skipNewlines()
        while true {
            if current.isEnd {
                throw PseudoError.syntax(line: current.line, message: "\(terminators.sorted().joined(separator: "/")) がない")
            }
            if let name = current.identifierText, terminators.contains(name) {
                return body
            }
            body.append(try parseStatement())
            skipNewlines()
        }
    }

    private mutating func parseConditionInParens() throws -> Expr {
        try expectSymbol("(")
        let condition = try parseExpression()
        try expectSymbol(")")
        return condition
    }

    private mutating func parseIf() throws -> Stmt {
        let line = current.line
        advance() // if
        let firstCondition = try parseConditionInParens()
        try expectEndOfLine()
        var body = try parseBlock(until: ["elseif", "else", "endif"])
        var branches: [IfBranch] = [IfBranch(condition: firstCondition, body: body)]

        while checkIdentifier("elseif") {
            advance()
            let condition = try parseConditionInParens()
            try expectEndOfLine()
            body = try parseBlock(until: ["elseif", "else", "endif"])
            branches.append(IfBranch(condition: condition, body: body))
        }

        var elseBody: [Stmt]?
        if checkIdentifier("else") {
            advance()
            consumeNewlineIfPresent()
            elseBody = try parseBlock(until: ["endif"])
        }
        try expectIdentifier("endif")
        consumeNewlineIfPresent()
        return .ifStmt(branches: branches, elseBody: elseBody, line: line)
    }

    private mutating func parseWhile() throws -> Stmt {
        let line = current.line
        advance()
        let condition = try parseConditionInParens()
        try expectEndOfLine()
        let body = try parseBlock(until: ["endwhile"])
        try expectIdentifier("endwhile")
        consumeNewlineIfPresent()
        return .whileStmt(condition: condition, body: body, line: line)
    }

    /// `for (i を 1 から n まで 1 ずつ増やす)`
    private mutating func parseFor() throws -> Stmt {
        let line = current.line
        advance() // for
        try expectSymbol("(")
        let variable = try expectName()
        try expectIdentifier("を")
        let from = try parseExpression()
        try expectIdentifier("から")
        let to = try parseExpression()
        try expectIdentifier("まで")

        guard case .integer(let stepValue) = current.kind else {
            throw PseudoError.syntax(line: current.line, message: "刻み幅（1 など）があるはず（いまは「\(current.text)」）")
        }
        advance()
        guard stepValue > 0 else {
            throw PseudoError.syntax(line: line, message: "刻み幅は 1 以上にする")
        }

        var step = stepValue
        if checkIdentifier("ずつ増やす") {
            advance()
        } else if checkIdentifier("ずつ減らす") {
            advance()
            step = -stepValue
        } else {
            throw PseudoError.syntax(line: current.line, message: "「ずつ増やす」か「ずつ減らす」があるはず（いまは「\(current.text)」）")
        }
        try expectSymbol(")")
        try expectEndOfLine()
        let body = try parseBlock(until: ["endfor"])
        try expectIdentifier("endfor")
        consumeNewlineIfPresent()
        return .forStmt(variable: variable, from: from, to: to, step: step, body: body, line: line)
    }

    // MARK: - 式

    private mutating func parseExpression() throws -> Expr {
        try parseOr()
    }

    private mutating func parseOr() throws -> Expr {
        var left = try parseAnd()
        while checkIdentifier("or") || checkIdentifier("または") {
            advance()
            let right = try parseAnd()
            left = .binary("or", left, right)
        }
        return left
    }

    private mutating func parseAnd() throws -> Expr {
        var left = try parseNot()
        while checkIdentifier("and") || checkIdentifier("かつ") {
            advance()
            let right = try parseNot()
            left = .binary("and", left, right)
        }
        return left
    }

    private mutating func parseNot() throws -> Expr {
        if checkIdentifier("not") || checkIdentifier("でない") {
            advance()
            let inner = try parseNot()
            return .unary("not", inner)
        }
        return try parseRelational()
    }

    private mutating func parseRelational() throws -> Expr {
        let left = try parseAdditive()
        if let symbol = current.symbolText, ["=", "≠", "<", ">", "≦", "≧"].contains(symbol) {
            advance()
            let right = try parseAdditive()
            return .binary(symbol, left, right)
        }
        return left
    }

    private mutating func parseAdditive() throws -> Expr {
        var left = try parseMultiplicative()
        while let symbol = current.symbolText, symbol == "+" || symbol == "-" {
            advance()
            let right = try parseMultiplicative()
            left = .binary(symbol, left, right)
        }
        return left
    }

    private mutating func parseMultiplicative() throws -> Expr {
        var left = try parseUnary()
        while true {
            if let symbol = current.symbolText, symbol == "×" || symbol == "÷" {
                advance()
                let right = try parseUnary()
                left = .binary(symbol, left, right)
            } else if checkIdentifier("mod") {
                advance()
                let right = try parseUnary()
                left = .binary("mod", left, right)
            } else {
                break
            }
        }
        return left
    }

    private mutating func parseUnary() throws -> Expr {
        if checkSymbol("-") {
            advance()
            let inner = try parseUnary()
            return .unary("-", inner)
        }
        if checkSymbol("+") {
            advance()
            return try parseUnary()
        }
        return try parsePostfix()
    }

    private mutating func parsePostfix() throws -> Expr {
        var expr = try parsePrimary()
        while true {
            if checkSymbol("[") {
                advance()
                let index = try parseExpression()
                try expectSymbol("]")
                switch expr {
                case .variable(let name), .count(let name):
                    expr = .element(name: name, index: index)
                default:
                    throw PseudoError.syntax(line: current.line, message: "添字を付けられない式")
                }
            } else if checkIdentifier("の要素数") {
                advance()
                if case .variable(let name) = expr {
                    expr = .count(name: name)
                } else {
                    throw PseudoError.syntax(line: current.line, message: "「の要素数」を付けられない式")
                }
            } else {
                break
            }
        }
        return expr
    }

    private mutating func parsePrimary() throws -> Expr {
        let token = current
        switch token.kind {
        case .integer(let value):
            advance()
            return .integer(value)
        case .real(let value):
            advance()
            return .real(value)
        case .string(let value):
            advance()
            return .string(value)
        case .identifier(let name):
            switch name {
            case "true":
                advance()
                return .boolean(true)
            case "false":
                advance()
                return .boolean(false)
            default:
                advance()
                if checkSymbol("(") {
                    advance()
                    var args: [Expr] = []
                    if !checkSymbol(")") {
                        while true {
                            args.append(try parseExpression())
                            if checkSymbol(",") {
                                advance()
                                continue
                            }
                            break
                        }
                    }
                    try expectSymbol(")")
                    return .call(name: name, args: args)
                }
                return .variable(name)
            }
        case .symbol("("):
            advance()
            let inner = try parseExpression()
            try expectSymbol(")")
            return inner
        case .symbol("{"):
            advance()
            var elements: [Expr] = []
            if !checkSymbol("}") {
                while true {
                    elements.append(try parseExpression())
                    if checkSymbol(",") {
                        advance()
                        continue
                    }
                    break
                }
            }
            try expectSymbol("}")
            return .arrayLiteral(elements)
        default:
            throw PseudoError.syntax(line: token.line, message: "式として読めない「\(token.text)」")
        }
    }
}
