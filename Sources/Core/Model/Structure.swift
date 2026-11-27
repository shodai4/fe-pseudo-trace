import Foundation

/// 図解の種類。
public enum StructureKind: String, Equatable {
    case array
    case stack
    case queue
    case linkedList
    case tree
    case recursion
}

/// どの変数をどう描くかの指定。名前は問題コードの変数名と一致させる。
public struct StructureSpec: Equatable {
    public var kind: StructureKind
    public var title: String
    /// 配列（array）本体、またはスタック・キューの本体。
    public var body: String?
    /// スタックの上端、キューの先頭・末尾、連結リストの先頭、木の根。
    public var top: String?
    public var front: String?
    public var rear: String?
    public var head: String?
    public var root: String?
    /// 連結リスト・木の値・次・左右。
    public var values: String?
    public var next: String?
    public var left: String?
    public var right: String?
    /// たどった順を残す配列（木の探索）。
    public var order: String?

    public init(
        kind: StructureKind,
        title: String,
        body: String? = nil,
        top: String? = nil,
        front: String? = nil,
        rear: String? = nil,
        head: String? = nil,
        root: String? = nil,
        values: String? = nil,
        next: String? = nil,
        left: String? = nil,
        right: String? = nil,
        order: String? = nil
    ) {
        self.kind = kind
        self.title = title
        self.body = body
        self.top = top
        self.front = front
        self.rear = rear
        self.head = head
        self.root = root
        self.values = values
        self.next = next
        self.left = left
        self.right = right
        self.order = order
    }
}

// MARK: - 描くための形

public struct ArrayCell: Identifiable, Equatable {
    public var id: Int
    public var index: Int
    public var text: String
    public var read: Bool
    public var written: Bool
    public var empty: Bool

    public init(id: Int, index: Int, text: String, read: Bool = false, written: Bool = false, empty: Bool = false) {
        self.id = id
        self.index = index
        self.text = text
        self.read = read
        self.written = written
        self.empty = empty
    }
}

public struct ArrayModel: Equatable {
    public var title: String
    public var cells: [ArrayCell]
    /// 添字を出すか（配列は 1 始まりの添字を見せたい）。
    public var showIndex: Bool
}

public struct StackModel: Equatable {
    public var title: String
    public var cells: [ArrayCell]
    public var topIndex: Int
    public var isPush: Bool
    public var isPop: Bool
    public var caption: String
}

public struct QueueModel: Equatable {
    public var title: String
    public var cells: [ArrayCell]
    public var frontIndex: Int
    public var rearIndex: Int
    public var isEnqueue: Bool
    public var isDequeue: Bool
    public var caption: String
}

public struct ListNodeModel: Identifiable, Equatable {
    public var id: Int
    public var index: Int
    public var valueText: String
    public var nextIndex: Int?
    public var isHead: Bool
    public var isFresh: Bool
    public var isDetached: Bool
}

public struct ListModel: Equatable {
    public var title: String
    public var nodes: [ListNodeModel]
    public var headText: String
    public var caption: String
}

public struct TreeNodeModel: Identifiable, Equatable {
    public var id: Int
    public var index: Int
    public var valueText: String
    /// 木の横位置（0 から）。深さ優先で左から順に振る。
    public var column: Int
    public var depth: Int
    public var isVisited: Bool
    public var isCurrent: Bool
}

public struct TreeModel: Equatable {
    public var title: String
    public var nodes: [TreeNodeModel]
    public var edges: [TreeEdge]
    public var columns: Int
    public var depth: Int
    public var orderText: String
    public var caption: String
}

public struct TreeEdge: Identifiable, Equatable {
    public var id: String
    public var from: Int
    public var to: Int
    public var isLeft: Bool
}

public struct FrameRow: Identifiable, Equatable {
    public var id: Int
    public var name: String
    public var detail: String
    public var returned: String?
    public var isActive: Bool
}

public struct RecursionModel: Equatable {
    public var title: String
    public var frames: [FrameRow]
    public var caption: String
}

// MARK: - 組み立て

public enum StructureBuilder {
    /// スタック・キューの本体として見せる、埋まっている範囲。
    static func cells(
        array: [Value],
        from: Int,
        to: Int,
        reads: [AccessRef],
        writes: [AccessRef],
        name: String
    ) -> [ArrayCell] {
        let lower = max(1, from)
        let upper = min(array.count, to)
        guard lower <= upper else { return [] }
        return (lower...upper).map { index in
            ArrayCell(
                id: index,
                index: index,
                text: array[index - 1].display,
                read: reads.contains(AccessRef(name: name, index: index)),
                written: writes.contains(AccessRef(name: name, index: index)),
                empty: false
            )
        }
    }

