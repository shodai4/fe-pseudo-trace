import FePseudoTraceCore
import SwiftUI

/// データ構造の図解。種類ごとに形を変える。
@MainActor
struct StructurePanel: View {
    let spec: StructureSpec
    let step: TraceStep
    let previous: TraceStep?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let caption = caption {
                Text(caption)
                    .font(Theme.mono(9))
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(2)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var content: some View {
        switch spec.kind {
        case .array:
            if let model = StructureBuilder.arrayModel(spec: spec, step: step) {
                ArrayCellsView(model: model)
            } else {
                placeholder
            }
        case .stack:
            if let model = StructureBuilder.stackModel(spec: spec, step: step, previous: previous) {
                StackView(model: model)
            } else {
                placeholder
            }
        case .queue:
            if let model = StructureBuilder.queueModel(spec: spec, step: step, previous: previous) {
                QueueView(model: model)
            } else {
                placeholder
            }
        case .linkedList:
            if let model = StructureBuilder.listModel(spec: spec, step: step) {
                ListView(model: model)
            } else {
                placeholder
            }
        case .tree:
            if let model = StructureBuilder.treeModel(spec: spec, step: step) {
                TreeView(model: model)
            } else {
                placeholder
            }
        case .recursion:
            RecursionView(model: StructureBuilder.recursionModel(spec: spec, step: step))
        }
    }

    private var caption: String? {
        switch spec.kind {
        case .array:
            return nil
        case .stack:
            return StructureBuilder.stackModel(spec: spec, step: step, previous: previous)?.caption
        case .queue:
            return StructureBuilder.queueModel(spec: spec, step: step, previous: previous)?.caption
        case .linkedList:
            return StructureBuilder.listModel(spec: spec, step: step)?.caption
        case .tree:
            return StructureBuilder.treeModel(spec: spec, step: step)?.caption
        case .recursion:
            return StructureBuilder.recursionModel(spec: spec, step: step).caption
        }
    }

    private var placeholder: some View {
        Text("まだ準備ができていない")
            .font(Theme.mono(9))
            .foregroundStyle(Theme.inkFaint)
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .center)
    }
}

// MARK: - 配列

@MainActor
struct ArrayCellsView: View {
    let model: ArrayModel

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 5) {
                ForEach(model.cells) { cell in
                    VStack(spacing: 3) {
                        Text("\(cell.index)")
                            .font(Theme.mono(8))
                            .foregroundStyle(Theme.inkFaint)
                        Text(cell.text)
                            .font(Theme.mono(12.5))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(minWidth: 30)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 7)
                            .background(cell.written ? Theme.accentFill : Theme.panelDeep)
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .stroke(cell.read ? Theme.accent.opacity(0.7) : Theme.hairline, lineWidth: 1)
                            )
                    }
                }
            }
            .padding(.vertical, 2)
            .animation(.easeOut(duration: 0.18), value: model.cells)
        }
    }
}

// MARK: - スタック

@MainActor
struct StackView: View {
    let model: StackModel

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 3) {
                ForEach(model.cells.sorted { $0.index > $1.index }) { cell in
                    HStack(spacing: 7) {
                        Text(cell.text)
                            .font(Theme.mono(12))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 74, alignment: .leading)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(cell.written ? Theme.accentFill : Theme.panelDeep)
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .stroke(cell.read ? Theme.accent.opacity(0.7) : Theme.hairline, lineWidth: 1)
                            )
                        Text("st[\(cell.index)]")
                            .font(Theme.mono(8))
                            .foregroundStyle(Theme.inkFaint)
                        if cell.index == model.topIndex {
                            Text("← top")
                                .font(Theme.mono(8))
                                .foregroundStyle(Theme.accent)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(.vertical, 2)
            .animation(.easeOut(duration: 0.18), value: model.cells)
        }
        .frame(height: 116)
    }
}

// MARK: - キュー

@MainActor
struct QueueView: View {
    let model: QueueModel

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if model.cells.isEmpty {
                Text("空")
                    .font(Theme.mono(10))
                    .foregroundStyle(Theme.inkFaint)
                    .padding(.vertical, 8)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 5) {
                        ForEach(model.cells) { cell in
                            VStack(spacing: 3) {
                                Text(cell.text)
                                    .font(Theme.mono(12.5))
                                    .foregroundStyle(Theme.ink)
                                    .frame(minWidth: 30)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 7)
                                    .background(cell.written ? Theme.accentFill : Theme.panelDeep)
                                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .stroke(cell.read ? Theme.accent.opacity(0.7) : Theme.hairline, lineWidth: 1)
                                    )
                                Text("\(cell.index)")
                                    .font(Theme.mono(8))
                                    .foregroundStyle(Theme.inkFaint)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                    .animation(.easeOut(duration: 0.18), value: model.cells)
                }
                Text("front = \(model.frontIndex)　rear = \(model.rearIndex)")
                    .font(Theme.mono(8))
                    .foregroundStyle(Theme.inkFaint)
            }
        }
    }
}

