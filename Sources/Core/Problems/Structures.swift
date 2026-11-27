import Foundation

/// データ構造の 6 問（応用）。
public enum Structures {
    public static let parentheses = Problem(
        id: "parentheses",
        number: 10,
        title: "括弧の対応",
        summary: "スタックに積みながら、閉じ括弧の数を数える",
        difficulty: 2,
        isFree: false,
        tag: "スタック",
        source: """
        文字列型の配列: s ← {"(", "(", ")", ")", ")"}
        整数型: n ← s の要素数
        整数型の配列: st ← {0, 0, 0, 0, 0}
        整数型: top ← 0
        整数型: i
        論理型: ok ← true
        for (i を 1 から n まで 1 ずつ増やす)
            if (s[i] = "(")
                top ← top + 1
                st[top] ← i
            elseif (top = 0)
                ok ← false
            else
                top ← top - 1
            endif
        endfor
        if (top ≠ 0)
            ok ← false
        endif
        """,
        structures: [
            StructureSpec(kind: .stack, title: "スタック st", body: "st", top: "top")
        ],
        quizzes: [
            QuizSpec(
                id: "paren-q1",
                atLine: 14,
                occurrence: 2,
                question: "2 つ目の閉じ括弧を降ろす直前、top はいくつ？",
                probe: .value("top"),
                distractors: ["0", "2"],
                explanation: "開き括弧を 2 つ積んで、1 つ降ろしたところ。top は 1 で、ここから 0 になる。"
            ),
            QuizSpec(
                id: "paren-q2",
                atLine: 12,
                occurrence: 1,
                question: "閉じ括弧が余ったとき、ok はまだどちら？",
                probe: .value("ok"),
                distractors: ["false"],
                explanation: "この行で false に変わる直前なので、まだ true。閉じる相手がないので、ここで不正と分かる。"
            )
        ],
        explanation: """
        開き括弧で積み、閉じ括弧で降ろす。閉じる側で top が 0 なら、対応する開き括弧がないので不正。最後に top が 0 でなければ、開き括弧が余っている。
        """,
        watchNames: ["s", "st", "top", "i", "ok"],
        expectations: [
            .text("ok", "false"),
            .int("top", 0)
        ]
    )

    public static let rpn = Problem(
        id: "rpn",
        number: 11,
        title: "逆ポーランド記法",
        summary: "後置記法の式を、スタックで計算する",
        difficulty: 3,
        isFree: false,
        tag: "スタック",
        source: """
        整数型の配列: e ← {3, 4, 100, 5, 101}
        整数型: n ← e の要素数
        整数型の配列: st ← {0, 0, 0, 0, 0}
        整数型: top ← 0
        整数型: i, x, y
        整数型: 答え ← 0
        for (i を 1 から n まで 1 ずつ増やす)
            if (e[i] = 100)
                y ← st[top]
                x ← st[top - 1]
                top ← top - 1
                st[top] ← x + y
            elseif (e[i] = 101)
                y ← st[top]
                x ← st[top - 1]
                top ← top - 1
                st[top] ← x × y
            else
                top ← top + 1
                st[top] ← e[i]
            endif
        endfor
        答え ← st[1]
        """,
        structures: [
            StructureSpec(kind: .stack, title: "スタック st", body: "st", top: "top")
        ],
        quizzes: [
            QuizSpec(
                id: "rpn-q1",
                atLine: 11,
                occurrence: 1,
                question: "「＋」を処理したとき、x はいくつ？",
                probe: .value("x"),
                distractors: ["4", "100"],
                explanation: "上から 2 つ取る。y が 4（頂上）、x がその下の 3。100 は「＋」を表す番号。"
            ),
            QuizSpec(
                id: "rpn-q2",
                atLine: 23,
                occurrence: 1,
                question: "式を計算し終えたとき、スタックの 1 番目は？",
                probe: .element("st", 1),
                distractors: ["7", "12"],
                explanation: "3 + 4 = 7 を積み、5 を積み、7 × 5 = 35。最後に残った 1 つが式の値。"
            )
        ],
        explanation: """
        数字は積み、演算子が来たら上から 2 つ降ろして計算し、結果を積み直す。100 が「＋」、101 が「×」を表す。最後にスタックへ残った 1 つが式の値で、ここでは 35。
        """,
        watchNames: ["e", "st", "top", "x", "y", "i"],
        expectations: [
            .element("st", 1, 35),
            .int("top", 1)
        ]
    )

