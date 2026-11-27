import FePseudoTraceCore
import SwiftUI
import UIKit

/// 色と字。紙の白と墨、合図の錆青。夜は墨の上に紙の文字。
enum Theme {
    static let paper = Color(light: 0xF7F6F2, dark: 0x111316)
    static let panel = Color(light: 0xFFFFFF, dark: 0x1A1D21)
    static let panelDeep = Color(light: 0xF1EFE9, dark: 0x15181B)
    static let ink = Color(light: 0x1B1B1C, dark: 0xE9E6DF)
    static let inkSoft = Color(light: 0x1B1B1C, dark: 0xE9E6DF).opacity(0.58)
    static let inkFaint = Color(light: 0x1B1B1C, dark: 0xE9E6DF).opacity(0.38)
    static let accent = Color(light: 0x3E6172, dark: 0x82A9BA)
    static let accentFill = Color(light: 0x3E6172, dark: 0x82A9BA).opacity(0.12)
    static let hairline = Color(light: 0x1B1B1C, dark: 0xE9E6DF).opacity(0.12)
    static let hairlineStrong = Color(light: 0x1B1B1C, dark: 0xE9E6DF).opacity(0.22)
    static let correct = Color(light: 0x3F6B4C, dark: 0x8FB99A)
    static let wrong = Color(light: 0x8C3A32, dark: 0xD3938A)
    static let gold = Color(light: 0x8A6A34, dark: 0xC7A566)

    static func label(_ size: CGFloat = 12, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    static func mono(_ size: CGFloat = 11, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func serif(_ size: CGFloat = 26, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light)
        })
    }
}

extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// 1pt の罫線。
@MainActor
struct Hairline: View {
    var body: some View {
        Rectangle()
            .fill(Theme.hairline)
            .frame(height: 1)
    }
}

/// 節の見出し。小さな等幅の文字と罫線。
@MainActor
struct SectionMark: View {
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(text)
                .font(Theme.mono(9))
                .foregroundStyle(Theme.inkFaint)
                .tracking(0.8)
            Hairline()
        }
    }
}
