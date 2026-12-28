# fast mbti — 未完成事項

> 本檔只列未完成／待觸發事項。已定案規格見 `docs/guide/spec.md`，進度勾選見 `todolist.md`，時間軸見 `launch.md`。
> 分工：時間軸與門檻勾選在 `launch.md`，進度與步驟在 `todolist.md`，題庫在 `quiz/quiz_tree.md`，Wallet 定案在 `docs/guide/wallet.md`（待辦在 `add-to-wallet.md`），widget 在 `widget.md`，已定案規格在 `docs/guide/spec.md`，句子庫在 `docs/guide/quotes-v10.md`，憑證與 ID 在 `ids.md`。

## 3. 上架前必做

> 已備待驗證：`PrivacyInfo.xcprivacy`、`ITSAppUsesNonExemptEncryption`、`NSPrivacyTracking` 的 code 已就緒（定案見 `docs/guide/spec.md` §1），待下次 build／Archive 驗證；分級 `13+` 已存（定案見 `docs/guide/spec.md` §1 ASC）。

- `PrivacyInfo.xcprivacy`：含 `UserDefaults` required-reason（App 本體 `CA92.1`；widget 走 App Group 另見 `widget.md`）。
- `ITSAppUsesNonExemptEncryption = NO`（只用 HTTPS）。
- 截圖真機畫面 2 組：6.9"（1320×2868）、6.5"（1242×2688），不必做 6.7"（規格定案見 `docs/guide/spec.md` §1）。

## 5. 送審阻擋條件（定義 B1–B9）

> 勾選框與門檻數字住 `launch.md`；僅列未完成項。

| 編號 | 條件 | 為什麼 |
|---|---|---|
| **B6** | 2 語切換後任一畫面無截斷（`ViewThatFits` 過） | `en` 膨脹 40% 是實際會爆的地方 |
| **B8** | v1 單顆「現在的你」widget 顯示 present 最新型的當日句（未測 fallback）；`small`／`medium` 正常；extension 有自己的 `PrivacyInfo.xcprivacy`（以前／別人眼中的你兩顆延後，見 `docs/guide/widget.md`） | `2.5.18` 零廣告、manifest 缺會收 `ITMS-91053` |

> B1–B5、B7、B9 已完成，定案見 `docs/guide/spec.md` §1（Wallet 見 `docs/guide/wallet.md`，句子見 `docs/guide/quotes-v10.md`）。

## 6. 條件觸發事項

| 觸發條件 | 動作 |
|---|---|
| DAU > 5k | AdMob 加 AppLovin MAX 或 LevelPlay mediation（Phase 2） |
| Cloudflare Workers Free 冷啟動失敗（>10 ms） | 改 Paid $5/月 |
| 4.2 被退件 | 補 16 型圖鑑／結果解釋頁 |
| 商業量級需要 | 自售／直客（Phase 3） |

未定案：Mac 版另行決定；中國區首發不開（需工信部備案＋ICP，未排程）。

## 7. 帳號、AdMob 與收款（未完成）

> 已完成項不在本節重複：值與紀錄見 `ids.md` §7，定案見 `docs/guide/spec.md` §1、§7.3 帳號法務已全數完成（`Admin`／`Account Holder`、網域＋靜態落地頁、隱私政策頁＋服務條款頁 2 語、EU DSA `non-trader`、`/privacy` Wallet/AI 例外條款已部署驗證）。

### 7.1 AdMob 設定

> 已完成定案見 `docs/guide/spec.md` §1（UMP、`MaxAdContentRating=G`、敏感類別封鎖、不標 child-directed、測試 ID 驗證與自動分流）；正式 App／Unit ID 見 `ids.md` §7。

1. 確認小 app 跑完第一次出帳（見 §7.2-2）前，不接主力 app 流量。

### 7.2 收款前必做

> 已完成：AdMob 稅表 `W-8BEN` 已提交，payee 與銀行見 `ids.md` §7；首次出帳前驗證已完成（2026-12-28 後台核對 payee／組織名、國家、稅表，銀行戶名與帳號經本人對銀行 App 確認；定案見 `docs/guide/spec.md` §1）。

1. 地址 PIN 驗證：達 AdMob 驗證門檻才觸發，現階段不寄。
2. 先讓一個小 app 跑完第一次出帳，確認整條鏈路通了，再接主力 app。
