import FePseudoTraceCore
import SwiftUI

/// コードの表示。いまの行だけを静かに強調し、必要なら自動で追いかける。
@MainActor
struct CodePanel: View {
    let lines: [String]
    let currentLine: Int
    let fontSize: Double

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { pair in
                        row(number: pair.offset + 1, text: pair.element)
                            .id(pair.offset + 1)
                    }
                }
                .padding(.vertical, 7)
                .padding(.horizontal, 5)
            }
            .frame(maxHeight: 318)
            .onAppear {
                if currentLine > 0 {
                    proxy.scrollTo(currentLine, anchor: .center)
                }
            }
            .onChange(of: currentLine) { _, newLine in
                guard newLine > 0 else { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(newLine, anchor: .center)
                }
            }
        }
    }

    @ViewBuilder
    private func row(number: Int, text: String) -> some View {
        let isCurrent = number == currentLine
        HStack(alignment: .top, spacing: 7) {
            Text("\(number)")
                .font(Theme.mono(9))
                .foregroundStyle(isCurrent ? Theme.accent : Theme.inkFaint)
                .frame(width: 15, alignment: .trailing)
                .padding(.top, 1.5)
            Text(text.isEmpty ? " " : text)
                .font(Theme.mono(fontSize))
                .foregroundStyle(isCurrent ? Theme.ink : Theme.ink.opacity(0.80))
                .lineSpacing(1.5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 2.5)
        .padding(.horizontal, 5)
        .background(isCurrent ? Theme.accentFill : Color.clear)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(isCurrent ? Theme.accent : Color.clear)
                .frame(width: 2)
        }
    }
}
