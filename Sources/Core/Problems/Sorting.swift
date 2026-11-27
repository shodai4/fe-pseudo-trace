import Foundation

/// 並べ替えと探索の 5 問（応用）。
public enum Sorting {
    public static let binarySearch = Problem(
        id: "binary-search",
        number: 5,
        title: "二分探索",
        summary: "範囲を半分に絞りながら、目的の値を探す",
        difficulty: 2,
        isFree: false,
        tag: "探索",
        source: """
        整数型の配列: a ← {2, 5, 8, 12, 17}
        整数型: key ← 17
        整数型: low ← 1
        整数型: high ← a の要素数
        整数型: mid ← 0
        整数型: found ← 0
        while (low ≦ high)
            mid ← (low + high) ÷ 2
            if (a[mid] = key)
                found ← mid
                low ← high + 1
            elseif (a[mid] < key)
                low ← mid + 1
            else
                high ← mid - 1
            endif
        endwhile
        """,
        structures: [
            StructureSpec(kind: .array, title: "配列 a", body: "a")
        ],
        quizzes: [
            QuizSpec(
                id: "binary-q1",
                atLine: 9,
                occurrence: 1,
                question: "1 回目の比較のとき、mid はいくつ？",
                probe: .value("mid"),
                distractors: ["1", "4"],
                explanation: "(1 + 5) ÷ 2 = 3。整数の割り算なので、端数は切り捨てる。"
            ),
            QuizSpec(
                id: "binary-q2",
                atLine: 9,
                occurrence: 2,
                question: "2 回目の比較のとき、mid はいくつ？",
                probe: .value("mid"),
                distractors: ["3", "5"],
                explanation: "a[3] が 17 より小さいので low を 4 に上げる。次は (4 + 5) ÷ 2 = 4。"
            )
        ],
        explanation: """
        1 回の比較で候補が半分になるので、5 個なら 3 回で見つかる。mid の計算を切り捨てにしているため、low と high の更新を間違えると無限ループになる。見つけたあと low を high + 1 にして抜けるのが定石。
        """,
        watchNames: ["a", "key", "low", "high", "mid", "found"],
        expectations: [
            .int("found", 5),
            .int("mid", 5)
        ]
    )

    public static let bubble = Problem(
        id: "bubble",
        number: 6,
        title: "バブルソート",
        summary: "隣どうしを比べて、大きい値を後ろへ運ぶ",
        difficulty: 2,
        isFree: false,
        tag: "並べ替え",
        source: """
        整数型の配列: a ← {5, 3, 8, 1}
        整数型: n ← a の要素数
        整数型: i, j, t, m
        for (i を 1 から n - 1 まで 1 ずつ増やす)
            m ← n - i
            for (j を 1 から m まで 1 ずつ増やす)
                if (a[j] > a[j + 1])
                    t ← a[j]
                    a[j] ← a[j + 1]
                    a[j + 1] ← t
                endif
            endfor
        endfor
        """,
        structures: [
            StructureSpec(kind: .array, title: "配列 a", body: "a")
        ],
        quizzes: [
            QuizSpec(
                id: "bubble-q1",
                atLine: 9,
                occurrence: 1,
                question: "最初の交換の直前、a はどうなっている？",
                probe: .array("a"),
                distractors: ["{3, 5, 8, 1}", "{5, 8, 3, 1}"],
                explanation: "a[1] = 5 と a[2] = 3 を比べ、5 のほうが大きいので交換する。交換の直前はまだ元の並び。"
            ),
            QuizSpec(
                id: "bubble-q2",
                atLine: 6,
                occurrence: 3,
                question: "3 周目（i = 3）の内側に入るとき、a は？",
                probe: .array("a"),
                distractors: ["{3, 5, 1, 8}", "{1, 3, 5, 8}"],
                explanation: "2 周目までで 8 と 5 が後ろへ固まった。3 周目は先頭の 3 と 1 を比べるだけ。"
            )
        ],
        explanation: """
        内側のループを 1 周するたびに、残りの最大値が右端に固まる。だから次の周は範囲を 1 つずつ狭められる（m = n - i）。交換の 3 行は、t に退避してから入れ替える。
        """,
        watchNames: ["a", "i", "j", "t"],
        expectations: [
            .sortedAscending("a"),
            .arrayOfInts("a", [1, 3, 5, 8])
        ]
    )

