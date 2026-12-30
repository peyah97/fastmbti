# quiz_tree — 決策樹題庫、文案與 key（zh-Hant／en 上架，ja／ko 不做）

> **V1 現行實作參考。** 第二輪測驗改採 [Quiz V2 判定規格](quiz_v2.md) 與 [繁中情境題庫](quiz_v2_zh.md)。下列短句、固定路徑與無計分驗收只適用 V1；保留供舊資料與回歸測試對照。

> 本檔唯一職責：**題庫**（node 結構、16 型梗文案、String Catalog key）。上架規則見 `spec.md`；進度勾選見 `todolist.md`；句子庫見 `docs/guide/quotes-v10.md`。
> 2026-11-22 合併：原本的「題庫」「多語對照」「key 清單」三檔合一，**結構與文案不再重複**——node 表只有拓樸，文字只在 §5 出現一次。2026-11-25：三次脈絡共用同一棵樹；加 16 段 `type.<ID>.analysis`。
> 依據：沿用原梗圖的骨架與短句風格，**文案全部重寫**，不整張圖商用（版權）。
> 上線 2 語 `en`/`zh-Hant`；`ja`/`ko` 已從 shipping catalog 刪除，譯文不另存（不進 bundle），之後也不再重開（2026-12-27 定）。

## 1. 機制

- 一棵決策樹：根 `你奇怪嗎？` → 3–6 題後抵達 16 型之一。
- 同一棵樹依現在→以前→別人眼中跑三次脈絡；完成後可重測，只換視角說明。
- 分支題有 2 個選項，`rules` 有 3 個；另有 4 個單按鈕吐槽過場。3–6 題按畫面數計，含過場。
- 選項直接決定下一個 node；過場只有一條出口，不判斷人格。無計分、無軸分、無強度。
- 進度條：**不顯示**（2026-11-21 定案）；只顯示脈絡進度 `1/3–3/3`。路徑長短不一（3–6 題），顯示「第 n 題」會跳。
- 結果頁：翻卡動畫→4 字母→`title`／`text`／`analysis` 段落＋免責；2/3 脈絡報告另見 `docs/guide/spec.md` §0.5。

## 2. 資料結構

```json
{
  "id": "root",
  "questionKey": "tree.root.q",
  "options": [
    { "labelKey": "tree.root.o1", "next": "social" },
    { "labelKey": "tree.root.o2", "next": "rules" }
  ]
}
```

- `quizTree.json` 的 `root` 指定起點，`nodes` 放上述題目，`types` 放結果，例如 `{ "id": "INTJ", "titleKey": "type.INTJ.title", "textKey": "type.INTJ.text", "analysisKey": "type.INTJ.analysis" }`。
- `next` 必指向存在的 id；驗收時跑一次遍歷，確認 16 個 terminal 全部可達、無孤兒 node、無迴圈。

## 3. 節點結構表（20 個 node，只有拓樸）

> 題目與選項文字**不在這裡**，一律住 §5（`tree.<id>.q`、`tree.<id>.o1..o3`）；本表只給引擎用的 `next`。

| id | 選項 → next |
|---|---|
| `root` | `o1`→`social` ／ `o2`→`rules` |
| `social` | `o1`→`rational` ／ `o2`→`picky` |
| `rational` | `o1`→`emotional` ／ `o2`→`emotional2` |
| `emotional` | `o1`→`INFJ` ／ `o2`→`cry` |
| `emotional2` | `o1`→`INFJ` ／ `o2`→`sure` |
| `cry` | `o1`→`INFP` |
| `sure` | `o1`→`stone` ／ `o2`→`machine` |
| `stone` | `o1`→`INTJ` |
| `machine` | `o1`→`ISTP` ／ `o2`→`INTP` |
| `picky` | `o1`→`cry` ／ `o2`→`money` |
| `money` | `o1`→`lazy` |
| `lazy` | `o1`→`horoscope` ／ `o2`→`ENTJ` |
| `horoscope` | `o1`→`ENFP` ／ `o2`→`ENTP` |
| `rules` | `o1`→`extreme` ／ `o2`→`impose` ／ `o3`→`easygoing` |
| `extreme` | `o1`→`ESTP` ／ `o2`→`quiet` |
| `quiet` | `o1`→`ESFP` ／ `o2`→`ISFP` |
| `impose` | `o1`→`loud` |
| `loud` | `o1`→`ESTJ` ／ `o2`→`ISTJ` |
| `easygoing` | `o1`→`ISFJ` ／ `o2`→`school` |
| `school` | `o1`→`ENFJ` ／ `o2`→`ESFJ` |

