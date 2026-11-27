#!/usr/bin/env python3
"""アプリアイコンを描く（1024x1024・RGB・透過なし）。

紙の白に、コードの 3 行。いま実行している行だけを錆青で塗り、
左に「ここを読んでいる」印の縦線と点を置く。
"""
from PIL import Image, ImageDraw

S = 1024
PAPER = (244, 241, 233)
INK = (34, 38, 42)
ACCENT = (62, 97, 114)
ACCENT_SOFT = (206, 219, 224)
GOLD = (138, 106, 52)


def rounded(draw, box, radius, fill):
    draw.rounded_rectangle(box, radius=radius, fill=fill)


def build(path):
    image = Image.new("RGB", (S, S), PAPER)
    draw = ImageDraw.Draw(image)

    bar_h = 84
    gap = 96
    left = 236
    top = 300
    widths = [552, 372, 470]

    # 3 行のコード
    for i, w in enumerate(widths):
        y = top + i * (bar_h + gap)
        if i == 1:
            # いまの行。少し広い下地と、濃い色の棒。
            rounded(draw, (left - 34, y - 26, left + w + 34, y + bar_h + 26), 44, ACCENT_SOFT)
            rounded(draw, (left, y, left + w, y + bar_h), bar_h // 2, ACCENT)
        else:
            rounded(draw, (left, y, left + w, y + bar_h), bar_h // 2, INK)

    # 実行位置の縦線と点
    line_x = 158
    draw.rounded_rectangle((line_x - 5, top - 34, line_x + 5, top + 2 * (bar_h + gap) + bar_h + 34),
                           radius=5, fill=GOLD)
    cy = top + (bar_h + gap) + bar_h // 2
    draw.ellipse((line_x - 26, cy - 26, line_x + 26, cy + 26), fill=PAPER, outline=GOLD, width=12)
    draw.ellipse((line_x - 11, cy - 11, line_x + 11, cy + 11), fill=GOLD)

    image.save(path, format="PNG")
    return path


if __name__ == "__main__":
    import sys

    out = sys.argv[1] if len(sys.argv) > 1 else "AppIcon.png"
    build(out)
    print(out)
