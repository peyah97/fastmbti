# Quotes v10：存放位置、格式、寫作規範與驗證

## 1 存放位置

| 對象 | 路徑 |
|---|---|
| Source of truth（zh） | `scripts/gen_<TYPE>_v10.py` |
| Source of truth（en） | `scripts/gen_<TYPE>_v10_en.py` |
| Runtime 輸出 | `FastMBTI/Sources/FastMBTICore/Resources/quotes.json` |
| 匯出指令 | `scripts/export_quotes_v10.py` |
| 載入 | `FastMBTI/Sources/FastMBTICore/QuoteStore.swift`（resource 註冊於 `FastMBTI/Package.swift`） |

共 16 型，每型 zh 90 句、en 90 句，16/16 完成。行為定義的最終版本在各 gen 檔的 `BEHAVIORS`，範例句在 `ROWS`；本檔不保存句子正文。

## 2 格式

Source（`ROWS`）：`(behavior_id, scene, text)`。

```python
# scripts/gen_ESFP_v10.py（範例，僅首筆）
ROWS = [
    ("B01", "聚會", "氣氛一冷，我自動把聲音提高半格。"),
]
```

Runtime（`quotes.json`）：陣列 index = dayIndex（0–89）。

```json
{
  "ESFP": {
    "zh": ["氣氛一冷，我自動把聲音提高半格。"],
    "en": ["The room went quiet, so I cracked a joke."]
  }
}
```

## 3 寫作規範

設計原則：以行為簽名為核心，每句綁一個 `behavior_id`，句子＝行為＋具體情境＋誠實動機；貼到別型仍成立即不合格。

1. **長度**：zh 15–22 字（含全形標點）；只有一個 `。` 或 `？`；不用英文、省略號、破折號。
2. **視角**：第一人稱心裡話；不用「你」質問讀者。
3. **一句一行為**：每句綁一個 `behavior_id`，句子＝行為＋具體情境＋誠實動機。
4. **具體**：至少一個可指認的動作、物件或地點；不寫抽象心理詞。
5. **不表演**：不是「證明這型會做的誇張動作」；一個月內真的可能發生一次以上。
6. **互換測試**：句子貼到別型若仍成立 → 不合格。
7. **反刻板**：各型禁用橋段以 gen 檔 `BEHAVIORS` 及 `ROWS` 為準；除非反轉，否則不寫。
8. **場景**：可用交通／吃／買／家事／訊息／聚會／等待／獨處；每 30 天至少 5 種、同一種 ≤6 次。可寫「處事」（排隊、繳費、退換貨、訂位、搬家、報名、看診），但禁職場名詞：公司、主管、同事、開會、專案、客戶、績效。
9. **禁用詞**：`scripts/check_quotes_v10.py` 內建 `BAN`（用力、舒服、熱鬧、散場、情緒、感覺、機制、認知、投射、邊界、能量、心理、加油、勇敢、做自己、一切都會）。
10. **重複**：同型任兩句相似度 ≥0.8 直接退；同型同 30 天塊，每種行為 ≤4 次、至少 8 種行為。
11. **en 句子**：美式拼字與禁用詞由 checker 驗證（§5）；catalog UI 字串的 en 校對規則見 `docs/guide/spec.md` §2。

## 4 修改流程

1. 修改對應 `gen_<TYPE>_v10*.py` 的 `ROWS`。
2. 執行 §5 驗證。
3. 執行 `python3 scripts/export_quotes_v10.py` 更新 `quotes.json`。禁止直接編輯 `quotes.json`。
4. 同時提交 gen 檔與 `quotes.json`。

## 5 驗證

| 項目 | 指令 | 輸出／判準 |
|---|---|---|
| zh 規則與重複 | `python3 scripts/check_quotes_v10.py <TYPE>` | `violations 0` |
| en 規則與重複 | `python3 scripts/check_quotes_v10_en.py <TYPE>` | `violations 0` |
| 匯出與數量 | `python3 scripts/export_quotes_v10.py` | 寫入 `quotes.json`；assert 每型 zh/en 各 90 句 |
| 檢查表（可選） | `python3 scripts/quotes_v10_sheet.py <TYPE>` | `out/review/v10/<TYPE>.html` |
| 區辨度（可選） | `python3 scripts/distinctiveness_check.py` | `out/blind_test/distinctiveness.*` |
| 盲測題目（可選） | `python3 scripts/blind_test_gen.py` | `out/blind_test/blind_test.csv` |

### 5.1 驗收門檻

- 產量：每型 zh 90 句（3 個 30 天塊，90 天循環）；en 與 zh 共享同一組 `behavior_id`，不逐句翻譯。新型別先做 30 句校準逐句確認後再擴到 90 句。
- 盲測：每型抽 20 句、去掉型別、16 選 1；top-1 ≥40%、top-3 ≥70%（亂猜 6.25%／18.75%）。
- 人工：每型至少 3 句由該型本人評 5/5「這就是我」。

### 5.2 盲測／人工 5/5 驗收 waiver（2026-12-12）

- 決策：真人 blind test 與該型本人 5/5 評分暫不執行，延至 TestFlight 回饋階段補驗；上架前以現有證據結案。
- 現有證據：zh/en checker 型內＋跨型相似度與硬規則全數 `violations 0`（16 型各 90 句，定稿時逐型驗證）；`out/blind_test/distinctiveness.md` 演算法區辨檢查（318/1440 弱句）；作者多輪逐句人工審計已驗自然度與適配，為非盲測人工證據。
- 風險與補驗：語意層 16 選 1 可辨識度未經驗證，TestFlight 收集回饋後以 `out/blind_test/blind_test.csv`（320 句）補跑真人盲測，門檻維持 top-1 ≥40%、top-3 ≥70%。

## 6 風格復原依據

| 項目 | 最終位置 |
|---|---|
| 硬規則（長度、禁用詞、職場詞、場景／行為配額、相似度） | `scripts/check_quotes_v10.py`、`scripts/check_quotes_v10_en.py` |
| 語意規則（互換測試、不表演、反刻板） | 本檔 §3 |
| 每型行為標籤（B01–B12） | 各 `gen_<TYPE>_v10*.py` 的 `BEHAVIORS` |
| 範例句（行為 × 場景） | 各 `gen_<TYPE>_v10*.py` 的 `ROWS` |
