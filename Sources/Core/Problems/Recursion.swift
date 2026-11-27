import Foundation

/// 再帰の 2 問（応用）。
public enum Recursion {
    public static let factorial = Problem(
        id: "factorial",
        number: 16,
        title: "階乗を再帰で求める",
        summary: "n から 1 まで、呼び出しを積み上げる",
        difficulty: 2,
        isFree: false,
        tag: "再帰",
        source: """
        ○整数型: fact(整数型: n)
            if (n ≦ 1)
                return 1
            endif
            return n × fact(n - 1)
        endfunction
        整数型: 答え ← fact(5)
        """,
        structures: [
            StructureSpec(kind: .recursion, title: "呼び出し")
        ],
        quizzes: [
            QuizSpec(
                id: "fact-q1",
                atLine: 3,
                occurrence: 1,
                question: "1 を返すとき、n はいくつ？",
                probe: .value("n"),
                distractors: ["5", "2"],
                explanation: "fact(5) → fact(4) → … → fact(1)。ここで n ≦ 1 が成り立ち、1 が返る。"
            ),
            QuizSpec(
                id: "fact-q2",
                atLine: 0,
                occurrence: 1,
                question: "呼び出しが全部戻ったあと、答えはいくつ？",
                probe: .value("答え"),
                distractors: ["5", "24"],
                explanation: "1 → 2 → 6 → 24 → 120 と、戻りながら掛け合わせる。5! = 120。"
            )
        ],
        explanation: """
        再帰は「同じ手順の、より小さい問題」に置き換える。fact(5) は 5 × fact(4) を返す前に、fact(4) の結果を待つ。呼び出しは積み上がり、一番深い fact(1) から順に戻ってくる。呼び出しの段と、各段の n が対応している。
        """,
        watchNames: ["n", "答え"],
        expectations: [
            .int("答え", 120),
            .callResult("fact", [4], 24)
        ]
    )

    public static let euclid = Problem(
        id: "euclid",
        number: 17,
        title: "ユークリッドの互除法",
        summary: "余りで置き換え続けて、最大公約数を出す",
        difficulty: 2,
        isFree: false,
        tag: "再帰",
        source: """
        ○整数型: gcd(整数型: a, 整数型: b)
            整数型: t
            while (b ≠ 0)
                t ← a mod b
                a ← b
                b ← t
            endwhile
            return a
        endfunction
        整数型: 答え ← gcd(48, 18)
        """,
        structures: [
            StructureSpec(kind: .recursion, title: "呼び出し")
        ],
        quizzes: [
            QuizSpec(
                id: "euclid-q1",
                atLine: 5,
                occurrence: 1,
                question: "最初の 1 周で、t はいくつになった？",
                probe: .value("t"),
                distractors: ["2", "18"],
                explanation: "48 mod 18 = 12。48 から 18 を 2 回引いた残り。"
            ),
            QuizSpec(
                id: "euclid-q2",
                atLine: 4,
                occurrence: 2,
                question: "2 周目の直前、a はいくつ？",
                probe: .value("a"),
                distractors: ["48", "6"],
                explanation: "(a, b) が (48, 18) → (18, 12) と移る。2 周目の a は 18。"
            )
        ],
        explanation: """
        48 と 18 の最大公約数は、18 と 12 の最大公約数と同じ。余りで置き換えるたびに数が小さくなり、余りが 0 になったときの a が答え。ここでは 6。
        """,
        watchNames: ["a", "b", "t", "答え"],
        expectations: [
            .int("答え", 6),
            .callResult("gcd", [1071, 462], 21)
        ]
    )
}
