# fast mbti — Add to Wallet 設計與待辦

> 2026-11-20；2026-11-25 更新：移除 IG 分享，Wallet 不另收費，免費版 rewarded 解鎖後加入。前提：把「結果卡」存成 **Apple Wallet pass（PKPass）**，讓使用者日後能從 Wallet 掏出來看，而不是單純存相簿。
>
> **2026-11-26 重大改案（覆蓋以下舊決策）**：第一階段改做 **4096 組合**（三脈絡 16³）＋**玩家名字個人化**；不再預簽固定 16 張、不再離線可加。改為 **CloudKit public DB 存圖片 + Cloudflare Worker 即時簽章 + App 按需下載**，**不用 R2**、一定要網路（確保廣告曝光）。私鑰放 Worker secrets，不進 App、不進 repo。以下章節凡與此衝突者，以本段與 §0.5 新決策為準。
>
> **本檔唯一職責：Wallet pass 設計與實作。** 題庫／定位／結果規格以 `docs/guide/spec.md` §0.5 與 `quiz/quiz_tree.md` 為準；生成卡尺寸見 `docs/guide/spec.md` §0.5、IAP 定價見 `docs/guide/spec.md` §1、ID 與憑證見 `ids.md` §7，本檔不重複；勾選框見 `todolist.md`。
>
> 一句話結論：**能做，但 Wallet pass 一定要「簽章」，私鑰不能進 App → 必然要有簽章端。2026-11-26 起選 CloudKit 存圖 + Cloudflare Worker 即時簽；代價是一定要網路、名字上雲、隐私宣告要改，但 R2 $0、創作者雲端成本可控。**
>
> **現行決策：** 見 §0.5 決策表；本檔其餘章節只引用，不再重述。
> 技術依據：WWDC26 session 209「What's new in Wallet」、`Creating a Poster Generic Pass`、Pass Designer／Pass Builder 文件。16 型對應表（功能碼／編號）見 §3.5；**4096 張 4:5 卡片圖待產出**。2026-11-27 最終版：無 QR／無條碼、無 BEST MATCH、無 Featured Action。

---

## 0. 結論（先看這五條）

1. **最大決策不是 UI，是「簽章端在哪」。** Pass 必須用 `Pass Type ID` 憑證做 CMS 簽章，私鑰不能進 App → 改成 **Cloudflare Worker 即時簽**（私鑰放 Worker secrets）；App 只拿到簽好的 `.pkpass`。
2. **Wallet pass 不是生成卡搬家。** iOS 27 起可用 `posterGeneric` 做滿版背景，但欄位仍受限（無 `auxiliaryFields`、只有 1 個 `footerField`），且要並存 `generic` fallback 給 iOS 26 以下；塞不下一張完整生成卡。
3. **第一階段是 4096 組合，不是 16 張。** 三脈絡各 16 型 → `16³ = 4096` 種 combo；每種在 CloudKit public DB 存一張 4:5 主圖（CKAsset），App 依 combo 抓圖。
4. **一定要網路。** 加入流程改成「看 Rewarded 廣告 → App 抓 CloudKit 圖片 → POST Worker（`combo + name + generatedAt`）→ 拿 `.pkpass` → `PKAddPassesViewController`」；離線不能加，這是刻意選擇，用來確保廣告曝光。
5. **個人化與成本控制。** pass 可含玩家名字；Worker stateless（簽完不留檔），跨機還原只存「配方」在 CloudKit **private DB**（吃使用者自己的 iCloud）。**不用 R2**；Cloudflare 只花 Worker 請求／CPU，R2 成本 $0。

---

## 0.5 決策表（已定案）

