# -*- coding: utf-8 -*-
"""INTJ en D151–D210（兩個 30 天 block，各 3 誅心／16 場景 OS／11 反常識）。"""
import json, pathlib

ROWS = [
# ---- block 6: D151–D180 ----
("B","交通","I stood on the platform and let two trains pass."),
("C","自我矛盾","I arrive early and still call it cutting it close."),
("B","吃","I bought a sandwich and ate the filling first."),
("A","關係","You say you don't mind, or do you just not say?"),
("C","自我觀察","I keep the fridge full and order dinner anyway."),
("B","買","I went to the pharmacy and left with three things."),
("B","家事","I wiped the shelf and put everything back dirty."),
("C","自我矛盾","I like a clean kitchen and eat over the sink."),
("B","訊息","I got a one-word reply and read it four times."),
("C","自我觀察","I leave my phone upstairs and wait for a call."),
("B","聚會","I brought a bottle and drank water all night."),
("B","等待","I waited by the fountain and read every poster."),
("C","自我矛盾","I hate waiting and arrive before the doors open."),
("B","獨處","I sat on the stool and stared at the fridge."),
("A","關係","You said you'd decide, or is this the decision?"),
("C","自我觀察","I plan to cook and order takeaway by seven."),
("B","交通","I took the bridge and still hit every red light."),
("B","吃","I bought garlic and forgot what I needed it for."),
("C","自我矛盾","I hate cooking and own every pan."),
("B","買","I compared two mugs and bought the one with a chip."),
("C","自我觀察","I want a bargain and pay full price to leave."),
("B","家事","I scrubbed the pan and left it to soak overnight."),
("B","訊息","I left the message on read and answered in person."),
("C","自我矛盾","I avoid the group and read every word of it."),
("B","聚會","I arrived late and still waited for the host."),
("A","關係","You said you're over it, or just not bringing it up?"),
("C","自我觀察","I want silence and keep the TV on for company."),
("B","等待","I waited at the stop and let three buses go."),
("C","自我矛盾","I know the bus times and still check the app."),
("B","獨處","I sat in the kitchen and listened to the fridge."),
# ---- block 7: D181–D210 ----
("B","交通","I took the slow road and called it a shortcut."),
("C","自我觀察","I know the way home and follow the map anyway."),
("B","吃","I ordered soup and burnt my tongue on the first spoon."),
("C","自我矛盾","I hate spicy food and finish the whole bowl."),
("B","買","I bought a new wallet and kept the old one full."),
("A","關係","You called back once, was that the call?"),
("B","家事","I hung the clothes and left the basket in the rain."),
("C","自我觀察","I want less laundry and wear the same shirt."),
("B","訊息","I read the message and answered with a question."),
("C","自我矛盾","I hate being asked and answer before they finish."),
("B","聚會","I left the party and texted to keep it going."),
("B","等待","I waited for the film and missed the start."),
("C","自我觀察","I plan my evening and fall asleep by nine."),
("B","獨處","I sat by the window and watched the same car."),
("C","自我矛盾","I want the day off and clean the whole flat."),
("B","交通","I ran for the bus and it left on time."),
("A","關係","You promised to show, is that still on?"),
("C","自我觀察","I hate surprises and open every parcel early."),
("B","吃","I bought a whole chicken and ate the skin first."),
("B","買","I ordered two sizes and kept the wrong one."),
("C","自我矛盾","I want to save and buy the expensive brand."),
("B","家事","I cleaned the drain and left the hair on the floor."),
("C","自我觀察","I hate mess and keep one room for it."),
("B","訊息","I typed three replies and sent none of them."),
("B","聚會","I said I'd bring ice and forgot it at home."),
("C","自我矛盾","I wait for an invite and cancel at the last minute."),
("B","等待","I waited for the table and ate standing up."),
("A","關係","You said it's nothing, or is that the whole thing?"),
("C","自我觀察","I hate being alone and sit in the corner."),
("B","獨處","I sat in the garden and heard the neighbours argue."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "INTJ" and 151 <= r["day"] <= 210)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 151 + i
    rows.append({"id": f"en.INTJ.{d:03d}", "lang": "en", "type": "INTJ",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
