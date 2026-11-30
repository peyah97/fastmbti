# -*- coding: utf-8 -*-
"""quotes.md §9 驗收：逐句硬條件 + 每型比例/場景/順序。

用法：python3 scripts/check_quotes.py docs/plan/quotes.zh-Hant.json
結束碼 0 = 全過；1 = 有違規（逐條列出）。
"""
import json
import re
import sys

BAN_TERMS = ["加油", "勇敢", "放下", "值得", "一切都會", "做自己",
             "認知", "機制", "投射", "邊界", "能量", "心理", "MBTI", "情緒"]
BAN_SCENE_OS = ["工作", "電腦", "開會", "專案", "修東西", "修理"]
SCENE_POOL = ["交通", "吃", "買", "家事", "訊息", "聚會", "等待", "獨處"]
RATIO = {"誅心": 3, "場景 OS": 4, "反常識": 3}

rows = json.load(open(sys.argv[1], encoding="utf-8"))
errs = []


def bad(rid, msg):
    errs.append(f"{rid}  {msg}")


seen = {}
for r in rows:
    rid, t, text, kind = r["id"], r["text"], r["text"], r["kind"]
    # 1 字數
    if not 15 <= len(text) <= 22:
        bad(rid, f"字數 {len(text)}：{text}")
    # 2 終止符
    if text.count("？") + text.count("。") != 1:
        bad(rid, "終止符數量不對")
    if not text.endswith(("？", "。")):
        bad(rid, "結尾不是 ？ 或 。")
    if kind == "誅心" and not text.endswith("？"):
        bad(rid, "誅心必須問號")
    if kind != "誅心" and not text.endswith("。"):
        bad(rid, f"{kind} 必須句號")
    # 3 半形/英文/省略號/破折號
    if re.search(r"[A-Za-z0-9]", text):
        bad(rid, "含英文或半形數字")
    if any(c in text for c in "…—–-"):
        bad(rid, "含省略號或破折號")
    if re.search(r"[!?,.;:]", text):
        bad(rid, "含半形標點")
    # 4 禁用詞
    for w in BAN_TERMS:
        if w in text:
            bad(rid, f"禁用詞「{w}」")
    # 5 第二人稱只准誅心
    if "你" in text and kind != "誅心":
        bad(rid, "非誅心句出現「你」")
    # 6 場景 OS 禁工作場景
    if kind == "場景 OS":
        for w in BAN_SCENE_OS:
            if w in text:
                bad(rid, f"場景 OS 出現「{w}」")
    # 7 重複句
    if text in seen:
        bad(rid, f"與 {seen[text]} 重複")
    seen[text] = rid

by_type = {}
for r in rows:
    by_type.setdefault(r["type"], []).append(r)

for t, rs in by_type.items():
    rs.sort(key=lambda x: x["day"])
    if len(rs) != 10:
        bad(t, f"共 {len(rs)} 句，應為 10")
    kinds = [x["kind"] for x in rs]
    for k, n in RATIO.items():
        if kinds.count(k) != n:
            bad(t, f"{k} {kinds.count(k)} 句，應為 {n}")
    for i in range(len(kinds) - 1):
        if kinds[i] == kinds[i + 1] == "誅心":
            bad(t, f"D{i + 1}/D{i + 2} 誅心連續")
    # 場景：8 類各最多 2 次；場景 OS 各類最多 1 次
    os_scenes = [x["scene"] for x in rs if x["kind"] == "場景 OS"]
    if len(set(os_scenes)) != len(os_scenes):
        bad(t, f"場景 OS 重複類別：{os_scenes}")
    for s in os_scenes:
        if s not in SCENE_POOL:
            bad(t, f"場景 OS 類別不在池內：{s}")
    for s in SCENE_POOL:
        n = sum(1 for x in rs if x["scene"] == s)
        if n > 2:
            bad(t, f"場景「{s}」出現 {n} 次（上限 2）")

print(f"句子 {len(rows)}，型別 {len(by_type)}，違規 {len(errs)}")
for e in errs:
    print(" -", e)
sys.exit(1 if errs else 0)
