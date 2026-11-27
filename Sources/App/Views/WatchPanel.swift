import FePseudoTraceCore
import SwiftUI

/// 変数の一覧。直前の 1 行で変わった値だけ、そっと色を付ける。
@MainActor
struct WatchPanel: View {
    let values: [NamedValue]
    let changed: [String]
    let stepID: Int

    private let columns = [
        GridItem(.flexible(), spacing: 6, alignment: .leading),
        GridItem(.flexible(), spacing: 6, alignment: .leading)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("変数")
                    .font(Theme.mono(9))
                    .tracking(0.8)
                    .foregroundStyle(Theme.inkFaint)
                Spacer()
                Text("\(values.count)")
                    .font(Theme.mono(8))
                    .foregroundStyle(Theme.inkFaint)
            }

            if values.isEmpty {
                Text("まだ変数はない")
                    .font(Theme.mono(9))
                    .foregroundStyle(Theme.inkFaint)
                    .padding(.vertical, 6)
            } else {
                LazyVGrid(columns: columns, alignment: .leading, spacing: 6) {
                    ForEach(values, id: \.name) { item in
                        chip(item)
                    }
                }
            }
        }
        .animation(.easeOut(duration: 0.18), value: stepID)
    }

    private func chip(_ item: NamedValue) -> some View {
        let isChanged = changed.contains(item.name)
        return HStack(spacing: 6) {
            Text(item.name)
                .font(Theme.mono(9))
                .foregroundStyle(Theme.inkSoft)
                .lineLimit(1)
                .layoutPriority(1)
            Spacer(minLength: 2)
            Text(item.value.display)
                .font(Theme.mono(11, weight: .medium))
                .foregroundStyle(isChanged ? Theme.accent : Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(isChanged ? Theme.accentFill : Theme.panelDeep)
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .stroke(isChanged ? Theme.accent.opacity(0.45) : Theme.hairline, lineWidth: 1)
        )
    }
}
