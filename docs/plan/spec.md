# fast mbti — 未完成事項

> 本檔只列未完成／待觸發事項。已定案規格見 `docs/guide/spec.md`，進度勾選見 `todolist.md`，時間軸見 `launch.md`。
> 分工：時間軸與門檻勾選在 `launch.md`，進度與步驟在 `todolist.md`，題庫在 `quiz/quiz_tree.md`，Wallet 定案在 `docs/guide/wallet.md`（待辦在 `add-to-wallet.md`），widget 在 `widget.md`，已定案規格在 `docs/guide/spec.md`，句子庫在 `docs/guide/quotes-v10.md`，憑證與 ID 在 `ids.md`。

## 3. 上架前必做

- `PrivacyInfo.xcprivacy`：含 `UserDefaults` required-reason（App 本體 `CA92.1`；widget 走 App Group 另見 `widget.md`）。
- `ITSAppUsesNonExemptEncryption = NO`（只用 HTTPS）。
- 分級 13+（見 §5 B5）。
- 截圖真機畫面 2 組：6.9"（1320×2868）、6.5"（1242×2688），不必做 6.7"。
- App Preview：選配，v1 不做（2026-12-19 決定；若要做需 15–30 秒 app 實錄）。
- 非個人化廣告：不取 IDFA、不彈 ATT、`NSPrivacyTracking=false`（標籤口徑見 `docs/guide/spec.md` §1）。

## 5. 送審阻擋條件（定義 B1–B9）

> 勾選框與門檻數字住 `launch.md`；僅列未完成項。

| 編號 | 條件 | 為什麼 |
|---|---|---|
| **B3** | `Restore Purchases` 實測通過，IAP 隨版本一起送審；IAP = 去廣告＋報告＋全 16 型 | `3.1.1` 硬性要求；單獨補 IAP 會被退 |
| **B4** | 隱私標籤與 AdMob 實際行為相符（`Device ID` + `Advertising Data`） | `5.1.1` 不符直接退件，不是警告 |
| **B5** | 分級為 `13+`（不是已廢的 `12+`） | 新制只有 4+/9+/13+/16+/18+；含廣告能力要誠實回答 |
| **B6** | 2 語切換後任一畫面無截斷（`ViewThatFits` 過） | `en` 膨脹 40% 是實際會爆的地方 |
| **B7（第一版分階段，2026-12-18 改寫）** | 256 組合主圖（單型 16＋雙型 256）上傳 CloudKit public DB；Worker `/sign` 即時簽 `combo + name` 成功、實機加入 Wallet；三型 combo 回 notReady 文案（stage3 暫定不處理，4096 完整版後續版本）；`generic` fallback 結構已實作（使用者決定不再驗證，2026-12-19）；離線給明確錯誤；免費版 rewarded 解鎖後加入 | 私鑰只能在 Worker 且必須 Apple 真憑證（Bench 自簽必拒，2026-12-17 實測）；簽章或 manifest 任一錯就加不進去；iOS 26 以下只認 `generic`。定案見 `docs/guide/wallet.md` |
| **B8** | v1 單顆「現在的你」widget 顯示 present 最新型的當日句（未測 fallback）；`small`／`medium` 正常；extension 有自己的 `PrivacyInfo.xcprivacy`（以前／別人眼中的你兩顆延後，見 `docs/guide/widget.md`） | `2.5.18` 零廣告、manifest 缺會收 `ITMS-91053` |
| **B9** | 每型 90 天句子（v10，zh＋en）逐句驗收；盲測＋人工 5/5＋兩反應測試併入 waiver 延至 TestFlight 補驗（`docs/guide/quotes-v10.md` §5.2）；IG 不列入 | 句子是 widget 的內容來源 |

> B1 商標風險留痕、B2 `app-ads.txt` 驗證已完成（2026-11-25，見 `docs/guide/spec.md` §1）。

## 6. 條件觸發事項

| 觸發條件 | 動作 |
|---|---|
| DAU > 5k | AdMob 加 AppLovin MAX 或 LevelPlay mediation（Phase 2） |
| Cloudflare Workers Free 冷啟動失敗（>10 ms） | 改 Paid $5/月 |
| `en`／`zh-Hant` 完整 | 補 `ja`／`ko` |
| 4.2 被退件 | 補 16 型圖鑑／結果解釋頁 |
| 商業量級需要 | 自售／直客（Phase 3） |

未定案：Mac 版另行決定；中國區首發不開（需工信部備案＋ICP，未排程）。

## 7. 帳號、AdMob 與收款（未完成）

> 已完成項不在本節重複：值與紀錄見 `ids.md` §7，勾選見 `todolist.md` §1–2、§6。

### 7.1 AdMob 設定

> 已完成：`Info.plist` 的 `GADApplicationIdentifier`＋`SKAdNetworkItems`；正式 App／Unit ID 見 `ids.md` §7。

1. 廣告單元先全用測試 ID 驗證，上線前切正式 ID（正式值見 `ids.md` §7）。
2. 設 `MaxAdContentRating = G`，封鎖敏感類別。
3. EEA/UK 用 Google UMP 取同意；美國州別提供 opt-out。
4. 不標「child-directed」（不進 Kids 類別）。
5. 確認小 app 跑完第一次出帳（見 §7.2-3）前，不接主力 app 流量。

### 7.2 收款前必做

> 已完成：AdMob 稅表 `W-8BEN` 已提交，payee 與銀行見 `ids.md` §7。

1. 地址 PIN 驗證：達 AdMob 驗證門檻才觸發，現階段不寄。
2. 首次出帳前驗證：收款人英文名 = 銀行帳戶名、SWIFT／中轉行資料正確。
3. 先讓一個小 app 跑完第一次出帳，確認整條鏈路通了，再接主力 app。

### 7.3 帳號與法務

> 已完成：`Admin`／`Account Holder`、網域＋靜態落地頁、隱私政策頁＋服務條款頁（2 語）、`EU DSA` 已宣告 `non-trader`；值與網址見 `ids.md` §7，勾選見 `todolist.md` §1。

1. `site/privacy.html` 補 Wallet 例外：「加入 Wallet 時暱稱會傳給簽章服務（Cloudflare Worker），不保留」；頁面不寫「不收集」（定案見 `docs/guide/wallet.md` 隱私與 IAP 定版）。