    public static func arrayModel(spec: StructureSpec, step: TraceStep) -> ArrayModel? {
        guard let body = spec.body,
              let values = step.value(of: body)?.arrayElements else { return nil }
        let cells = values.enumerated().map { offset, value in
            ArrayCell(
                id: offset + 1,
                index: offset + 1,
                text: value.display,
                read: step.wasRead(name: body, index: offset + 1),
                written: step.wasWritten(name: body, index: offset + 1)
            )
        }
        return ArrayModel(title: spec.title, cells: cells, showIndex: true)
    }

    public static func stackModel(spec: StructureSpec, step: TraceStep, previous: TraceStep? = nil) -> StackModel? {
        guard let body = spec.body,
              let values = step.value(of: body)?.arrayElements else { return nil }
        let top = spec.top.flatMap { step.value(of: $0)?.intValue } ?? 0
        let previousTop = spec.top.flatMap { previous?.value(of: $0)?.intValue } ?? top
        let visibleTop = max(top, min(values.count, 1))
        var cells = cells(
            array: values,
            from: 1,
            to: max(visibleTop, 1),
            reads: step.reads,
            writes: step.writes,
            name: body
        )
        if cells.isEmpty {
            cells = [ArrayCell(id: 1, index: 1, text: "空", empty: true)]
        }
        let isPush = top > previousTop
        let isPop = top < previousTop
        let caption: String
        if isPush {
            caption = "上に積んだ（\(spec.top ?? "top") = \(top)）"
        } else if isPop {
            caption = "上から取り出した（\(spec.top ?? "top") = \(top)）"
        } else {
            caption = "\(spec.top ?? "top") = \(top) ／ 要素数 \(max(top, 0))"
        }
        return StackModel(title: spec.title, cells: cells, topIndex: top, isPush: isPush, isPop: isPop, caption: caption)
    }

    public static func queueModel(spec: StructureSpec, step: TraceStep, previous: TraceStep? = nil) -> QueueModel? {
        guard let body = spec.body,
              let values = step.value(of: body)?.arrayElements else { return nil }
        let front = spec.front.flatMap { step.value(of: $0)?.intValue } ?? 1
        let rear = spec.rear.flatMap { step.value(of: $0)?.intValue } ?? 0
        let previousFront = spec.front.flatMap { previous?.value(of: $0)?.intValue } ?? front
        let previousRear = spec.rear.flatMap { previous?.value(of: $0)?.intValue } ?? rear
        let cells = self.cells(
            array: values,
            from: min(front, rear),
            to: rear,
            reads: step.reads,
            writes: step.writes,
            name: body
        )
        let isEnqueue = rear > previousRear
        let isDequeue = front > previousFront
        let caption: String
        if isEnqueue {
            caption = "末尾に加えた（\(spec.rear ?? "rear") = \(rear)）"
        } else if isDequeue {
            caption = "先頭から取り出した（\(spec.front ?? "front") = \(front)）"
        } else if front > rear {
            caption = "空（\(spec.front ?? "front") = \(front)、\(spec.rear ?? "rear") = \(rear)）"
        } else {
            caption = "\(spec.front ?? "front") = \(front) ／ \(spec.rear ?? "rear") = \(rear)"
        }
        return QueueModel(
            title: spec.title,
            cells: cells,
            frontIndex: front,
            rearIndex: rear,
            isEnqueue: isEnqueue,
            isDequeue: isDequeue,
            caption: caption
        )
    }

    public static func listModel(spec: StructureSpec, step: TraceStep) -> ListModel? {
        guard let valuesName = spec.values,
              let nextName = spec.next,
              let values = step.value(of: valuesName)?.arrayElements,
              let nexts = step.value(of: nextName)?.arrayElements,
              let headName = spec.head,
              let head = step.value(of: headName)?.intValue else { return nil }

        var nodes: [ListNodeModel] = []
        var visited = Set<Int>()
        var current = head
        var guardCount = 0
        while current >= 1 && current <= values.count && guardCount < values.count + 1 {
            guardCount += 1
            if !visited.insert(current).inserted { break }
            let nextValue = nexts[current - 1].intValue ?? 0
            nodes.append(
                ListNodeModel(
                    id: current,
                    index: current,
                    valueText: values[current - 1].display,
                    nextIndex: nextValue >= 1 && nextValue <= values.count ? nextValue : nil,
                    isHead: current == head,
                    isFresh: step.writes.contains { ($0.name == nextName || $0.name == valuesName) && $0.index == current },
                    isDetached: false
                )
            )
            current = nextValue
        }

        // リストにつながっていない節のうち、値が残っているもの（削除の印は負の数）
        let linked = Set(nodes.map(\.index))
        if !values.isEmpty {
            for index in 1...values.count where !linked.contains(index) {
                let isRemoved = (values[index - 1].intValue ?? 0) < 0
                if !isRemoved { continue }
                nodes.append(
                    ListNodeModel(
                        id: index,
                        index: index,
                        valueText: "削除",
                        nextIndex: nil,
                        isHead: false,
                        isFresh: false,
                        isDetached: true
                    )
                )
            }
        }

        let caption: String
        if let written = step.writes.first(where: { $0.name == nextName }) {
            caption = "\(written.index) 番の「次」を書き換えた"
        } else if step.isChanged(headName) {
            caption = "\(headName) を \(head) にした"
        } else if nodes.isEmpty {
            caption = "空のリスト"
        } else {
            caption = "\(headName) = \(head) ／ 節 \(nodes.filter { !$0.isDetached }.count) 個"
        }
        return ListModel(
            title: spec.title,
            nodes: nodes,
            headText: head >= 1 ? String(head) : "なし",
            caption: caption
        )
    }

