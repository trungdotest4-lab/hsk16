"""Trích dữ liệu 214 bộ thủ từ 4 file PDF GD1-GD4 (thẻ học + trang tập viết).

Dùng:  python3 scripts/bothu/extract-gd.py <thư mục chứa GD*_bo_thu.pdf> scripts/bothu/radicals.json
Mỗi bộ chiếm 2 trang: trang lẻ là thẻ học (bảng 3 ví dụ), trang chẵn là lưới tập viết
(có pinyin/zhuyin của chính bộ thủ và tên ngắn "Hán Việt = nghĩa").
"""
import json
import re
import sys
import unicodedata
from pathlib import Path

import fitz  # PyMuPDF

SRC = Path(sys.argv[1])
OUT = Path(sys.argv[2])
FILES = ["GD1_50_bo_thu.pdf", "GD2_55_bo_thu.pdf", "GD3_55_bo_thu.pdf", "GD4_54_bo_thu.pdf"]


def clean(s):
    return re.sub(r"\s+", " ", s.replace("\n", " ")).strip()


def parse_card(page):
    lines = [l.strip() for l in page.get_text().split("\n") if l.strip()]
    head = lines[1]
    m = re.match(r"Giai đoạn (\d) · Bộ (\d+)/(\d+) · Kangxi #(\d+)", head)
    stage, idx, _, kx = map(int, m.groups())
    title = lines[2]
    glyph, hv = re.match(r"(.+?) · Bộ (.+)$", title).groups()
    sline = lines[3]
    strokes = int(re.match(r"(\d+) nét", sline).group(1))
    variant = None
    vm = re.search(r"dạng biến thể: (.+)$", sline)
    if vm:
        variant = vm.group(1).strip()
    # nghĩa gốc: từ dòng 4 đến trước "Mẹo nhớ"
    i = 4
    meaning = []
    while not lines[i].startswith("Mẹo nhớ"):
        meaning.append(lines[i])
        i += 1
    mnemonic = []
    while lines[i] != "Từ":
        mnemonic.append(lines[i])
        i += 1
    mn = clean(" ".join(mnemonic)).replace("Mẹo nhớ 5 giây:", "").strip()

    tables = [t.extract() for t in page.find_tables().tables]
    table = next(t for t in tables if t and t[0] and t[0][0] == "Từ")
    examples = []
    for row in table[1:]:
        word, py_zy, vi, ct = row
        # Từ dài bị xuống dòng trong ô "Từ" nên chữ cuối rơi sang ô pinyin: trả về cho từ
        han_tail = "".join(re.findall(r"[㐀-鿿]", py_zy))
        word = word.strip() + han_tail
        py_zy = re.sub(r"[㐀-鿿]", "", py_zy)
        parts = [p.strip() for p in py_zy.split("\n") if p.strip()]
        # dòng zhuyin chứa ký tự chú âm (U+3100-U+312F) hoặc dấu thanh; dấu thanh rơi xuống dòng riêng thì nối vào
        zy, py = [], []
        for p in parts:
            if re.fullmatch(r"[ˊˇˋ˙]+", p) and zy:
                zy[-1] += p
            elif re.search(r"[㄀-ㄯ˙ˊˇˋ]", p):
                zy.append(p)
            else:
                py.append(p)
        examples.append(
            {
                "word": clean(word),
                "pinyin": clean(" ".join(py)),
                "zhuyin": clean(" ".join(zy)),
                "vi": clean(vi),
                "chiet_tu": clean(ct),
            }
        )
    return {
        "stage": stage,
        "idx": idx,
        "kx": kx,
        "glyph": glyph.strip(),
        "variant": variant,
        "strokes": strokes,
        "han_viet": hv.strip(),
        "meaning": clean(" ".join(meaning)),
        "mnemonic": mn,
        "examples": examples,
    }


def parse_grid(page):
    t = page.get_text()
    lines = [l.strip() for l in t.split("\n") if l.strip()]
    kx = int(lines[0].rstrip("."))
    py = re.search(r"\[(.+?)\]", t).group(1)
    zy = lines[lines.index(f"[{py}]") + 1]
    # "Đao = dao 刀刀刀" hoặc xuống dòng: lấy phần chữ Latin trước ký tự Hán đầu tiên
    after = t.split(zy, 1)[1]
    name = re.match(r"\s*([^⺀-鿿\U00020000-\U0002ffff]+)", after).group(1)
    name = clean(name.split("(biến")[0])
    return kx, py, zy, name


def main():
    out = []
    for f in FILES:
        doc = fitz.open(SRC / f)
        assert doc.page_count % 2 == 0, f
        for p in range(0, doc.page_count, 2):
            card = parse_card(doc[p])
            kx, py, zy, name = parse_grid(doc[p + 1])
            assert kx == card["kx"], (f, p, kx, card["kx"])
            card["radical_pinyin"] = py
            card["radical_zhuyin"] = zy
            hv, _, short = name.partition("=")
            card["short_meaning"] = short.strip()
            out.append(card)
    out.sort(key=lambda r: (r["stage"], r["idx"]))
    OUT.write_text(json.dumps(out, ensure_ascii=False, indent=1))
    print(f"{len(out)} bộ thủ -> {OUT}")


if __name__ == "__main__":
    main()
