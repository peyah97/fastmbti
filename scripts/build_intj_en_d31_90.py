# -*- coding: utf-8 -*-
"""INTJ en D31–D90（兩個 30 天 block，各 3 誅心／16 場景 OS／11 反常識）。"""
import json, pathlib

ROWS = [
# ---- block 2: D31–D60 ----
("B","交通","I missed the stop and walked back without complaining."),
("C","自我觀察","I like quiet mornings and play music at seven."),
("B","吃","I ordered two dishes and ate from one plate."),
("A","關係","You say it's fine, is that fine or just polite?"),
("C","自我矛盾","I hate waste and keep three half-empty bottles."),
("B","買","I tried four jackets and bought the first one."),
("B","家事","I mopped the floor and left the bucket outside."),
("C","自我觀察","I plan to rest and schedule something instead."),
("B","訊息","I left the group chat unread for a week."),
("C","自我矛盾","I plan to be early and forget my own bag."),
("B","聚會","I brought a dish and left before the plates came out."),
("B","等待","I waited at the counter and read every sign twice."),
("C","自我觀察","I know the price and still ask the shop assistant."),
("B","獨處","I closed the curtains and left one gap for the street."),
("A","關係","You said later, is that later or never?"),
("C","自我矛盾","I want the truth and stop listening after one line."),
("B","交通","I took the stairs to skip the crowded lift."),
("B","吃","I bought lunch and ate the bread on the way home."),
("C","自我觀察","I hate small talk and know every neighbour's dog."),
("B","買","I picked the plain one and paid for the brand."),
("C","自我矛盾","I say no to plans and check my phone all night."),
("B","家事","I sorted the recycling and missed collection day."),
("B","訊息","I read a message and answer three days later."),
("C","自我觀察","I keep every receipt and never check the total."),
("B","聚會","I sat by the door and counted the people leaving."),
("A","關係","You call it honesty, or is it just a way out?"),
("C","自我矛盾","I want to be close and keep the door half open."),
("B","等待","I waited for a table and left when it was ready."),
("C","自我觀察","I hate surprises and read every message twice."),
("B","獨處","I stayed home and told everyone I was out."),
# ---- block 3: D61–D90 ----
("B","交通","I checked the timetable and watched the bus leave."),
("C","自我矛盾","I hate waiting, so I wait at home instead."),
("B","吃","I asked for extra sauce and used none of it."),
("A","關係","You said you'd come, is that a plan or a hope?"),
("C","自我觀察","I want to stay and keep checking the time."),
("B","買","I bought the smaller size and regretted it at home."),
("C","自我矛盾","I plan for a year and forget next week."),
("B","家事","I washed the sheets and slept on the sofa."),
("B","訊息","I read the invite and replied after the date."),
("C","自我觀察","I need quiet and play the same song loud."),
("B","交通","I read the sign after the train had gone."),
("A","關係","You say you're busy, is that busy or avoiding me?"),
("C","自我矛盾","I want a quiet night and invite six people."),
("B","吃","I ordered the soup and asked for it to go."),
("B","買","I bought a lamp and kept the old one on."),
("C","自我觀察","I hate clutter and keep every box."),
("B","家事","I watered the plants and drowned the small one."),
("C","自我矛盾","I like being alone and text three friends."),
("B","訊息","I sent a voice note and typed the same thing."),
("B","聚會","I brought a gift and took it home again."),
("C","自我觀察","I hate goodbyes and leave without saying."),
("B","等待","I waited for the bus and watched two go past."),
("C","自我矛盾","I know the answer and ask anyway."),
("B","獨處","I sat on the balcony and counted the lit windows."),
("B","交通","I pressed the button and walked up instead."),
("A","關係","You said no pressure, is that care or a test?"),
("C","自我觀察","I plan the trip and stay in the hotel."),
("B","吃","I bought a whole cake and ate the edge only."),
("B","買","I ordered the same shoes in two colours."),
("C","自我矛盾","I crave change and sit in the same seat."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "INTJ" and 31 <= r["day"] <= 90)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 31 + i
    rows.append({"id": f"en.INTJ.{d:03d}", "lang": "en", "type": "INTJ",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
