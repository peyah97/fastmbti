# -*- coding: utf-8 -*-
"""ENTJ en D191–D250：block7 補齊、block8 完整、block9 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 7 補齊: D191–D210 ----
("B","聚會","I got there first and moved the drinks outside."),
("C","自我矛盾","I hate warm rooms and opened every window."),
("B","等待","I took a number and filled three forms before my turn."),
("B","獨處","I laid out the week's meals in one evening."),
("C","自我觀察","I hate deciding and cook the same thing twice."),
("B","交通","I watched the doors close and ran the next platform."),
("C","自我矛盾","I hate running and always leave the furthest exit."),
("B","吃","I finished the first bowl before the second arrived."),
("A","關係","You said checked, is checked the same as done?"),
("C","自我觀察","I hate waiting and chose the busiest counter."),
("B","買","I asked the price and bought the display model."),
("B","家事","I rinsed the glass and stacked it with the paper."),
("C","自我矛盾","I hate sorting and put the recycling in one bin."),
("B","訊息","I answered every message and sent the wrong file."),
("A","關係","You called this quick, does it include waiting?"),
("C","自我觀察","I hate waiting and peer through the glass."),
("B","聚會","I brought the ice and chilled the glasses early."),
("B","等待","I waited at the desk and read every notice."),
("C","自我矛盾","I hate waiting rooms and get there before it opens."),
("B","獨處","I packed the bag and the trip was last week."),
# ---- block 8: D211–D240 ----
("B","交通","I counted the crossing and stepped out too early."),
("A","關係","You said five minutes, is five over yet?"),
("C","自我觀察","I hate waiting and stand right at the crossing."),
("B","吃","I ordered the set and sent back the soup."),
("B","買","I took two boxes and put one back at the counter."),
("C","自我矛盾","I hate queues and take more to leave faster."),
("B","家事","I rinsed the tray and left the cloth in it."),
("C","自我觀察","I hate wet cloths and leave them in the sink."),
("B","訊息","I cleared the thread and asked for the address again."),
("C","自我矛盾","I hate repeating myself and resend the same message."),
("B","聚會","I did the toast round and ate after everyone."),
("B","等待","I took a ticket and read the poster three times."),
("A","關係","You said help, is that just a word for yes?"),
("C","自我觀察","I hate being asked and answer for them anyway."),
("B","獨處","I filed the bills and found the same one twice."),
("B","交通","I changed lines on the bus and missed my stop."),
("C","自我矛盾","I hate missing stops and never check the map."),
("B","吃","I dropped the noodles in before the pot boiled."),
("C","自我觀察","I hate raw noodles and eat them first anyway."),
("B","買","I asked for the size and bought the smaller one."),
("B","家事","I took the bins down and the truck had gone."),
("C","自我矛盾","I hate going up twice and carry everything at once."),
("B","訊息","I replied and found the message was from me."),
("C","自我觀察","I hate sending late and reply three days after."),
("A","關係","You said you're there, are you actually there?"),
("B","聚會","I got there first and set out the plates."),
("C","自我矛盾","I hate late guests and arrive an hour early."),
("B","等待","I walked both platforms and watched it leave."),
("C","自我觀察","I hate missing trains and never look at the screen."),
("B","獨處","I laid out the clothes and the trip was canceled."),
# ---- block 9 前 10 句: D241–D250 ----
("B","交通","I planned the walk and the crossing turned red."),
("C","自我觀察","I hate waiting and time the queue on my phone."),
("B","吃","I ordered the fastest dish and watched it arrive last."),
("B","買","I bought from the first stall and skipped the rest."),
("C","自我矛盾","I hate browsing and walk the whole market."),
("B","家事","I took the bins down and came back for the glass."),
("C","自我觀察","I hate other people's bins and take them out."),
("A","關係","You said your bit, is this the bit?"),
("B","訊息","I sent it to all and copied the wrong address."),
("C","自我矛盾","I hate group chats and answer all of them."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTJ" and 191 <= r["day"] <= 250)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 191 + i
    rows.append({"id": f"en.ENTJ.{d:03d}", "lang": "en", "type": "ENTJ",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
