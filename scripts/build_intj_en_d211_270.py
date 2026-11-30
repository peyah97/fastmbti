# -*- coding: utf-8 -*-
"""INTJ en D211–D270（兩個 30 天 block，各 3 誅心／16 場景 OS／11 反常識）。"""
import json, pathlib

ROWS = [
# ---- block 8: D211–D240 ----
("B","交通","I missed the exit and kept driving for ten minutes."),
("A","關係","You say it's no big deal, or is that the deal?"),
("C","自我觀察","I keep every charger and own no working cable."),
("B","吃","I bought eggs and carried them home in my coat."),
("B","買","I went to the bakery and bought bread I can't eat."),
("C","自我矛盾","I hate waste and throw out the last slice."),
("B","家事","I cleaned the filter and put it back the wrong way."),
("C","自我觀察","I like a made bed and sleep on top of it."),
("B","訊息","I typed one line and deleted the other ten."),
("C","自我矛盾","I hate voicemail and replay every one of them."),
("B","聚會","I stayed for one song and knew every word."),
("B","等待","I queued for the pool and left before my turn."),
("A","關係","You said you'd handle it, or is this handling it?"),
("C","自我觀察","I close ten tabs and open three new ones."),
("B","獨處","I sat by the river and read the same page."),
("B","交通","I drove past my stop and called it a detour."),
("C","自我矛盾","I know the price and check it again at the counter."),
("B","吃","I bought a banana and ate it before the checkout."),
("C","自我觀察","I hate snacks and finish the whole packet."),
("B","買","I picked the cheaper paint and repainted it twice."),
("B","家事","I wiped the counter and left the crumbs on the floor."),
("C","自我矛盾","I hate cleaning and own four kinds of cloth."),
("B","訊息","I sent a photo and typed nothing with it."),
("C","自我觀察","I call to talk and stay on mute."),
("A","關係","You said no rush, or is that the deadline?"),
("B","聚會","I brought a deck of cards and played none."),
("C","自我矛盾","I like games and watch the others play."),
("B","等待","I waited for the dentist and read one page."),
("C","自我觀察","I hate checkups and book two at once."),
("B","獨處","I sat on the bench and watched the pool close."),
# ---- block 9: D241–D270 ----
("B","交通","I got on the wrong train and stayed on it."),
("C","自我矛盾","I know the route and still ask the driver."),
("B","吃","I bought a pastry and left it in the bag."),
("C","自我觀察","I hate sweet things and eat the icing first."),
("B","買","I went in for tape and came out with a lamp."),
("B","家事","I hung the shirt and ironed the same one twice."),
("A","關係","You said you're fine with it, or just being nice?"),
("C","自我矛盾","I want to be asked and say no before they finish."),
("B","訊息","I recorded a voice note and never sent it."),
("C","自我觀察","I hate hearing my voice and replay it twice."),
("B","聚會","I brought napkins and left before the food."),
("C","自我矛盾","I want to be missed and answer every text late."),
("B","等待","I stood at the stop until the fourth bus came."),
("B","獨處","I sat in the dark and checked the time twice."),
("C","自我觀察","I like the quiet and leave the fan on."),
("B","交通","I walked the last stop and called it exercise."),
("C","自我矛盾","I hate the gym and own a yearly pass."),
("A","關係","You told me in passing, was that the telling?"),
("B","吃","I bought cheese and ate it before dinner."),
("B","買","I compared two pans and bought the one I had."),
("C","自我觀察","I plan to cook and order in twice a week."),
("B","家事","I cleaned the fridge and found last month's soup."),
("B","訊息","I replied to the group and deleted it twice."),
("C","自我矛盾","I hate group texts and read every one."),
("B","聚會","I left the party early and heard about it all week."),
("C","自我觀察","I show up early and leave at the first lull."),
("B","等待","I held the door and let the queue go first."),
("C","自我矛盾","I hate queuing and join the longest line."),
("A","關係","You said it's fine, or is that the end of it?"),
("B","獨處","I sat on the balcony and watched the same light."),
]

KIND = {"A": "誅心", "B": "場景 OS", "C": "反常識"}
path = "docs/plan/quotes365.en.json"
rows = json.load(open(path, encoding="utf-8"))
rows = [r for r in rows if not (r["type"] == "INTJ" and 211 <= r["day"] <= 270)]
for i, (k, scene, text) in enumerate(ROWS):
    d = 211 + i
    rows.append({"id": f"en.INTJ.{d:03d}", "lang": "en", "type": "INTJ",
                 "day": d, "kind": KIND[k], "scene": scene, "text": text,
                 "chars": len(text), "words": len(text.split())})
rows.sort(key=lambda r: (r["type"], r["day"]))
pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(rows), len(ROWS))