`rational`（理性嗎？）為真分支：是→`emotional`、不→`emotional2`，兩個「感性嗎？」分開，照原梗圖。

`easygoing` 和 `school` 保留既有 ID。此支只剩 ISFJ、ENFJ、ESFJ，先問平時偏好的充電方式（獨處 I／互動 E），再用人文社科閱讀情境問偏好的資訊類型（模式 N／事例 S）。這只區分此支的候選型，單題無法驗證人格或測量準確率。

`horoscope`、`machine`、`loud` 2026-12-29 重設計（保留 ID 與 next）：`horoscope` 問先看感應（F→ENFP）或證據（T→ENTP）；`machine` 問先查哪裡壞了（S→ISTP）或為何壞掉（N→INTP）；`loud` 問先說出來（E→ESTJ）或先想一想（I→ISTJ）。直接問對應偏好，取代信不信星座／愛不愛機械／大叫與否的弱代理。

## 4. 16 型路徑表（18 條路徑）

| 型 | 題數 | 路徑（由 `root` 起） |
|---|---|---|
| `INTJ` | 6 | root → social → rational → emotional2 → sure → stone → INTJ |
| `ISTP` | 6 | root → social → rational → emotional2 → sure → machine → ISTP |
| `INTP` | 6 | root → social → rational → emotional2 → sure → machine → INTP |
| `INFJ` | 4 | root → social → rational → emotional → INFJ ／ root → social → rational → emotional2 → INFJ |
| `INFP` | 5 / 4 | root → social → rational → emotional → cry → INFP ／ root → social → picky → cry → INFP |
| `ENTP` | 6 | root → social → picky → money → lazy → horoscope → ENTP |
| `ENFP` | 6 | root → social → picky → money → lazy → horoscope → ENFP |
| `ENTJ` | 5 | root → social → picky → money → lazy → ENTJ |
| `ESTP` | 3 | root → rules → extreme → ESTP |
| `ESFP` | 4 | root → rules → extreme → quiet → ESFP |
| `ISFP` | 4 | root → rules → extreme → quiet → ISFP |
| `ESTJ` | 4 | root → rules → impose → loud → ESTJ |
| `ISTJ` | 4 | root → rules → impose → loud → ISTJ |
| `ENFJ` | 4 | root → rules → easygoing（互動）→ school（模式）→ ENFJ |
| `ESFJ` | 4 | root → rules → easygoing（互動）→ school（事例）→ ESFJ |
| `ISFJ` | 3 | root → rules → easygoing（獨處）→ ISFJ |

最長 6 題（`INTJ` 等）、最短 3 題（`ESTP`、`ISFJ`）。`INFJ`、`INFP` 各有兩條路徑（兩個「感性嗎？」／`cry` 與 `picky`），其餘 14 型各一條——這棵樹不是嚴格分割，是沿用原梗圖的交叉連線。

## 5. 文案與 String Catalog key（主表 89 個，含 §5.1 共 105 個）

> 2026-12-28 已同步 catalog：`tree.{cry,stone,money,impose,easygoing,school}.*` 與 `type.ESFJ.text`；2026-12-29 弱代理重設計同步 `tree.{horoscope,machine,loud}.*`。