| # | 決策 | 決定 |
|---|---|---|
| 1 | 到底做不做 | **做**（用途見 §1） |
| 2 | 簽章端在哪 | **Cloudflare Worker 即時簽**：私鑰／憑證放 Worker secrets，App 不含私鑰；build 機只做大圖上傳與憑證轉換，不再預簽固定 pass |
| 3 | Pass 數量與來源 | **4096 組合**（三脈絡 16³）；主圖存 **CloudKit public DB** CKAsset（recordName = combo），共用 icon 存 `shared-icons`；**不用 R2** |
| 4 | Pass 類型 | **`posterGeneric`＋`generic` fallback**（iOS 27／iOS 26 以下）；欄位由 Worker 直接寫 `pass.json`；Pass Designer 不在路徑上 |
| 5 | 個人化與欄位 | pass 含玩家名字；header 放三型（單型放單型）；primary 3 格 = 名字／TYPE（現在脈絡）／CTX（`1/3`–`3/3`）；footer 1 格 `fastmbti`；Worker 收 `combo + name + generatedAt` |
| 6 | 條碼 | **無 QR／無條碼**（2026-11-27 定案）；App Store／Privacy／Contact 改放 backFields |
| 7 | 更新／撤銷 | 同 `passTypeIdentifier` + **同 serial** 重發即可覆蓋；首版不做 `webServiceURL`／APNs |
| 8 | 網路 | **一定要網路**：Rewarded → CloudKit 抓圖 → Worker 簽章 → 加 Wallet；離線不可加 |
| 9 | 跟 IAP 的關係 | Wallet 不另收費；免費版看一次 Rewarded 解鎖生成／加入；IAP 去廣告＋報告＋全型解鎖 |
| 10 | 本地化 | `en`／`zh-Hant` 兩語 `pass.strings`（UTF-16、key-based）；`ja`／`ko` 不進 pass |
| 11 | 隱私定位 | **名字會傳到 Worker 用於簽章**（User Content）；Worker 不保留。跨機還原只把配方放 CloudKit **private DB**（使用者自己的 iCloud）。**不能再寫「資料不離機」** |
| 12 | 成本 | Apple $99/年；CloudKit $0（配額內）；Cloudflare Workers **暫用 Free $0**（冷啟動實測 13.77 ms 超 10 ms，失敗再改 Paid $5/月）；**R2 $0** |
| 13 | 生成卡尺寸 | 沿用 `docs/guide/spec.md` §0.5 的 `4:5`；4096 張主圖為母檔；不做 IG 分享 |
| 14 | 品牌字 | `organizationName` 與 footer 都用 **`fastmbti`**（不含空格）；`Fast Type` 只是送審備案名。已知含 `MBTI` 商標字，使用者知情接受，見 §8 例外 |

---

## 1. 為什麼做

Wallet pass 的價值來自「**反覆被掏出來用**」：登機、付款、會員、票券。結果卡是「看一次就存著」的東西；2026-11-27 起不放 QR，改在背面放 App Store／Privacy／Contact 與建立日期，正面用三型＋名字辨識。審查說明要寫清楚用途，不能再靠 QR 回訪當理由。

成本：`Pass Type ID` + 憑證免費（Apple Developer 已有）；CloudKit 在配額內 $0；Cloudflare Workers **暫用 Free $0**（冷啟動 13.77 ms 超 10 ms，失敗再改 Paid $5/月）；**R2 不用、$0**。總風險不是月費，而是「名字上雲」的隱私宣告與 Worker 的 CPU 邊界。

---

## 2. 簽章端：Cloudflare Worker 即時簽（決策 2、8、11、12）

### 為什麼不能全裝置端

1. Pass 是 `pass.json` + 圖片 + `manifest.json`（各檔 SHA-1）+ `signature`（CMS detached signature）。
2. 簽章要用 `Pass Type ID Certificate` 的**私鑰**。私鑰放進 App bundle → 可被抽出、濫用，Apple 明確不允許。
3. 因此：**產 pass 與簽章必須在 App 外完成。** 但 App 外不代表一定要自建 VM；Cloudflare Worker + WebCrypto 可以產生和 `openssl smime -sign` byte-identical 的 detached PKCS#7。

### 現行做法（2026-11-26 改案）

- **圖片**：4096 個 combo 的 4:5 主圖上傳 CloudKit **public DB** CKAsset（recordName = combo），共用 icon 存 `shared-icons`。只放非個資圖片，World 可讀可接受。
- **讀取**：Worker 用 CloudKit **server-to-server ECDSA key** 簽請求（ECDSA P-256，`{date}:{base64(sha256(body))}:{subpath}` → DER 簽章 → headers），查 `records/lookup` 拿短效 asset URL 再抓 bytes；**CloudKit fetch 不算 Worker CPU**。
- **簽章**：Worker 收 `{combo, name}` → 組 `pass.json` → SHA-1 manifest → `@swapnanildhol/passkit-pkcs7-signature` 簽 PKCS#7 → `fflate` ZIP `level:0` → 回 `application/vnd.apple.pkpass`。私鑰／憑證只在 Worker secrets，簽完不留檔。
- **App**：Rewarded 解鎖後才走加入流程；`PKPass(data:)` → `PKAddPassesViewController`。
- **不用 R2**：Cloudflare 不存任何檔；個人化 pass 不進 public DB。
- **優點**：可個人化、按需下載、廣告曝光可控、創作者雲端成本 $0。
- **缺點**：一定要網路；名字傳到 Worker（隱私宣告要改）；冷啟動 CPU 10 ms 踩 Free 上限；4096 筆 CloudKit records 要先上傳。

> 服務端只做「簽章與交付」，不是 pass server；首版不做 `webServiceURL`／APNs 更新。私鑰仍須是 Apple 核發的 Pass Type ID certificate，不能自簽。

---

## 3. Pass 內容與版型（決策 3、4、5、8）

### `pass.json` 必要欄位