    public static let queue = Problem(
        id: "queue",
        number: 12,
        title: "待ち行列",
        summary: "後ろに加え、前から取り出す",
        difficulty: 2,
        isFree: false,
        tag: "キュー",
        source: """
        整数型の配列: q ← {0, 0, 0, 0, 0}
        整数型: front ← 1
        整数型: rear ← 0
        整数型: i
        for (i を 1 から 3 まで 1 ずつ増やす)
            rear ← rear + 1
            q[rear] ← i × 10
        endfor
        for (i を 1 から 2 まで 1 ずつ増やす)
            front ← front + 1
        endfor
        rear ← rear + 1
        q[rear] ← 40
        """,
        structures: [
            StructureSpec(kind: .queue, title: "待ち行列 q", body: "q", front: "front", rear: "rear")
        ],
        quizzes: [
            QuizSpec(
                id: "queue-q1",
                atLine: 7,
                occurrence: 3,
                question: "3 つ目を入れるとき、rear はいくつ？",
                probe: .value("rear"),
                distractors: ["2", "5"],
                explanation: "加えるたびに rear が 1 つ進む。3 つ目の直前で 3。"
            ),
            QuizSpec(
                id: "queue-q2",
                atLine: 13,
                occurrence: 1,
                question: "最後に 40 を入れる直前、q は？",
                probe: .array("q"),
                distractors: ["{0, 10, 20, 30, 40}", "{10, 20, 30, 40, 0}"],
                explanation: "10 と 20 を取り出したので front は 3。q の 1・2 番目には値が残ったまま。"
            )
        ],
        explanation: """
        キューは入れた順に出る（FIFO）。rear は「最後の位置」、front は「次の取り出し位置」。配列の要素を消しているわけではなく、front を進めて「もう読まない」と印を付けているだけ。取り出した 10・20 は q に残って見えるが、待ち行列の範囲は front から rear まで。
        """,
        watchNames: ["q", "front", "rear", "i"],
        expectations: [
            .int("front", 3),
            .int("rear", 4)
        ]
    )

    public static let linkedList = Problem(
        id: "linked-list",
        number: 13,
        title: "連結リストの挿入と削除",
        summary: "先頭に足し、間の節を外す",
        difficulty: 3,
        isFree: false,
        tag: "連結リスト",
        source: """
        整数型の配列: v ← {11, 22, 33, 0}
        整数型の配列: nx ← {2, 3, 0, 0}
        整数型: head ← 1
        整数型: n ← 4
        整数型: p ← head
        v[n] ← 44
        nx[n] ← head
        head ← n
        while (nx[p] ≠ 2)
            p ← nx[p]
        endwhile
        nx[p] ← nx[2]
        v[2] ← -1
        """,
        structures: [
            StructureSpec(kind: .linkedList, title: "リスト", head: "head", values: "v", next: "nx")
        ],
        quizzes: [
            QuizSpec(
                id: "list-q1",
                atLine: 9,
                occurrence: 1,
                question: "先頭に足したあと、head はいくつ？",
                probe: .value("head"),
                distractors: ["1", "3"],
                explanation: "新しい節は 4 番。nx[4] を元の先頭 1 にして、head を 4 に付け替える。"
            ),
            QuizSpec(
                id: "list-q2",
                atLine: 12,
                occurrence: 1,
                question: "22 を外す直前、p はいくつ？",
                probe: .value("p"),
                distractors: ["2", "4"],
                explanation: "p は 22 の 1 つ手前、11 の節（1 番）まで進む。22 の次（3 番）をつなぎ直す。"
            )
        ],
        explanation: """
        配列を 2 本使い、v に値、nx に「次の節の番号」を入れる。挿入は新しい節の nx を今の head に向け、head を新しい節へ。削除は外す節の 1 つ手前の nx を、外す節の nx に付け替える。値を -1 にしているのは、消えたことを目で分かるようにするため。
        """,
        watchNames: ["v", "nx", "head", "p"],
        expectations: [
            .int("head", 4),
            .element("nx", 1, 3)
        ]
    )

