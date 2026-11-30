# -*- coding: utf-8 -*-
"""ENTP en D131–D190：block5 補齊、block6 完整、block7 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 5 補齊: D131–D150 (11 B / 7 C / 2 A) ----
("B","聚會","I lit the candle and then blew it out."),
("B","等待","I waited at the counter and changed my order."),
("A","關係","You tell me to pick, and you mean yours again?"),
("C","自我觀察","I changed my order twice and kept the first."),
("B","獨處","I sat on the sofa and moved to the floor."),
("B","交通","I took the escalator and walked back down."),
("C","自我矛盾","I want to be fast, and I take the slow way."),
("B","吃","I bought the pastry and shared the last bite."),
("C","自我觀察","I shared one bite and ate the rest."),
("B","買","I read the label and bought the other one."),
("B","家事","I folded the blanket and slept under it."),
("C","自我矛盾","I fold it neatly, and I unfold it again."),
("B","訊息","I picked up the phone and forgot my reason."),
("C","自我觀察","I picked it up and then put it down."),
("A","關係","You ask my view, and you decide before I speak?"),
("B","聚會","I made the toast and skipped my own."),
("C","自我矛盾","I plan to skip, and I end up with two."),
("B","等待","I waited at the station and missed my train."),
("C","自我觀察","I watched the screen and missed my train."),
("B","獨處","I stacked the pillows and slept on one."),
# ---- block 6: D151–D180 ----
("B","交通","I waited at the crossing and went too early."),
("A","關係","You tell me to go, and you're not ready yet?"),
("C","自我觀察","I went early and still arrived last."),
("B","吃","I ordered dumplings and ate the skins first."),
("B","買","I took a bag and paid for two."),
("C","自我矛盾","I ask for one bag, and I pay for two."),
("B","家事","I filled the basket and left it there."),
("C","自我觀察","I carried it in and left it out."),
("B","訊息","I shared a song and then changed it."),
("C","自我矛盾","I call it no more, and I share another."),
("B","聚會","I suggested a film and picked another."),
("B","等待","I met by the fountain and waited alone."),
("A","關係","You say meet me, and you mean your own clock?"),
("C","自我觀察","I waited alone and called it a meeting."),
("B","獨處","I fed the cat and then fed it again."),
("B","交通","I took the ferry and asked when it came back."),
("C","自我矛盾","I keep saying wait, and I board first."),
("B","吃","I cut the cheese and ate the rind."),
("C","自我觀察","I ate the rind and saved the rest."),
("B","買","I picked the pear and paid for two."),
("B","家事","I spilled the paint on the bottom shelf."),
("C","自我矛盾","I plan one coat, and I paint three."),
("B","訊息","I saved the screenshot and sent a newer one."),
("C","自我觀察","I sent the old one and called it new."),
("A","訊息","You told me to send it, and you ask again?"),
("B","聚會","I set the napkins and used my sleeve."),
("C","自我矛盾","I want it clean, and I use my sleeve."),
("B","等待","I watched the clock and missed my turn."),
("C","自我觀察","I watched it twice and still missed it."),
("B","獨處","I ran the bath and sat on the floor."),
# ---- block 7 前 10 句: D181–D190 ----
("B","交通","I took a taxi and gave the wrong address."),
("A","訊息","You gave me the address, and you send another one?"),
("C","自我觀察","I gave the old address and corrected it later."),
("B","吃","I made a sandwich and cut it wrong."),
("B","買","I bought the jar and opened it there."),
("C","自我矛盾","I keep saying wait, and I open it now."),
("B","家事","I used the soap and lost it twice."),
("C","自我觀察","I picked it up and dropped it again."),
("B","訊息","I saved the voicemail and played it twice."),
("C","自我矛盾","I plan to play once, and I play it twice."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTP" and 131 <= r["day"] <= 190)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 131 + i
    rows.append({"id": f"en.ENTP.{d:03d}", "lang": "en", "type": "ENTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
