# 365 天句子池：規則與進度

> 驗收 `python3 scripts/check_quotes365.py docs/plan/quotes365.zh-Hant.json docs/plan/quotes365.en.json`
> 對齊 `python3 scripts/check_quotes_align.py --strict`（同一 type/day 的 kind/scene、base 與 365 D1–10、相似度 ≥0.85）
> 每完整 30 天塊：8 個具體場景都要出現（只檢查 zh，標籤兩語共用）；同場景 ≤4
> en 統一美式拼字：英式拼字（colour/chilli/neighbour/memorise…）與收銀台 till 視為違規
> 4-gram：單一 4-gram 每塊 ≤6 次；整型重複率 >20% 失敗

## 進度

| 型 | zh | en |
|---|---|---|
| INTJ | 365/365 | 365/365 |
| INTP | 365/365 | 365/365 |
| ENTJ | 365/365 | 365/365 |
| ENTP | 365/365 | 365/365 |
| INFJ | 365/365 | 365/365 |
| INFP | 365/365 | 365/365 |
| ENFJ | 365/365 | 365/365 |
| ENFP | 365/365 | 365/365 |
| ISTJ | 365/365 | 365/365 |
| ISFJ | 365/365 | 365/365 |
| ESTJ | 365/365 | 365/365 |
| ESFJ | 365/365 | 365/365 |
| ISTP | 365/365 | 365/365 |
| ISFP | 365/365 | 365/365 |
| ESTP | 365/365 | 365/365 |
| ESFP | 365/365 | 365/365 |

> `en` 與 `zh-Hant` 同 `(type, day)` 的 `kind`／`scene` 已一致；句子仍各自撰寫，不是逐句翻譯。
> 12 型 D11–365 由 `scripts/gen_<TYPE>.py` 產生，`scripts/assemble_coverage.py` 組裝；`docs/plan/quotes365.generation.md` 為生成規格。
> 32 個開頭模板警告已清零；ISTJ D11–365 中英已重寫為自然口語（以 `gen_ISTJ.py` 為準）。
> ESFP D11–365 於 2026-12-02 整批重寫（模板句驗收未過後改手寫）：每 30 天塊 8 場景各 2 次、整型 4-gram 重複率 7%；其餘 15 型未動。
> 人工檢查表：`python3 scripts/quotes_sheet.py --html` → `out/review/index.html`（16 型逐句＋總表，可搜尋）；`--sample` 出每型 3 句（誅心／場景 OS／反常識各一）。
> 重建注意：`scripts/build_*` 是逐批產生器，重跑會用舊順序覆蓋日號；重建後必須再跑 `check_quotes_align.py`，以 JSON 為準。
