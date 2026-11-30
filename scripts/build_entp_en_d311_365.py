# -*- coding: utf-8 -*-
"""ENTP en D311–D365：block11 補齊、block12 完整、最後 5 天。"""
import json, pathlib

ROWS = [
# ---- block 11 補齊: D311–D330 (11 B / 7 C / 2 A) ----
("B","聚會","I kept the seat and let someone else sit."),
("B","等待","I stood at the counter and waited twice."),
("A","關係","You picked the place, and you hate it now?"),
("C","自我觀察","I want to belong, and I sit apart."),
("B","獨處","I took the cushion and sat on the armrest."),
("B","交通","I took the stairs and missed the platform."),
("C","自我矛盾","I want the fast way, and I walk twice."),
("B","吃","I asked for rice and ate the bread."),
("C","自我觀察","I wanted bread, and I ate the rice."),
("B","買","I carried the bag and paid at the door."),
("B","家事","I cleaned the drawer and left it open."),
("C","自我矛盾","I want it shut, and I leave it open."),
("B","訊息","I wrote the note and left it unsigned."),
("C","自我觀察","I signed nothing, and it went out anyway."),
("A","訊息","You wrote the note, and you left it blank?"),
("B","聚會","I cleared the table and kept one plate."),
("C","自我矛盾","I want to clear, and I keep one more."),
("B","等待","I waited by the door and missed the bell."),
("C","自我觀察","I heard the bell and stayed where I was."),
("B","獨處","I pulled the blanket up and left a foot out."),
# ---- block 12: D331–D360 ----
("B","交通","I read the timetable and chose the slow bus."),
("A","關係","You picked the slow bus, and now you rush me?"),
("C","自我觀察","I aim to arrive early, and I wait till dark."),
("B","吃","I heated the pan and cracked two eggs."),
("B","買","I pushed the cart and bought nothing in it."),
("C","自我矛盾","I want to buy, and I leave with none."),
("B","家事","I washed the spoon and dropped it back in."),
("C","自我觀察","I washed it twice, and it stayed dirty."),
("B","訊息","I sent the link and it went nowhere."),
("C","自我矛盾","I want it sent, and I keep the link."),
("B","聚會","I brought the dish and ate before anyone."),
("B","等待","I stood by the clock and waited past nine."),
("A","關係","You asked me to stay, and you left first?"),
("C","自我矛盾","I want to move, and I stand still."),
("B","獨處","I shook the pillows and lay down anyway."),
("B","交通","I waited at the stop and missed the sign."),
("C","自我矛盾","I want it dark, and I keep the light."),
("B","吃","I ordered lemonade and added more sugar."),
("C","自我觀察","I wanted sweet, and it came out sour."),
("B","買","I opened my wallet and paid anyway."),
("B","家事","I cleaned the shelf and left it sticky."),
("C","自我矛盾","I want to keep it, and I give it away."),
("B","訊息","I opened the chat and wrote nothing."),
("C","自我觀察","I opened it twice, and it stayed blank."),
("A","關係","You call it a talk, and you do all the talking?"),
("B","聚會","I kept one chair and stood in the corner."),
("C","自我矛盾","I want to sit, and I stand all night."),
("B","等待","I watched the board and missed my name."),
("C","自我觀察","I watched it twice, and my name was there."),
("B","獨處","I turned the radio up and heard nothing."),
# ---- tail: D361–D365 ----
("B","吃","I picked the crumbs off the plate and ate them."),
("C","自我矛盾","I want the crumbs, and I brush them off."),
("B","等待","I took a ticket and waited past my number."),
("C","自我觀察","I heard my number and stayed seated."),
("B","獨處","I left the lamp on and went to bed."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTP" and 311 <= r["day"] <= 365)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 311 + i
    rows.append({"id": f"en.ENTP.{d:03d}", "lang": "en", "type": "ENTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
