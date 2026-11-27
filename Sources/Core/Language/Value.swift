import Foundation

/// 擬似言語の値。
///
/// 配列だけは参照型の箱に入れる。関数に配列を渡したとき、呼び出し元の配列が
/// そのまま書き換わる（IPA の擬似言語と同じ、配列は参照渡し）ようにするため。
/// ステップごとの記録には `deepCopy()` を取ってから入れるので、過去の状態は動かない。
public final class ArrayValue {
    public var elements: [Value]

    public init(_ elements: [Value] = []) {
        self.elements = elements
    }

    public func copy() -> ArrayValue {
        ArrayValue(elements.map { $0.deepCopy() })
    }
}

public indirect enum Value: Equatable {
    case undefined
    case int(Int)
    case double(Double)
    case string(String)
    case bool(Bool)
    case array(ArrayValue)

    public var isArray: Bool {
        if case .array = self { return true }
        return false
    }

    public var arrayElements: [Value]? {
        if case .array(let box) = self { return box.elements }
        return nil
    }

    public var intValue: Int? {
        switch self {
        case .int(let v): return v
        case .double(let v): return Int(v)
        default: return nil
        }
    }

    public var boolValue: Bool? {
        switch self {
        case .bool(let v): return v
        case .int(let v): return v != 0
        default: return nil
        }
    }

    public func deepCopy() -> Value {
        switch self {
        case .array(let box): return .array(box.copy())
        default: return self
        }
    }

    /// 変数ウォッチや選択肢に出す文字列。
    /// 文字列型は引用符を付けない（画面がうるさくなるため）。配列は `{4, 1, 7}`。
    public var display: String {
        switch self {
        case .undefined:
            return "未定義"
        case .int(let v):
            return String(v)
        case .double(let v):
            if v == v.rounded() && abs(v) < 1e15 {
                return String(Int(v))
            }
            var s = String(format: "%.4f", v)
            while s.hasSuffix("0") { s.removeLast() }
            if s.hasSuffix(".") { s.removeLast() }
            return s
        case .string(let s):
            return s
        case .bool(let v):
            return v ? "true" : "false"
        case .array(let box):
            let inner = box.elements.map { $0.arrayElementDisplay }.joined(separator: ", ")
            return "{" + inner + "}"
        }
    }

    /// 配列の中身を並べるときの表記。文字列は引用符で囲む。
    public var arrayElementDisplay: String {
        if case .string(let s) = self { return "\"" + s + "\"" }
        return display
    }

    /// 解説文に差し込むときの表記。文字列だけ「」で囲む。
    public var quoted: String {
        if case .string(let s) = self { return "「" + s + "」" }
        return display
    }

    public static func == (lhs: Value, rhs: Value) -> Bool {
        switch (lhs, rhs) {
        case (.undefined, .undefined):
            return true
        case (.int(let a), .int(let b)):
            return a == b
        case (.double(let a), .double(let b)):
            return a == b
        case (.double(let a), .int(let b)):
            return a == Double(b)
        case (.int(let a), .double(let b)):
            return Double(a) == b
        case (.string(let a), .string(let b)):
            return a == b
        case (.bool(let a), .bool(let b)):
            return a == b
        case (.array(let a), .array(let b)):
            return a.elements == b.elements
        default:
            return false
        }
    }
}

/// 変数 1 つ分。並び順を持たせたいので辞書ではなく配列で持つ。
public struct NamedValue: Equatable {
    public var name: String
    public var value: Value

    public init(_ name: String, _ value: Value) {
        self.name = name
        self.value = value
    }
}

public enum VarType: String, Equatable {
    case int = "整数型"
    case double = "実数型"
    case string = "文字列型"
    case bool = "論理型"

    public var elementName: String { rawValue }

    public static func parse(_ text: String) -> (VarType, isArray: Bool)? {
        if text.hasSuffix("の配列") {
            let base = String(text.dropLast("の配列".count))
            guard let t = VarType(rawValue: base) else { return nil }
            return (t, true)
        }
        guard let t = VarType(rawValue: text) else { return nil }
        return (t, false)
    }

    public var zero: Value {
        switch self {
        case .int: return .int(0)
        case .double: return .double(0)
        case .string: return .string("")
        case .bool: return .bool(false)
        }
    }
}
