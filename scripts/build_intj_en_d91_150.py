# -*- coding: utf-8 -*-
"""INTJ en D91–D150（兩個 30 天 block，各 3 誅心／16 場景 OS／11 反常識）。"""
import json, pathlib

ROWS = [
# ---- block 4: D91–D120 ----
("B","交通","I got to the platform and watched my train go."),
("C","自我觀察","I want a simple life and own four kettles."),
("A","關係","You say you're listening, is that listening or waiting?"),
("B","吃","I saved the last slice and forgot it in the oven."),
("B","買","I went in for one thing and left with a basket."),
("C","自我矛盾","I hate shopping and know every aisle by heart."),
("B","家事","I wiped the mirror and left the streaks."),
("C","自我觀察","I like my flat tidy and keep one drawer a mess."),
("B","訊息","I start a reply and put the phone down mid-sentence."),
("B","聚會","I left the party at eleven, after saying one hour."),
("C","自我矛盾","I check my phone to relax and feel worse."),
("B","等待","I waited for the toaster and ate it cold anyway."),
("C","自我觀察","I want the room warm and open every window."),
("A","關係","You promised a call, was that a hint?"),
("B","獨處","I sat on the roof and watched other people's lights."),
("C","自我矛盾","I hate noise and keep the radio on all day."),
("B","交通","I took the wrong exit and walked the ring road."),
("B","吃","I bought fruit and ate it standing at the sink."),
("C","自我觀察","I know the way and still follow the map."),
("B","買","I found the cheaper towel and bought the other one."),
("C","自我矛盾","I plan my meals and order takeaway at nine."),
("B","家事","I put the bin out and brought it back in."),
("B","訊息","I reply with a full stop and call it done."),
("C","自我觀察","I want less stuff and keep the delivery boxes."),
("B","聚會","I talked to everyone at the party and left alone."),
("A","關係","You said don't worry, is that help or a shrug?"),
("C","自我矛盾","I want to leave early and stay till the end."),
("B","等待","The rice took forever, so I ate the side dishes."),
("C","自我觀察","I hate being asked and answer every question."),
("B","獨處","I put a film on and cleaned the kitchen instead."),
# ---- block 5: D121–D150 ----
("B","交通","I missed the fast train and took the slow one."),
("C","自我矛盾","I hate rushing and start getting ready at nine."),
("B","吃","I ordered the salad and ate half the bread basket."),
("C","自我觀察","I only drink water and own twelve kinds of tea."),
("B","買","I bought the cheap towel and kept the old one."),
("A","關係","You said you'd try, is that try or wait and see?"),
("B","家事","I swept the floor and left the dust in a corner."),
("C","自我矛盾","I want a clean desk and work on the bed."),
("B","訊息","I opened the group chat and answered the oldest message."),
("C","自我觀察","I hate group chats and know every name in them."),
("B","聚會","I went to the party for one drink and stayed."),
("B","等待","I stood in the queue and let everyone pass."),
("C","自我矛盾","I want a seat and stand by the window."),
("B","獨處","I lit a candle and opened all the windows."),
("C","自我觀察","I like the dark and leave the hallway light on."),
("B","交通","I took the long road and blamed the traffic."),
("A","關係","You said you're free, is that free or nearly free?"),
("C","自我矛盾","I want company and turn the music up."),
("B","吃","I bought a whole loaf and ate the crust first."),
("B","買","I wanted the blue jacket and took the grey one."),
("C","自我觀察","I hate decisions and compare two brands for an hour."),
("B","家事","I washed the curtain and hung it inside out."),
("C","自我矛盾","I want fewer things and keep a spare of everything."),
("B","訊息","I sent the message and read it five times."),
("B","聚會","I brought a cake and left it on the table."),
("C","自我觀察","I hate being noticed and take the corner seat."),
("B","等待","The bus was late, so I walked the last stop."),
("A","關係","You offered to help, was that real or polite?"),
("C","自我矛盾","I plan to rest and end up cleaning the kitchen."),
("B","獨處","I sat with a book and read the same page twice."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "INTJ" and 91 <= r["day"] <= 150)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 91 + i
    rows.append({"id": f"en.INTJ.{d:03d}", "lang": "en", "type": "INTJ",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
