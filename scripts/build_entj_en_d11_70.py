# -*- coding: utf-8 -*-
"""ENTJ en D11–D70：block1 補齊（12 場景／8 反常識）＋ block2 完整 ＋ block3 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 1 補齊: D11–D30 ----
("B","交通","I crossed on the red because the road was empty."),
("C","自我矛盾","I save time by queuing at the slowest counter."),
("B","吃","I ordered the set meal before sitting down."),
("B","買","I grabbed the usual brand without checking the price."),
("C","自我觀察","I compared for three seconds and chose the priciest."),
("B","家事","I stacked the dishes and washed the whole sink in five."),
("C","自我矛盾","I wash fast and skip the rinsing every time."),
("B","訊息","I answered every message and got two of them wrong."),
("C","自我觀察","I reply fastest and make the most typos."),
("B","聚會","I finished my meal while everyone was still ordering."),
("B","等待","I paid at the counter and lined up the carts."),
("C","自我矛盾","I pick the shortest queue and always land the slowest."),
("B","獨處","I cleared my list and stayed up till three."),
("B","交通","I answered three emails on the train and missed my stop."),
("C","自我觀察","I answer fast and most messages just say okay."),
("B","吃","Breakfast took three minutes, staff still clearing."),
("B","買","I did a week of shopping in ten minutes, three shops."),
("C","自我矛盾","I shop fast and came home with three boxes of eggs."),
("B","家事","I washed everything at once, including the red shirt."),
("C","自我觀察","I hate pink shirts and wash everything together anyway."),
# ---- block 2: D31–D60 ----
("B","交通","I picked the fastest train and it arrived late."),
("A","關係","You said you'd be late, how late is late?"),
("C","自我觀察","I planned the transfer and ran to the platform."),
("B","吃","I dropped the meat in first because the pot takes time."),
("B","買","I asked for the priciest kettle to skip comparing."),
("C","自我矛盾","I skipped comparing and drove back to the shop."),
("B","家事","I took all the bins down at once and one split."),
("C","自我觀察","I carried every bag in one trip and dropped half."),
("B","訊息","I cleared my messages and replied to the wrong thread."),
("C","自我矛盾","I reply quickly and make them ask what I meant."),
("B","聚會","I paid the bill before anyone had ordered dessert."),
("B","等待","I took a number and filled the whole form first."),
("A","關係","You said you'd handle it, have you handled it?"),
("C","自我觀察","I take everything on and finish none of it."),
("B","獨處","I filled next week's calendar and ran out of meals."),
("B","交通","I cleared half my list and missed two stops."),
("C","自我矛盾","I delete fast and removed the one thing that mattered."),
("B","吃","I ate before the soup came and left before dessert."),
("C","自我觀察","I eat fast and cannot remember the meal."),
("B","買","I gave my size before the assistant found the tape."),
("B","家事","I sorted the recycling and the truck took one bag."),
("C","自我矛盾","I sort quickly and the wrong bag goes out."),
("B","訊息","I moved our dinner earlier before anyone was awake."),
("C","自我觀察","I change plans fast and ask nobody first."),
("A","關係","You said no problem, is that no problem or not yet?"),
("B","聚會","I got there first and set out every chair."),
("C","自我矛盾","I arrive early and start rushing everyone."),
("B","等待","I found the faster clinic and waited the longest."),
("C","自我觀察","I pick the quickest clinic and still wait."),
("B","獨處","I packed the bag and only then remembered the trip."),
# ---- block 3 前 10 句: D61–D70 ----
("B","交通","I counted the lights and missed three buses."),
("C","自我矛盾","I planned it all and took the first bus anyway."),
("B","吃","I ordered the fastest dish and it came last."),
("B","買","I grabbed the first jacket and skipped the price."),
("C","自我觀察","I skipped the tag and paid double at home."),
("B","家事","I wrung the mop and the floor stayed wet."),
("C","自我矛盾","I mopped fast and left the floor wet."),
("A","關係","You said you did your best, is best the whole thing?"),
("B","訊息","I replied to everyone and sent one to the wrong group."),
("C","自我觀察","I answer first and get the message wrong."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTJ" and 11 <= r["day"] <= 70)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 11 + i
    rows.append({"id": f"en.ENTJ.{d:03d}", "lang": "en", "type": "ENTJ",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