> `sourceLanguage = en`。命名：`tree.<id>.q` 題目、`tree.<id>.o1/o2/o3` 選項、`type.<TYPE>.title` 結果標題、`type.<TYPE>.text` 結果短句、`type.<TYPE>.analysis` 玩梗性格特寫。
> 結果頁依序放 4 字母＋`title`＋`text`＋`analysis`；繁中 `text` ≤ 14 字，翻卡後直接顯示，不加「玩梗性格解析」標題。
> 生成卡只放「4 字母 + `text`」；不做分享卡，也不做 IG 分享。
> 口語化原則：不要直接翻譯；用各語言自己的諺語、口語、網路語感重寫。**不要機翻鐵石心腸、星座信徒、一個人追劇**。
> 四個單按鈕過場（`cry`／`stone`／`money`／`impose`）用 `q` 吐槽、`o1` 接梗，點一下繼續。

| key | zh-Hant | en | state |
|---|---|---|---|
| tree.root.q | 你奇怪嗎？ | A bit weird? | translated |
| tree.root.o1 | 有些 | Kinda | translated |
| tree.root.o2 | 不 | Nah | translated |
| tree.social.q | 社恐？ | Shy around people? | translated |
| tree.social.o1 | 有 | Yep | translated |
| tree.social.o2 | 沒啊 | Nah | translated |
| tree.rational.q | 理性嗎？ | Rational? | translated |
| tree.rational.o1 | 是 | Yes | translated |
| tree.rational.o2 | 不 | No | translated |
| tree.emotional.q | 感性嗎？ | Emotional? | translated |
| tree.emotional.o1 | 是 | Yes | translated |
| tree.emotional.o2 | 不 | No | translated |
| tree.emotional2.q | 感性嗎？ | Emotional? | translated |
| tree.emotional2.o1 | 是 | Yes | translated |
| tree.emotional2.o2 | 不 | No | translated |
| tree.cry.q | 眼淚怎麼先到了？ | How did the tears get here first? | translated |
| tree.cry.o1 | 它抄近路 | They took a shortcut | translated |
| tree.sure.q | 果斷？ | Decisive? | translated |
| tree.sure.o1 | 是 | Yep | translated |
| tree.sure.o2 | 還好 | Not really | translated |
| tree.stone.q | 情緒也要預約？ | Do feelings need an appointment? | translated |
| tree.stone.o1 | 明天有空 | Tomorrow works | translated |
| tree.machine.q | 機器壞了先檢查？ | A machine breaks — check what first? | translated |
| tree.machine.o1 | 哪裡壞了 | What's broken | translated |
| tree.machine.o2 | 為何壞掉 | Why it broke | translated |
| tree.picky.q | 有點難搞？ | High-maintenance? | translated |
| tree.picky.o1 | 不 | Nah | translated |
| tree.picky.o2 | 有點 | A bit | translated |
| tree.money.q | 「有點」是多少？ | How much is “a bit”? | translated |
| tree.money.o1 | 看誰問 | Depends who's asking | translated |
| tree.lazy.q | 懶？ | Lazy? | translated |
| tree.lazy.o1 | 對啊 | Yep | translated |
| tree.lazy.o2 | 沒 | Nope | translated |
| tree.horoscope.q | 星座講什麼先看？ | What do you check first in a horoscope? | translated |
| tree.horoscope.o1 | 有沒有感應 | Does it feel right? | translated |
| tree.horoscope.o2 | 有沒有證據 | Where's the evidence? | translated |
| tree.rules.q | 規則？ | Rules? | translated |
| tree.rules.o1 | 就是要拿來打破的 | Made to be broken | translated |
| tree.rules.o2 | 為了社會是必須的 | Needed for society | translated |
| tree.rules.o3 | 不會讓別人不適就好 | As long as nobody minds | translated |
| tree.extreme.q | 極限運動？ | Extreme sports? | translated |
| tree.extreme.o1 | 爽啦 | Hell yes | translated |
| tree.extreme.o2 | 我寧願追劇 | I'd rather binge-watch | translated |
| tree.quiet.q | 一個人追劇？ | Binge alone? | translated |
| tree.quiet.o1 | 才不 | Nah | translated |
| tree.quiet.o2 | 嗯嗯 | Yep | translated |
| tree.impose.q | 誰把規則置頂了？ | Who pinned the rules? | translated |
| tree.impose.o1 | 好啦，是我 | Okay, it was me | translated |
| tree.loud.q | 心裡有話先說出來？ | Say it out loud first? | translated |
| tree.loud.o1 | 直接說 | Out loud | translated |
| tree.loud.o2 | 先想一想 | Think it over first | translated |
| tree.easygoing.q | 平常怎麼充電？ | How do you usually recharge? | translated |
| tree.easygoing.o1 | 自己靜一靜 | Spend time alone | translated |
| tree.easygoing.o2 | 找人聊聊天 | Chat with someone | translated |
| tree.school.q | 讀人文社科，先注意什麼？ | What stands out to you in a humanities or social science article? | translated |
| tree.school.o1 | 背後的模式 | Underlying patterns | translated |
| tree.school.o2 | 具體的事例 | Specific examples | translated |
| type.INTJ.title | 鐵石心腸 | Heart of Stone | translated |
| type.INTJ.text | 情緒排在明天。 | Emotions? Tomorrow's problem. | translated |
| type.ISTP.title | 重型機械 | Tinkerer | translated |
| type.ISTP.text | 話少，但什麼都拆得開。 | Quiet. Still takes everything apart. | translated |
| type.INTP.title | 腦內實驗室 | Brain Lab | translated |
| type.INTP.text | 做到一半，去查量子力學了。 | Halfway through—down a quantum rabbit hole. | translated |
| type.INFJ.title | 先知型 | The Oracle | translated |
| type.INFJ.text | 早知道答案，只是等人問。 | Knew the answer. Just waiting to be asked. | translated |
| type.INFP.title | 哭天喊地 | Big Feelings | translated |
| type.INFP.text | 哭完一場，還是選擇原諒。 | Cried it out. Still chose to forgive. | translated |
| type.ENTP.title | 反骨 | Contrarian | translated |
| type.ENTP.text | 反對的不是星座，是結論。 | Not against astrology. Against the conclusion. | translated |
| type.ENFP.title | 星座信徒 | Star Believer | translated |
| type.ENFP.text | 不是迷信，是劇本。 | Not superstition. Just following the script. | translated |
| type.ENTJ.title | 沒空 | No Time | translated |
| type.ENTJ.text | 不是沒情緒，是沒空。 | Not heartless. Just busy. | translated |
| type.ESTP.title | 心跳加速 | Adrenaline | translated |
| type.ESTP.text | 規則拿來打破，心跳拿來用。 | Rules are made to break. Heartbeats are made to race. | translated |
| type.ESFP.title | 氣氛組 | Vibe Captain | translated |
| type.ESFP.text | 安靜不可能，氣氛我來扛。 | Quiet? Never. I bring the energy. | translated |
| type.ISFP.title | 一個人追劇 | Solo Binge | translated |
| type.ISFP.text | 世界我先略過。 | World can wait. Episode can't. | translated |
| type.ESTJ.title | 秩序控 | Order Freak | translated |
| type.ESTJ.text | 秩序不是束縛，是別亂。 | Not about control. Just less chaos. | translated |
| type.ISTJ.title | 規則要緊 | Rules First | translated |
| type.ISTJ.text | 大叫不必，規則要緊。 | No shouting. Rules matter. | translated |
| type.ENFJ.title | 人文社科 | Humanities | translated |
| type.ENFJ.text | 讀的不是書，是別人的心。 | Didn't read books. Read people. | translated |
| type.ESFJ.title | 人情滿分 | Social A+ | translated |
| type.ESFJ.text | 小事都記得，人情滿分。 | You remember the little things. | translated |
| type.ISFJ.title | 很規律 | Creature of Habit | translated |
| type.ISFJ.text | 很規律，也很會記得你。 | Routine, and I remember you. | translated |

