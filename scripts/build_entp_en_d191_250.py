# -*- coding: utf-8 -*-
"""ENTP en D191–D250：block7 補齊、block8 完整、block9 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 7 補齊: D191–D210 (11 B / 7 C / 2 A) ----
("B","聚會","I brought the gift and hid it badly."),
("B","等待","I sat on the step while waiting for my turn."),
("A","關係","You asked me to hold it, and now it's mine?"),
("C","自我觀察","I held it a while and handed it back."),
("B","獨處","I boiled the kettle and made one cup."),
("B","交通","I waited at the stop and took the next."),
("C","自我矛盾","I keep saying wait, and I take the next."),
("B","吃","I ordered noodles and ate the egg first."),
("C","自我觀察","I ate the egg and left the noodles."),
("B","買","I kept the receipt and lost the bag."),
("B","家事","I closed the drawer and opened it again."),
("C","自我矛盾","I close it firmly, and I open it twice."),
("B","訊息","I sent a photo and cropped the wrong part."),
("C","自我觀察","I cropped it twice and lost the point."),
("A","關係","You promised delivery, and my door is still empty?"),
("B","聚會","I poured the drinks and drank the last one."),
("C","自我矛盾","I plan to be last, and I pour first."),
("B","等待","I stood in the hallway and checked twice."),
("C","自我觀察","I checked twice and stood there longer."),
("B","獨處","I drew the curtain and left a gap."),
# ---- block 8: D211–D240 ----
("B","交通","I went through the tunnel and came back."),
("A","關係","You tell me to come, and you choose the time?"),
("C","自我觀察","I came back and called it leaving."),
("B","吃","I cooked the oats and added more oats."),
("B","買","I walked the market and bought the first."),
("C","自我矛盾","I want to browse, and I buy the first."),
("B","家事","I loaded the washer and added one more."),
("C","自我觀察","I added one more and started over."),
("B","訊息","I left the group and rejoined quietly."),
("C","自我矛盾","I leave the group, and I rejoin that same day."),
("B","聚會","I cut the pie and gave away my slice."),
("B","等待","I waited in the alley and missed the door."),
("A","關係","You say wait outside, and this door stays shut?"),
("C","自我觀察","I waited outside and went in late."),
("B","獨處","I looked in the mirror and fixed nothing."),
("B","交通","I sat in traffic and called it a walk."),
("C","自我矛盾","I plan to walk, and I take the car."),
("B","吃","I asked for rice and got the noodles."),
("C","自我觀察","I got the noodles and ate the rice."),
("B","買","I reached the checkout and put one back."),
("B","家事","I took the mops and left one wet."),
("C","自我矛盾","I want them dry, and I leave one wet."),
("B","訊息","I wrote the caption and changed it twice."),
("C","自我觀察","I changed it twice and posted the first."),
("A","訊息","You told me to post it, and now everyone knows?"),
("B","聚會","I cut the crust and shared it at the table."),
("C","自我矛盾","I ask for no crust, and I eat it all."),
("B","等待","I leaned on the fence waiting by the gate."),
("C","自我觀察","I watched the gate and missed the sign."),
("B","獨處","I took a shower and stayed dressed."),
# ---- block 9 前 10 句: D241–D250 ----
("B","交通","I watched the planes and missed mine."),
("A","交通","You named the plane, and this is the wrong gate?"),
("C","自我觀察","I watched mine leave and kept waiting."),
("B","吃","I added lemon and then added sugar."),
("B","買","I took the snacks and paid at the counter."),
("C","自我矛盾","I meant one, and I took the whole bag."),
("B","家事","I cleared the drain and found a ring."),
("C","自我觀察","I keep finding rings and putting them back."),
("B","訊息","I sent the file and forgot the name."),
("C","自我矛盾","I call it named, and I send it blank."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTP" and 191 <= r["day"] <= 250)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 191 + i
    rows.append({"id": f"en.ENTP.{d:03d}", "lang": "en", "type": "ENTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
