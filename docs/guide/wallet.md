# wallet guide：已定案與已驗證事實

> 事實基準：working tree code + 真機驗證（2026-12-18）。未處理事項見 `docs/plan/add-to-wallet.md`；B7 已完成（2026-12-18），定案見本檔與 `docs/guide/spec.md` §1。
> 本檔取代舊 `add-to-wallet.md` §0.5 決策表與 §2–§5 已定案內容；商標例外見 `spec.md` §1。

## 範圍定版（分階段，2026-12-18）

- 第一版：**256 組合**（單型 16 `INTJ` + 雙型 256 `INTJ-ISTP`），主圖已全數轉 PNG 並上傳 CloudKit Production。
- 三型 combo（3840 張，stage3）：**暫定不處理**，後續版本再定；第一版加入三型時回明確文案「此組合的圖卡整理中，請稍後再試。」（`ui.wallet.notReady`），不靜默失敗。
- Wallet 不另收費；免費版 Rewarded 一次解鎖一張卡，解鎖後可存相簿／加入 Wallet；IAP = 去廣告＋報告＋全 16 型。

## 架構定版

- 圖片：CloudKit **public DB**，record type `Artwork`（`artwork`/`artwork2x`/`artwork3x` CKAsset，recordName = combo）+ `Icons`（`shared-icons`，`icon`/`icon2x`/`icon3x`）。**不用 R2**，public DB 只放非個資圖片。
- 簽章端：**Cloudflare Worker 即時簽**（`scripts/worker-sign/`，name `fastmbti-pass-worker`，帳號已寫入 `wrangler.toml` 的 `account_id`）。私鑰／憑證只放 Worker secrets，App 不含私鑰；Worker stateless，簽完不留檔、不寫 log 內文。同 Worker 另提供 `GET /artwork?combo=` 回同 record `artwork3x` PNG 供 App 生成卡預覽/存圖（2026-12-26，生成卡與 Wallet 同圖（單/雙型 combo；三型生成卡 fallback present 單型圖、Wallet 仍 notReady），App 不直查 CloudKit）。
- Worker 讀圖：CloudKit **server-to-server ECDSA P-256 key** 簽 `records/lookup` 請求（`{date}:{base64(sha256(body))}:{subpath}` → DER），拿短效 asset URL 後抓 bytes（網路等待不算 CPU）。
- 簽章流程：收 `{combo, name, generatedAt}` → 驗 combo 格式（1–3 型）→ 組 `pass.json` → SHA-1 `manifest.json` → `@swapnanildhol/passkit-pkcs7-signature` 簽 PKCS#7 → `fflate` ZIP `level:0` → 回 `application/vnd.apple.pkpass`。`serialNumber = FASTMBTI-{combo}` 固定，同 combo 同 serial 重發即覆蓋，不換號。
- 憑證鐵律（2026-12-17 實測教訓）：必須用 Apple 核發的 **Pass Type ID certificate + 對應私鑰 + Apple WWDR G4**。Worker secrets 一度誤放 Bench 自簽憑證，真機直接拒絕所有 pass（檔案開不到）；換真憑證後同一檔案即成功。真憑證來源：`~/.keys/fastmbti-pass/pass.pem`（cert）+ `pass.key` 轉 PKCS#8；WWDR G4 從 Apple PKI 官方頁下載（Keychain 只有 G3/G5/G6）。本機 `wrangler dev` 用 `scripts/worker-sign/.dev.vars`（gitignore、權限 600），須含 `CK_*`＋真憑證三件，來源同上與 `~/.keys/fastmbti-cloudkit/eckey8.pem`（`CK_KEY_ID` 見 `ids.md` §7）；Bench 自簽僅供 `bench.mjs` 計時，不可測 `/sign`（2026-12-23 同步完成並驗證）。
- 成本：Apple $99/年；CloudKit 配額內 $0；Workers 目前 Free $0（冷啟動 CPU 超 10ms 上限風險，失敗再改 Paid $5/月）。

## Pass 內容定版