### 5.1 16 型 analysis（結果頁段落，2026-12-23 定稿，已進 catalog）

> key：`type.<ID>.analysis`；結果頁翻卡後放在 4 字母／`title`／`text` 下面，不加「玩梗性格解析」標題。先定 zh-Hant；en 照同一語氣同步，不另增 key。全部保留原 `title`／`text` 的梗再延伸。

| key | analysis（zh-Hant） | analysis（en） |
|---|---|---|
| `type.INTJ.analysis` | 先把結局想完，才允許自己有情緒。你不是冷，是已經把三步之後的路排好了；別人臨時改計畫，你會在心裡默默重算一次。浪漫通常遲到，但承諾很少失信。 | You picture the ending first, then allow yourself to feel anything. You're not cold — you've already mapped three steps ahead; when plans change last-minute, you quietly recalculate. Romance usually runs late, but your promises rarely do. |
| `type.ISTP.analysis` | 話少是因為手先動了。你對結構有種直覺，看到東西就想拆開看它怎麼跑；別人還在解釋，你已經修好。要你講第三次同一件事，會比拆壞東西還痛苦。 | You say little because your hands move first. You sense how things are built and want to take them apart to see them run; while others are still explaining, you've already fixed it. Explaining the same thing a third time hurts more than breaking it. |
| `type.INTP.analysis` | 腦袋永遠開著好幾個分頁。一個問題進來，你會先拆成三條路，再順手挖一條兔子洞；做到一半跑去查量子力學不是分心，是腦袋在伸懶腰。最怕有人喊「先別想了」。 | Your brain always has several tabs open. A question comes in, you split it into three paths, then dig a rabbit hole on the side; drifting off to look up quantum mechanics isn't distraction — your brain is stretching. Your nightmare is someone saying 'stop thinking.' |
| `type.INFJ.analysis` | 你常常先感覺到氣氛不對，才聽見有人開口。答案其實早就放在那裡，只是你等一個合適的時機再說。別人以為你讀心，其實你只是把沒說出口的部分也算進去了。 | You often sense the mood is off before anyone speaks. The answer was already there — you were just waiting for the right moment to say it. People think you read minds; really, you counted the part nobody said out loud too. |
| `type.INFP.analysis` | 感受永遠比理由先到。你會為一句話難過很久，但哭完還是願意留台階給對方；你對世界很軟，對自己的底線卻很硬。被說「想太多」時，你會笑一下，然後繼續想。 | Feelings always arrive before reasons. One sentence can ache for days, yet after the tears you still leave the other person a way back down. You're soft with the world, hard on your own bottom line. Told you 'overthink too much'? You smile — and keep thinking. |
| `type.ENTP.analysis` | 你反對的向來不是題目，而是太早被定下來的答案。別人還在點頭，你已經找到旁邊那條沒人走的縫；辯完不代表你站對面，只是你不想讓爛理由舒服地活著。 | You never really oppose the question — you oppose answers settled too early. While everyone nods, you've found the crack nobody walked through. Arguing doesn't put you across the table; you just won't let a bad reason live comfortably. |
| `type.ENFP.analysis` | 你把日子過成故事，連小事都要有象徵意義。熱情很容易傳染，別人常被你拉進新的劇本；但行程表若排得太滿，你會像被剪掉台詞的主角，需要一點留白。 | You live your days like a story — even small things need meaning. Your energy is contagious; people keep getting pulled into your next scene. But pack the schedule too tight and you feel like a lead whose lines got cut. You need some breathing room. |
| `type.ENTJ.analysis` | 不是沒有感覺，是先把路線排完了再說。混亂一進來，你就自動把它切成步驟；會議沒有結論會比你忘記吃飯更難受。直接不等於冷漠，只是你把心疼放在後面。 | It's not that you feel nothing — you lay out the route first, then talk. Chaos walks in and you automatically chop it into steps; a meeting with no conclusion stings more than forgetting lunch. Direct isn't cold; you just put the caring later in the queue. |
| `type.ESTP.analysis` | 你相信先試了才知道。規則在你手裡是參考用，心跳才是真的；臨場反應快到別人還在讀說明書。最怕被關在原地等——不是不能等，是等的時候場合都過去了。 | You trust trying over knowing. Rules are just references in your hands; your heartbeat is the real thing. Your reflexes fire while everyone's still reading the manual. Worst fear: stuck waiting in place — not that you can't wait, but by then the moment has passed. |
| `type.ESFP.analysis` | 冷場三秒你就受不了，會立刻把自己丟進去救場。你不一定記得課本，但記得誰今天心情不好；跟你在一起的人通常會多笑幾次。要你安靜配合，等於要你把開關關掉。 | Three seconds of dead air and you're already jumping in to save it. You may forget the textbook, but you remember who's having a bad day; people around you usually laugh a little more. Asking you to sit quietly is asking you to switch yourself off. |
| `type.ISFP.analysis` | 自己的節奏比外界重要。安靜不是無聊，是你正在用自己的味道過日子；被臨時拉去社交，你會去，但心裡還想著下一集。不熱絡不代表不在意，你只是把記得放在行動裡。 | Your own rhythm beats the outside world's. Quiet isn't boredom — you're living life your own way. Dragged to socialize last-minute, you go, but your mind's already on the next episode. Not warm and chatty doesn't mean you don't care; you keep your caring in actions. |
| `type.ESTJ.analysis` | 規則對你來說是讓大家不亂的工具。混亂一進門就被你排序，別人還在抱怨，你已經把分工表寫好；有人不照規則走會比你遲到更煩。話直，但事情你會扛起來。 | Rules, to you, are tools that keep everyone from chaos. Disorder walks in and gets sorted by you; while others complain, you've already written the task list. Someone ignoring the rules annoys you more than being late. Blunt words — but you'll shoulder the work. |
| `type.ISTJ.analysis` | 說過的就算數，這是你對世界的禮貌。承諾很少打折，標準突然被改才會讓你皺眉；你不高興時通常不吵，只是默默把清單重寫一次。不黏人，但一直在。 | Once you say it, it counts — that's your politeness to the world. Your promises rarely get discounts; only a sudden rule change makes you frown. Unhappy, you usually don't argue — you just quietly rewrite the checklist. Not clingy, but always there. |
| `type.ENFJ.analysis` | 你先照顧到沒被看見的人，才輪到自己。氣氛裡的空白你補得很快，別人隨口說的話你會記很久；但也別把自己當成許願池——你也需要有人問你今天還好嗎。 | You take care of the unseen person first — yourself comes later. You fill the silences in a room fast, and remember offhand remarks for ages. But don't turn yourself into a wishing well; you need someone to ask how your day was too. |
| `type.ESFJ.analysis` | 關係順了，事情就順。你記得誰不愛香菜、誰上次被漏掉，先問候再問事情是你的本能；被排除在群組外會比漏掉訊息更難受。你的價值不在考卷，在別人覺得被記得。 | When relationships run smoothly, things do too. You remember who hates cilantro and who got left out last time; greeting first, business second — that's instinct. Being left out of the group chat hurts more than missing a message. Your worth isn't on any exam; it's in people feeling remembered. |
| `type.ISFJ.analysis` | 規律是你的溫柔，不是框架的束縛。別人的小習慣你都記得，反而自己的行程被改會亂掉；你不太說「我記得」，但東西早就準備好了。安靜，可是很長情。 | Routine is your tenderness, not a cage. You remember everyone's little habits, yet your own schedule getting changed throws you off. You rarely say 'I remember,' but everything was already prepared. Quiet — yet devoted for the long haul. |

