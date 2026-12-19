# Stage 3 進度存檔（checkpoint）

更新時間：2026-12-16 15:59（本地時間，壞檔重生完成，批量停止中）

> 2026-12-16 決策：維持現有節奏繼續跑，不換帳號、不統一模型（NB3／NB2.1 混用可接受）；只要求每張圖目視驗證合規（姿勢／背景保留、外層配件完整、無文字），異常即隔離重生。

## 設定

- Prompt：`image generator/stage_3_complete_prompts_16_mbti_full_body_outward_accessories.txt`（16 型）
- 輸入：`out/stage2_matrix/` 256 張（`MBTI_{現在}x{之前}.jpg`）
- 輸出：`out/stage3_matrix/{s3}/MBTI_{現在}x{之前}x{s3}.jpg`，每組 x2 只下載第 1 張（tile 0）
- 模型：Nano Banana 2.1 / crop_portrait / x2（12:51 NB3 觸 usage limit；13:16 使用者指示改 NB2.1，額度獨立可用。已完成的最初 10 張為 NB3 864x1152、其後為 NB2.1 896x1200，混用需注意；新 UI `@` 點選即插入 chip，送出用 generate 按鈕 focus + Return 真實鍵盤）
- 帳號/project（目前）：u/3，`e7b9f8f2-d396-4f24-8507-d1f84d5c2968`
- 舊帳號 project `0bcfd25e-51cc-4da2-8c28-84d5f8547663` 已放棄（NB3 usage limit，256 單批上傳僅入庫 193）

## 已完成

- 256 張輸入分 4 批（各 64）上傳至新 project，逐批以搜尋驗證入庫。
- 測試組 `MBTI_INTJxINTJxINTJ.jpg` 成功（864x1152）。
- Driver 連續驗證 3 組成功：`ENFJxENFJxINTJ`、`ENFJxENFPxINTJ`、`ENFJxENTJxINTJ`。
- 已下載：10 張，位於 `out/stage3_matrix/INTJ/`（`ENFJxENFJ/ENFP/ENTJ/ENTP/ESFJ/ESFP/ESTJ/ESTP/INFJ xINTJ` 9 張 + `INTJxINTJxINTJ` 測試張）。
- 背景批量於 12:51:52 停機：`MBTI_ENFJxINFPxINTJ` 觸發 NB3 usage limit（未扣費）；13:13 NB3 續跑仍 LIMIT。
- 13:16 改 NB2.1 後該組生成成功並下載（811KB，896x1200），合計 11 張。
- Driver 修正：舊 `wait_done` 以全頁文字偵測 LIMIT，會被畫廊殘留的 Failed/limit 卡誤觸假停機（13:17 實為 Queued→成功）；改為只看新提交 tile0/tile1。
- 背景全量續跑於 13:20 啟動，冪等跳過已完成 11 張，log `/tmp/stage3_progress.log`。
- 13:34:03 停機：NB2.1 批量於 `MBTI_ENFPxINFJxINTJ` 連續 `Failed: We noticed some unusual activity...`（未扣費，`.done=14`，累計 25 張全在 INTJ 資料夾）。冷卻 4 分鐘後 13:38 重試原組仍 FAILED（重試時 picker 回 NOOPT），已停自動重試。Driver 已加組間 15 秒節流、重試退避 60 秒。
- 14:08 使用者 refresh Flow 分頁後標記清除：`--limit 1` 重試原組成功（累計 26 張），節流版背景全量續跑。
- 15:52:42 使用者手動停止背景批量（無殘留 driver 行程）：累計 111 張（全在 `INTJ/` 資料夾，s3=INTJ 列 111/256），本輪 85 組全成功、未再觸發 unusual activity。最後完成 `MBTI_ESTJxISFPxINTJ.jpg`（15:52:27）；中斷組 `MBTI_ESTJxISTJxINTJ` 已 START 未下載（續跑會重做，冪等跳過已完成 111 張、不重複）。模式：觸發 unusual activity → refresh → 續跑。
- 壞檔檢查與重生（15:54–15:59）：Flow 最新 4 tile（`ESTJxISFP`×2 + `ESTJxISTJ`×2）全走樣（姿勢/背景被重排、外層 INTJ 配件消失、ISFP 植物蔓延全畫面），`out/` 內 `ESTJxINTJ/INTPxISFJxINTJ` 3 張經對輸入驗證正常。壞檔副本已於 16:00 刪除（`/tmp/stage3_bad_quarantine/` 2 檔 + `/tmp/view_tile*.jpg` 2 檔；Flow 專案內舊壞 tile 仍在，靠 driver 精確比對避開）並以同 prompt 重生 `ESTJxISFPxINTJ`、`ESTJxISTJxINTJ`，逐張目視驗證合規（姿勢/背景保留、內層收在胸口、外層完整、無文字）。累計 112 張。
- 17:20–18:26 背景續跑：本輪 54 組全成功（`ESTJxISTP` → `INTJxESFJ`），累計 166 張（INTJ 列 166/256）；18:24 `MBTI_INTJxESFPxINTJ` 連續 FAILED（含 60 秒退避重試），driver 停機。已 reload Flow 分頁後續跑。
- 18:27–19:16 續跑：`INTJxESFP` 重試成功，本輪 41 組全成功（→ `ISFJxISTP` 前一組），累計 207 張（INTJ 列 207/256）；19:16 `MBTI_ISFJxISTPxINTJ` 觸 NB2.1 usage limit（未扣費），driver 停機待額度重置或換帳號。
- 20:48 `--limit 1` 探測：`ISFJxISTPxINTJ` 仍 LIMIT，額度未恢復。Driver 連帶修正：@搜尋改檔名整行精確比對（避免選到 caption 含檔名的生成圖）+ `Add to prompt` fallback。下一組：`ESTJxISTPxINTJ`。

