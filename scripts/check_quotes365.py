# -*- coding: utf-8 -*-
"""365 天池驗收。

規則
- 每 30 天一塊：誅心 3 / 場景 OS 16 / 反常識 11；最後 5 天 0/3/2
- 誅心不連續、不連續 3 句同型、同場景不連續兩天、每塊每場景 ≤ 4
- 場景 OS 必須有具體物件或地點，且不得出現工作場景
- 語意檢查（抽象詞、物件、工作場景）只套用在 D11 之後；D1–D10 為已定稿基準
- 每完整 30 天塊：8 個具體場景都要出現（只檢查 zh，標籤兩語共用）
- en 統一美式拼字：英式拼字與收銀台 till 視為違規
- 與 quotes.rejected.json（kind=meaning）相似度 ≥ 0.8 即失敗
- 池內相同或相似度 ≥ 0.9 即失敗
- 同型同塊：中文前 6 字、英文前 3 字開頭重複 ≤ 4

用法：python3 scripts/check_quotes365.py docs/plan/quotes365.zh-Hant.json docs/plan/quotes365.en.json
"""
import difflib
import json
import re
import sys
from collections import Counter

BLOCK = 30
RATIO = {"誅心": 3, "場景 OS": 16, "反常識": 11}
TAIL = {"誅心": 0, "場景 OS": 3, "反常識": 2}
SCENES = ["交通", "吃", "買", "家事", "訊息", "聚會", "等待", "獨處"]
FROZEN = 10  # D1–D10 已定稿，不套語意規則

BAN = {
    "zh-Hant": ["用力", "舒服", "熱鬧", "散場", "情緒", "感覺", "機制", "認知",
                "投射", "邊界", "能量", "心理", "加油", "勇敢", "做自己", "一切都會"],
    "en": ["vibe", "energy", "boundary", "trauma", "therapy", "cognitive",
           "projection", "mechanism", "mbti", "myers", "journey", "inner child"],
}
UK_SPELL = ["colour", "flavour", "centre", "chilli", "neighbour", "memorise",
            "organise", "realise", "recognise", "apologise", "analyse",
            "defence", "offence", "licence", "practise", "programme",
            "cancelled", "labelled", "travelling", "travelled", "tyre", "lorry",
            "cheque", "kerb", "jewellery", "queueing", "trolley"]
TILL_CHECKOUT = r"\b(?:at|for)\s+the\s+(?:slowest\s+)?till\b"
WORK = ["工作", "電腦", "開會", "專案", "修東西", "修理",
        "work", "computer", "meeting", "project", "repair"]
