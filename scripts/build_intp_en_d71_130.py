# -*- coding: utf-8 -*-
"""INTP en D71–D130：block3 補齊、block4 完整、block5 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 3 補齊: D71–D90 ----
("B","聚會","I knew two people there and talked to the wall."),
("C","自我觀察","I remember every name and forget which face."),
("B","等待","I waited for the bus and read the whole advert."),
("B","獨處","I sat by the window and counted the cars."),
("C","自我矛盾","I want a quiet evening and check the news twice."),
("B","交通","I took the ferry and stayed below deck reading."),
("C","自我觀察","I hate the sea and book a boat trip."),
("B","吃","I ordered dumplings and asked what was inside."),
("A","關係","You promised to come, is that coming or trying?"),
("C","自我矛盾","I want to stay home and RSVP yes to everything."),
("B","買","I went for a lamp and compared every bulb."),
("B","家事","I cleaned the shower and left the bottles outside."),
("C","自我觀察","I hate clutter and keep every empty bottle."),
("B","訊息","I read the invite and asked who else was going."),
("A","關係","You told me half, is that telling or hinting?"),
("C","自我矛盾","I want details and never answer the phone."),
("B","聚會","I brought a bottle and left it by the door."),
("B","等待","I waited at the station and missed the last train."),
("C","自我觀察","I know the timetable and still arrive late."),
("B","獨處","I sat in the garden and watched the same bee."),
# ---- block 4: D91–D120 ----
("B","交通","I checked the platform and boarded the wrong train."),
("A","關係","You said you'd text, is that texting or thinking?"),
("C","自我矛盾","I want the plan and ignore every update."),
("B","吃","I ordered the set meal and swapped the drink."),
("B","買","I bought a notebook and wrote down what to buy."),
("C","自我觀察","I hate lists and keep four of them."),
("B","家事","I cleaned the tap and left the sponge in the sink."),
("C","自我矛盾","I want a clean sink and wash one plate."),
("B","訊息","I sent a photo and asked what it meant."),
("C","自我觀察","I want clarity and send a blurry picture."),
("B","聚會","I arrived first and waited by the snacks."),
("B","等待","I waited for the host and read the whole shelf."),
("A","關係","You said you'd take notes, is that notes or nodding?"),
("C","自我矛盾","I take notes and never read them again."),
("B","獨處","I sat on the stairs and read the same text."),
("B","交通","I missed the exit and took the next three."),
("C","自我觀察","I know the exit and still follow the signs."),
("B","吃","I bought bread and read the label for sugar."),
("C","自我矛盾","I avoid sugar and drink three juices."),
("B","買","I compared two soaps and bought the unscented one."),
("B","家事","I washed the bin and left it upside down."),
("C","自我觀察","I hate smells and keep every scented candle."),
("B","訊息","I read the thread and asked what happened next."),
("C","自我矛盾","I want the ending and stop watching halfway."),
("A","關係","You call it explaining, is that explaining or repeating?"),
("B","聚會","I brought a chair and sat outside the circle."),
("C","自我觀察","I want to fit in and stand by the door."),
("B","等待","I waited for a taxi and read the whole sign."),
("C","自我矛盾","I hate waiting and check the app every minute."),
("B","獨處","I sat by the lamp and read the same page."),
# ---- block 5 前 10 句: D121–D130 ----
("B","交通","I read the timetable and missed the last bus."),
("C","自我觀察","I know the schedule and never leave on time."),
("B","吃","I bought a pear and read the sticker first."),
("B","買","I priced two chairs and bought the floor model."),
("C","自我矛盾","I hate discounts and buy the marked-up one."),
("B","家事","I cleaned the kettle and left the limescale."),
("C","自我觀察","I hate mess and keep the packaging."),
("A","關係","You said you'd check, is that checking or hoping?"),
("B","訊息","I sent a link and explained it in six messages."),
("C","自我矛盾","I want one answer and send six messages."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "INTP" and 71 <= r["day"] <= 130)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 71 + i
    rows.append({"id": f"en.INTP.{d:03d}", "lang": "en", "type": "INTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
