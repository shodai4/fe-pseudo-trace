import Foundation

/// コードの 1 行が、スマホの幅に収まるかの見積もり。
///
/// 文字数ではなく、和文はほぼ全角・英数は半角として幅を出す。
/// 11pt の等幅で、iPhone の幅 375pt から余白を引いた約 300pt を上限にする。
public enum CodeMetrics {
    public static func isWide(_ character: Character) -> Bool {
        guard let scalar = character.unicodeScalars.first else { return false }
        switch scalar.value {
        case 0x1100...0x115F,
             0x2E80...0x303E,
             0x3041...0x33FF,
             0x3400...0x4DBF,
             0x4E00...0x9FFF,
             0xA000...0xA4CF,
             0xAC00...0xD7A3,
             0xF900...0xFAFF,
             0xFE30...0xFE4F,
             0xFF00...0xFF60,
             0xFFE0...0xFFE6:
            return true
        default:
            return false
        }
    }

    /// 11pt の等幅で見たときの、おおよその幅（pt）。
    public static func width(_ line: String, fontSize: Double = 11) -> Double {
        var total = 0.0
        for character in line {
            total += isWide(character) ? fontSize * 0.98 : fontSize * 0.56
        }
        return total
    }
}
