#!/usr/bin/env python3
"""Swift の構文点検（字句・構文だけ）。macOS の xcodebuild が無い環境でも、
書き損じ（かっこの閉じ忘れなど）を先に見つけるために使う。

    python3 scripts/check-syntax.py

tree-sitter と tree-sitter-swift が必要（CI の test ジョブで入れる）。
"""
import sys
import pathlib

try:
    import tree_sitter
    import tree_sitter_swift
except ImportError:
    print("tree-sitter が無いため、構文点検を省略します。")
    sys.exit(0)

LANGUAGE = tree_sitter.Language(tree_sitter_swift.language())
PARSER = tree_sitter.Parser(LANGUAGE)


def check(path: pathlib.Path) -> list[str]:
    source = path.read_bytes()
    tree = PARSER.parse(source)
    problems: list[str] = []
    stack = [tree.root_node]
    while stack:
        node = stack.pop()
        if node.type == "ERROR" or node.is_missing:
            line = node.start_point[0] + 1
            snippet = source.split(b"\n")[line - 1][:120].decode("utf-8", "replace")
            problems.append(f"{path}:{line}: {node.type}: {snippet}")
        stack.extend(node.children)
    return problems


def main() -> int:
    roots = [pathlib.Path("Sources"), pathlib.Path("Tests")]
    files: list[pathlib.Path] = []
    for root in roots:
        if root.exists():
            files.extend(sorted(root.rglob("*.swift")))
    if not files:
        print("Swift のファイルが見つかりません。")
        return 1
    all_problems: list[str] = []
    for path in files:
        all_problems.extend(check(path))
    if all_problems:
        print(f"構文の誤り {len(all_problems)} 件")
        for problem in all_problems:
            print("  " + problem)
        return 1
    print(f"構文 OK（{len(files)} ファイル）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
