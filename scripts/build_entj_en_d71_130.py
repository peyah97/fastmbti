# -*- coding: utf-8 -*-
"""ENTJ en D71–D130：block3 補齊、block4 完整、block5 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 3 補齊: D71–D90 ----
("B","聚會","I got there first and moved every chair into rows."),
("C","自我矛盾","I hate crowds and still rearrange the room for six."),
("B","等待","I counted the queue and paid before my turn."),
("B","獨處","I planned next month and filled my whole calendar."),
("C","自我觀察","I hate busy weeks and fill every evening."),
("B","交通","I watched two trains come and took the third."),
("C","自我矛盾","I time the transfer and still sprint to the platform."),
("B","吃","I finished my noodles before the soup reached the table."),
("A","關係","You said you'd rush, is rushing the same as coming?"),
("C","自我觀察","I hate being late and leave at the last second."),
("B","買","I asked the price after the assistant wrapped it."),
("B","家事","I rinsed the recycling and the truck left one bag."),
("C","自我矛盾","I sort it fast and the glass goes in with paper."),
("B","訊息","I answered every text and attached the wrong photo."),
("A","關係","You said it was dealt with, is it?"),
("C","自我觀察","I hand over the check and never read it."),
("B","聚會","I toasted every table and sat down last."),
("B","等待","I took a ticket and filled three forms before yours."),
("C","自我矛盾","Every counter gets asked twice before I queue."),
("B","獨處","I packed the bag and found the trip was tomorrow."),
# ---- block 4: D91–D120 ----
("B","交通","I counted the green light and stepped out early."),
("C","自我矛盾","Lights take too long, so I stand at the edge."),
("A","關係","You said quick, is this what quick looks like?"),
("B","吃","I ordered and left to buy a drink before the soup."),
("B","買","I took the list and finished the aisle in two minutes."),
("C","自我觀察","I hate lists and left mine on the table."),
("B","家事","I rinsed the bowl and put it straight in the rack."),
("C","自我矛盾","I hate washing up and forgot the start button."),
("B","訊息","I split my messages into replied and later."),
("B","聚會","I did a round of hellos and sat at the table."),
("C","自我觀察","I hate small talk and toast every table."),
("B","等待","I read the whole waiting list before my name."),
("C","自我矛盾","I book the busiest clinic and call it efficient."),
("A","關係","You said you'd queue for me, did you?"),
("B","獨處","I filed the receipts and found an old one expired."),
("C","自我觀察","I hate clutter and keep every receipt."),
("B","交通","I changed my route on the bus and missed the stop."),
("B","吃","I dropped the meat in before the water boiled."),
("C","自我矛盾","I hate raw meat and eat two slices first."),
("B","買","I gave the size before he found the tape measure."),
("C","自我觀察","I hate measuring and bought the biggest one."),
("B","家事","I tied the bag and the truck said not today."),
("B","訊息","I replied and found they had already recalled the message."),
("C","自我矛盾","I hate sending late and reply after the recall."),
("B","聚會","I got there first and turned the heating down."),
("A","關係","You said you'd show, is showing up still on?"),
("C","自我觀察","I hate being late and book the busiest slot."),
("B","等待","I walked both platforms and missed the train."),
("C","自我矛盾","I hate missing trains and never check the board."),
("B","獨處","I packed the bag and the bus had already gone."),
# ---- block 5 前 10 句: D121–D130 ----
("B","交通","I timed the walk and the light turned red."),
("C","自我觀察","I hate waiting and count the seconds out loud."),
("B","吃","I ordered the fastest bowl and watched it come last."),
("B","買","I bought the first stall and walked past the rest."),
("C","自我矛盾","I skipped the walk and paid more at the closer shop."),
("B","家事","I took the bins down and carried the neighbour's too."),
("C","自我觀察","I hate other people's mess and clear it anyway."),
("A","關係","You said you'd do your share, is that share here?"),
("B","訊息","I replied to everyone and copied the wrong group."),
("C","自我矛盾","I hate group chats and reply to all of them."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTJ" and 71 <= r["day"] <= 130)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 71 + i
    rows.append({"id": f"en.ENTJ.{d:03d}", "lang": "en", "type": "ENTJ",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