## 6. 敏感詞替換表

| 原圖 | 風險 | 上架版 |
|---|---|---|
| 我寧願吸毒 / 安靜吸？ | 藥物使用，廣告與分級 | 我寧願追劇 / 一個人追劇？ |
| 約炮？ | 性暗示 | 改問充電方式（`easygoing`） |
| 性別研究學 | 易被讀成歧視 | 人文社科 |
| *複誦佛經* | 宗教 | 很規律 |
| 狗屁 | 輕微髒話 | 有沒有證據 |
| 邊場大聲大叫？ | 錯字/方言 | 心裡有話先說出來？ |

其餘（社恐、鐵石心腸、重型機械）保留；原圖交叉連線有矛盾（同一框通往兩型），每個框收斂成單一 `next`，不改梗的辨識度。

## 7. 已知限制

- 過場不提供分類資訊；分支題可能受選項位置、情境與措辭影響。短路徑未逐一測量四個偏好，不能推論測驗準確率。`horoscope`／`machine`／`loud` 已改為直接問 F/T、S/N、E/I 偏好，但仍是單題推測。
- 文案只能寫「玩梗用，非心理診斷」，不能寫「很準」「精準測出」（見 `docs/guide/spec.md` §2 文案紅線）。
- 免責文案 `ui.disclaimer` 出現在結果頁；Wallet pass 的 `backFields` 另有免責；生成卡不另加。
- 梗圖短句很難翻。上線 `en`/`zh-Hant` 人工寫；`ja`/`ko` 不做，之後也不再重開。
- 原圖版權：只借結構與題意；所有 node 文案為新寫，生成卡不使用原圖。