```
formatVersion      = 1
passTypeIdentifier = pass.fastmbti.result   // 與憑證一致
teamIdentifier     = <Team ID>
serialNumber       = 每個 combo 固定值（4096 個）；同內容修訂沿用同一個才會覆蓋舊 pass
organizationName   = fastmbti   // 2026-11-27 改回；Fast Type 只是備案名，商標風險知情接受
description        = 結果卡（兩語）
labelColor / foregroundColor / backgroundColor
posterGeneric      = { headerFields, primaryFields, footerFields, backFields }  // iOS 27+
generic            = { ... }   // iOS 26 以下 fallback，純文字欄位
// 無 barcode／barcodes；無 featuredActions
```

> `scripts/worker-sign/src/index.js` 直接寫出 `posterGeneric` 與 `generic` 兩組 style dictionary；iOS 27 讀 `posterGeneric`，iOS 26 以下讀 `generic`。Pass Designer 不在路徑上。本地化 key：`CTX_LABEL`、`BRAND_LABEL`、`APPSTORE_LABEL`、`PRIVACY_LABEL`、`CREATED_LABEL`、`DISCLAIMER_LABEL`、`DISCLAIMER_TEXT`、`SUPPORT_LABEL`，由 UTF-16 `pass.strings` 處理；名字／三型／TYPE／CTX 值為 literal。無 BEST_MATCH、無 barcode。

### 樣式（決策 3）

- `posterGeneric`：iOS 27+；滿版背景、primary logo、header／primary／footer；**無 auxiliaryFields、無 QR、無 Featured Action**。
- `generic`：iOS 26 以下 fallback；與 `posterGeneric` 並存同一 pass，欄位要另外映射。
- `footerFields` 官方上限 2，但 iOS 27.2.1 實測**只顯示第一個**，因此只用 1 格（`fastmbti`）。

### 欄位配置（決策 4）

| 區塊 | 放什麼 |
|---|---|
| `headerFields`（右上） | 已測型別：三型 `INTJ·ISTP·INTP`；單型只放該型；雙型放兩型。不用 `NO. 0428 · NI-TE` |
| `primaryFields`（3 格） | ① 玩家名字 ② TYPE = **現在的你**的型 ③ CTX = `1/3`／`2/3`／`3/3` |
| `footerFields`（1 格） | `fastmbti`（BRAND）；商標風險知情接受，見 §8 |
| `backFields` | 免責、Contact email、App Store URL、Privacy URL、建立日期（**使用者生成當日**）；聯絡資訊不可移除 |
| `generic` fallback | 名字進 `primaryFields`；三型／combo 進 `secondaryFields`；CTX 進 `auxiliaryFields`；`backFields` 同上 |

> `posterGeneric` 本身沒有 Secondary／Auxiliary；Back Fields 必須保留以符合 Apple 聯絡資訊要求。

生成卡（4:5）**不要整張塞進去**；Wallet 的 4096 張 `4:5` 主圖是母檔，生成卡沿用，Wallet 另出 @1x／@2x／@3x 與 `logo`／`icon`；`generic` fallback 為純文字，不另做 strip。

### 無條碼（決策 6 — 2026-11-27 定案）

- pass 不含 `barcode`／`barcodes`，也不含 `featuredActions`；Wallet 正面不出現 QR 或任何條碼。
- App Store URL、Privacy URL、Contact email 改放 `backFields`（純文字值；Wallet 可能用 data detector 變成可點）。
- 主圖仍**不畫 QR、不留空白區**：拼貼圖主體收在中間 65–70%，避免被裁切或欄位遮擋。
- 審查說明不能再寫「QR 回訪」；改用三脈絡／2–3 脈絡報告／widget／2 語／裝置端生成當差異點，並說明背面連結用途。
- `APP_ID` 仍見 `ids.md` §7，只用於 backFields 的 App Store 連結，不是 QR。

### 圖片與本地化（決策 8）

2026-11-21 查證（Apple Pass Design / PassKit Package Format + WWDC26 session 209）：

| slot | @1x | @2x | @3x | 比例 |
|---|---|---|---|---|
| `artwork`（`posterGeneric` 滿版） | 358×448 pt | 716×896 | 1074×1344 | 4:5，16 型各一張 |
| `primaryLogo`（`posterGeneric`） | 30–126×30 pt | 252×60 | 378×90 | — |
| `icon` | 38×38 | 76×76 | 114×114 | 1:1 |
| `logo` | 160×50 | 320×100 | 480×150 | 3.2:1 |
| `thumbnail`（選配） | 90×90 | 180×180 | 270×270 | 2:3–3:2 |

> `icon` 舊文件寫 29×29／58×58／87×87；現行 Pass Designer 文件與 Pass Builder `PassPackage` 都要求 38×38／76×76／114×114，工具預設 38。尺寸不合 Wallet 只給通用錯誤，仍要真機驗證。 Pass Builder `PassPackage` 的 image descriptor 同時是 `artwork` 358×448、`primaryLogo` ≤126×30、`logo` ≤160×50、`thumbnail` 90×90、`strip` 375×144，與上表一致。

