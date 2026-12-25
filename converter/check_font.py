"""發布前檢查轉好的字型，任何一項沒過就結束碼 1，那一個組合不會打包上傳，16 個不齊就不會發布。

python3 converter/check_font.py 字型.ttf…          檢查
python3 converter/check_font.py --make 字型.ttf    用一份確定正常的正式版重做 baseline.json（正式版刻意拿掉某些字時才需要）

為什麼要有：2026-12-25 上游開發版把 277 個部首字（西、見、用、面…）放到部首專用的字碼，轉完少了一批常用字、「界面」變成「介麫」，沒有人發現就發布了。
比的是 baseline（1.2304.79 正式版），不是上一次的 pre，因為上一次可能本身就是壞的。
不能拿保留清單（UsedChar*.txt）直接比：裡面有兩千多個字這個字型本來就沒有。"""
import json
import pathlib
import sys

import uharfbuzz as hb
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont

BASE = pathlib.Path(__file__).with_name("datas") / "baseline.json"
# 原文 → 字型應該畫成什麼
WORDS = {"界面": "介面", "保存": "儲存", "内存": "記憶體", "面条": "麵條", "皇后": "皇后", "以后": "以後", "东西": "東西", "头发": "頭髮", "发现": "發現"}

UPSTREAM_BLANK = {0x207B}  # 斜體的上標負號 ⁻：上游 1.2304.79 的原檔就是空的，不是轉壞的


def first(font):
    """每個字碼 → 跟它用同一個字形的最小字碼。面、麪原本是兩個字形，變成同一個就看得出來。"""
    seen, cmap = {}, font.getBestCmap()
    for k in sorted(cmap):
        seen.setdefault(cmap[k], k)
    return {k: seen[v] for k, v in cmap.items()}


def blank(font):
    glyphs, out = font.getGlyphSet(), set()
    for k, name in font.getBestCmap().items():
        pen = DecomposingRecordingPen(glyphs, skipMissingComponents=True)
        glyphs[name].draw(pen)
        if not pen.value:
            out.add(k)
    return out


def shape(path, font, text):
    face = hb.Font(hb.Face(hb.Blob.from_file_path(str(path))))
    buf = hb.Buffer()
    buf.add_str(text)
    buf.guess_segment_properties()
    hb.shape(face, buf)
    order = font.getGlyphOrder()
    return [order[g.codepoint] for g in buf.glyph_infos]


def show(codes, most=40):
    codes = sorted(codes)
    return "".join(map(chr, codes[:most])) + (f"…等 {len(codes)} 個" if len(codes) > most else "")


def check(path, base):
    font = TTFont(path)
    cmap, same, wrong = font.getBestCmap(), first(font), []
    want = {int(k): v for k, v in base["first"].items()}
    lost = set(want) - set(cmap)
    if lost:
        wrong.append(f"少了 {len(lost)} 個字：{show(lost)}")
    # 原本不同字形的兩個字變成同一個：用同一個字形的字，在 baseline 裡也要是同一組
    groups = {}
    for k in want:
        if k in same:
            groups.setdefault(same[k], set()).add(want[k])
    mixed = {k for g in groups.values() if len(g) > 1 for k in g}
    if mixed:
        wrong.append(f"不同的字畫成一樣：{show(mixed)}")
    empty = (blank(font) & set(want)) - set(base["blank"]) - UPSTREAM_BLANK
    if empty:
        wrong.append(f"字是空白的：{show(empty)}")
    for text, to in WORDS.items():
        if shape(path, font, text) != [cmap.get(ord(c)) for c in to]:
            wrong.append(f"「{text}」沒有變成「{to}」")
    return wrong


def main(args):
    if args[0] == "--make":
        font = TTFont(args[1])
        BASE.write_text(json.dumps({"first": first(font), "blank": sorted(blank(font))}, separators=(",", ":")), encoding="utf-8")
        return 0
    base, bad = json.loads(BASE.read_text(encoding="utf-8")), 0
    for path in args:
        wrong = check(path, base)
        bad += bool(wrong)
        name = pathlib.Path(path).name
        print(f"::error::字型檢查沒過 {name}：{'；'.join(wrong)}" if wrong else f"字型檢查通過 {name}")
    return bool(bad)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