## 8. 雙語校對狀態（本人＋AI）

- 所有 ⚠️ 已清除（2026-11-20）。
- 字面翻譯、平淡、官方語氣已重寫。
- 敏感詞再掃：`en` 無藥物/性暗示（`ja`/`ko` 不做）。
- `en`/`zh-Hant` 已進 String Catalog（289 key，全 en/zh-Hant），含 16 段 `type.<ID>.analysis`（2026-12-23，紅線掃描通過）。生成卡實機截圖另見 `todolist.md` §12。
- `en` 已於 2026-12-27 首輪校對（21 處修訂），規則見 `docs/guide/spec.md` §2。

## 9. 統計

- 題庫 key 數：**105**（主表 89 ＋ analysis 16）
- String Catalog 於 2026-12-28 檢查時共 **289** 個 key；全 App 數量不作為題庫驗收條件。
- node 題目 `tree.*.q`：20
- 選項 `tree.*.o*`：37
- 型別 `type.*`：32（16 型 × title/text）＋16 analysis = 48

## 10. 驗收條件

1. 遍歷測試：16 型皆可達，無孤兒、無迴圈，深度 3–6，共 18 條路徑。
2. 敏感詞表全數替換，`en`/`zh-Hant` 版面不爆（node 題目 ≤ 12 繁中字）；`ja`/`ko` 不做，不在此驗收範圍。
3. 結果頁為翻卡→4 字母＋`title`＋`text`＋`analysis`＋免責（`ui.disclaimer`，見 `docs/guide/spec.md` §2）；無強度、無「不穩／亂答」標記；不做分享卡。
4. 文案與商店圖說不含「精準／很準／MBTI 診斷」；analysis 也不寫心理診斷／百分比。
5. 繁中 16 型 `text` 皆 ≤ 14 字、`title` 2–5 字；`en`/`zh-Hant` 依各語言膨脹率重測。
6. `rational` 的 `o1`→`emotional`、`o2`→`emotional2`（真分支）。
7. §5 主表 89 列加 §5.1 的 16 段 `analysis`，共 105 個 `tree.*`／`type.*` key，兩語皆無缺漏。
