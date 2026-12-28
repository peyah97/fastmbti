# launch.md — fast mbti 上線時間軸與門檻

> 2026-12-28 整理：帳號申請（§0）、W0–W2 與 B1–B5、B7、B9 已完成並移除；定案見 `docs/guide/spec.md`（Wallet／widget／句子庫見各專檔），ID 與憑證值見 `ids.md`。本檔只留未完成時間軸、送審阻擋 B6／B8 與上線指標 M1–M6。
>
> **本檔唯一職責：時間軸（哪一週做什麼、卡在哪）+ 上線門檻勾選。**
> 未完成進度見 `todolist.md`；題庫見 `quiz/quiz_tree.md`；Wallet 待辦見 `docs/plan/add-to-wallet.md`。

## 1. 時間線總覽（剩餘）

| 週 | 主題 | 產出 | 卡關風險 |
|---|---|---|---|
| W3 | 商店素材 + 2 語 ASO + 審查備註 + widget | Icon、截圖、描述、keywords、widget「現在的你」畫面與 2 語截圖 | 4.2/4.3 被判模板 |
| W4 | QA + 阻擋條件 + 送審 | TestFlight、B6／B8 全過（含 Wallet 加入、widget「現在的你」、2/3 脈絡報告） | 商標、`app-ads.txt`、Restore |
| W5 | 審查等待 + 行銷前置 | 素材排程、落地頁就緒 | 審查 1–7 天（4.3 可能 2–4 週） |
| W6 | 上線 + 7 天指標監控 | App Store 上架、M1–M6 | 崩潰率、填充率 |
| W7+ | 成長 + 變現優化 | ASO、pass 背面 App Store 連結（無 Wallet QR）、Phase 2 中介（無 IG 分享迴圈） | eCPM 低預期 |

### 1.1 目前工作順序（剩餘）

> W0–W2 已完成（帳號、ID、三脈絡、廣告／IAP、Wallet 後端、句子庫、UMP 與收款前核對皆結案，定案見 `docs/guide/spec.md`）。剩餘順序：W3 素材／ASO → W4 QA（B6、B8）→ Archive 驗證 → TestFlight → 送審 → W5 等待 → W6 上線 → M1–M6。

## 2. 依賴關係（剩餘）

1. W3 的素材 → W4 的 Review Notes + 送審。
2. W4 送審 → W5 等待 → W6 上線 → W7 成長。

## 3. 送審阻擋（B6、B8，缺一不送審）

> 本檔是**唯一**的阻擋勾選處；B1–B5、B7、B9 已完成，定案見 `docs/guide/spec.md` §1。實際操作步驟見 `todolist.md`；Wallet 定案見 `docs/guide/wallet.md`（待辦見 `docs/plan/add-to-wallet.md`），widget 見 `docs/guide/widget.md`。

- [ ] **B6** 2 語切換無截斷（`ViewThatFits`，`en` 標題 +40%／按鈕 +30%）（widget 部分已驗：en 句長 ≤58 字元 checker 通過；全畫面 QA 待 W4）
- [ ] **B8** v1 單顆「現在的你」widget 顯示 present 最新型的當日句（未測 fallback）；extension 有自己的 `PrivacyInfo.xcprivacy`（單顆接線與 PrivacyInfo 已補；以前／別人眼中的你延後；widget 矩陣實測待 W4）

## 4. 上線 7 天指標（M1–M6）

> 本節是**唯一**的指標門檻數字出處；量測來源與報表切法見 `todolist.md` §11。

- [ ] **M1** 崩潰率 < 0.5%
- [ ] **M2** D1 留存 > 20%
- [ ] **M3** rewarded 填充率 > 80%
- [ ] **M4** 決策樹完成率 > 70%
- [ ] **M5** 結果頁到達率 > 90%
- [ ] **M6** `en`／`zh-Hant` 各自報表已建（D1、填充、IAP 轉換分開看）

> 首月**不改廣告頻次**，先建立 baseline；M1–M6 未達標先查地區組成與崩潰 log，不要先動廣告。

## 5. 每週卡點與對策（剩餘）

| 週 | 可能卡住 | 對策 | 詳細 |
|---|---|---|---|
| W3 | 4.2/4.3 被判模板 | 備註寫差異點 + demo；不補功能 | `spec.md` §3 |
| W4 | B6／B8 沒過 | 缺哪項補哪項，不要帶傷送審 | 本檔 §3 |
| W5 | 4.3 審查 2–4 週 | 同時備素材與 ASO，不空等 | `spec.md` §6 |
| W6 | 崩潰、填充不足 | 先修崩潰，廣告問題看地區組成 | 本檔 §4 |
