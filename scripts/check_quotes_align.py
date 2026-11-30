# -*- coding: utf-8 -*-
"""中英句子庫對齊驗收。

檢查 check_quotes365 沒涵蓋的跨檔條件：
- 同一 (type, day) 在 zh-Hant / en 都要存在
- 同一 (type, day) 的 kind、scene 必須相同
- base 與 365 的 D1–D10 必須逐字相同
- 同型句相似度：>=0.90 失敗；0.85–0.90 列警告
- 同型同 block 同開頭（zh 前 3 字／en 前 3 字）> 4 次列警告

用法：python3 scripts/check_quotes_align.py
      python3 scripts/check_quotes_align.py --strict   # 0.85 以上即失敗
"""
import argparse
import difflib
import json
import pathlib
from collections import Counter, defaultdict

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAN = ROOT / "docs/plan"
LANGS = ["zh-Hant", "en"]
BLOCK = 30


def near(a, b, floor=0.0):
    """精確 ratio；floor 用 upper-bound 剪枝，結果不變。"""
    sm = difflib.SequenceMatcher(None, a, b)
    if sm.real_quick_ratio() < floor or sm.quick_ratio() < floor:
        return 0.0
    return sm.ratio()


def load():
    base, pool = {}, {}
    for lang in LANGS:
        base[lang] = json.load(open(PLAN / f"quotes.{lang}.json", encoding="utf-8"))
        pool[lang] = json.load(open(PLAN / f"quotes365.{lang}.json", encoding="utf-8"))
    return base, pool


def check(strict=False):
    base, pool = load()
    errs, warns = [], []

    for lang in LANGS:
        b = {(r["type"], r["day"]): r for r in base[lang]}
        p = {(r["type"], r["day"]): r for r in pool[lang]}
        for key in sorted(b):
            row = p.get(key)
            if row is None:
                errs.append(f"{lang} {key[0]} D{key[1]} 不在 365 池")
            elif row["text"] != b[key]["text"]:
                errs.append(f"{lang} {key[0]} D{key[1]} base/365 句子不同")
            elif (row["kind"], row["scene"]) != (b[key]["kind"], b[key]["scene"]):
                errs.append(f"{lang} {key[0]} D{key[1]} base/365 標籤不同")

    zk = {(r["type"], r["day"]): r for r in pool["zh-Hant"]}
    ek = {(r["type"], r["day"]): r for r in pool["en"]}
    for key in sorted(set(zk) | set(ek)):
        if key not in zk:
            errs.append(f"{key[0]} D{key[1]} 只有 en")
        elif key not in ek:
            errs.append(f"{key[0]} D{key[1]} 只有 zh")
        else:
            a, b = zk[key], ek[key]
            if a["kind"] != b["kind"]:
                errs.append(f"{key[0]} D{key[1]} kind 不同：{a['kind']} / {b['kind']}")
            if a["scene"] != b["scene"]:
                errs.append(f"{key[0]} D{key[1]} scene 不同：{a['scene']} / {b['scene']}")

    thr = 0.85 if strict else 0.90
    for lang in LANGS:
        by_type = defaultdict(list)
        for r in pool[lang]:
            by_type[r["type"]].append(r)
        for t, rs in by_type.items():
            for i, a in enumerate(rs):
                for b in rs[i + 1:]:
                    ratio = near(a["text"], b["text"], thr)
                    if ratio >= thr:
                        errs.append(
                            f"{lang} {a['id']} ~ {b['id']} 相似度 {ratio:.2f}"
                        )
                    elif ratio >= 0.85:
                        warns.append(
                            f"{lang} {a['id']} ~ {b['id']} 相似度 {ratio:.2f}"
                        )

        for t, rs in by_type.items():
            blocks = defaultdict(list)
            for r in rs:
                blocks[(r["day"] - 1) // BLOCK].append(r)
            for idx, rows in blocks.items():
                heads = Counter(
                    r["text"][:3] if lang == "zh-Hant" else " ".join(r["text"].split()[:3])
                    for r in rows
                )
                for head, n in heads.items():
                    if n > 4:
                        warns.append(
                            f"{lang} {t} block@{idx * BLOCK + 1} 開頭「{head}」{n} 次"
                        )

    print(f"結構錯誤 {len(errs)}，警告 {len(warns)}")
    sim = sum(1 for w in warns if "相似度" in w)
    if warns:
        print(f"  - 相似度警告 {sim}，開頭模板警告 {len(warns) - sim}")
    for e in errs:
        print(" - E", e)
    for w in warns[:20]:
        print(" - W", w)
    if len(warns) > 20:
        print(f" - W …其餘 {len(warns) - 20} 條")
    return 1 if errs else 0


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--strict", action="store_true")
    raise SystemExit(check(ap.parse_args().strict))
