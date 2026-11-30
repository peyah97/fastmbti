# -*- coding: utf-8 -*-
"""ENTP en D11–D70：block1 補齊、block2 完整、block3 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 1 補齊: D11–D30 (12 B / 8 C / 0 A) ----
("B","等待","I took a ticket and asked how many were ahead."),
("C","自我觀察","I said no and then asked for details."),
("B","獨處","I read the book backwards and liked it more."),
("B","家事","I washed one cup and left the rest dry."),
("C","自我矛盾","I push for speed, and I change the order twice."),
("B","訊息","I opened the thread and argued with myself."),
("C","自我觀察","I asked one question and got a long answer."),
("B","交通","I missed the bus and took the slower one."),
("B","吃","I read the menu and ordered the first thing."),
("C","自我矛盾","I want it plain, and I season it twice."),
("B","聚會","I moved the chairs and sat in their old spots."),
("C","自我觀察","I told the joke and explained the punchline."),
("B","買","I took the cheaper jacket and went back for it."),
("B","家事","I hung the towel and used it again wet."),
("C","自我矛盾","I want things tidy, and I keep spreading them out."),
("B","獨處","I turned the radio down and hummed louder."),
("C","自我觀察","I keep asking why and never change my mind."),
("B","等待","I sat on the bench and timed the queue."),
("C","自我矛盾","I keep saying wait, and I check it twice."),
("B","訊息","I wrote a reply and sent a shorter one."),
# ---- block 2: D31–D60 ----
("B","交通","I crossed twice and still took the long road."),
("A","關係","You keep saying later, is later ever today?"),
("C","自我觀察","I argued the point and lost my own."),
("B","吃","I took a plate and chose the smallest one."),
("B","買","I compared brands and bought the first one."),
("C","自我矛盾","I refuse discounts, and I ask for one anyway."),
("B","家事","I filled the bucket and spilled half of it."),
("C","自我觀察","I cleaned fast and missed the dirty corner."),
("B","訊息","I sent a message and then added the address."),
("C","自我矛盾","I promise brief, and I write another page."),
("B","聚會","I set the table and ate before everyone."),
("B","等待","I came early and waited by the door the whole time."),
("A","關係","You told me to choose, and you chose for me?"),
("C","自我觀察","I asked for reasons and argued with them."),
("B","獨處","I turned the lamp off and read anyway."),
("B","交通","I ran for the train and it waited."),
("C","自我矛盾","I keep aiming early, and I leave last."),
("B","吃","I ordered soup and ate the bread first."),
("C","自我觀察","I said one more and finished the whole bowl."),
("B","買","I asked the size and bought a bigger one."),
("B","家事","I changed the sheets and slept on the old one."),
("C","自我矛盾","I want it clean, and I drop crumbs again."),
("B","訊息","I wrote a note and pinned it to the door."),
("C","自我觀察","I explained twice and lost the point."),
("A","關係","You call it fine, is fine your only answer?"),
("B","聚會","I filled every glass and drank from one."),
("C","自我矛盾","I want quiet, and I end up talking most."),
("B","等待","I joined the queue and asked to switch."),
("C","自我觀察","I counted three reasons and used none."),
("B","獨處","I took the pen and rewrote the same line."),
# ---- block 3 前 10 句: D61–D70 ----
("B","交通","I chose the fast road and hit every light."),
("A","關係","You want my trust, and you check every step?"),
("C","自我觀察","I asked why and then defended it anyway."),
("B","吃","I ordered a bowl and added everything to it."),
("B","買","I opened my wallet and closed it twice."),
("C","自我矛盾","I hunt for cheap, and I choose the best."),
("B","家事","I took the cloth and wiped the dry spot."),
("C","自我觀察","I tested the water and stepped in anyway."),
("B","訊息","I opened the chat and closed it twice."),
("C","自我矛盾","I call it done, and I check it once more."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTP" and 11 <= r["day"] <= 70)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 11 + i
    rows.append({"id": f"en.ENTP.{d:03d}", "lang": "en", "type": "ENTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