    public static let selection = Problem(
        id: "selection",
        number: 7,
        title: "選択ソート",
        summary: "残りの最小値を選んで、先頭に置いていく",
        difficulty: 2,
        isFree: false,
        tag: "並べ替え",
        source: """
        整数型の配列: a ← {5, 3, 8, 1}
        整数型: n ← a の要素数
        整数型: i, j, min, t, s
        for (i を 1 から n - 1 まで 1 ずつ増やす)
            min ← i
            s ← i + 1
            for (j を s から n まで 1 ずつ増やす)
                if (a[j] < a[min])
                    min ← j
                endif
            endfor
            if (min ≠ i)
                t ← a[i]
                a[i] ← a[min]
                a[min] ← t
            endif
        endfor
        """,
        structures: [
            StructureSpec(kind: .array, title: "配列 a", body: "a")
        ],
        quizzes: [
            QuizSpec(
                id: "selection-q1",
                atLine: 8,
                occurrence: 2,
                question: "この時点で min はいくつ？",
                probe: .value("min"),
                distractors: ["1", "3"],
                explanation: "a[2] = 3 が a[1] = 5 より小さかったので min は 2。次は a[3] = 8 と比べる。"
            ),
            QuizSpec(
                id: "selection-q2",
                atLine: 12,
                occurrence: 1,
                question: "1 周目の交換前、min はいくつ？",
                probe: .value("min"),
                distractors: ["1", "3"],
                explanation: "残りの最小値は a[4] = 1。min は 4 になっていて、a[1] と交換する。"
            )
        ],
        explanation: """
        バブルソートと違い、交換は 1 周につき 1 回だけ。最小値の位置 min を覚えておき、ループを抜けてから交換する。min ≠ i の判定は、自分自身との無駄な交換を避けるため。
        """,
        watchNames: ["a", "i", "j", "min", "t"],
        expectations: [
            .sortedAscending("a"),
            .arrayOfInts("a", [1, 3, 5, 8])
        ]
    )

    public static let insertion = Problem(
        id: "insertion",
        number: 8,
        title: "挿入ソート",
        summary: "整った部分に、今の値を差し込む",
        difficulty: 2,
        isFree: false,
        tag: "並べ替え",
        source: """
        整数型の配列: a ← {5, 3, 8, 1}
        整数型: n ← a の要素数
        整数型: i, j, key
        for (i を 2 から n まで 1 ずつ増やす)
            key ← a[i]
            j ← i - 1
            while (j ≧ 1 かつ a[j] > key)
                a[j + 1] ← a[j]
                j ← j - 1
            endwhile
            a[j + 1] ← key
        endfor
        """,
        structures: [
            StructureSpec(kind: .array, title: "配列 a", body: "a")
        ],
        quizzes: [
            QuizSpec(
                id: "insertion-q1",
                atLine: 8,
                occurrence: 1,
                question: "最初のずらしの直前、key はいくつ？",
                probe: .value("key"),
                distractors: ["5", "8"],
                explanation: "i = 2 で key ← a[2] = 3。5 を 1 つ右へずらして、空いた所に 3 を入れる。"
            ),
            QuizSpec(
                id: "insertion-q2",
                atLine: 11,
                occurrence: 3,
                question: "a に 1 を差し込む直前、a は？",
                probe: .array("a"),
                distractors: ["{3, 5, 8, 1}", "{1, 3, 5, 8}"],
                explanation: "8・5・3 が 1 つずつ右へずれた。a[1] に残った 3 は、次の行で 1 に上書きされる。"
            )
        ],
        explanation: """
        左側を「整った部分」として保ち、右の値を 1 つ取り出して適切な位置へ差し込む。ずらしながら進むので、要素が多いほど後ろの while が長くなる。ほぼ整ったデータには強い。
        """,
        watchNames: ["a", "i", "j", "key"],
        expectations: [
            .sortedAscending("a"),
            .arrayOfInts("a", [1, 3, 5, 8])
        ]
    )

    public static let quick = Problem(
        id: "quick",
        number: 9,
        title: "クイックソート",
        summary: "基準値で左右に分け、それぞれを再び並べる",
        difficulty: 3,
        isFree: false,
        tag: "再帰",
        source: """
        ○: sort(整数型の配列: a, 整数型: L, R)
            整数型: i, j, pivot, t
            if (L < R)
                pivot ← a[R]
                i ← L - 1
                for (j を L から R - 1 まで 1 ずつ増やす)
                    if (a[j] < pivot)
                        i ← i + 1
                        t ← a[i]
                        a[i] ← a[j]
                        a[j] ← t
                    endif
                endfor
                t ← a[i + 1]
                a[i + 1] ← a[R]
                a[R] ← t
                sort(a, L, i)
                sort(a, i + 2, R)
            endif
        endfunction
        整数型の配列: a ← {7, 2, 9, 4, 3}
        sort(a, 1, 5)
        """,
        structures: [
            StructureSpec(kind: .array, title: "配列 a", body: "a"),
            StructureSpec(kind: .recursion, title: "呼び出し")
        ],
        quizzes: [
            QuizSpec(
                id: "quick-q1",
                atLine: 6,
                occurrence: 1,
                question: "分割を始めるとき、基準値はいくつ？",
                probe: .value("pivot"),
                distractors: ["7", "2"],
                explanation: "右端 a[5] = 3 を基準値にする。これより小さい値を左へ集める。"
            ),
            QuizSpec(
                id: "quick-q2",
                atLine: 14,
                occurrence: 1,
                question: "小さい値を左へ寄せ終えたとき、i はいくつ？",
                probe: .value("i"),
                distractors: ["0", "2"],
                explanation: "3 より小さいのは 2 だけ。i は 1 になり、a[1] と a[2] が入れ替わる。"
            )
        ],
        explanation: """
        右端を基準値にし、小さいものを左へ寄せてから基準値を間に置く。すると基準値の位置が確定するので、左右を同じ手順で再び並べる。配列は参照渡しなので、関数の中で書き換えた内容がそのまま呼び出し元に残る。
        """,
        watchNames: ["a", "pivot", "i", "j", "L", "R"],
        expectations: [
            .sortedAscending("a"),
            .arrayOfInts("a", [2, 3, 4, 7, 9])
        ]
    )
}
