# -*- coding: utf-8 -*-
"""INTP en D131–D190：block5 補齊、block6 完整、block7 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 5 補齊: D131–D150 ----
("B","聚會","I brought a game and read the rules aloud."),
("C","自我矛盾","I hate rules and know them better than the host."),
("B","等待","I waited at the counter and counted the items."),
("B","獨處","I sat on the balcony and watched the street lamp."),
("C","自我觀察","I want quiet and play rain sounds all night."),
("B","交通","I followed the signs and ended up at the exit."),
("C","自我矛盾","I know the building and still take the wrong door."),
("B","吃","I bought noodles and read the sauce packet twice."),
("A","關係","You said you'd wait, is that waiting or leaving?"),
("C","自我觀察","I hate waiting and still line up first."),
("B","買","I compared two pots and bought the lid."),
("B","家事","I scrubbed the bath and left the gloves in it."),
("C","自我矛盾","I hate cleaning and own six different mops."),
("B","訊息","I sent a message and marked it urgent myself."),
("A","關係","You said you'd read it, is that reading or skimming?"),
("C","自我觀察","I want the details and skip the middle pages."),
("B","聚會","I brought cups and left before the drinks."),
("B","等待","I waited in the queue and read the whole menu."),
("C","自我矛盾","I hate queues and know the menu by heart."),
("B","獨處","I sat on the sill and counted the buses."),
# ---- block 6: D151–D180 ----
("B","交通","I got off one stop early and read the map."),
("C","自我矛盾","I know the way and still follow the blue dot."),
("A","關係","You promised to drop by, is that dropping or passing?"),
("B","吃","I ordered toast and read the jam label twice."),
("B","買","I bought oats and compared three brands first."),
("C","自我觀察","I hate breakfast and own four kinds of cereal."),
("B","家事","I wiped the shelf and left the jar open."),
("C","自我矛盾","I hate waste and keep expired milk."),
("B","訊息","I answered with a link and nothing else."),
("B","聚會","I spent the party reading the bookshelf."),
("C","自我觀察","I want to talk and hide in the kitchen."),
("B","等待","I waited at the bank and read the terms."),
("C","自我矛盾","I hate forms and know every clause."),
("A","關係","You promise to look, is that looking or waiting?"),
("B","獨處","I sat on the step and read the delivery slip."),
("C","自我觀察","I want the parcel and track it six times."),
("B","交通","I missed the bus and read the whole stop sign."),
("B","吃","I bought soup and read the label for salt."),
("C","自我矛盾","I avoid salt and add sauce at the table."),
("B","買","I compared two lamps and bought the shade."),
("C","自我觀察","I want less light and own six lamps."),
("B","家事","I cleaned the bath and left the shower on."),
("B","訊息","I sent a voice note and typed it after."),
("C","自我矛盾","I hate my voice and record three takes."),
("B","聚會","I brought a cake and forgot the candles."),
("A","關係","You promised a call, or is that a text?"),
("C","自我觀察","I want a call and let it ring out."),
("B","等待","I waited for the plumber and read the manual."),
("C","自我矛盾","I hate waiting and take the day off."),
("B","獨處","I sat on the sofa and watched the paint dry."),
# ---- block 7 前 10 句: D181–D190 ----
("B","交通","I read the sign and took the wrong escalator."),
("C","自我矛盾","I know the exit and still follow the crowd."),
("B","吃","I bought rice and read the cooking time twice."),
("B","買","I compared two bowls and bought the chipped one."),
("C","自我觀察","I hate chips and keep the broken bowl."),
("B","家事","I cleaned the shower and left the curtain shut."),
("C","自我矛盾","I want it dry and close the window."),
("A","關係","You said you'd fix it, is that fixing or trying?"),
("B","訊息","I sent a photo and asked if it looked right."),
("C","自我觀察","I want a straight answer and send three options."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "INTP" and 131 <= r["day"] <= 190)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 131 + i
    rows.append({"id": f"en.INTP.{d:03d}", "lang": "en", "type": "INTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