- **一分設計、多種產出**：4096 張主圖以 `1080×1350` 製作；Wallet `artwork` 由主圖縮成 @3x `1074×1344`、@2x `716×896`、@1x `358×448`；生成卡直接用 `1080×1350`。另做 480×150 `logo` lockup 與 114×114 `icon`。`generic` fallback 為純文字（Apple 官方 WWDC26 範例），不另做 strip／橫條圖。
- **風格已定案：Collage（拼貼風）**，16 型共用同一套視覺語言、只換 motif；拼貼元素不得含文字／字母／QR，主體必須集中在中間 65–70%，**底色紙紋則乾淨延伸到四周** — Wallet 裁左右或 App 加框只會切到邊緣底色，主體保持完整。主圖不畫 QR、不留空格；pass 本身也無條碼，見本節「無條碼」。
- 文字與編號區要保留乾淨對比度；主視覺集中在**中間 65–70%**，底色紙紋延伸到四周（不得把紙張／膠帶／碎圖塞到邊緣），避免被 `headerFields`／`primaryFields` 遮住或被 Wallet poster 裁掉。
- 生成卡：`4:5 = 1080×1350`（存相簿，不做系統分享／IG），由 App 端 `ImageRenderer` 用同一批 4096 張主圖本地合成，無後端。無貼文／Threads 專用尺寸。
- 4:5 圖無官方 UI 安全區；10% title-safe（上下 135px、左右 108px）是外框上限，**主體關鍵元素（4 字母／句子／logo）必須收在中間 65–70%**，因為 Wallet poster 會裁左右；底色可延伸滿版；不預留 QR 空間。
- **生圖工具若只能選 3:4**：先產 3:4（建議 ≥1536×2048），再裁成 4:5 `1080×1350`（1536×2048 → 裁 1536×1920 → 縮到 1080×1350；或以寬 1080 計，上下共裁約 90px／各 45px）。主體集中在中間 65–70%，所以只裁到底色，不會切到主體。
- 一律 PNG、依 Apple 規範處理 alpha、提供 @2x/@3x。
- 2 語：放 `l10n/en.lproj`、`zh-Hant.lproj` 的 `pass.strings`，`pass.json` 的 `label`/`description` 走本地化 key；`ja`/`ko` 先不進 pass，App catalog 也先移除。
- pass 上無浮水印——跟 `docs/guide/spec.md` §0.5 一致（所有人無浮水印 + 高清）。

### 3.1 主圖轉 PNG 工具（`scripts/make_pass_assets.py`）

- 用途：把生圖工具（flow.google.com 預設 JPG `896×1200`，3:4）轉成 Pass Designer／`.pkpass` 需要的 PNG，一次產出 @1x／@2x／@3x，並另產 `1080×1350` 生成卡母檔。
- 指令：
  - `python3 scripts/make_pass_assets.py ~/Downloads/intj.jpg -o out/pass_assets/intj`
  - 批次：`python3 scripts/make_pass_assets.py ~/Downloads/flow/*.jpg -o out/pass_assets`
  - 共用品牌資產：`python3 scripts/make_pass_assets.py artwork.jpg --logo logo.png --icon icon.png --primary-logo primary.png -o out/pass_assets`
- 行為：先做 EXIF 校正，依 `358:448` 居中裁切（`896×1200` → `896×1121`），Lanczos 縮放到 `358×448`／`716×896`／`1074×1344`；logo／icon 用透明補白不裁切。輸出 `artwork.png`（@1x 無後綴）／`artwork@2x.png`／`artwork@3x.png`、`<name>-card.png`、`manifest.json`（含來源尺寸、裁切框、警告）。首次執行自動建 `scripts/.venv` 裝 Pillow。
- 限制：`896` 寬的來源做 @3x（`1074` 寬）會放大，工具會警告；正式主圖建議 ≥`1536×2048`（或至少 ≥`1074×1344`）。主圖不畫 QR，見本節「無條碼」。

### 3.2 Pass bundle 產生工具（`scripts/build_passes.py`）— 僅供離線測試

- **正式流程已改走 §3.3 Worker；本工具只拿來本機驗證 `pass.json`／l10n／manifest 結構，且只產生 16 型測試檔。**
- 用途：讀 `out/pass_assets/<TYPE>/artwork*.png` 與共用 icon／logo，程式產生 16 份未簽 `.pass`（`pass.json`＋`manifest.json`＋`l10n/en|zh-Hant.lproj/pass.strings`），不開 Pass Designer、不讀私鑰。
- 指令：`python3 scripts/build_passes.py --assets out/pass_assets --out out/passes`；單型 `--only INTJ`；簽章 `BUILDPASS_PASS_CERTIFICATE_PASSWORD=<pwd> python3 scripts/build_passes.py --sign --p12 ~/.keys/fastmbti-pass/fastmbti-pass.p12 --wwdr /path/to/AppleWWDRCA.cer`（需先裝 Apple Pass Builder 的 `buildpass`）。
- Pass Builder 查證：`PassStyle.posterGeneric`、`featuredActions`、`semantics`、`preferredStyleSchemes`、`barcodes`（含 Code39／Codabar／EAN13／I2of5）、`upcomingPassInformation` 都有；但套件是 early preview，`PassValidator` 只檢查 icon @2x／@3x，沒有 poster 專屬檢查，仍要實機加入驗證。

