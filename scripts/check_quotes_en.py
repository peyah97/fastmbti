# -*- coding: utf-8 -*-
"""en 句子池驗收：長度、標點、句型比例、場景池、第二人稱、重複。

長度規則（en 版，取代 zh 的 15–22 字）：
  6–11 words 且 28–58 characters（widget small 3 行不截斷）。

用法：python3 scripts/check_quotes_en.py docs/plan/quotes.en.json
"""
import json
import re
import sys

BAN = ["mbti", "myers", "cognit", "mechanism", "projection", "boundary",
       "energy", "therapy", "trauma", "inner child", "narciss"]
UK_SPELL = ["colour", "flavour", "centre", "chilli", "neighbour", "memorise",
            "organise", "realise", "recognise", "apologise", "analyse",
            "defence", "offence", "licence", "practise", "programme",
            "cancelled", "labelled", "travelling", "travelled", "tyre", "lorry",
            "cheque", "kerb", "jewellery", "queueing", "trolley"]
TILL_CHECKOUT = r"\b(?:at|for)\s+the\s+(?:slowest\s+)?till\b"
BAN_SCENE_OS = ["work", "computer", "meeting", "project", "repair", "fix"]
SCENE_POOL = ["交通", "吃", "買", "家事", "訊息", "聚會", "等待", "獨處"]
RATIO = {"誅心": 3, "場景 OS": 4, "反常識": 3}
MIN_W, MAX_W, MIN_C, MAX_C = 6, 11, 28, 58

rows = json.load(open(sys.argv[1], encoding="utf-8"))
errs = []


def bad(rid, msg):
    errs.append(f"{rid}  {msg}")


seen = {}
for r in rows:
    rid, text, kind = r["id"], r["text"], r["kind"]
    w, c = len(text.split()), len(text)
    if not MIN_W <= w <= MAX_W:
        bad(rid, f"words {w}：{text}")
    if not MIN_C <= c <= MAX_C:
        bad(rid, f"chars {c}：{text}")
    if text.count("?") + text.count(".") != 1:
        bad(rid, "multiple terminal punctuation")
    if kind == "誅心" and not text.endswith("?"):
        bad(rid, "誅心 must end with ?")
    if kind != "誅心" and not text.endswith("."):
        bad(rid, f"{kind} must end with .")
    if any(ch in text for ch in "…—–"):
        bad(rid, "dash or ellipsis")
    if re.search(r"!|;|:", text):
        bad(rid, "extra punctuation")
    low = text.lower()
    for word in BAN:
        if word in low:
            bad(rid, f"banned word {word}")
    for word in UK_SPELL:
        if re.search(r"\b" + word + r"\w*\b", text, re.I):
            bad(rid, f"UK spelling {word} → US")
    if re.search(TILL_CHECKOUT, text, re.I):
        bad(rid, "UK spelling till → counter")
    if re.search(r"\byou\b|\byour\b|\byou're\b|\byou'll\b", low) and kind != "誅心":
        bad(rid, "second person outside 誅心")
    if kind == "場景 OS":
        for word in BAN_SCENE_OS:
            if re.search(rf"\b{word}\w*\b", low):
                bad(rid, f"scene OS contains {word}")
    if text in seen:
        bad(rid, f"duplicate of {seen[text]}")
    seen[text] = rid

by_type = {}
for r in rows:
    by_type.setdefault(r["type"], []).append(r)

for t, rs in by_type.items():
    rs.sort(key=lambda x: x["day"])
    if len(rs) != 10:
        bad(t, f"{len(rs)} sentences, expected 10")
    kinds = [x["kind"] for x in rs]
    for k, n in RATIO.items():
        if kinds.count(k) != n:
            bad(t, f"{k} {kinds.count(k)}, expected {n}")
    for i in range(len(kinds) - 1):
        if kinds[i] == kinds[i + 1] == "誅心":
            bad(t, f"D{i + 1}/D{i + 2} consecutive 誅心")
    os_scenes = [x["scene"] for x in rs if x["kind"] == "場景 OS"]
    if len(set(os_scenes)) != len(os_scenes):
        bad(t, f"scene OS repeated {os_scenes}")
    for s in os_scenes:
        if s not in SCENE_POOL:
            bad(t, f"scene OS outside pool {s}")
    for s in SCENE_POOL:
        n = sum(1 for x in rs if x["scene"] == s)
        if n > 2:
            bad(t, f"scene {s} used {n} times (max 2)")

print(f"sentences {len(rows)}, types {len(by_type)}, violations {len(errs)}")
for e in errs:
    print(" -", e)
sys.exit(1 if errs else 0)
