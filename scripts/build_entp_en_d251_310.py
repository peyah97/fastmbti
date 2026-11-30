# -*- coding: utf-8 -*-
"""ENTP en D251–D310：block9 補齊、block10 完整、block11 前 10 句。"""
import json, pathlib

ROWS = [
# ---- block 9 補齊: D251–D270 (11 B / 7 C / 2 A) ----
("B","聚會","I sent the invite and forgot to bring it."),
("B","等待","I waited on the mat and rang twice."),
("A","關係","You chose for me, and now it's my choice?"),
("C","自我觀察","I want to win, and I keep changing sides."),
("B","獨處","I played the speaker and sat in silence."),
("B","交通","I reached the depot and took the wrong line."),
("C","自我矛盾","I plan one route, and I take three."),
("B","吃","I added sauce and then added more salt."),
("C","自我觀察","I wanted one bite, and the plate is empty."),
("B","買","I took it off the rack and paid twice."),
("B","家事","I emptied the bin and filled it again."),
("C","自我矛盾","I call it empty, and I fill it again."),
("B","訊息","I opened the folder and saved it elsewhere."),
("C","自我觀察","I save things twice, and I still lose them."),
("A","訊息","You sent the file, and you ask if I got it?"),
("B","聚會","I asked the host and took his answer anyway."),
("C","自我矛盾","I want quiet, and I keep asking questions."),
("B","等待","I waited at the gate and watched the wrong door."),
("C","自我觀察","I watched the door and missed the queue."),
("B","獨處","I filled the mug and drank it standing."),
# ---- block 10: D271–D300 ----
("B","交通","I waited on the platform and boarded the wrong one."),
("A","關係","You choose the time, and I still wait?"),
("C","自我觀察","I want a short wait, and I count every minute."),
("B","吃","I boiled an egg and ate it standing."),
("B","買","I walked into the shop and bought nothing."),
("C","自我矛盾","I want to save, and I spend the whole thing."),
("B","家事","I filled the sink and washed one spoon."),
("C","自我觀察","I washed one thing and called it done."),
("B","訊息","I wrote the reply and sent it empty."),
("C","自我矛盾","I plan one line, and I write a page."),
("B","聚會","I set the table and ate standing up."),
("B","等待","I checked the clock and waited past my turn."),
("A","關係","You call us fine, and you still avoid me?"),
("C","自我觀察","I call it fine, and I avoid the topic."),
("B","獨處","I read one page and closed the book."),
("B","交通","I took the train and got off early."),
("C","自我矛盾","I want to stay, and I leave first."),
("B","吃","I filled the plate and ate the smallest."),
("C","自我觀察","I wanted more, and I stopped at one."),
("B","買","I compared brands and left with two."),
("B","家事","I wiped the shelf and put it back wrong."),
("C","自我矛盾","I want it right, and I do it twice."),
("B","訊息","I muted the group and checked it again."),
("C","自我觀察","I muted it twice, and it still rings."),
("A","關係","You keep my secret, and tell it anyway?"),
("B","聚會","I passed the glass and kept the last sip."),
("C","自我矛盾","I want to share, and I keep the last."),
("B","等待","I joined the queue and changed my mind."),
("C","自我觀察","I changed my mind and stayed in line."),
("B","獨處","I took the pen and wrote nothing down."),
# ---- block 11 前 10 句: D301–D310 ----
("B","交通","I chose the short road and got stuck."),
("A","關係","You keep me waiting, and you call it early?"),
("C","自我觀察","I wait for no one, and I wait all day."),
("B","吃","I ordered the soup and left the bread."),
("B","買","I paid at the counter and kept the change."),
("C","自我矛盾","I want one thing, and I carry three."),
("B","家事","I folded the towel and left it dripping."),
("C","自我觀察","I fold the towel dry, and it stays wet."),
("B","訊息","I saved the reply and sent the draft."),
("C","自我矛盾","I want to send, and I save instead."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "ENTP" and 251 <= r["day"] <= 310)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 251 + i
    rows.append({"id": f"en.ENTP.{d:03d}", "lang": "en", "type": "ENTP",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
