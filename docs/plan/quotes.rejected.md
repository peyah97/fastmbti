# 被退句子 registry（不得再用）

> 規則：任何一句被使用者標「看不懂 / 有問題」就進這裡，之後的批次不得重寫成相同或近似的句子。
> 機器檢查：`scripts/check_quotes365.py` 用 difflib 比對，相似度 ≥ 0.75 直接判失敗。

## zh-Hant

| 原句 | 退件原因 |
|---|---|
| 網購放在購物車三週，我在等它自己消失。 | 「它自己消失」主語不明 |
| 我最會聽人說話，卻很少講完自己一句。 | 語法不成立 |
| 你說不必麻煩，是體貼，還是覺得我太用力？ | 「太用力」抽象 |
| 我讓每個人都舒服，自己回家才開始累。 | 「舒服」看不出動作 |
| 我問大家想吃什麼，自己那盤沒動過。 | 因果看不出來 |
| 我最怕熱鬧散場，卻總是留到最後收。 | 「熱鬧散場」抽象 |
| 我可以拆掉整台機器，卻講不出哪裡難過。 | 前後無連結 |
| 我在廟口玩了一輪彈珠，抱回一個娃娃。 | 「玩了一輪」不像一個動作 |
| 我最怕一個人，卻把行程排得滿滿。 | 只並列，無因果 |

## en

| 原句 | 退件原因 |
|---|---|
| I hate last-minute changes and make them myself. | 轉折看不出來 |
| I queued at the store and straightened their umbrellas. | their 指涉不明 |
| I answer texts over dinner and forget what I ate. | 時間點不清 |
| You call me cold, is that empty or just quiet? | empty/quiet 抽象 |
| I hold my tongue and say it a hundred times inside. | inside 指涉不明 |
| I try everything once and leave it where it lands. | 抽象收尾 |
| I stayed till the end of the party, already gone. | already gone 抽象 |
| I ordered two portions of fried chicken for a maybe. | for a maybe 不明 |
| I fear being alone and push every plan back. | push back 不明 |
| The night I laughed loudest, the walk home was silent. | 兩個畫面接不起來 |
| I stood in the stationery shop and bought the cheapest pen. | 超過長度上限 |
| I bought a new notebook, three pages left in the old one. | 超過字數上限 |
| You say I remember everything, is that a gift or a debt? | 超過字數上限 |
| You ask what's wrong, is that care or a list of facts? | 超過字數上限 |
| I bought whatever the shop assistant picked, then regretted it. | 超過長度上限 |
| I wait at the lights and end up talking to a stranger. | 超過字數上限 |
| You say I'm easy to be with, is that ease or escape? | 超過字數上限、abstract |
| I hate being bored and stay bored the longest. | 語意空洞 |
| I say nothing and everyone thinks I'm fine. | 與 zh 過度對應 |
| I can take the whole thing apart and not say why. | 前後無連結 |
