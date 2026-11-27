import Foundation

/// 字句。
public struct Token: Equatable {
    public enum Kind: Equatable {
        case integer(Int)
        case real(Double)
        case string(String)
        case identifier(String)
        case symbol(String)
        case newline
        case end
    }

    public var kind: Kind
    public var text: String
    public var line: Int

    public init(kind: Kind, text: String, line: Int) {
        self.kind = kind
        self.text = text
        self.line = line
    }

    public var isEnd: Bool {
        if case .end = kind { return true }
        return false
    }

    public var isNewline: Bool {
        if case .newline = kind { return true }
        return false
    }

    public var identifierText: String? {
        if case .identifier(let s) = kind { return s }
        return nil
    }

    public var symbolText: String? {
        if case .symbol(let s) = kind { return s }
        return nil
    }
}

/// 擬似言語の字句解析。
///
/// - 行末で文が終わるので、改行は意味を持つ字句として残す。
/// - `//` から行末までは注釈。
/// - 全角の括弧・記号は半角に寄せる（問題データを書くときに揺れても読めるように）。
public enum Lexer {
    /// 識別子を切る記号。ここに無い文字（漢字・かな・英数字）は識別子の一部。
    private static let symbolCharacters: Set<Character> = [
        "←", "→", "○", "◎", "△", "(", ")", "[", "]", "{", "}", ",", ":", ";",
        "+", "-", "*", "/", "=", "<", ">", "≠", "≦", "≧",
        "×", "÷", "＋", "－", "＊", "／", "＝", "＜", "＞",
        "（", "）", "｛", "｝", "、", "\"", "\\", "!", "%", "&", "|", "?"
    ]

    private static let normalizations: [Character: Character] = [
        "（": "(", "）": ")", "｛": "{", "｝": "}",
        "＝": "=", "＜": "<", "＞": ">", "＋": "+", "－": "-",
        "＊": "*", "／": "/", "−": "-", "–": "-",
        ":": ":", "、": ","
    ]

    public static func tokenize(_ source: String) throws -> [Token] {
        var tokens: [Token] = []
        var line = 1
        let chars = Array(source)
        var i = 0

        func normalized(_ c: Character) -> Character {
            normalizations[c] ?? c
        }

        while i < chars.count {
            let c = chars[i]

            if c == "\n" {
                tokens.append(Token(kind: .newline, text: "\n", line: line))
                line += 1
                i += 1
                continue
            }
            if c == "\r" {
                i += 1
                continue
            }
            if c == " " || c == "\t" || c == "\u{3000}" {
                i += 1
                continue
            }

            // 注釈
            if c == "/", i + 1 < chars.count, chars[i + 1] == "/" {
                while i < chars.count && chars[i] != "\n" { i += 1 }
                continue
            }

            // 数値
            if c.isASCII && c.isNumber {
                var text = ""
                while i < chars.count, chars[i].isASCII, chars[i].isNumber {
                    text.append(chars[i])
                    i += 1
                }
                if i + 1 < chars.count, chars[i] == ".", chars[i + 1].isASCII, chars[i + 1].isNumber {
                    text.append(".")
                    i += 1
                    while i < chars.count, chars[i].isASCII, chars[i].isNumber {
                        text.append(chars[i])
                        i += 1
                    }
                    guard let value = Double(text) else {
                        throw PseudoError.syntax(line: line, message: "数値として読めない: \(text)")
                    }
                    tokens.append(Token(kind: .real(value), text: text, line: line))
                } else {
                    guard let value = Int(text) else {
                        throw PseudoError.syntax(line: line, message: "数値として読めない: \(text)")
                    }
                    tokens.append(Token(kind: .integer(value), text: text, line: line))
                }
                continue
            }

            // 文字列
            if c == "\"" {
                i += 1
                var text = ""
                var closed = false
                while i < chars.count {
                    if chars[i] == "\"" {
                        closed = true
                        i += 1
                        break
                    }
                    if chars[i] == "\n" { break }
                    text.append(chars[i])
                    i += 1
                }
                guard closed else {
                    throw PseudoError.syntax(line: line, message: "文字列の閉じ引用符がない")
                }
                tokens.append(Token(kind: .string(text), text: text, line: line))
                continue
            }

            // 記号
            if symbolCharacters.contains(c) {
                let s = String(normalized(c))
                tokens.append(Token(kind: .symbol(s), text: s, line: line))
                i += 1
                continue
            }

            // 識別子（日本語の変数名・型名・キーワード）
            var text = ""
            while i < chars.count {
                let d = chars[i]
                if d == "\n" || d == "\r" || d == " " || d == "\t" || d == "\u{3000}" { break }
                if symbolCharacters.contains(d) { break }
                if d == "/", i + 1 < chars.count, chars[i + 1] == "/" { break }
                text.append(d)
                i += 1
            }
            if text.isEmpty {
                throw PseudoError.syntax(line: line, message: "読めない文字: \(c)")
            }
            tokens.append(Token(kind: .identifier(text), text: text, line: line))
        }

        tokens.append(Token(kind: .end, text: "", line: line))
        return tokens
    }
}

/// 擬似言語の読み込み・実行で起きる異常。
public enum PseudoError: Error, Equatable, CustomStringConvertible {
    case syntax(line: Int, message: String)
    case runtime(line: Int, message: String)
    case limit(String)

    public var description: String {
        switch self {
        case .syntax(let line, let message):
            return "\(line) 行目: \(message)"
        case .runtime(let line, let message):
            return "\(line) 行目: \(message)"
        case .limit(let message):
            return message
        }
    }
}