    public static let treeDFS = Problem(
        id: "tree-dfs",
        number: 14,
        title: "二分木の深さ優先探索",
        summary: "左へ行けるだけ行き、戻りながら記録する",
        difficulty: 3,
        isFree: false,
        tag: "二分木",
        source: """
        整数型の配列: v ← {8, 3, 10, 1, 6, 0, 14}
        整数型の配列: l ← {2, 4, 0, 0, 0, 0, 0}
        整数型の配列: r ← {3, 5, 7, 0, 0, 0, 0}
        整数型: root ← 1
        整数型の配列: order ← {0, 0, 0, 0, 0, 0, 0}
        整数型: k ← 0
        ○: walk(整数型: x)
            if (x = 0)
                return
            endif
            walk(l[x])
            k ← k + 1
            order[k] ← v[x]
            walk(r[x])
        endfunction
        walk(root)
        """,
        structures: [
            StructureSpec(kind: .tree, title: "二分木", root: "root", values: "v", left: "l", right: "r", order: "order"),
            StructureSpec(kind: .recursion, title: "呼び出し")
        ],
        quizzes: [
            QuizSpec(
                id: "dfs-q1",
                atLine: 13,
                occurrence: 1,
                question: "最初に記録するとき、k はいくつ？",
                probe: .value("k"),
                distractors: ["0", "2"],
                explanation: "左端の節（値 1）まで進んでから記録する。このとき k は 1。"
            ),
            QuizSpec(
                id: "dfs-q2",
                atLine: 12,
                occurrence: 4,
                question: "4 番目に記録する直前、k はいくつ？",
                probe: .value("k"),
                distractors: ["2", "5"],
                explanation: "1・3・6 と記録済みなので k は 3。ここで 4 に増えて 8 を記録する。"
            )
        ],
        explanation: """
        walk は「左の子 → 自分 → 右の子」の順に呼ぶ。値の小さい順に並ぶので、通りがけ順（中間順）と呼ばれる。x = 0 は「子がない」ことを表し、そのときは何もせず戻る。
        """,
        watchNames: ["v", "l", "r", "k", "x"],
        expectations: [
            .int("k", 6),
            .element("order", 1, 1),
            .element("order", 6, 14)
        ]
    )

    public static let treeBFS = Problem(
        id: "tree-bfs",
        number: 15,
        title: "二分木の幅優先探索",
        summary: "近い節から順に、キューでたどる",
        difficulty: 3,
        isFree: false,
        tag: "二分木",
        source: """
        整数型の配列: v ← {8, 3, 10, 1, 6, 0, 14}
        整数型の配列: l ← {2, 4, 0, 0, 0, 0, 0}
        整数型の配列: r ← {3, 5, 7, 0, 0, 0, 0}
        整数型: root ← 1
        整数型の配列: q ← {0, 0, 0, 0, 0, 0, 0}
        整数型: front ← 1
        整数型: rear ← 0
        整数型の配列: order ← {0, 0, 0, 0, 0, 0, 0}
        整数型: k ← 0
        整数型: x
        rear ← rear + 1
        q[rear] ← root
        while (front ≦ rear)
            x ← q[front]
            front ← front + 1
            k ← k + 1
            order[k] ← v[x]
            if (l[x] ≠ 0)
                rear ← rear + 1
                q[rear] ← l[x]
            endif
            if (r[x] ≠ 0)
                rear ← rear + 1
                q[rear] ← r[x]
            endif
        endwhile
        """,
        structures: [
            StructureSpec(kind: .tree, title: "二分木", root: "root", values: "v", left: "l", right: "r", order: "order"),
            StructureSpec(kind: .queue, title: "待ち行列 q", body: "q", front: "front", rear: "rear")
        ],
        quizzes: [
            QuizSpec(
                id: "bfs-q1",
                atLine: 14,
                occurrence: 2,
                question: "2 番目に取り出す節の値は？",
                probe: .element("v", 2),
                distractors: ["10", "1"],
                explanation: "根 8 を出したあと、左の 3・右の 10 の順にキューへ入る。次に取り出すのは 3。"
            ),
            QuizSpec(
                id: "bfs-q2",
                atLine: 14,
                occurrence: 3,
                question: "3 番目に取り出す節の値は？",
                probe: .element("v", 3),
                distractors: ["3", "6"],
                explanation: "キューは 3 → 10 の順。3 からは 1 と 6 が入り、次は 10 を取り出す。"
            )
        ],
        explanation: """
        幅優先は、根から近い順に 1 段ずつ見る。キューに子を入れておき、前から取り出しては子を後ろへ足す。深さ優先と違い、再帰ではなくキューで「まだ見ていない節の列」を持つ。
        """,
        watchNames: ["v", "q", "front", "rear", "k", "x"],
        expectations: [
            .int("k", 6),
            .element("order", 1, 8),
            .element("order", 6, 14)
        ]
    )
}
