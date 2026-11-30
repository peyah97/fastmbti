# -*- coding: utf-8 -*-
"""ENTJ en D131–D190：block5 補齊、block6 完整、block7 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 5 補齊: D131–D150 ----
("B","聚會","I put the drinks in the fridge before anyone arrived."),
("C","自我矛盾","I hate warm drinks and turned the fridge up."),
("B","等待","I counted six people ahead and paid at the till quickly."),
("B","獨處","I laid out next week's clothes in one go."),
("C","自我觀察","I hate deciding daily and pick the same outfit."),
("B","交通","I watched the doors close and took the next one."),
("C","自我矛盾","I hate missing trains and still stand far from the door."),
("B","吃","I ordered two meals so I could choose faster."),
("A","關係","You said on time, is this on time?"),
("C","自我觀察","I hate being late and left my bag at home."),
("B","聚會","I booked the table and ordered before the others sat."),
("B","等待","I filled three forms and the clerk asked for one."),
("C","自我矛盾","I hate forms and sign them before reading."),
("B","獨處","I sorted the bills and paid the same one twice."),
("A","關係","You said you'd sort it, is it sorted yet?"),
("C","自我觀察","I check the same email twice before it arrives."),
("B","聚會","I brought the ice and set the table early."),
("B","等待","I waited at the clinic and counted the chairs."),
("C","自我矛盾","The busiest clinic is where I book, every time."),
("B","獨處","I packed the bag and the ticket was for yesterday."),
# ---- block 6: D151–D180 ----
("B","交通","I timed the bus and watched it leave early."),
("C","自我觀察","I arrive forty minutes early and call it on time."),
("A","關係","You said you'd be ready, is ready a time?"),
("B","吃","I finished my bowl before the second one came."),
("B","買","I took two boxes because the queue was long."),
("C","自我矛盾","I hate queues and buy more to avoid one."),
("B","家事","I rinsed the bin and left the lid off."),
("C","自我觀察","I hate smells and keep the lid off."),
("B","訊息","I cleared the thread and lost the address."),
("B","聚會","I did the toast round and ate standing up."),
("C","自我矛盾","I hate standing and eat the whole meal at the counter."),
("B","等待","I took a ticket and read all three notices."),
("C","自我觀察","I hate queues and pick the counter with the most."),
("A","關係","You covered me, did you actually cover it?"),
("B","獨處","I cleared the desk and moved everything to a box."),
("C","自我矛盾","I hate mess and keep everything in boxes."),
("B","交通","I took the wrong exit and kept going anyway."),
("B","吃","I ordered the set and swapped the soup."),
("C","自我觀察","I hate soup and finish the whole bowl."),
("B","買","I asked for the size and bought the display one."),
("C","自我矛盾","Stock never comes, so I take the floor model."),
("B","家事","I sorted the glass and put it with the paper."),
("B","訊息","I replied and copied the wrong person."),
("C","自我觀察","I hate group chats and read every single one."),
("B","聚會","I got there early and moved the chairs again."),
("A","關係","You said you'd help, or is watching helping?"),
("C","自我矛盾","I hate being watched and hand out the jobs."),
("B","等待","I waited for the bus and counted the ads."),
("C","自我觀察","I hate waiting and call the desk twice."),
("B","獨處","I laid out the clothes and found the trip was off."),
# ---- block 7 前 10 句: D181–D190 ----
("B","交通","I counted the minutes and the bus came late."),
("C","自我矛盾","I hate waiting and always get there first."),
("B","吃","I ordered the small bowl and went back for a second."),
("B","買","I took the cheaper one and bought the lid too."),
("C","自我觀察","I hate extras and buy the whole set."),
("B","家事","I washed the tray and left it dripping."),
("C","自我矛盾","I hate wet counters and wipe them with my hand."),
("A","關係","You said it was finished, is finished done?"),
("B","訊息","I replied to all and got the group name wrong."),
("C","自我觀察","I hate being late and answer three days later."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTJ" and 131 <= r["day"] <= 190)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 131 + i
    rows.append({"id": f"en.ENTJ.{d:03d}", "lang": "en", "type": "ENTJ",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
