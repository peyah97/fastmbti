# -*- coding: utf-8 -*-
"""語意風險掃描：抓「看起來沒問題但讀者可能看不懂」的形式特徵。

不是品質判準，是最後一道網：
- 模糊量詞／模糊收尾：有點、一些、大概、差不多、之類、什麼的、好像、似乎
- 抽象名詞：感覺、狀態、價值、意義、空間、機會、方式、過程
- 一句超過 3 個逗號（widget 上會擠）
- 疑問句不在誅心（句型錯位）
- 場景 OS 出現「他／她／它／對方」但沒有具體名詞（代詞指涉不明）

用法：python3 scripts/quotes_risk.py docs/plan/quotes365.zh-Hant.json INTJ
"""
import json
import sys

VAGUE = ["有點", "一些", "大概", "差不多", "之類", "什麼的", "好像", "似乎", "某些"]
ABSTRACT = ["感覺", "狀態", "價值", "意義", "空間", "機會", "方式", "過程", "氛圍"]
PRONOUN = ["他", "她", "它", "對方"]

rows = [r for r in json.load(open(sys.argv[1], encoding="utf-8")) if r["type"] == sys.argv[2]]
flags = []
for r in rows:
    t = r["text"]
    why = []
    why += [f"模糊詞「{w}」" for w in VAGUE if w in t]
    why += [f"抽象詞「{w}」" for w in ABSTRACT if w in t]
    if t.count("，") >= 3:
        why.append(f"逗號 {t.count('，')} 個")
    if t.endswith("？") and r["kind"] != "誅心":
        why.append("問號但不是誅心")
    if t[0] in "他她它":
        why.append("代詞開頭")
    if why:
        flags.append((r["day"], t, "；".join(why)))

print(f"# {sys.argv[2]} {len(rows)} 句，風險 {len(flags)} 句")
for d, t, why in flags:
    print(f"- D{d} {t}  ← {why}")
sys.exit(1 if flags else 0)