- 必要欄位：`formatVersion=1`、`passTypeIdentifier=pass.fastmbti.result`、`teamIdentifier`（見 `ids.md` §7）、`serialNumber`、`organizationName=fastmbti`、`description`、`labelColor`/`foregroundColor`/`backgroundColor`（Worker 已寫入：`rgb(146,64,38)`／`rgb(38,40,48)`／`rgb(240,236,228)`）。
- 樣式並存：`posterGeneric`（iOS 27+ 滿版）+ `generic` fallback（iOS 26 以下純文字）。Worker 直接寫兩組 style dictionary，Pass Designer 不在路徑上。
- `posterGeneric`：header = 已測型別以 `·` 連接（單型放 1 型、雙型放 2 型，第一段 = 現在）；primary 3 格 = 名字／TYPE（現在的你）／CTX（`1/3`–`3/3`，分母恆 3、分子已測數）；footer 1 格 `fastmbti`（官方上限 2 但舊版只顯示第一格；iOS 27.2.1 實測亦只顯示第一個）；backFields 5 項 = 免責、聯絡 email、App Store URL、Privacy URL、建立日期（生成當日）。
- `generic` fallback 映射：名字 → `primaryFields`；三型/combo → `secondaryFields`；CTX → `auxiliaryFields`；`backFields` 同上。只認 `generic` 的 iOS ≤26 沒有 fallback 就加不進 Wallet，故此字典為必要項（結構已實作；2026-12-19 使用者決定不再做 iOS 26 實機驗證，接受未驗證風險）。
- 無 QR／條碼／`featuredActions`（2026-11-27 定案）；App Store／Privacy／Contact 只放 backFields 純文字。
- 本地化：`l10n/en.lproj` + `l10n/zh-Hant.lproj` 的 `pass.strings`，**UTF-16LE with BOM**、key-based（`BRAND_LABEL`、`APPSTORE_LABEL`、`PRIVACY_LABEL`、`CREATED_LABEL`、`DISCLAIMER_LABEL`、`DISCLAIMER_TEXT`、`SUPPORT_LABEL`）；`ja`/`ko` 不進 pass。名字／型別值為 literal 不翻譯。前排三欄 label 不走 `pass.strings`，Worker 直接寫字面 `NAME`／`TYPE NOW`／`CTX`（generic 版中欄為 `TYPE`，值是完整組合）。

## 圖片管線定版

- 母檔：`out/stage1/{TYPE}.jpg`（16）+ `out/stage2_matrix/{PAST}/MBTI_{PRESENT}x{PAST}.jpg`（256），Collage 風格、無文字/字母/QR、主體中央、底色紙紋延伸四周。母檔為 JPG 只存本地 `out/`（gitignore），不再上傳任何 JPG 到 Apple；2026-12-19 決定原樣保留（不刪不封存）作重轉來源，CloudKit 已全量 PNG 化並真機驗證通過。
- 轉檔：`scripts/convert_pass_pngquant.py` — 中心裁 4:5 → Lanczos 精確縮放 358×448／716×896／1074×1344 → **pngquant 256 色**（`--quality=80-100 --speed 1`，libimagequant 抖動；Pillow FASTOCTREE 的 Q256 在漸層有斷層，已淘汰）→ `oxipng -o 4 --strip all`（再省 ~19%）。產出 `out/pass_assets_png/{recordName}/artwork*.png` 共 816 檔 + `shared-icons/icon*.png`（38/76/114，源自最終 logo 母檔 `AppIcon-1024.png`，2026-12-19 定版）；全量 318.5MB、每筆 avg 1.17MB。
- 上傳：`scripts/upload-pass-artwork.mjs` 直傳 PNG（不經 sips），原地 update 覆蓋舊資產；`--force` 繞過 skip；`--with-icons` 才傳 icons（預設跳過；換版現有 record 需 `--force`，只傳 icons 用 `--limit 0 --force --with-icons`）。CloudKit 現況：256 筆 artwork + icons 皆真 PNG（2026-12-17 全量完成，`INTP-ESTP` 一筆網路失敗已單獨重試成功）；`shared-icons` 已於 2026-12-19 換為最終 logo 並驗證 Production Worker 簽章內嵌一致。
- 圖版定版（C 案，2026-12-18 真機確認）：原圖全屏不裁不縮、不壓變形、無模糊填補；底部 primary fields 面板為系統半透明毛玻璃材質，雙腳在其後方半透可見。已試並淘汰：等比縮小+模糊底（非全屏）、垂直壓扁（變形）、裁切特寫（完整人偶不見）。
- icon 三尺寸皆 38×38／76×76／114×114 PNG。最終 logo 2026-12-19 定版（B 案：抱閃電紙偶、奶油底 `#F0ECE4` 滿版、已去 `?!`，母檔 = `FastMBTI/App/FastMBTI/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`）：AppIcon 13 檔已覆蓋、`shared-icons` 已上傳 Production。pass 卡面 logo 用寬版 lockup `primaryLogo`（126×30）/`logo`（160×50）三尺寸，只含 doll（透明底、圖內左上角對齊，卡面與右上 header 型別字同列），不含 `fastmbti` 字；CloudKit `Icons` schema 無 logo 欄位且 API 不可擴充（`Field primaryLogo not found in Icons`），lockup 改內嵌 Worker bundle（`scripts/worker-sign/src/lockups.js`，`scripts/make_lockups.py` 生成）於簽章時加入 pkpass。footer 文字品牌維持 `fastmbti`（欄位文字，非 logo 圖）。

