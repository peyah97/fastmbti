# -*- coding: utf-8 -*-
"""INTP en D191–D250：block7 補齊、block8 完整、block9 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 7 補齊: D191–D210 ----
("B","聚會","I brought a speaker and played one song."),
("C","自我矛盾","I hate music and know every lyric here."),
("B","等待","I waited at the clinic and read the poster twice."),
("B","獨處","I sat on the bench and read the plaque."),
("C","自我觀察","I want company and sit on the far bench."),
("B","交通","I read the map and got off at the depot."),
("C","自我矛盾","I know the depot and still end up there."),
("B","吃","I ordered porridge and read the salt label."),
("A","關係","You said hold on, is that holding or waiting?"),
("C","自我觀察","I want support and refuse every offer."),
("B","買","I compared two bags and bought the smaller."),
("B","家事","I cleaned the gutter and left the leaves."),
("C","自我矛盾","I hate heights and clean the gutter myself."),
("B","訊息","I sent a screenshot and circled the problem."),
("A","關係","Have you checked the file you said you would?"),
("C","自我觀察","I want an update and never open the file."),
("B","聚會","I brought a chair and sat by the door."),
("B","等待","I waited for the bus and read the timings."),
("C","自我矛盾","I hate waiting and know every timetable."),
("B","獨處","I sat on the balcony and watched the rain stop."),
# ---- block 8: D211–D240 ----
("B","交通","I missed the stop and read the map going back."),
("A","關係","You said you were coming, or was that polite?"),
("C","自我矛盾","I want the trip and skip every plan."),
("B","吃","I ordered rice and asked what was in the sauce."),
("B","買","I felt three towels and bought the cheap one."),
("C","自我觀察","I hate thin towels and use them twice."),
("B","家事","I cleaned the oven and left the racks outside."),
("C","自我矛盾","I hate cleaning and keep the oven warm."),
("B","訊息","I sent a list and asked which one came first."),
("C","自我觀察","I want order and keep every list unsorted."),
("B","聚會","I arrived with a gift and left with a plate."),
("B","等待","I waited at the desk and read the whole form."),
("A","關係","You keep saying later, is later still coming?"),
("C","自我矛盾","I want the reason and stop listening at once."),
("B","獨處","I sat on the floor and read the receipt again."),
("B","交通","I took the bus and read the ad above the door."),
("C","自我觀察","I hate ads and know the jingle by heart."),
("B","吃","I bought a cake and read the label for eggs."),
("C","自我矛盾","I avoid eggs and eat the icing anyway."),
("B","買","I compared two mugs and bought the plain one."),
("B","家事","I cleaned the blinds and left the cord tangled."),
("C","自我觀察","I want less dust and keep the windows open."),
("B","訊息","I sent a photo and asked which one to keep."),
("C","自我矛盾","I want fewer photos and keep every blurry one."),
("A","關係","You said soon, does soon mean this week?"),
("B","聚會","I brought the ice and forgot the opener."),
("C","自我觀察","I hate being early and get there two hours early."),
("B","等待","I waited at the gate and read the boarding pass."),
("C","自我矛盾","I know the gate and still check the screen."),
("B","獨處","I sat by the window and watched the plane leave."),
# ---- block 9 前 10 句: D241–D250 ----
("B","交通","I read the platform sign and waited on the other side."),
("C","自我觀察","I know the platform and stand where I always do."),
("B","吃","I bought soup and read the lid for the date."),
("B","買","I compared two bowls and bought the set."),
("C","自我矛盾","I want one bowl and buy the whole set."),
("B","家事","I cleaned the kettle and left the lid off."),
("C","自我觀察","I hate limescale and boil the same water."),
("A","關係","You said you'd be quick, is quick an hour?"),
("B","訊息","I sent a voice note and asked for a summary."),
("C","自我矛盾","I want a summary and send a ten-minute voice note."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "INTP" and 191 <= r["day"] <= 250)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 191 + i
    rows.append({"id": f"en.INTP.{d:03d}", "lang": "en", "type": "INTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
