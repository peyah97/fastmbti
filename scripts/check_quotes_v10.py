# -*- coding: utf-8 -*-
"""quotes v10 驗收（行為簽名版）。

用法：python3 scripts/check_quotes_v10.py ESFP
檢查：15–22 字、單一終止符、第一人稱、無你、無禁用詞、無職場名詞、
      每 30 天至少 5 場景／同場景 ≤6、至少 8 種行為／同一行為 ≤4、
      同型任兩句相似度 <0.8。
"""

import difflib
import importlib.util
import pathlib
import re
import sys
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent
BAN = ["用力", "舒服", "熱鬧", "散場", "情緒", "感覺", "機制", "認知",
       "投射", "邊界", "能量", "心理", "加油", "勇敢", "做自己", "一切都會"]
WORK = ["公司", "主管", "同事", "開會", "專案", "客戶", "績效"]
SCENES = "交通 吃 買 家事 訊息 聚會 等待 獨處".split()


def load(t):
    path = ROOT / "scripts" / f"gen_{t}_v10.py"
    spec = importlib.util.spec_from_file_location(f"g{t}", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.ROWS, mod.BEHAVIORS


def main(argv):
    t = argv[0] if argv else "ESFP"
    rows, behaviors = load(t)
    errs = []
    bad = lambda i, msg: errs.append(f"D{i + 1} {msg}")

    for i, (bid, scene, text) in enumerate(rows):
        n = len(text)
        if not 15 <= n <= 22:
            bad(i, f"長度 {n}")
        if text.count("。") + text.count("？") != 1 or not text.endswith(("。", "？")):
            bad(i, "終止符")
        if re.search(r"[A-Za-z]", text):
            bad(i, "含英文")
        if "我" not in text:
            bad(i, "不是第一人稱")
        if "你" in text:
            bad(i, "出現你")
        for w in BAN:
            if w in text:
                bad(i, f"禁用詞 {w}")
        for w in WORK:
            if w in text:
                bad(i, f"職場名詞 {w}")
        if bid not in behaviors:
            bad(i, f"未知行為 {bid}")
        if scene not in SCENES:
            bad(i, f"未知場景 {scene}")

    for i in range(len(rows)):
        for j in range(i + 1, len(rows)):
            a, b = rows[i][2], rows[j][2]
            if a == b:
                bad(i, f"與 D{j + 1} 完全相同")
                continue
            if difflib.SequenceMatcher(None, a, b).ratio() >= 0.8:
                bad(i, f"與 D{j + 1} 近似 ≥0.8")

    for start in range(0, len(rows), 30):
        block = rows[start:start + 30]
        sc = Counter(s for _, s, _ in block)
        bh = Counter(b for b, _, _ in block)
        for s, c in sc.items():
            if c > 6:
                errs.append(f"block@{start + 1} 場景 {s} {c} 次（上限 6）")
        if len(block) == 30 and len(sc) < 5:
            errs.append(f"block@{start + 1} 場景只有 {len(sc)} 種（至少 5）")
        for b, c in bh.items():
            if c > 4:
                errs.append(f"block@{start + 1} 行為 {b} {c} 次（上限 4）")
        if len(block) == 30 and len(bh) < 8:
            errs.append(f"block@{start + 1} 行為只有 {len(bh)} 種（至少 8）")

    print(f"{t}: {len(rows)} 句，{len(behaviors)} 種行為")
    print("  場景", dict(Counter(s for _, s, _ in rows)))
    print("  行為", dict(sorted(Counter(b for b, _, _ in rows).items())))
    print(f"violations {len(errs)}")
    for e in errs:
        print(" -", e)
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