## App 流程定版

- 入口：結果頁生成（Rewarded 解鎖，連續失敗 grace unlock）→ 卡片頁 `PKAddPassButton` → 名字 sheet（可略過，空名字允許；20 字上限、Worker 截 50 字）。
- 呼叫：`WalletService` POST Worker `/sign`（Worker 代抓 CloudKit 圖，非 App 直抓）→ `PKPass(data:)` → `PKAddPassesViewController` 系統畫面由使用者主動加入；加入完成不會自動跳 Wallet（Apple 系統行為，無公開 API 可強制跳轉）。
- combo 組成：`walletCombo()` 依 present→past→social 順序只取已完成脈絡，第一段必為現在（TYPE 永遠有值）。
- 錯誤文案（定義於 `Localizable.xcstrings`）：離線 `ui.wallet.networkError`「網路連線失敗，請檢查網路後再試。」；圖卡未備 `ui.wallet.notReady`「此組合的圖卡整理中，請稍後再試。」；其他失敗 `ui.wallet.failed`「加入錢包失敗，請稍後再試。」。皆彈窗呈現，不靜默。
- Entitlements：`com.apple.developer.pass-type-identifiers = $(AppIdentifierPrefix)pass.fastmbti.result` + iCloud container `iCloud.app.fastmbti.ios` / CloudKit service。不取 IDFA、不彈 ATT。

## 隱私與 IAP 定版

- 加入 Wallet 時玩家名字傳到 Worker 用於簽章（User Content）；Worker 不保留、不存 pass 本體。App Privacy 須如實勾 User Content，不能寫「資料不離機」。
- `PrivacyInfo.xcprivacy` 已宣告 `OtherUserContent`（not linked/not tracking）+ UserDefaults `CA92.1`（2026-12-23 補入並 lint 通過，下次 build 帶入）；ASC App Privacy 標籤已於 2026-12-23 發布（Device ID／Advertising Data／Diagnostics／Other User Content，皆 Not Linked、Not Tracking，見 `docs/guide/spec.md` §1），Review Notes 待送審前補（見 `add-to-wallet.md`）。
- 結果型別與配方只存本機；**不做 CloudKit private DB 配方還原**（2026-12-19 決定）：刪 App 後本機資料一併消失，需重測，與 `spec.md` 資料列一致。未來版本如需再議。

## 驗證紀錄（2026-12-17/18）

