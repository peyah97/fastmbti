# -*- coding: utf-8 -*-
"""365 天池：以已定稿的 10 句為種子，追加批次。每次只加一個型、一個 30 天 block。"""
import json, pathlib

INTJ_ZH = [
 ("場景 OS","買","我在賣場拿起又放回架上，最後買了最貴那支筆。"),
 ("反常識","自我矛盾","我把帳單算到最壞，卻沒算到自己會怕。"),
 ("場景 OS","訊息","群組跳出十條訊息，我只回了最不需要回那條。"),
 ("場景 OS","聚會","聚會上我坐最靠門那張椅，方便提早走。"),
 ("反常識","自我觀察","我記得每張臉的名字，卻想不起自己要說什麼。"),
 ("場景 OS","獨處","我一個人在房間坐到天黑，燈一直沒開。"),
 ("反常識","自我矛盾","我買了最好的傘，卻總在雨停後才記得帶。"),
 ("場景 OS","交通","我在月台等了三班車，才發現月台在對面。"),
 ("反常識","自我觀察","我把每件事都想到底，唯獨沒想過要問人。"),
 ("場景 OS","吃","我在麵店加了三種辣，其實沒有很餓。"),
 ("場景 OS","買","我在超商比了兩罐飲料，最後拿最熟悉那罐。"),
 ("反常識","自我矛盾","我不喜歡別人排我的時間，卻先排滿自己的。"),
 ("場景 OS","訊息","我把回覆打好在手機上，最後只傳了一個好。"),
 ("反常識","自我觀察","我對別人的事記得很清楚，自己的帳單過期兩次。"),
 ("場景 OS","訊息","大家在群組聊得很快，我都聽得懂，只是沒接話。"),
 ("反常識","自我矛盾","我把計畫做到第五年，卻沒訂明天的位子。"),
 ("場景 OS","獨處","我在陽台站到茶涼了，才想起自己沒喝。"),
 ("反常識","自我觀察","我買了三個收納盒，桌面看起來只整齊一天。"),
 ("場景 OS","交通","我在公車上看完兩站風景，差點坐過站。"),
 ("場景 OS","吃","我把便當菜排整齊，才開始吃第一口。"),
]

INTJ_EN = [
 ("場景 OS","買","I picked up three pens and bought the priciest."),
 ("反常識","自我矛盾","I planned for the worst and still flinched at the bill."),
 ("場景 OS","訊息","Ten messages came in, I answered the pointless one."),
 ("場景 OS","聚會","I sat by the door in case I left early."),
 ("反常識","自我觀察","I know every face and forget what I meant to say."),
 ("場景 OS","獨處","I sat in my room till dark, the light still off."),
 ("反常識","自我矛盾","I bought the best umbrella and always leave it home."),
 ("場景 OS","交通","I watched three trains leave before I checked the sign."),
 ("反常識","自我觀察","I think everything through except asking someone else."),
 ("場景 OS","吃","I added three chilli sauces to cold noodles."),
 ("場景 OS","買","I compared two cans of tea and took the usual one."),
 ("反常識","自我矛盾","I hate being scheduled, so I fill my own weekend first."),
 ("場景 OS","訊息","I deleted a long reply on my phone and sent okay."),
 ("反常識","自我觀察","I remember other people's details and miss my own bills."),
 ("場景 OS","訊息","I read the whole group chat and said nothing all night."),
 ("反常識","自我矛盾","I have a five-year plan and no table booked tonight."),
 ("場景 OS","獨處","I stood on the balcony till my tea went cold."),
 ("反常識","自我觀察","I bought three boxes and the desk stayed tidy one day."),
 ("場景 OS","交通","I got off a stop early to walk the long way."),
 ("場景 OS","吃","I lined up the lunch box before the first bite."),
]

def seed(path, new, type_id, start_day):
    rows = json.load(open(path, encoding="utf-8"))
    rows = [r for r in rows if not (r["type"] == type_id and r["day"] >= start_day)]
    lang = rows[0]["lang"]
    for i, (kind, scene, text) in enumerate(new):
        d = start_day + i
        rows.append({
            "id": f"{lang}.{type_id}.{d:03d}",
            "lang": lang, "type": type_id, "day": d,
            "kind": kind, "scene": scene, "text": text,
            "chars": len(text), "words": len(text.split()),
        })
    rows.sort(key=lambda r: (r["type"], r["day"]))
    pathlib.Path(path).write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(path, len(rows))

seed("docs/plan/quotes365.zh-Hant.json", INTJ_ZH, "INTJ", 11)
seed("docs/plan/quotes365.en.json", INTJ_EN, "INTJ", 11)