### 3.3 CloudKit + Worker 簽章工具（`scripts/worker-sign/`）

- 用途：Worker 直接讀 CloudKit public DB 的 CKAsset（server-to-server ECDSA key），組 `pass.json`、算 manifest、簽 PKCS#7、回傳 `.pkpass`。**不用 R2**。
- 端點：`GET /bench`（合成 1.7 MB 素材＋自簽憑證，只量 CPU）；`POST /sign`，body `{ "combo": "INTJ-ISTP-INTP", "name": "Pey", "generatedAt": "2026-11-27" }`。Worker 組 header（三型）、primary（name／TYPE=現在／CTX）、footer（fastmbti）、backFields（免責／contact／App Store／Privacy／建立日期），無 QR／featuredActions。
- 實測（2026-11-26/27）：Node bench 冷 13.09 ms／暖機平均 6.62 ms；`wrangler dev --local` 冷 **13.77 ms**、暖機 **5–6 ms**（manifest ≈1、sign ≈1–3、zip ≈4–6）。**目前暫用 Workers Free**，10 ms 上限會讓冷啟動失敗；失敗時改 Paid $5/月。ZIP 必須 `level:0`（deflate 會到 44 ms）。
- 設定與 secrets 見 `scripts/worker-sign/README.md`：CloudKit container／Key ID／EC private key、signer cert/key PEM、WWDR PEM；本機 `.dev.vars` 與 `node_modules/` 已 gitignore。
- 限制：`/bench` 是自簽憑證，只能計時，Wallet 會拒絕；真 `/sign` 要用 Apple 核發憑證並實機驗證。

### 3.4 CloudKit container 怎麼拿到（不需審核）

- 前提：已有付費 Apple Developer Program（$99/年，你已有）；免費帳號不能用 CloudKit。
- 做法：Xcode → Target → Signing & Capabilities → **+ iCloud** → 勾 **CloudKit** → container 選 **+** 建立 `iCloud.app.fastmbti.ios`（或用 Developer Portal → Identifiers → iCloud Containers 注册）。Xcode 會同時把 container 指派給 App ID。
- 時程：**立即生效，不用送審、不用等審批**；production schema 在 CloudKit Console → Schema 從 development promote，也立即生效（上線後只能加欄位，不能刪 record type）。
- Worker 讀 public DB 用 server-to-server key：本機 `openssl ecparam -name prime256v1 -genkey -out eckey.pem` → `openssl ec -pubout` 貼到 Console → API Access → Server-to-Server Keys，立即拿到 **Key ID**；私鑰轉 PKCS#8 存 Worker secret。`1 PB` 是 public 配額上限，不需另外申請。

### 3.5 16 型對應表（Wallet 用，2026-11-21）

> 功能碼為主導／輔助認知功能（Jung／Myers-Briggs type dynamics，非科學量測）；編號 0428–0443 為暫定流水號。BEST MATCH 已移除，不再配對。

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

- Header 文字 = 已測型別：三型 `INTJ·ISTP·INTP`（單型放單型、雙型放兩型）；serial 仍在 `pass.json` 上層但不顯示。
- TYPE = **現在的你**的型；CTX = `1/3`／`2/3`／`3/3`（測試順序固定：現在 → 以前 → 別人眼中，第一張必有 TYPE）。
- 4096 張 4:5 卡片圖（`artwork.png` 358×448pt、@2x 716×896、@3x 1074×1344）依 combo 命名（`type1-type2-type3`，連字號）；Header 用 «·» 分隔。`primaryLogo.png` 30–126×30pt；`logoText` 不要放。

---

## 4. App 端整合

1. 目標加 `PassKit`／`CloudKit` framework；App ID 啟用 `Pass Type IDs` + iCloud（CloudKit container），`FastMBTI.entitlements` 加 `com.apple.developer.pass-type-identifiers` = `pass.fastmbti.result` 與 iCloud container ID。
2. 流程：Rewarded 解鎖 → App 用 CloudKit 抓 combo 對應的 4:5 主圖 → `POST /sign`（`combo + name + generatedAt`）→ 拿回 `.pkpass` Data → `PKPass(data:)`。
3. 用 `PKAddPassesViewController` 呈現系統加入畫面；可用 `PKAddPassButton` 當 CTA。
4. 流程插入點：`ResultView → GenerateView → Save／Add to Wallet`；不經 `ShareView`，也不做 IG 分享。**加入一定要網路**，離線要給明確錯誤文案。
5. 失敗路徑：Rewarded 未完成、CloudKit 抓不到、Worker 5xx、無網路、`PKPass` 初始化失敗、使用者取消 — 都要有文案，不能靜默。
6. 跨機還原：配方（`combo + name + generatedAt + version`）放 CloudKit **private DB**，App 啟動時可选择抓回；不使用 public DB 存個資。
7. 不取 IDFA、不彈 ATT — 維持 `spec.md` §3 的 `5.1.1(iv)` 路線；PassKit／CloudKit 本身不改變這點。