OBJECTS = {
    "zh-Hant": set(SCENES) | set("""
        捷運 公車 月台 車廂 車 站 夜市 麵店 超商 賣場 市場 攤 櫃檯 店 洗衣機
        陽台 房間 客廳 廚房 冰箱 垃圾車 垃圾 水龍頭 傘 發票 帳單 便當 菜 菜單
        餐 盤 碗 杯 茶 咖啡 飲料 雞 辣 群組 訊息 回覆 手機 電話 電梯 樓下 門口
        診所 銀行 桌 椅 床 鞋 衣服 袋 筆 筆記 收納盒 傘架 騎樓 巷 廟 公園
        禮物 盆栽 毛巾 燈 鏡 門 窗 樓梯 螺絲 五金行 彈珠 娃娃 書 日曆 行事曆
        襪子 鉗子 滷蛋 杯墊 號碼牌 計時器 雜誌 耳機 外送員 家 分類 語音
        高鐵 電器行 電信 門市 郵局 信封 豆漿 燒餅 對話 照片 圖 頂樓
        水電行 留言 衣櫃 鍋子 電影院 彩券 鏡框 洗衣精 拖把 吐司 盆栽 鞋帶 限動
        沙發 冷氣 電扶梯
        加油站 鐘錶行 熱水壺 河堤 停車場 公廁 家具行 貼文 鹹酥雞 滷味 口罩 手套箱 導航 水垢
        會員卡 夾鏈袋 衣架 垃圾桶 相機 相簿 站牌 鞋櫃 茶葉蛋 麵包 蛋糕 床單 被套 回收桶 說明書 櫃子 糖包 蛋餅 湯麵 摺頁
        抽屜 天花板 窗簾 螢幕 回收桶 菜刀 熱水壺 紙 模型
        電子材料行 電阻 放大鏡 手冊 藥 醬油 郵局 高鐵 牙醫 影印機 樂器 影片 清單
        除濕機 濕紙巾 資料夾 線材 插座 磁磚 檯燈 表單 掛號 拉鍊 桌遊 草稿 保固 材質 豆漿店 地板
        紙鶴 酒單 酒 刊物 看板 枕頭套 烘碗機 撲克牌 氣炸鍋 烤箱 燒餅店 油條 站務員 產地
        馬桶 清潔劑 抹布 匯款單 候車室 健保卡 藥盒 鑽頭 肉源 貼紙 泡麵 鹽酥雞攤 油鍋 工具 拍照
        捲尺 便當盒 甜點 掛號 對話框 鈴聲 廚餘 座位卡 付款 簡報 定存 零錢 扳手 貨架 包廂 冷凍庫 位子 加點
    """.split()),
    "en": set(SCENES) | set("""
        stop trains train platform elevator lift market store shop counter washer
        tap sink chair table room balcony umbrella bill receipt lunch dinner tea
        coffee group message phone door bank clinic ticket bag cup bowl pen
        notebook desk box alley light lights sign menu dish dishes rice chicken
        jacket plant rain arcade car cart story color party gift lozenge pills
        form list station stand plate walk turn noodles chili bus pack reply thread clock
        floor bucket curtain street stairs bread brand recycling home sauce size sheets
        sofa invite soup lamp plants windows cake shoes note seat kettle toaster oven basket
        mirror aisle drawer roof radio bin blanket towel candle hallway loaf crust ring
        queue traffic road book chat wallet pharmacy shelf fountain stool mug pan garlic
        bridge bottle poster garden drain parcel chicken ice spoon basket laundry host
        sandwich film replies eggs filter voicemail song tabs river banana checkout snacks
        paint crumbs cloth photo cards dentist checkups bench pastry icing tape shirt
        napkins fan cheese soup texts line driver exit jar whisk blind sill mat tunnel dumplings
        teapot leaves fence crossing deck ferry boats coats toast lemon lemonade pillows
        cushion loft shower step gate planes game curry belt socket plug text fish rubber band paper
        label wrapper timetable snack leaflet irons cloth folder attachment batteries
        wall bee meal sponge soap taxi pear sticker limescale link
        escalator shade milk oats plumber paint gloves hair bath cat mops pots
        speaker depot plaque gutter screenshot cord opener boarding jingle plane
        coach pie tray ash metro knife caption grill matches thread context pot rack aisle board heating calendar water outfit display notices drinks lid desk file cloth stall screen glass ferry escalator timetable blanket wrapper sponge voicemail napkins stool radio garlic shelf laundry attachment host bench teapot tunnel pastry wallet bath screen reply cushion depot spoon sink link icing counter map bridge crumbs pear mop screenshot toast queue cat taxi cheese tape soap song gift step pillows road lemonade sticker curtain text paint oats milk carton
    """.split()),
}
OBJECT_CHARS = "車站店攤桌椅杯碗袋傘盤罐盒瓶包門窗燈機單"

rejected = []
for lang, items in json.load(open("docs/plan/quotes.rejected.json", encoding="utf-8")).items():
    for it in items:
        if it["kind"] == "meaning":
            rejected.append(it)


def near(a, b, floor=0.0):
    """精確 ratio；floor 用 upper-bound 剪枝，結果不變。"""
    sm = difflib.SequenceMatcher(None, a.lower(), b.lower())
    if sm.real_quick_ratio() < floor or sm.quick_ratio() < floor:
        return 0.0
    return sm.ratio()