// MARK: - 連結リスト

@MainActor
struct ListView: View {
    let model: ListModel

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 3) {
                    ForEach(model.nodes) { node in
                        nodeCard(node)
                        if node.id != model.nodes.last?.id {
                            Image(systemName: "arrow.right")
                                .font(.system(size: 8))
                                .foregroundStyle(Theme.inkFaint)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            Text("先頭 = \(model.headText)")
                .font(Theme.mono(8))
                .foregroundStyle(Theme.inkFaint)
        }
    }

    private func nodeCard(_ node: ListNodeModel) -> some View {
        VStack(spacing: 2) {
            Text(node.isDetached ? "削除" : node.valueText)
                .font(Theme.mono(12))
                .foregroundStyle(node.isDetached ? Theme.inkFaint : Theme.ink)
                .strikethrough(node.isDetached, color: Theme.inkFaint)
                .frame(minWidth: 34)
                .padding(.horizontal, 6)
                .padding(.vertical, 6)
                .background(node.isFresh ? Theme.accentFill : Theme.panelDeep)
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(node.isHead ? Theme.accent.opacity(0.75) : Theme.hairline, lineWidth: 1)
                )
            Text(node.isDetached ? "—" : "次 \(node.nextIndex.map { String($0) } ?? "–")")
                .font(Theme.mono(8))
                .foregroundStyle(Theme.inkFaint)
                .lineLimit(1)
        }
    }
}

// MARK: - 二分木

@MainActor
struct TreeView: View {
    let model: TreeModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TreeCanvas(model: model)
                .frame(height: 130)
            if !model.orderText.isEmpty {
                Text("たどった順  \(model.orderText)")
                    .font(Theme.mono(8))
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(2)
            }
        }
    }
}

@MainActor
private struct TreeCanvas: View {
    let model: TreeModel

    var body: some View {
        GeometryReader { geo in
            let layout = TreeLayout(model: model, size: geo.size)
            ZStack(alignment: .topLeading) {
                ForEach(model.edges) { edge in
                    Path { path in
                        path.move(to: layout.point(edge.from))
                        path.addLine(to: layout.point(edge.to))
                    }
                    .stroke(Theme.hairlineStrong, lineWidth: 1)
                }
                ForEach(model.nodes) { node in
                    Text(node.valueText)
                        .font(Theme.mono(10.5, weight: .medium))
                        .foregroundStyle(node.isCurrent ? Theme.paper : Theme.ink)
                        .frame(width: 26, height: 26)
                        .background(
                            Circle()
                                .fill(node.isCurrent ? Theme.accent : (node.isVisited ? Theme.accentFill : Theme.panelDeep))
                        )
                        .overlay(
                            Circle()
                                .stroke(node.isCurrent ? Color.clear : Theme.hairline, lineWidth: 1)
                        )
                        .position(layout.point(node.index))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

/// 通りがけ順の列と深さから、節の位置を決める。
struct TreeLayout {
    let model: TreeModel
    let size: CGSize

    func point(_ index: Int) -> CGPoint {
        guard let node = model.nodes.first(where: { $0.index == index }) else {
            return CGPoint(x: size.width / 2, y: size.height / 2)
        }
        let columns = max(model.columns, 1)
        let rows = max(model.depth + 1, 1)
        let leftPad: CGFloat = 15
        let usable = max(size.width - leftPad * 2, 1)
        let x = leftPad + usable * (CGFloat(node.column) + 0.5) / CGFloat(columns)
        let y: CGFloat
        if rows == 1 {
            y = size.height / 2
        } else {
            y = 15 + (size.height - 30) * CGFloat(node.depth) / CGFloat(rows - 1)
        }
        return CGPoint(x: x, y: y)
    }
}

// MARK: - 再帰

@MainActor
struct RecursionView: View {
    let model: RecursionModel

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(model.frames) { frame in
                    HStack(spacing: 7) {
                        Text(frame.name)
                            .font(Theme.mono(10))
                            .foregroundStyle(frame.isActive ? Theme.ink : Theme.inkSoft)
                            .frame(width: 46, alignment: .leading)
                        Text(frame.detail)
                            .font(Theme.mono(9))
                            .foregroundStyle(Theme.inkSoft)
                            .lineLimit(1)
                        Spacer(minLength: 2)
                        if let returned = frame.returned {
                            Text("→ \(returned)")
                                .font(Theme.mono(9))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(frame.isActive ? Theme.accentFill : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
            }
            .padding(.vertical, 2)
        }
        .frame(height: 112)
    }
}