---

## 5. 更新、IAP、隱私（決策 7、9、11）

### 更新／撤銷（決策 7）
- **同 serial 重發即覆蓋**：內容改了就重新跑 Worker 簽一份（`passTypeIdentifier` + `serialNumber` 不變），App 引導使用者重新加入；舊 pass 會被 Wallet 替換。
- 首版**不做** `webServiceURL`／APNs push；若要「靜默更新」才需要 pass server + APNs，是另一個專案。
- 名字改了＝內容改了；沿用 serial 才覆蓋，換 serial 會並存多張。

### 跟 IAP 的關係（決策 7）
- Wallet 不另收費；免費版看一次 Rewarded 解鎖該型生成，解鎖後可存圖／加入 Wallet；IAP 去廣告＋報告＋全 16 型。
- 理由：IAP 賣點是「去廣告＋性格對照報告＋全型解鎖」；Wallet 是結果輸出，不再多一層付費牆。所有人無浮水印、高清。
- 不要把「加入 Wallet」單獨做成 IAP，會讓 4.2 更難解釋。

### 隱私（決策 11）
- **名字會從 App 傳到 Cloudflare Worker** 用於簽章 → App Privacy 要如實勾 **User Content**；不能再寫「資料不離機」。
- Worker **stateless**：不存 pass、不存名字、不寫 log 內文；只保留短暫請求。
- 跨機還原配方放 CloudKit **private DB**（使用者自己的 iCloud，不是 App public 1 PB，也不是 R2）；删 App 不等於删雲端資料，要提供清理。
- 結果型別仍只存本機（`contextResults`／App Group `quoteTypeID.*`）；public DB 只放非個資圖片。
- Pass 本身進 Wallet（不在 App 沙盒），`PrivacyInfo.xcprivacy` / 隱私標籤依 Actual 行為填。

---

## 6. 上架審查（決策 10）

| 條號 | 風險 | 對策 |
|---|---|---|
| **4.2 / 4.3** | 結果卡進 Wallet 被視為低價值／模板 | 審查備註寫差異點（三脈絡、2/3 脈絡報告、三個 widget、2 語、裝置端生成）；無 QR，改寫背面 App Store／Privacy 連結用途 |
| **5.1.1** | 隱私標籤與實際資料流不符 | 名字會傳到 Worker（User Content），不能再寫「資料不離機」；Worker 不保留，private DB 只存配方 |
| **5.1.1(iv)** | ATT / IDFA 不一致 | 維持不取 IDFA、不彈 ATT |
| 商標 | `organizationName`／footer 用 `fastmbti` 含 `MBTI` 字樣 | **2026-11-27 例外：使用者知情接受保留**；其餘文案仍不出現商標，只寫「玩梗用」／entertainment only；`Fast Type` 為送審備案名 |
| 的智慧財產 | 生成卡／Logo 版權 | 用自家生成素材，不放平台 logo |

- 審查備註（Review Notes）要主動寫：什麼是 Wallet pass、怎麼取得、背面 App Store／Privacy 連結用途、為什麼不是票券卻放 Wallet。
- 文案紅線沿用 `docs/guide/spec.md` §2：不寫「精準／科學／準確率 X%」，加 `entertainment only`。

---

## 7. 與現有鎖定規格的衝突對照

| 現有規格 | 衝突點 | 化解 |
|---|---|---|
| 零伺服器／固定成本 ~$111/年 | 個人化 pass 要即時簽章 | 改為 Cloudflare Worker（Free $0，CPU 踩線建議 Paid $5/月）；build 機只上傳圖片；**零 R2** |
| 全裝置端、只存本機型別（`todolist.md`） | 名字要傳到 Worker | 改為 User Content 上雲；Worker 不留檔；private DB 存配方。需改隱私標籤 |
| 生成卡 `4:5` `ImageRenderer`（決策 13） | Wallet 版型不同 | 沿用 4096 張 4:5 主圖，欄位另外映射（見 §3） |
| 2 語同版／無浮水印（§0.5） | pass 也要 2 語 | `l10n` 兩套，無浮水印 |
| IAP 去廣告＋報告＋全型（定價見 `docs/guide/spec.md` §1） | Wallet 被算進付費牆 | Wallet 不另收費；免費版 rewarded 解鎖該型，見 §5 |
| `13+` / 不取 IDFA（§3） | PassKit 不改變這些 | 維持現狀 |