def check(path):
    rows = json.load(open(path, encoding="utf-8"))
    lang = rows[0]["lang"]
    errs = []
    bad = lambda rid, msg: errs.append(f"{path} {rid} {msg}")

    for r in rows:
        text, kind, day = r["text"], r["kind"], r["day"]
        n, c = len(text.split()), len(text)
        if lang == "zh-Hant":
            if not 15 <= c <= 22 or n != 1:
                bad(r["id"], f"長度 {c} 字")
            if text.count("？") + text.count("。") != 1:
                bad(r["id"], "終止符")
            if kind == "誅心" and not text.endswith("？"):
                bad(r["id"], "誅心要問號")
            if kind != "誅心" and not text.endswith("。"):
                bad(r["id"], f"{kind} 要句號")
        else:
            if not 6 <= n <= 11 or not 28 <= c <= 58:
                bad(r["id"], f"長度 {n}w/{c}c")
            if text.count("?") + text.count(".") != 1:
                bad(r["id"], "terminal punctuation")
            if kind == "誅心" and not text.endswith("?"):
                bad(r["id"], "誅心 needs ?")
            if kind != "誅心" and not text.endswith("."):
                bad(r["id"], f"{kind} needs .")

        if lang == "zh-Hant":
            if "你" in text and kind != "誅心":
                bad(r["id"], "你出現在非誅心")
        elif re.search(r"\byou\b|\byour\b", text.lower()) and kind != "誅心":
            bad(r["id"], "you outside 誅心")

        if lang == "en":
            for w in UK_SPELL:
                if re.search(r"\b" + w + r"\w*\b", text, re.I):
                    bad(r["id"], f"英美拼字 {w} → 美式")
            if re.search(TILL_CHECKOUT, text, re.I):
                bad(r["id"], "英美拼字 till → counter")

        if day > FROZEN:
            probe = text.replace("加油站", "") if lang == "zh-Hant" else text
            for w in BAN[lang]:
                if w.lower() in probe.lower():
                    bad(r["id"], f"禁用詞 {w}")
            if kind == "場景 OS":
                for w in WORK:
                    if w.lower() in text.lower():
                        bad(r["id"], f"工作場景 {w}")
                has = any(o.lower() in text.lower() for o in OBJECTS[lang])
                if lang == "zh-Hant":
                    has = has or any(ch in OBJECT_CHARS for ch in text)
                if not has:
                    bad(r["id"], "缺具體物件")

        for past in rejected:
            if past.get("fixed") == text:
                continue
            if near(text, past["text"], 0.8) >= 0.8:
                bad(r["id"], f"與退件句太像：{past['text']}")

    for i, a in enumerate(rows):
        for b in rows[i + 1:]:
            if a["text"] == b["text"]:
                bad(a["id"], f"與 {b['id']} 完全相同")
            elif near(a["text"], b["text"], 0.9) >= 0.9:
                bad(a["id"], f"與 {b['id']} 近似")

    for t in sorted({r["type"] for r in rows}):
        rs = sorted([r for r in rows if r["type"] == t], key=lambda r: r["day"])
        if len({r["day"] for r in rs}) != len(rs):
            bad(t, "day 重複")
        if lang == "zh-Hant":
            g = Counter()
            for r in rs:
                body = r["text"][:-1]
                for i3 in range(len(body) - 3):
                    g[body[i3:i3 + 4]] += 1
            if g and sum(1 for v in g.values() if v > 1) / len(g) > 0.20:
                bad(t, f"整型 4-gram 重複率 {sum(1 for v in g.values() if v > 1) / len(g):.0%}")
        last_day = max(r["day"] for r in rs)
        for start in range(1, last_day + 1, BLOCK):
            block = [r for r in rs if start <= r["day"] < start + BLOCK]
            if not block:
                continue
            kinds = [r["kind"] for r in block]
            for i in range(len(block) - 1):
                a, b = block[i], block[i + 1]
                if a["scene"] == b["scene"] and a["kind"] == b["kind"] == "場景 OS":
                    bad(f"{t} D{a['day']}", "同場景連續")
                if a["kind"] == b["kind"] == "誅心":
                    bad(f"{t} D{a['day']}", "誅心連續")
            for i in range(len(block) - 2):
                if len({kinds[i], kinds[i + 1], kinds[i + 2]}) == 1:
                    bad(f"{t} D{block[i]['day']}", "連續 3 句同型")
            if len(block) == BLOCK or (len(block) == 5 and start == 361):
                target = RATIO if len(block) == BLOCK else TAIL
                for k, want in target.items():
                    if kinds.count(k) != want:
                        bad(f"{t} block@{start}", f"{k} {kinds.count(k)}/{want}")
            elif kinds.count("誅心") > RATIO["誅心"]:
                bad(f"{t} block@{start}", "誅心超過 3")
            sc = Counter(r["scene"] for r in block if r["scene"] in SCENES)
            for s, cnt in sc.items():
                if cnt > 4:
                    bad(f"{t} block@{start}", f"場景 {s} {cnt} 次")
            if lang == "zh-Hant" and len(block) == BLOCK:
                missing = [s for s in SCENES if sc[s] == 0]
                if missing:
                    bad(f"{t} block@{start}", f"場景空洞 {missing}")
            if lang == "zh-Hant":
                allg = Counter()
                for r in block:
                    body = r["text"][:-1]
                    for i2 in range(len(body) - 3):
                        allg[body[i2:i2 + 4]] += 1
                if allg:
                    rate = sum(1 for v in allg.values() if v > 1) / len(allg)
                    if rate > 0.20:
                        bad(f"{t} block@{start}", f"4-gram 重複率 {rate:.0%}")
            heads = Counter((r["text"][:6] if lang == "zh-Hant" else " ".join(r["text"].split()[:3]))
                            for r in block)
            for h, cnt in heads.items():
                if cnt > 4:
                    bad(f"{t} block@{start}", f"骨架「{h}」{cnt} 次")
            if lang == "zh-Hant":
                grams = Counter()
                for r in block:
                    body = r["text"][:-1]
                    for i in range(len(body) - 3):
                        grams[body[i:i + 4]] += 1
                for g, cnt in grams.items():
                    if cnt > 6:
                        bad(f"{t} block@{start}", f"4-gram「{g}」{cnt} 次")
    return errs


all_errs = []
for p in sys.argv[1:]:
    all_errs += check(p)
print(f"violations {len(all_errs)}")
for e in all_errs:
    print(" -", e)
sys.exit(1 if all_errs else 0)
