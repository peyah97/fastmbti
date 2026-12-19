# Stage 2 進度存檔（checkpoint）

記錄時間：2026-11-30 19:22（本地時間）

## 目前停在哪一步

**停在：Flow usage limit 命中，無法再送出任何生成。** `generate-icon-button.disabled = true`。

錯誤訊息：

```
warning Failed
You've reached your usage limit. Please try again later, or upgrade for higher limits.
You have not been charged for this generation.
```

---

## Work A — 原 project（三階段 work）

- Project id：`0d71ccef-ad68-4fe1-b5a7-8dfa511ce5e8`
- 用途：MBTI 三階段主 work，每型用自己的 prompt。
- 狀態：只有 **INTJ** 用正確的 INTJ prompt 完成（x1 測試）。
- 其他 15 型先前誤用 INTJ prompt，需重做；尚未重做。
- 輸出：`out/stage2/`（目前是舊的 `MBTI_XXXxINTJ.jpg`，需替换）。

---

## Work B — 新 project（16 prompt × 16 來源圖矩陣）

- Project id：`e0cc61b9-4e70-4589-93af-da9df58f166b`
- 來源圖：`out/stage1/` 16 張，已全部上傳。
- 每格：來源型 `@{TYPE}.jpg` + 該列 prompt suffix，x2。
- 送出方式：連續送出、不等完成；Flow 約同時處理 4 個，其餘排隊。

### 已完成的 prompt 列（每列 16 格，全部成功）

| 列 | 狀態 |
|----|------|
| INTP | 完成（第一輪 16 格） |
| INTJ | 完成 16 格 |
| ENTJ | 完成 16 格 |
| ENTP | 完成 16 格 |
| INFJ | 完成 16 格 |
| INFP | 完成 16 格 |
| ENFJ | 完成 16 格 |
| ENFP | 完成 16 格 |
| ISTJ | 完成 16 格 |

**共 9 個完整列 = 144 格 = 288 張生成圖。**

### 最後一個送出成功／失敗的點

- 腳本：`/tmp/flow_matrix.applescript`，log：`/tmp/flow_matrix.log`
- 總提交：134 次（matrix 部分）
- ISFJ 列提交順序：`INTJ, INTP, ENTJ, ENTP, INFJ, INFP`
- **在第 6 格 `ISFJxINFP` 命中 limit**；observable 4 個 `Failed` 卡片，均未收費。
- 保守認定 ISFJ 列完成 5 格（INTJ / INTP / ENTJ / ENTP / INFJ），`ISFJxINFP` 失敗。

### 尚未處理

| 列 | 剩餘格數 |
|----|----------|
| ISFJ | 11（INFP、ENFJ、ENFP、ISTJ、ISFJ、ESTJ、ESFJ、ISTP、ISFP、ESTP、ESFP） |
| ESFJ | 16 |
| ISTP | 16 |
| ISFP | 16 |
| ESTP | 16 |
| ESFP | 16 |
| **合計** | **91 格** |

---

## 恢復方式

1. 等 Flow 重置每日額度，或升級帳號；確認 `generate-icon-button.disabled === false`。
2. 修改 `/tmp/flow_matrix.applescript`：
   - `promptTypes` 只留 `{"ISFJ", "ESFJ", "ISTP", "ISFP", "ESTP", "ESFP"}`
   - ISFJ 列需跳過已完成的 5 格（或全部重送，覆蓋舊圖，但會多耗額度）
3. 其餘邏輯不變：`runJS` 比對 `e0cc61b9`、suffix 從 `/tmp/flow_prompts_stage2/{TYPE}_suffix.txt` 讀、真實滑鼠點 `{1040,896}`。
4. 命名（下載時）：`MBTI_{來源型}x{prompt型}.jpg`，例 `MBTI_INFJxINTP.jpg`。

---

## 不下載

目前所有結果都還在 Flow 裡，尚未下載、尚未命名。等使用者挑選 favorite 後再處理。

---

## 更新：挑選與歸檔完成（2026-11-30 20:05）

- 每個 cell 的 x2 只挑 1 張：用 Reuse prompt 讀出「來源型 + 內層 prompt 型」，同 cell 只下載第一張。
- 共挑選並下載 **148 張**（9 個完整列 × 16 + ISFJ 4）。
- 歸檔位置：`out/stage2_matrix/{prompt型}/MBTI_{來源型}x{prompt型}.jpg`

| prompt 資料夾 | 檔案數 |
|---------------|--------|
| INTJ / INTP / ENTJ / ENTP / INFJ / INFP / ENFJ / ENFP / ISTJ | 各 16 |
| ISFJ | 4 |

- 尚未處理的 91 格仍維持原狀態（Flow limit 未重置）。
- 對應表：`/tmp/flow_pick_map.txt`（media id → cell）。

---

## 更新：Stage 2 矩陣全部完成（2026-11-30 22:55）

- 換新 Flow 帳號（u/3，project `c6fa29dd-3639-4a95-9af6-789e4c87ccae`）後補完剩餘 6 個 prompt 列 + ESTJ 列。
- 每次 6 格一批、等待完成再送下一批；每格 chip 逐一驗證。
- 最後挑選下載 16 格 ESTJ，並修正誤放在 `ENFJ/` 的 `MBTI_INTPxESTP.jpg`。
- `out/stage2_matrix/` 現況：**16 個資料夾 × 16 張 = 256 張，全部齊全**。

### 帳號 / project 對照

| work | project id | 狀態 |
|------|-----------|------|
| 原三階段 work | `0d71ccef-ad68-4fe1-b5a7-8dfa511ce5e8` | 只有 INTJ 正確，其餘 15 型待用各型 prompt 重做 |
| 矩陣 work（舊帳號 u/1） | `e0cc61b9-4e70-4589-93af-da9df58f166b` | 148 張已 downloaded 並歸檔；limit 後停止 |
| 矩陣 work（新帳號 u/3） | `c6fa29dd-3639-4a95-9af6-789e4c87ccae` | 補完其餘 108 張，合計 256 張 |

---

## 更新：Work A 去重整合（2026-11-30 23:05）

- `out/stage2/` 的 16 張與 `out/stage2_matrix/INTJ/` 檔名完全相同，但內容不同（不同生成結果）。
- Work A 時間 18:00，矩陣 INTJ 時間 20:00 → **保留較新的矩陣版本**。
- 已刪除舊的 `out/stage2/` 16 張並移除該空資料夾。
- 最終：`out/stage2_matrix/` 16 資料夾 × 16 張 = **256 張，無重複**。

---

## 更新：額外變化圖（2026-12-01）

- 新 project `02dfc5c3-c948-47e7-b347-c5ef26b78c83`（u/3）：上傳使用者指定的 23 張（`MBTI_xxxxYYYY.jpg`，取自 `out/stage2_matrix/` 的 ENTJ/ENTP/ESFJ/ISTP/ISTJ）。
- 每張用「保留原構圖、撕裂開口與內層動機，生成一張新變化」prompt，x1，共提交 23 次，chip 全數正確、無 limit、無失敗。
- 6 張一批、等待完成再送；結果**不下載**，留在 Flow 由使用者挑選。
- `out/stage1/` 已還原成原本 16 張；上傳用的暫存資料夾已清除。
