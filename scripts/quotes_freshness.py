# -*- coding: utf-8 -*-
"""不膩指標：開頭骨架、場景分佈、物件多樣性、4-gram 重複率、句型分佈。

用法：python3 scripts/quotes_freshness.py docs/plan/quotes365.zh-Hant.json INTJ
"""
import json
import sys
from collections import Counter

rows = [r for r in json.load(open(sys.argv[1], encoding="utf-8")) if r["type"] == sys.argv[2]]
rows.sort(key=lambda r: r["day"])
n = len(rows)
lang = rows[0]["lang"]

print(f"# {sys.argv[2]} {n} days ({lang})")

heads = Counter(r["text"][:6] if lang == "zh-Hant" else " ".join(r["text"].split()[:3]) for r in rows)
print("\n## 開頭骨架 top 5")
for h, c in heads.most_common(5):
    print(f"- {h}  {c} ({c / n:.0%})")
print(f"- 不重複開頭 {len(heads)} 個")

print("\n## 場景分佈")
for s, c in Counter(r["scene"] for r in rows).most_common():
    print(f"- {s}  {c}")

print("\n## 句型")
for k, c in Counter(r["kind"] for r in rows).most_common():
    print(f"- {k}  {c} ({c / n:.0%})")

OBJ = [w for w in """
捷運 公車 月台 車廂 車 站 夜市 麵店 超商 賣場 市場 攤 櫃檯 店 洗衣機 陽台 房間
客廳 廚房 冰箱 垃圾車 垃圾 水龍頭 傘 發票 帳單 便當 菜 菜單 餐 盤 碗 杯 茶 咖啡
飲料 雞 辣 群組 訊息 回覆 手機 電話 電梯 樓下 門口 診所 銀行 桌 椅 床 鞋 衣服
袋 筆 筆記 收納盒 傘架 騎樓 巷 廟 公園 禮物 盆栽 毛巾 燈 鏡 門 窗 樓梯 螺絲
五金行 彈珠 娃娃 書 日曆 行事曆 襪子 鉗子 滷蛋 杯墊 號碼牌 計時器 雜誌 耳機
外送員 家 語音 高鐵 電器行 電信 門市 郵局 信封 豆漿 燒餅 對話 照片 圖 頂樓 鑰匙 抽屜 卡片 棉被 鬧鐘 手錶 抹布 水果
""".split()]
used = sorted({o for o in OBJ if any(o in r["text"] for r in rows)})
print(f"\n## 具體物件\n- 不重複 {len(used)} 個：{'、'.join(used)}")

grams = Counter()
for r in rows:
    t = r["text"][:-1]
    for i in range(len(t) - 3):
        grams[t[i:i + 4]] += 1
rep = sum(1 for g, c in grams.items() if c > 1)
print(f"\n## 4-gram\n- 總 {len(grams)}，重複 {rep} ({rep / max(len(grams), 1):.0%})")
print(f"- 出現最多：{grams.most_common(3)}")