- Worker `/sign` 單型/雙型實測 200，解壓後 artwork bytes 與本地 PNG 逐檔一致、manifest hash 全對；簽章內嵌 Pass Type ID + WWDR G4 憑證鏈正確。
- 真機（iPhone 15 Pro, iOS 27.2.1）：Safari 下載 `.pkpass` 加入通過；App 內 `PKAddPassesViewController` 流程加入通過（同 serial 換卡生效）。
- 2026-12-19 logo 定版：B 案母檔 1024×1024 RGB 無 alpha（母檔銳度驗證後微銳化）；`AppIcon.appiconset` 13 檔已覆蓋；pass icons 38/76/114 以同管線 pngquant+oxipng 產出，`--limit 0 --force --with-icons` 只換 `shared-icons` 1 筆（artwork 未動）；Production Worker `/sign` INTJ 實測 HTTP 200 含 `signature`，pass 內 3 icon SHA-1 與本機一致、manifest 全對。
- 2026-12-19 Wallet 卡面 logo＋App 圖卡 logo：lockup 改 doll-only（透明底、去 `fastmbti` 字）內嵌 Worker 部署（Version `3e56299b`），Production `/sign` 驗證 lockup hash 全一致；iOS 27 真機 poster 卡面見 doll 於左上角、與右上型別字對齊（使用者確認）。同日 App 內生成圖卡（`CardRenderer.render`）加右下角 `Logo` tile，真機確認可見。
- 2026-12-19 前排 label 定版：poster 三欄 label 改字面 `NAME`／`TYPE NOW`／`CTX`（不用 `*_LABEL` key），Worker 部署 `b27d15d8`，真機確認；右上 header（完整組合）與底部 `TYPE NOW`（第一型）並存，不砍。
- 2026-12-23 本機 `.dev.vars` 同步 Production 真憑證後，`wrangler dev --local` `/sign` 單型 `INTJ` 與雙型 `INTJ-ISTP` 實測 HTTP 200，manifest 15/15 hash 全對，artwork bytes 與本地 PNG 一致，內嵌 Pass Type ID + WWDR G4 鏈正確。
- 飛航模式離線加入：彈窗文案與定義一致。
- 未驗：三型（stage3 暫定）。雙型 App 內加入：2026-12-23 使用者真機驗證通過（加入/換卡無問題）。`generic` fallback 依 2026-12-19 決定不再驗證（結構已實作，接受風險）。
- B3/IAP 沙盒實測（2026-12-19）：ASC 商品 `com.fastmbti.remove_ads` 建立（CREATED，隨版本送審）；Xcode 直測（scheme 暫移除本機 `.storekit` 引用，測後已還原）沙盒購買成功；刪 App→重裝啟動即自動同步權益（不需手動 Restore，Restore 按鈕保留供手動同步與 3.1.1 合規）；AI 報告生成通。過程修正：Worker 交易驗證先查正式端點遇 401 中斷、未試沙盒端點（`apple api http 401`）→ 改沙盒優先＋401 續試並部署；`ALLOW_SANDBOX_IAP` 測後已關閉並重新部署（正式拒絕沙盒交易）。另修 `transactionId` 快照競態：表單改為生成時即時讀取 `store.transactionId`。

## 16 型對照表

| 型別 | 功能碼 | 編號 |
|---|---|---|
| `INTJ` | NI-TE | 0428 |
| `ISTP` | TI-SE | 0429 |
| `INTP` | TI-NE | 0430 |
| `INFJ` | NI-FE | 0431 |
| `INFP` | FI-NE | 0432 |
| `ENTP` | NE-TI | 0433 |
| `ENFP` | NE-FI | 0434 |
| `ENTJ` | TE-NI | 0435 |
| `ESTP` | SE-TI | 0436 |
| `ESFP` | SE-FI | 0437 |
| `ISFP` | FI-SE | 0438 |
| `ESTJ` | TE-SI | 0439 |
| `ISTJ` | SI-TE | 0440 |
| `ENFJ` | FE-NI | 0441 |
| `ESFJ` | FE-SI | 0442 |
| `ISFJ` | SI-FE | 0443 |

## 工具清單

- `scripts/convert_pass_pngquant.py`：JPG 母檔 → pngquant PNG（定版管線；`convert_pass_q128.py` 為已淘汰的 Pillow 版，產出已刪）。
- `scripts/upload-pass-artwork.mjs`：PNG 直傳 CloudKit（`--force` / `--only` / `--with-icons` / `--dry-run`）。
- `scripts/worker-sign/`：Worker 本體 + `bench.mjs`（CPU 量測，自簽憑證只能計時、不可上線簽章）。
- `scripts/make_pass_assets.py`、`scripts/build_passes.py`：舊離線工具，僅供本機結構檢查，不在正式路徑。
