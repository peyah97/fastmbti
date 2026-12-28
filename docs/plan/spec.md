# fast mbti — 未完成事項

> 本檔只列未完成／待觸發事項。已定案規格見 `docs/guide/spec.md`，進度勾選見 `todolist.md`，時間軸見 `launch.md`。
> 分工：時間軸與門檻勾選在 `launch.md`，進度與步驟在 `todolist.md`，題庫在 `quiz/quiz_tree.md`，Wallet 定案在 `docs/guide/wallet.md`（待辦在 `add-to-wallet.md`），widget 在 `widget.md`，已定案規格在 `docs/guide/spec.md`，句子庫在 `docs/guide/quotes-v10.md`，憑證與 ID 在 `ids.md`。

## 3. 上架前必做

> 已備待驗證：`PrivacyInfo.xcprivacy`、`ITSAppUsesNonExemptEncryption`、`NSPrivacyTracking` 的 code 已就緒（見 `todolist.md` §8），待下次 build／Archive 驗證；分級 `13+` 已存（見 `launch.md` §3 B5）。

- `PrivacyInfo.xcprivacy`：含 `UserDefaults` required-reason（App 本體 `CA92.1`；widget 走 App Group 另見 `widget.md`）。
- `ITSAppUsesNonExemptEncryption = NO`（只用 HTTPS）。
- 截圖真機畫面 2 組：6.9"（1320×2868）、6.5"（1242×2688），不必做 6.7"。
- App Preview：選配，v1 不做（2026-12-19 決定；若要做需 15–30 秒 app 實錄）。
- 非個人化廣告：不取 IDFA、不彈 ATT、`NSPrivacyTracking=false`（標籤口徑見 `docs/guide/spec.md` §1）。

## 5. 送審阻擋條件（定義 B1–B9）

> 勾選框與門檻數字住 `launch.md`；僅列未完成項。

| 編號 | 條件 | 為什麼 |
|---|---|---|
| **B6** | 2 語切換後任一畫面無截斷（`ViewThatFits` 過） | `en` 膨脹 40% 是實際會爆的地方 |
| **B8** | v1 單顆「現在的你」widget 顯示 present 最新型的當日句（未測 fallback）；`small`／`medium` 正常；extension 有自己的 `PrivacyInfo.xcprivacy`（以前／別人眼中的你兩顆延後，見 `docs/guide/widget.md`） | `2.5.18` 零廣告、manifest 缺會收 `ITMS-91053` |

> B1 商標風險留痕、B2 `app-ads.txt` 驗證已完成（2026-11-25，見 `docs/guide/spec.md` §1）；B3、B4、B5、B7、B9 已完成（見 `launch.md` §3）。

## 6. 條件觸發事項

| 觸發條件 | 動作 |
|---|---|
| DAU > 5k | AdMob 加 AppLovin MAX 或 LevelPlay mediation（Phase 2） |
| Cloudflare Workers Free 冷啟動失敗（>10 ms） | 改 Paid $5/月 |
| `en`／`zh-Hant` 完整 | 不補 `ja`／`ko`（2026-12-27 定，不再重開）|
| 4.2 被退件 | 補 16 型圖鑑／結果解釋頁 |
| 商業量級需要 | 自售／直客（Phase 3） |

未定案：Mac 版另行決定；中國區首發不開（需工信部備案＋ICP，未排程）。

## 7. 帳號、AdMob 與收款（未完成）

> 已完成項不在本節重複：值與紀錄見 `ids.md` §7，勾選見 `todolist.md` §1–2、§6。

### 7.1 AdMob 設定

> 已完成：`Info.plist` 的 `GADApplicationIdentifier`＋`SKAdNetworkItems`；正式 App／Unit ID 見 `ids.md` §7。

1. 廣告單元已以測試 ID 全數驗證（2026-12-28，見 `todolist.md` §6）；正式 ID 由 Debug／Release 自動分流（正式值見 `ids.md` §7）。
2. `MaxAdContentRating = G`（code 已設定）、敏感類別已全數封鎖（2026-12-28，見 `todolist.md` §6）。
3. Google UMP App 端已接入，AdMob 歐洲與美國州別訊息已發布並以專案 App ID 驗證（`todolist.md` §6，2026-12-28）。
4. 不標「child-directed」（不進 Kids 類別）：code 已確認無 TFCD 設定（2026-12-28）。
5. 確認小 app 跑完第一次出帳（見 §7.2-3）前，不接主力 app 流量。

### 7.2 收款前必做

> 已完成：AdMob 稅表 `W-8BEN` 已提交，payee 與銀行見 `ids.md` §7。

1. 地址 PIN 驗證：達 AdMob 驗證門檻才觸發，現階段不寄。
2. 首次出帳前驗證：收款人英文名 = 銀行帳戶名、SWIFT／中轉行資料正確。
3. 先讓一個小 app 跑完第一次出帳，確認整條鏈路通了，再接主力 app。

### 7.3 帳號與法務

> 已完成：`Admin`／`Account Holder`、網域＋靜態落地頁、隱私政策頁＋服務條款頁（2 語）、`EU DSA` 已宣告 `non-trader`、`site/privacy.html` Wallet/AI 例外條款已補並部署驗證（2026-12-26，live `/privacy` zh/en；定案見 `docs/guide/wallet.md` 隱私與 IAP 定版）；值與網址見 `ids.md` §7，勾選見 `todolist.md` §1。
