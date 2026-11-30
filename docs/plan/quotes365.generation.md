# 補覆蓋 generation brief（12 型 D11–365）

> 只讀：`docs/plan/quotes.md`（寫作規格）、`docs/plan/quotes365.md`（進度）、`scripts/check_quotes365.py`（物件表／禁用詞／驗收規則權威來源）、`docs/plan/quotes365.{zh-Hant,en}.json`（既有句子，勿改）。
> 本檔是補覆蓋唯一生成指引；產生的句子必須能通過 `check_quotes365.py` 與 `check_quotes_align.py --strict`。

## 輸出（每個型別一個檔）

寫入 `scripts/gen_<TYPE>.py`，內容只有兩個 list，不 import、不寫入 JSON、不改其他檔：

```python
# -*- coding: utf-8 -*-
ZH = [
 ("場景 OS","交通","..."),   # D11
 ...
]                              # 355 筆，照 day 升序 D11 → D365
EN = [
 ("場景 OS","交通","..."),   # D11
 ...
]                              # 355 筆；每列的 (kind, scene) 必須與 ZH 同列逐字相同
```

tuple = `(kind, scene, text)`。`kind` 只准 `誅心`／`場景 OS`／`反常識`。
`scene`：場景 OS 用八類 concrete scene；誅心／反常識用 `自我觀察`／`自我矛盾`（誅心也可用 `關係`）。

## 區塊與比例（對齊 `check_quotes365.py`）

既有 D1–10 是種子，不可改。要補：

- D11–30：補滿第 1 個 30 天塊（20 天）。
- D31–60、61–90、…、331–360：11 個完整 30 天塊，每塊 30 天。
- D361–365：尾塊 5 天。

每個**完整 30 天塊**（連同既有 D1–10 一起算）：

- kind：`誅心` 3／`場景 OS` 16／`反常識` 11。
- 八個 concrete scene **各 2 次**（交通／吃／買／家事／訊息／聚會／等待／獨處），不能缺、不能 >4。
- 誅心不連續；不出現連續 3 句同 kind；場景 OS 不連續同 scene。
- 句型比例與自我矛盾／自我觀察的 scene 配置参照既有同型 block。

尾塊 D361–365：`誅心` 0／`場景 OS` 3／`反常識` 2；不要求八場景齊全。

## 句型

- 誅心：第二人稱「你」（en: You/your），把一個習慣動作拆成兩個可能的動機，讓讀者無法立刻否認。問號結尾（en: `?`）。
- 場景 OS：第一人稱「我」，5 秒畫面、一個動作、一句自嘲或結論。句號結尾（en: `.`）。必須有日常物件或地點。
- 反常識：說出自己的一個矛盾，像自言自語，不質問讀者。句號結尾。`你` 不可出現在非誅心句。

## 硬條件（zh-Hant）

1. 每句 15–22 個中文字（含全形標點）；只有一個 `？` 或 `。`；無省略號、破折號、英文。
2. 必有一個日常物件或地點：以 `check_quotes365.py` 的 `OBJECTS["zh-Hant"]` 為準（也可用 `OBJECT_CHARS` 的字）。
3. 場景 OS 禁工作／電腦／開會／專案／修東西／修理。
4. 禁詞：`check_quotes365.py` 的 `BAN["zh-Hant"]` 全數禁用。
5. 不給答案、建議、總結、安慰、雞湯；不貶低使用者本人；零心理學／MBTI 術語。
6. 貼該型人格錨點（`docs/plan/quotes.md` §6），不混用別型。
7. 與既有句子（含 D1–10 與你新寫的）相似度 < 0.85；同塊前 6 字開頭 ≤4 次；單一 4-gram 每塊 ≤6 次；4-gram 重複率 ≤20%。

## 硬條件（en）

1. 每句 6–11 words、28–58 chars；只有一個 `?` 或 `.`。
2. 必有一個日常物件或地點：以 `check_quotes365.py` 的 `OBJECTS["en"]` 為準（請以檔內最新美式拼字版為準）。
3. 場景 OS 禁 `work`／`computer`／`meeting`／`project`／`repair`／`fix`。
4. 禁詞：`check_quotes365.py` 的 `BAN["en"]` 與 `UK_SPELL` 全數禁用；收銀台用 `counter`，不用 `till`；拼字一律美式。
5. `you`／`your` 只出現在誅心句。
6. 與既有句子相似度 < 0.85；同塊前 3 words 開頭 ≤4 次。
7. 中英各自寫，不是逐句翻譯；但同 (day) 的 kind／scene 必須一致。

## 自檢（交付前必做）

用 Python 對你自己的 `ZH`／`EN` list 檢查：筆數各 355、長度、標點、比例、八場景各 2、誅心不連續、連續 3 句同 kind、場景 OS 連續同 scene、相似度 <0.85、開頭 ≤4。
不要合併到正式 JSON；主 session 會統一組裝並跑完整驗收。

## 交付

回報：`scripts/gen_<TYPE>.py` 路徑、ZH/EN 筆數、自檢結果。