---

## 8. 驗收與阻擋條件

### 文案紅線（違反就不做）
- **例外**：`organizationName` 與 footer 品牌字用 `fastmbti`（含 `MBTI`），使用者知情接受；其餘欄位／圖片／`description` 不出現 `MBTI` / `Myers-Briggs` / `16Personalities` / `Enneagram`。
- 右上角放**已測型別**（三型／單型），不用 `MBTI ID`／`ANALYST`／`DIPLOMAT` 等商標感詞；`NO. <編號>` 已移除。
- 不寫「精準／科學／準確率／很準」；只寫「玩梗用，非心理診斷」＋`entertainment only`。
- 不放其他平台 logo、不標價。

### 阻擋條件（缺一不送審）
1. §0.5 決策 1–14 全填完，尤其決策 2（簽章端）與決策 11（隱私定位）不能互相打架。
2. CloudKit container／record type／server-to-server key 已建立，4096 records + shared icons 已上傳；Worker secrets（signer cert/key、WWDR、CK key）齊。
3. 2 語 `l10n` 齊（UTF-16 key-based）、無浮水印、2 語切換無截斷。
4. Worker `/sign` 實機跑通：`PKPass(data:)` → `PKAddPassesViewController`，加入後 Wallet 顯示正確；無網路要有明確失敗文案。
5. 審查備註已寫差異點、背面 App Store／Privacy 用途、免責位置、名字傳 Worker 的目的與不保留；`fastmbti` 商標風險已留痕。
6. 隱私標籤／`PrivacyInfo.xcprivacy` 已改勾 User Content，與實際資料流一致；private DB 配方清理邏輯存在。
7. CPU benchmark 已量（冷/暖）；目前選 **Workers Free**，冷啟動超標就改 Paid；ZIP 為 `level:0`。

---

## 9. 常見卡點

- 「能不能直接在 App 裡簽 pass？」→ 不能，私鑰不能進 App；改由 Cloudflare Worker 簽（§2）。
- 「把生成卡直接轉 pass？」→ 不行；背景可沿用，但欄位與尺寸是 Wallet 專屬（§3）。
- 「沒網路就加不了？」→ **對，刻意如此**；要先看 Rewarded、抓 CloudKit 圖片、Worker 簽章（§2、§8）。
- 「一定要用 R2 嗎？」→ 不用；圖片在 CloudKit public DB，Worker 直接抓，Cloudflare 不存檔（§2、§3.3）。
- 「個人化 pass 要備份嗎？」→ 不存 pass 本體；配方放 private DB，同 serial 重發即覆蓋（§5）。
- 「Wallet pass 要更新嗎？」→ 同 serial 重發；首版不碰 APNs（§5）。
- 「從 Wallet 按 Share 能直接分享到 IG 限動嗎？」→ **不能**。Apple 官方（support.apple.com/en-us/111112）只支援把 pass 傳給其他 iPhone／Apple Watch 使用者（AirDrop／訊息／郵件），不會自動轉成圖片，也不會出現 IG 選項。本 app 不做 IG／系統分享，只做存相簿＋Add to Wallet。
- 「審查會不會嫌功能奇怪？」→ 無 QR；靠三脈絡／報告／widget／2 語差異點與背面連結用途（§6）。

---

## 10. 即時簽章打包的性質、能做／不能做、NFC

**已定案：§0.5 決策 2 = CloudKit + Cloudflare Worker 即時簽。** 以下從這個選擇推導。

### 10.1 你會面對的「性質」（不是 bug，是這個做法的本質）

| 性質 | 白話 | 影響 |
|---|---|---|
| 個人化 | 可放玩家名字 | 每次請求都重新組 `pass.json` 再簽；Worker 不留檔 |
| 一定要網路 | 沒網路就加不了 | 刻意設計，確保 Rewarded 廣告曝光；要有明確失敗文案 |
| `serialNumber` 每 combo 固定 | 同 combo 同號 | 同 serial 重發會覆蓋舊 pass；不同 combo 並存 |
| 圖片在別人的雲 | CloudKit public DB | Apple 管儲存，創作者 $0；要 server-to-server key 才能讓 Worker 讀 |
| 名字上雲 | 傳到 Worker 簽章 | App Privacy 要勾 User Content；不能再寫「資料不離機」 |
| 憑證有年期 | Pass Type ID certificate 每年 renew | 每年要更新 Worker secrets；已加進 Wallet 的舊 pass 不受影響 |
| pass 檔可被取出 | 簽好的 `.pkpass` 會經過 App | 名字跟著檔走，分享即外流；可接受但要告知 |
| 語言由 Wallet 決定 | pass 走 `l10n` | 用 key-based UTF-16 `pass.strings`；combo／字母不翻 |
| 除錯點多 | CloudKit 權限／Worker secret／manifest／簽章任一錯就失敗 | `/sign` 要回明確錯誤；`/bench` 可先量 CPU |
| CPU 有上限 | Workers Free 10 ms/請求 | 目前用 Free；冷啟動實測 13.77 ms 會超標；ZIP 用 `level:0`，失敗就 Paid $5/月 |

