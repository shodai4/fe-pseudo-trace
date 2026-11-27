import Foundation

/// 基礎の 4 問（無料）。
public enum Basics {
    public static let swap = Problem(
        id: "swap",
        number: 1,
        title: "条件分岐と交換",
        summary: "2 つの値を、条件に応じて入れ替える",
        difficulty: 1,
        isFree: true,
        tag: "条件分岐",
        source: """
        整数型の配列: a ← {7, 3}
        整数型: t
        if (a[1] > a[2])
            t ← a[1]
            a[1] ← a[2]
            a[2] ← t
        endif
        """,
        structures: [
            StructureSpec(kind: .array, title: "配列 a", body: "a")
        ],
        quizzes: [
            QuizSpec(
                id: "swap-q1",
                atLine: 5,
                occurrence: 1,
                question: "a[1] に a[2] を入れる直前、t はいくつ？",
                probe: .value("t"),
                distractors: ["3", "0"],
                explanation: "t には a[1] の 7 が退避してある。ここで a[1] を上書きしても、7 は失われない。"
            ),
            QuizSpec(
                id: "swap-q2",
                atLine: 6,
                occurrence: 1,
                question: "a[1] を書き換えた時点で、a はどうなっている？",
                probe: .array("a"),
                distractors: ["{3, 7}", "{7, 7}"],
                explanation: "a[1] に 3 が入ったので {3, 3}。元の 7 は t にだけ残っている。"
            )
        ],
        explanation: """
        交換には、どちらか一方を先に退避する必要がある。t ← a[1] を飛ばして a[1] ← a[2] をすると、7 はどこにも残らず消えてしまう。a[2] ← t で最後に戻すのが要点。
        """,
        watchNames: ["a", "t"],
        expectations: [
            .arrayOfInts("a", [3, 7]),
            .int("t", 7)
        ]
    )

    public static let maximum = Problem(
        id: "maximum",
        number: 2,
        title: "最大値の探索",
        summary: "配列を 1 度なめて、最大値とその位置を求める",
        difficulty: 1,
        isFree: true,
        tag: "配列",
        source: """
        整数型の配列: a ← {4, 9, 2, 9, 5}
        整数型: n ← a の要素数
        整数型: max, pos, i
        max ← a[1]
        pos ← 1
        for (i を 2 から n まで 1 ずつ増やす)
            if (a[i] > max)
                max ← a[i]
                pos ← i
            endif
        endfor
        """,
        structures: [
            StructureSpec(kind: .array, title: "配列 a", body: "a")
        ],
        quizzes: [
            QuizSpec(
                id: "maximum-q1",
                atLine: 6,
                occurrence: 1,
                question: "ループを始める時点で、max はいくつ？",
                probe: .value("max"),
                distractors: ["0", "9"],
                explanation: "max の初期値は a[1] の 4。ここから 2 番目以降と比べていく。"
            ),
            QuizSpec(
                id: "maximum-q2",
                atLine: 9,
                occurrence: 1,
                question: "pos を書き換える直前、pos はいくつ？",
                probe: .value("pos"),
                distractors: ["2", "0"],
                explanation: "a[2] の 9 が 4 より大きいので、これから pos に 2 が入る。同じ 9 が a[4] にもあるが、> で比べるので pos は 2 のまま。"
            )
        ],
        explanation: """
        最初の要素を仮の最大値として置き、残りと比べて大きいときだけ更新する。比較を ≧ にすると、同じ値が出たときに位置が後ろへ動く。> と ≧ の違いが問われる。
        """,
        watchNames: ["a", "max", "pos", "i"],
        expectations: [
            .int("max", 9),
            .int("pos", 2)
        ]
    )

    public static let linearSearch = Problem(
        id: "linear-search",
        number: 3,
        title: "線形探索",
        summary: "先頭から順に比べ、見つけた位置を返す",
        difficulty: 1,
        isFree: true,
        tag: "探索",
        source: """
        整数型の配列: a ← {6, 2, 9, 4, 7}
        整数型: n ← a の要素数
        整数型: key ← 4
        整数型: found ← 0
        整数型: i ← 1
        while (i ≦ n かつ found = 0)
            if (a[i] = key)
                found ← i
            endif
            i ← i + 1
        endwhile
        """,
        structures: [
            StructureSpec(kind: .array, title: "配列 a", body: "a")
        ],
        quizzes: [
            QuizSpec(
                id: "linear-q1",
                atLine: 8,
                occurrence: 1,
                question: "found に入るのは、i のいくつ？",
                probe: .value("i"),
                distractors: ["0", "5"],
                explanation: "a[1] から順に比べ、4 番目の 4 が見つかった。だから found には 4 が入り、次の判定でループを抜ける。"
            ),
            QuizSpec(
                id: "linear-q2",
                atLine: 10,
                occurrence: 4,
                question: "見つかったあと、found はいくつ？",
                probe: .value("found"),
                distractors: ["0", "5"],
                explanation: "見つかったあとも i は 5 まで進むが、found は 4 のまま。条件 found = 0 が崩れたので、そこで終わる。"
            )
        ],
        explanation: """
        見つけたら found に位置を入れ、while の条件でループを止める。見つからないときは found が 0 のままなので、0 が「なし」を表す。
        """,
        watchNames: ["a", "key", "found", "i"],
        expectations: [
            .int("found", 4),
            .int("i", 5)
        ]
    )

    public static let prefixSum = Problem(
        id: "prefix-sum",
        number: 4,
        title: "累積和",
        summary: "前までの合計に、今の値を足していく",
        difficulty: 1,
        isFree: true,
        tag: "配列",
        source: """
        整数型の配列: a ← {3, 1, 4, 1, 5}
        整数型: n ← a の要素数
        整数型の配列: s ← {0, 0, 0, 0, 0}
        整数型: i
        s[1] ← a[1]
        for (i を 2 から n まで 1 ずつ増やす)
            s[i] ← s[i - 1] + a[i]
        endfor
        """,
        structures: [
            StructureSpec(kind: .array, title: "累積和 s", body: "s")
        ],
        quizzes: [
            QuizSpec(
                id: "prefix-q1",
                atLine: 7,
                occurrence: 3,
                question: "この時点で s[2] はいくつ？",
                probe: .element("s", 2),
                distractors: ["1", "3"],
                explanation: "s[1] = 3 に a[2] = 1 を足して 4。直前のマスだけを見ればよい。"
            ),
            QuizSpec(
                id: "prefix-q2",
                atLine: 7,
                occurrence: 4,
                question: "この時点で s[3] はいくつ？",
                probe: .element("s", 3),
                distractors: ["4", "9"],
                explanation: "s[2] = 4 に a[3] = 4 を足して 8。"
            )
        ],
        explanation: """
        s[i] ← s[i - 1] + a[i] の 1 行で、区間の合計を順に作れる。s[i] は a[1] から a[i] までの合計になる。i を 1 から始めると s[0] を読んでしまうので、2 から始める。
        """,
        watchNames: ["a", "s", "i"],
        expectations: [
            .arrayOfInts("s", [3, 4, 8, 9, 14])
        ]
    )
}
