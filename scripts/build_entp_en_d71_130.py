# -*- coding: utf-8 -*-
"""ENTP en D71–D130：block3 補齊、block4 完整、block5 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 3 補齊: D71–D90 (11 B / 7 C / 2 A) ----
("B","聚會","I asked the host and then corrected his answer."),
("B","等待","I took the stool and waited by the counter."),
("A","關係","You tell me to wait, and you start without me?"),
("C","自我觀察","I corrected the story and made it longer."),
("B","獨處","I moved the cushion and sat on the floor."),
("B","交通","I took the metro and rode past my stop."),
("C","自我矛盾","I promise short, and I tell the whole story."),
("B","吃","I added chilli and then ordered more."),
("C","自我觀察","I asked for quiet and kept talking."),
("B","買","I bought the tape and wrapped it wrong."),
("B","家事","I took the mop and dragged it dry."),
("C","自我矛盾","I want things tidy, and I leave the mop out."),
("B","訊息","I opened six tabs and read none."),
("C","自我觀察","I bookmarked three links and opened none."),
("A","關係","You call it help, and I still do it all?"),
("B","聚會","I shuffled the cards and changed the rules."),
("C","自我矛盾","I call it fair, and I rewrite the rules."),
("B","等待","I read the leaflet while waiting for my turn."),
("C","自我觀察","I asked one more thing and lost the thread."),
("B","獨處","I closed the blind and peeked through it."),
# ---- block 4: D91–D120 ----
("B","交通","I studied the board and took the wrong bus."),
("A","關係","You keep saying soon, and lunch already passed?"),
("C","自我觀察","I planned the route and took the other."),
("B","吃","I took the cake and ate the icing first."),
("B","買","I bought the loaf and toasted it twice."),
("C","自我矛盾","I want it fresh, and I eat it tomorrow."),
("B","家事","I squeezed the sponge and wiped twice."),
("C","自我觀察","I wiped once and called it clean."),
("B","訊息","I made a folder and filed nothing in it."),
("C","自我矛盾","I call it sorted, and I leave it loose."),
("B","聚會","I saved a seat and sat elsewhere."),
("B","等待","I waited by the poster and missed my call."),
("A","關係","You call it done, and it still looks unfinished?"),
("C","自我觀察","I checked twice and trusted it anyway."),
("B","獨處","I filled the mug and left it cold."),
("B","交通","I crossed the bridge and turned back."),
("C","自我矛盾","I want the direct way, and I take the long one."),
("B","吃","I heated the pan and burned the first one."),
("C","自我觀察","I burned the first one and ate it anyway."),
("B","買","I took a cart and paid at the door."),
("B","家事","I took the bins down and brought one back."),
("C","自我矛盾","I take things out, and I bring them back in."),
("B","訊息","I read the text and typed nothing."),
("C","自我觀察","I typed nothing and called it a reply."),
("A","關係","You tell me to ask, and you answer for me?"),
("B","聚會","I passed the dish and took the last bit."),
("C","自我矛盾","I call it enough, and I take another."),
("B","等待","I waited at the stand and came back twice."),
("C","自我觀察","I came back twice and missed the call both times."),
("B","獨處","I took the paper and wrote one word."),
# ---- block 5 前 10 句: D121–D130 ----
("B","交通","I followed the sign and ended up lost."),
("A","關係","You say follow you, and you change direction twice?"),
("C","自我觀察","I followed once and then led wrong."),
("B","吃","I brushed the crumbs and dropped more."),
("B","買","I bought the bottle and drank it there."),
("C","自我矛盾","I keep saying later, and I drink it now."),
("B","家事","I turned the tap and flooded the sink."),
("C","自我觀察","I turned it off and checked again."),
("B","訊息","I sent three texts and called it one."),
("C","自我矛盾","I meant one, and I sent three instead."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTP" and 71 <= r["day"] <= 130)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 71 + i
    rows.append({"id": f"en.ENTP.{d:03d}", "lang": "en", "type": "ENTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