    public static func treeModel(spec: StructureSpec, step: TraceStep) -> TreeModel? {
        guard let valuesName = spec.values,
              let leftName = spec.left,
              let rightName = spec.right,
              let values = step.value(of: valuesName)?.arrayElements,
              let lefts = step.value(of: leftName)?.arrayElements,
              let rights = step.value(of: rightName)?.arrayElements,
              let rootName = spec.root,
              let root = step.value(of: rootName)?.intValue else { return nil }
        guard root >= 1 && root <= values.count else { return nil }

        var nodes: [TreeNodeModel] = []
        var edges: [TreeEdge] = []
        var column = 0
        var maxDepth = 0
        var seen = Set<Int>()

        // 通りがけ順で横位置を決める（節が重ならない）
        func walk(_ index: Int, depth: Int) {
            guard index >= 1 && index <= values.count, !seen.contains(index), depth < 12 else { return }
            seen.insert(index)
            maxDepth = max(maxDepth, depth)
            let l = lefts[index - 1].intValue ?? 0
            let r = rights[index - 1].intValue ?? 0
            if l >= 1 && l <= values.count { walk(l, depth: depth + 1) }
            let myColumn = column
            column += 1
            let isCurrent = step.reads.contains { $0.name == valuesName && $0.index == index }
            let isVisited = step.writes.contains { $0.name == valuesName && $0.index == index }
                || (spec.order.flatMap { orderName in
                    (step.value(of: orderName)?.arrayElements ?? []).contains { $0.intValue == (values[index - 1].intValue ?? -1) }
                } ?? false)
            nodes.append(
                TreeNodeModel(
                    id: index,
                    index: index,
                    valueText: values[index - 1].display,
                    column: myColumn,
                    depth: depth,
                    isVisited: isVisited,
                    isCurrent: isCurrent
                )
            )
            if r >= 1 && r <= values.count {
                edges.append(TreeEdge(id: "\(index)-\(r)", from: index, to: r, isLeft: false))
                walk(r, depth: depth + 1)
            }
            if l >= 1 && l <= values.count {
                edges.append(TreeEdge(id: "\(index)-\(l)", from: index, to: l, isLeft: true))
            }
        }
        walk(root, depth: 0)
        nodes.sort { $0.column < $1.column }

        var orderText = ""
        if let orderName = spec.order, let orderValues = step.value(of: orderName)?.arrayElements {
            let items = orderValues.compactMap { $0.intValue }.filter { $0 != 0 }
            orderText = items.map(String.init).joined(separator: " → ")
        }
        let caption: String
        if let current = nodes.first(where: { $0.isCurrent }) {
            caption = "\(current.valueText) を見ている"
        } else if nodes.isEmpty {
            caption = "空の木"
        } else {
            caption = "\(rootName) = \(root) ／ 節 \(nodes.count) 個"
        }
        return TreeModel(
            title: spec.title,
            nodes: nodes,
            edges: edges,
            columns: max(column, 1),
            depth: maxDepth,
            orderText: orderText,
            caption: caption
        )
    }

    public static func recursionModel(spec: StructureSpec, step: TraceStep) -> RecursionModel {
        let frames = step.frames.map { frame -> FrameRow in
            var detail = frame.args.map { "\($0.name) = \($0.value.display)" }.joined(separator: "、")
            if detail.isEmpty { detail = "main" }
            return FrameRow(
                id: frame.id,
                name: frame.name,
                detail: detail,
                returned: frame.returned?.display,
                isActive: frame.id == step.frames.count - 1
            )
        }
        let depth = step.frames.count
        let caption: String
        if depth <= 1 {
            caption = "呼び出しは 1 段（main のみ）"
        } else {
            caption = "\(depth - 1) 段の入れ子"
        }
        return RecursionModel(title: spec.title, frames: frames, caption: caption)
    }
}