## 批量執行

- Driver：`image generator/stage_3_batch_driver.py`（冪等：輸出已存在自動跳過；遇 usage limit 或重複失敗停機；每組約 50 秒）
- Log：`/tmp/stage3_progress.log`；組合清單：`/tmp/stage3_combos.tsv`（4096 組，s3 為外層、依 INTJ→…→ESFP）
- 順序：s3=INTJ 列先行（256 組），完成後依序 INTP、ENTJ、…、ESFP。
- 續跑：`python3 "image generator/stage_3_batch_driver.py"`（不帶 --limit 跑到停機點；換帳號時改 driver 內 `PROJECT_SUBSTR` 並重上傳 256 分批）。

## 已知問題

- 舊帳號 NB3 在 1 次成功 + 2 次 Failed 後即 usage limit；新帳號額度上限未驗證，批量可能隨時停機，停機後換帳號或等重置再續跑。
- 生成圖 tile 特徵：按鈕含 `Reuse prompt`、標籤以 `Paper mannequin wearing...` 開頭；上傳圖 tile 標籤為檔名。下載用 tile0 `Download` 按鈕直接下載（新 UI 無 Original size 子選單）。

## 暫停（2026-12-17）

- 決策：stage 3 暫停，只做到 stage 2（256 張）為止，不再續跑生成。
- 本地已下載的 207 張已依使用者指示（2026-12-17）全數刪除（`out/stage3_matrix/` 已移除）；stage 2 的 256 張不受影響。
- 新帳號 project `2c51c346-a536-4bdd-8cc4-983727fa5a97`：driver `PROJECT_SUBSTR` 已改；輸入驗證可搜尋 4 張（`MBTI_ISFJxISTP.jpg`、`MBTI_ISFPxENFJ/ENFP/ENTJ.jpg`），`need45` 45 張已貼上觸發但未驗證完成，其餘 207 張未上傳（Flow 分頁已關閉）。重啟時先開 project 驗證 `need45`。
- 上傳備忘：Flow picker 多檔上傳不可靠；有效路徑為 Finder 複製 → Safari prompt textbox 聚焦貼上，每批後按 `Clear prompt` 清除附件。