### 10.2 能做 / 不能做

**能做**
- ✅ 4096 組合的結果卡加入 Wallet（個人化名字）
- ✅ 每張 pass 內含 2 語 `l10n`
- ✅ `posterGeneric` 滿版背景＋`generic` 純文字 fallback
- ✅ App Store／Privacy／Contact 放 backFields（無 QR）
- ✅ 按需從 CloudKit 下載圖片，Worker 即時簽章，不存 R2
- ✅ `PKAddPassButton` + `PKAddPassesViewController`，由使用者主動同意才加入

**不能做**
- ❌ 離線加入（刻意取消）
- ❌ 在 App 裡重新簽章 → 私鑰不能進 App
- ❌ 讀回使用者有沒有加、改他的 Wallet、跨裝置同步已加入狀態
- ❌ 靜默加入 → 一定要經系統加入畫面
- ❌ 用自簽憑證 → Wallet 會拒絕，必須 Apple 核發的 Pass Type ID certificate

### 10.3 NFC 能不能用？

**簡答：想要的那種（iPhone 感應當卡片）不行；能申請的那種（讀標籤）對本功能沒用。**

| 你說的 NFC 指什麼 | 結果 | 原因 |
|---|---|---|
| iPhone 掏出來「嗶」一下，像悠遊卡／門禁卡（**卡模擬**） | ❌ 拿不到 | 需要 Apple 特殊核發的 **NFC Pass entitlement / Pass Type ID NFC 授權**，只給支付、交通、門禁等合作夥伴；娛樂測驗不會過，也不是自己在 Xcode 勾就能開 |
| `pass.json` 加 `nfc` key 讓 pass 可感應 | ❌ 同上 | 沒有上面的授權，這個欄位等於沒有；不是寫了就生效 |
| App 去讀 NFC 標籤（**Core NFC reader**） | ⚠️ 技術可開，但別加 | Xcode `NFC Tag Reading` capability 免費可勾、要 `NFCReaderUsageDescription`；但我們沒有標籤要讀，審查會問「為什麼讀」，徒增 5.1.1 問題 |
| QR／條碼 | ❌ 不採用 | 2026-11-27 定案移除；App Store／Privacy 改放 backFields，不需要 NFC 也不需要 QR |

> 以 Apple 現行文件／Developer Support 回覆為準。若未來真要走門禁／會員感應，是另一個需 Apple 審核的獨立專案，不要放進本次。

---

## 11. 已回填值（原待填，現已對帳）

| 項目 | 值 | 影響 |
|---|---|---|
| `Pass Type ID` | 見 `ids.md` §7（已建 + 憑證 + 私鑰） | 沒有它簽不出 `.pkpass` |
| `Team ID` | 見 `ids.md` §7 | `pass.json` 必填 |
| App Store 數字 `APP_ID` | 見 `ids.md` §7 | backFields 的 App Store 連結用，不是 QR |

對帳表由 `ids.md` §7 統一維護，本檔不重複一份。

## 12. 待辦（工程）

1. **先做 1 張 `4:5` 主圖示範**（Collage 拼貼風、純背景無文字／字母／QR、不留 QR 空白區）：主體在中間 65–70%、底色延伸到四周、文字對比先驗收，過了再批量產 **4096** 張。
2. 建立 CloudKit container、兩個 record type（`Artwork`／`Icons`）、server-to-server key，並上傳 4096 records + `shared-icons`；PNG 先量化到 <1 MB/張。
3. 準備 Worker secrets（CK Key ID／EC private key、signer cert/key PEM、WWDR PEM）；用 `scripts/worker-sign/README.md` 的 `.dev.vars` 流程，私鑰不進 repo。
4. 跑 `node bench.mjs` 與 `wrangler dev --local` 的 `/bench`；冷啟動 10 ms 踩 Free，建議直接用 Workers Paid $5/月；ZIP 保持 `level:0`。
5. App 端：Rewarded → CloudKit 抓圖 → `POST /sign`（`combo + name + generatedAt`）→ `PKPass` → `PKAddPassesViewController`；無網路／Worker 失敗都要有文案。
6. private DB 存配方（`combo + name + generatedAt + version`）與清理邏輯；App Privacy 改勾 User Content。
7. 真憑證 `/sign` 實機加入驗證 + 同 serial 重發覆蓋測試；審查備註補「名字傳 Worker、不保留、為什麼要網路、背面連結用途、fastmbti 商標風險留痕」。
