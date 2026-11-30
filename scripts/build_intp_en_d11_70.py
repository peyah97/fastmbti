# -*- coding: utf-8 -*-
"""INTP en D11–D70：block1 補齊（12 場景／8 反常識）＋ block2 完整 ＋ block3 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 1 補齊: D11–D30 ----
("B","交通","I read the route twice and still boarded the wrong bus."),
("C","自我觀察","I know every stop and never get off where I planned."),
("B","吃","I read the menu twice and ordered the usual."),
("B","買","I compared two brands and bought neither of them."),
("C","自我矛盾","I want fewer choices and own three of everything."),
("B","家事","I filled the sink and left the plates to soak overnight."),
("C","自我觀察","I hate dishes and know every soap brand."),
("B","訊息","I typed a reply and saved it as a draft."),
("C","自我矛盾","I have forty drafts and none of them sent."),
("B","聚會","I stood near the table and said almost nothing."),
("B","等待","I waited for the kettle and forgot I wanted tea."),
("C","自我觀察","I want to leave and check the time every minute."),
("B","獨處","I opened a book and read the footnotes first."),
("B","交通","I took the bus to avoid the walk and walked anyway."),
("C","自我矛盾","I plan the shortest route and leave ten minutes late."),
("B","吃","I ordered the small size and finished two plates."),
("B","買","I bought the bulk pack and used it once."),
("C","自我觀察","I hate waste and keep the box for a return."),
("B","家事","I mopped the kitchen and left the bucket by the door."),
("C","自我矛盾","I want a clean house and never put anything away."),
# ---- block 2: D31–D60 ----
("B","交通","I got on the first train and checked the map later."),
("C","自我觀察","I know the line by heart and still miss my stop."),
("B","吃","I ordered soup and read the ingredients on the packet."),
("A","關係","You promised a decision, is this deciding or waiting?"),
("C","自我矛盾","I want a straight answer and ask something else."),
("B","買","I went in for batteries and read every label first."),
("B","家事","I sorted the laundry and left it in the machine."),
("C","自我觀察","I hate ironing and own three irons."),
("B","訊息","I sent a message and answered it myself."),
("C","自我矛盾","I want a reply and reread my own message."),
("B","聚會","I arrived early and helped set up the chairs."),
("B","等待","I waited at the counter and read the whole leaflet."),
("C","自我觀察","I know the answer and wait for someone to ask."),
("B","獨處","I sat in the kitchen and watched the kettle boil."),
("A","關係","You said you'd think, is that thinking or no?"),
("C","自我矛盾","I plan for an hour and leave with no plan."),
("B","交通","I missed the stop and rode to the end anyway."),
("B","吃","I bought lunch and read the receipt on the bus."),
("C","自我觀察","I hate small talk and know every menu here."),
("B","買","I picked the cheaper one and kept the receipt."),
("C","自我矛盾","I want to save and buy the limited edition."),
("B","家事","I cleaned the sink and left the cloth in it."),
("B","訊息","I read the message and started three replies."),
("C","自我觀察","I hate goodbyes and leave the chat open."),
("B","聚會","I brought a snack and ate it on the way."),
("A","關係","You promised to try, or is that the plan?"),
("C","自我矛盾","I want company and reply to every text three days later."),
("B","等待","I waited for the lift and read the inspection notice."),
("C","自我觀察","I hate waiting and bring a book I never open."),
("B","獨處","I stayed in my room and answered nobody all day."),
# ---- block 3 前 10 句: D61–D70 ----
("B","交通","I missed the train and read the timetable for fun."),
("C","自我觀察","I know the next train and stand on the wrong side."),
("B","吃","I bought a sandwich and read the label on the wrapper."),
("B","買","I priced three lamps and put them all back."),
("C","自我矛盾","I hate owning things and keep every receipt."),
("B","家事","I wiped the counter and left the cloth in the sink."),
("C","自我觀察","I want a clean counter and put my bag on it."),
("A","關係","You said you'd send it, or was that a thought?"),
("B","訊息","I sent a file and forgot the attachment twice."),
("C","自我矛盾","I check the sent folder and reread my own words."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "INTP" and 11 <= r["day"] <= 70)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 11 + i
    rows.append({"id": f"en.INTP.{d:03d}", "lang": "en", "type": "INTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
