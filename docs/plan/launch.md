# launch.md — fast mbti 上線時間軸與門檻

> 2026-12-27 首發功能凍結：後續聚焦錯誤處理、合規、QA 與送審。生成卡片等待廣告載入或取圖各 15 秒後提供重試／取消，廣告播放不計時。第三階段維持現況（三型圖未備妥時生成卡沿用「現在的你」單型圖，Wallet 提示尚未備妥），三型圖延至後續版本。

> 2026-11-21 建立，2026-11-22 瘦身；2026-11-25 更新三脈絡／2-3 脈絡報告／3 widget，移除 IG／Facebook 分享；2026-11-30 更新工作順序與時程（§1.1）；2026-12-17 widget 範圍改為單顆「現在的你」（見 `docs/guide/widget.md`）。
> **本檔唯一職責：時間軸（哪一週做什麼、卡在哪）+ 上線門檻勾選。**
> 規格與理由見 `spec.md`；每一步的逐步操作與進度勾選見 `todolist.md`；題庫見 `quiz/quiz_tree.md`；Wallet 見 `docs/guide/wallet.md`（待辦見 `docs/plan/add-to-wallet.md`）；widget 見 `widget.md`。
> **先看 §0：啟動前要申請哪些帳號、每個帳號怎麼申請（W0 先跑 A/B/C/D；C 只做稅表＋本地銀行，PIN 達門檻才觸發）**，再回 §1 看時間軸；ID／憑證怎麼拿見 `ids.md`。IG／Facebook 分享已移除，不再申請 FB App。
> 週次是相對時間（W0 = 現在），不是絕對日期；卡住的項目並行處理，不要等前一週全做完才開始。

## 0. 啟動前先申請的帳號（W0 第一天就開始，最久的先跑）

> 本節是**唯一**的「申請什麼帳號、怎麼申請」逐步清單。帳號開好後要拿的 `ID`／憑證見 `ids.md`；進度勾選見 `todolist.md` §1–2；為什麼要這些見 `spec.md` §7。
> **順序鐵律**：A → B → C → D；C 只做 AdMob 註冊＋稅表＋馬來西亞本地銀行，PIN 等收入達門檻才寄。

### 0.1 要申請的帳號一覽

| # | 帳號／服務 | 在哪申請 | 最久 | 拿到什麼 | 卡點 | 詳細 |
|---|---|---|---|---|---|---|
| A | Apple Developer Program | `developer.apple.com/programs/enroll` | 個人立即／公司 +1–2 週 | 開發者帳號、`Team ID`、權限 `Admin` | D-U-N-S（公司）、$99/年 | §0.3.A |
| B | App Store Connect | `appstoreconnect.apple.com`（同 A 登入） | 10 分鐘～1 天 | `Apple ID`（10 位）、`SKU`、SBP、Sandbox、DSA | `Bundle ID` 同步等 10 分鐘 | §0.3.B |
| C | AdMob（Google） | `apps.admob.com` | 10 分鐘～1 天（收款驗證另計） | `AdMob App ID`、2 個 Ad Unit ID | W-8BEN、馬來西亞本地銀行（PIN 達門檻才寄） | §0.3.C |
| D | 網域 + 靜態落地頁 | 域名商 + 靜態託管 | 幾小時～1 天 | `https://fastmbti.nobaggage2rome.com`、`app-ads.txt` | DNS 生效、`app-ads.txt` 根目錄 | §0.3.D |

### 0.2 第一天順序：A → B → C → D（PIN 不在此時）

1. 先辦 **A**（個人 $99，跳過 D-U-N-S）→ 當天再辦 **B**（同帳號登入）。
2. 辦 **C**：註冊 AdMob → 填 `W-8BEN`（個人／sole proprietor，馬來西亞資料）＋馬來西亞本地銀行；**不寄 PIN**，等收入達驗證門檻才寄。
3. 最後辦 **D（網域落地頁）**，不依附上面任何一項。

### 0.3 各帳號逐步申請

#### A. Apple Developer Program

1. 準備一個專用 Apple ID（可新建；若用既有帳號，確認持有者是你）。
2. 開 `https://developer.apple.com/programs/enroll` → `Start enrollment`。
3. 選 `Individual / Sole Proprietor`（**推薦：立即生效，避開 D-U-N-S**）；要公司名義才選 `Organization`，並先辦 D-U-N-S（見 step 8 備註）。
4. 用 Apple ID 登入 → 填法定姓名、地址、電話（與付款資料一致）。
5. 同意 `Apple Developer Program License Agreement`、`App Store Review Guidelines` 等合約。
6. 付 $99/年（信用卡）→ 收 activation email → 點連結啟用（個人幾分鐘～幾小時；公司要等 D-U-N-S 核對 + 電話驗證，1–2 週）。
7. 啟用後開 `https://developer.apple.com/account` → 確認 `Team` 出現、Membership = `Active`、你的角色 = `Admin`（`Member` 建不了 Identifier，見 `ids.md` §0）。
8. 抄 `Team ID`（`Membership → Team ID`）回填 `ids.md` §7。
   - 公司 D-U-N-S：到 `https://www.dnb.com/duns-number/get-a-duns.html` 免費申請（1–2 週），拿到 9 位數字再回 step 3 選 `Organization`；`Organization` 另需公開網站 + 專用企業信箱。
   - Wallet 的 `Pass Type ID pass.fastmbti.result` 同在此站建，逐步見 `docs/guide/wallet.md` 架構定版。

#### B. App Store Connect（與 A 同一組登入）

1. 開 `https://appstoreconnect.apple.com` → 用 A 的 Apple ID 登入 → 接受第一次跳出來的開發者附屬合約。
2. `Users and Access` → 確認自己 `Access = Admin` 或 `Account Holder`。
3. `Agreements, Tax, and Banking` → 接受 `Paid Applications` 合約（IAP 要收錢必須）；Apple 收款人 = Developer Program 的個人法定姓名（**不要**抄 AdMob 的 `NOBAGGAGE ENTERPRISE`；兩套收款分開，見 `ids.md` §7）。
4. **SBP（Small Business Program）**：同一 Team 已申請過，Team-wide 一次性，不用重送；只確認後台狀態（見 `spec.md` §7.3）。
5. 建 **Sandbox tester**：`Users and Access → Sandbox → Testers → +`；可重用既有 `sandbox1@whisperbutton.com`，地區選非中國區；用來測 IAP `Restore Purchases`（見 `ids.md` §6）。
   - **與上架地區是兩件事（2026-11-24 定案）**：tester 選非中國區只是避開中國區 StoreKit 沙盒限制；正式上架仍不勾中國區（見 `ids.md` §4 step 6）。兩者不衝突，不用改。
6. **EU DSA 宣告**：`App Information → Trader Status` 填 `non-trader`，否則歐盟下架（見 `spec.md` §3）。
7. 等 A 的 `App ID` 建好（`ids.md` §2）再回來建 App 記錄：`Apps → + → New App`，`Name = fast mbti`、`Primary Language = English (U.S.)`、`Bundle ID = app.fastmbti.ios`、`SKU = fastmbti-001`；下拉選不到 `Bundle ID` → 等 10 分鐘再進（見 `ids.md` §8）。
   - 本步只到「拿到 10 位 `Apple ID`」；分級 / 隱私標籤 / 價格送審前再補，逐步見 `todolist.md` §2。

#### C. AdMob（含收款，最久）

1. 開 `https://apps.admob.com` → 用 Google 帳號註冊為 publisher；**持有人身份要與 Developer Website 網域持有人一致**（見 `ids.md` §5）。
2. 進 `Agreements` 完成註冊（地址 / 電話 / 稅務）。
3. **稅表 W-8BEN**（個人／sole proprietor，3 年效期，過期會 hold）：`Payments → Tax settings` → 選非美國個人 / 獨資 → 填馬來西亞居住地址 + 簽名送出；**AdMob payee = `NOBAGGAGE ENTERPRISE`**（sole proprietor 的商業登記名，須與銀行帳戶名完全相同，見 `ids.md` §7）。
4. **收款銀行**：`Payments → Payment settings` → 收款人須與銀行帳戶名完全相同（不符退回）；SWIFT / 中轉行先向銀行確認（錯一次扣 $15–40）；用馬來西亞本地銀行帳戶，幣別依銀行實際，不另開美元帳戶。
5. **地址 PIN（達門檻才寄）**：`Payments → Verify your address` → 收入達 AdMob 驗證門檻才觸發，W0 不寄；沒驗會 hold 付款（見 `spec.md` §7.2）。
6. 再回 `Apps → Add App` 建 App、拿 `AdMob App ID` 與兩個 Ad Unit ID —— ID 逐步見 `ids.md` §5（本節只管「帳號 + 收款可達」）。
7. 付款門檻 $100、第一次出帳通常上線後 2–3 個月；把「小 app 跑通第一次出帳」當獨立里程碑（見 `spec.md` §7.2）。

#### D. 網域 + 靜態落地頁 + app-ads.txt

1. 在既有 `nobaggage2rome.com` 加子域 `fastmbti`，或向域名商註冊 → DNS 指向靜態託管（GitHub Pages / Cloudflare Pages 等）。
2. 部署五個檔案：
   - `index.html`：說明頁（娛樂免責、non-affiliated 聲明）
   - `privacy.html`：隱私政策（含廣告、裝置端生成說明；可寫「測驗答案不離機」，不寫「不收集」；**另註明加入 Wallet 時暱稱會傳給 Cloudflare Worker 簽章且不保留**）
   - `terms.html`：服務條款（2 語，娛樂用途／免責／智慧財產／購買）
   - `support.html`：支援頁
   - `app-ads.txt`：放**網域根目錄**，內容見 `ids.md` §7（勿用過期 placeholder）
3. 此網域 = App Store Connect 的 `Developer Website`（`app-ads.txt` 驗證與 `5.2.1` 一致性都看它，見 `spec.md` §7.1）。
4. 落地頁**不加任何分析 / tracker**；文案不可寫「不收集」，可寫「測驗答案不離機」，但要補 Wallet 暱稱上雲例外（B4，見 `spec.md` §3／`docs/guide/wallet.md` 隱私與 IAP 定版）。
5. 驗收：`https://fastmbti.nobaggage2rome.com/app-ads.txt` 瀏覽器可抓到；回填 `ids.md` §7。

### 0.4 申請完成驗收（全部回填 `ids.md` §7）

- [x] A 啟用、`Team ID` 已知、角色 `Admin`（2026-11-25）
- [ ] B 有 10 位 `Apple ID`、SBP 已申請、`EU DSA` 已填 `non-trader`；Sandbox tester 待實測登入
- [x] C 稅表已送、銀行已填（馬來西亞本地）、AdMob App ID + 2 Unit ID 已知；**PIN 達門檻才觸發**
- [x] D 網域可達、`app-ads.txt` 可抓、與 `Developer Website` 一致（2026-11-25）

## 1. 時間線總覽

| 週 | 主題 | 產出 | 卡關風險 |
|---|---|---|---|
| W0 | 帳號法務起跑（最久）+ ID 取得 | Developer / AdMob / IAP 帳號、網域落地頁 | 收款銀行名不符、`app-ads.txt` 未佈署 |
| W1 | Xcode 專案 + 2 語 catalog + 三脈絡決策樹引擎 | 可跑的 Quiz→Result、153 key 既有（89 題庫＋39 UI＋25 脈絡）、16 段 analysis 待補至 169 | 2 語版面膨脹 |
| W2 | 三脈絡 + 生成圖 + 廣告 + IAP + 報告 + Wallet + 句子庫 | `4:5` 主圖示範 → 16 型 → 4096 combo 上傳 CloudKit、Banner 兩處 + Rewarded 新型解鎖、2/3 脈絡報告、Restore 可測、Worker `/sign` 即時簽 + 實機加 Wallet、句子庫 v9 驗收 | AdMob 測試 ID 回調、Worker 冷啟動 CPU、4096 圖上傳、沒填充 |
| W3 | 商店素材 + 2 語 ASO + 審查備註 + widget | Icon、截圖、描述、keywords、widget「現在的你」畫面與 2 語截圖 | 4.2/4.3 被判模板 |
| W4 | QA + 阻擋條件 + 送審 | TestFlight、B1–B9 全過（含 Wallet 加入、widget「現在的你」、2/3 脈絡報告） | 商標、`app-ads.txt`、Restore |
| W5 | 審查等待 + 行銷前置 | 素材排程、落地頁就緒 | 審查 1–7 天（4.3 可能 2–4 週） |
| W6 | 上線 + 7 天指標監控 | App Store 上架、M1–M6 | 崩潰率、填充率 |
| W7+ | 成長 + 變現優化 | ASO、pass 背面 App Store 連結（無 Wallet QR）、Phase 2 中介（無 IG 分享迴圈） | eCPM 低預期 |

### 1.1 目前工作順序與時程（2026-11-30 更新，優先於 §1 週次表）

> §1 週次表是上線倒推框架；本節是目前實際執行順序與時程，兩者衝突時以本節為準。
> 九項合併成一條順序；「何時」是相對週次（W0 = 現在）。前置卡住時先做同週可並行的項，不要整條停住。
> 完成後回填 `todolist.md` 對應章節；B1–B9 勾選仍在 §3，不重複。

| # | 何時 | 工作 | 前置 | 完成／門檻 |
|---|---|---|---|---|
| 1 | W0 第一天（半天） | 帳號與 ID 收尾：Connect App 補分類／SKU／不開中國區、10 位 Apple ID 已抄勾選、Sandbox tester 實測登入、IAP 商品 `com.fastmbti.remove_ads` 建立 | 無 | `todolist.md` §2 全勾；B3 前置 |
| 2 | W1 起先行，與 1 並行 | 圖片：1 張 `4:5` 主圖示範 → 16 型 → `16³ = 4096` combo → CloudKit public DB + `shared-icons` | 1 的 Team ID／CloudKit container | B7 前置；示範圖對比度先驗收 |
| 3 | W1–W2，與 2 並行 | widget 句子：v10 16 型 × 90 天 zh＋en 已定稿（見 `docs/guide/quotes-v10.md`），widget「現在的你」接線完成 | catalog key | B9 waiver 通過 → B8 待 W4 矩陣實測 |
| 4 | W1–W2，與 2/3 並行 | i18n：16 段 analysis → 169 key、`ja`／`ko` 移除、`CFBundleLocalizations`、膨脹測試、en 母語校對 | W1 catalog | B6 |
| 5 | W1 起畫面、W2–W3 定稿 | app 頁面：`ContextPicker`→`QuizView`→`ResultView`→`GenerateView`→`ReportView`、翻卡動畫、Reduce Motion、widget「現在的你」畫面 | 4 的 catalog | 2 語截圖／Review Notes 來源 |
| 6 | W2（2 完成後） | Wallet 後端：CloudKit 2 record type + server-to-server key + 256 records 上傳（第一版分階段）、Worker secrets／`/bench`、真憑證 `/sign` 已上線（256 組合 PNG 版已上傳、真憑證實機加入已驗 2026-12-17/18；stage3 暫定不處理、private DB 決定不做、Workers Free/Paid 待上線觀察） | 1、2 | B7 |
| 7 | W2 起（可早到 W0 跑） | 廣告／IAP／隱私：三組 AdMob 測試 ID → 正式 ID、UMP、`PrivacyInfo.xcprivacy`／App Privacy 補 `User Content`、分級問卷 `13+` | 1 | B3／B4／B5 |
| 8 | W2 寫大綱、W4 QA 後回填 | 計劃書 + 測試結果報告：收斂 `spec.md`／`launch.md` 規格；彙整 18 路徑、2 語、填充、Restore、widget、報告、Wallet 實測 | 1–7 的實測數據 | 送審附件、B1–B9 佐證 |
| 9 | W4–W6 | QA → 送審 → 上線 → 指標：18 路徑／Restore 沙盒／widget 矩陣／句子驗收、Icon／ASO／Review Notes、TestFlight、M1–M6 看板 | 1–8 | B1–B9 全過 → M1–M6 |

> **順序鐵律**：1 → 2 → 6 → B7；3 → B9 → B8；4 → 5 → W3 素材 → 送審。1 第一天就開始，不要等它全做完才開 2/3/4/7。
> 圖片規格：Collage 拼貼風、純背景無文字／字母／QR、不留 QR 空白區；主體中間 65–70%、底色延伸到四周；工具只能出 3:4 就先產 ≥1536×2048 再裁；PNG <1 MB/張（`docs/guide/wallet.md` 圖片管線定版）。
> 句子規格：16 型 × 7 天（誅心 2／場景 OS 3／反常識 2；15–22 字；只產 `zh-Hant`），INTJ 已 LOCKED；365 天／`en` 待定，不擋 v9（`todolist.md` §14）。

## 2. 依賴關係（哪些不能並行）

> **目前關鍵路徑（2026-11-30）**：圖片母檔 → 4096 combo → CloudKit public DB → Worker `/sign` → B7；句子 → `xcstrings` → widget「現在的你」→ B9 → B8；畫面定稿 → 2 語截圖／Review Notes → 送審。三條並行，最後在 W4 收斂，不要等前一項全做完才開始。

1. W0 的 ID → W1 的 `Info.plist` / StoreKit / AdMob SDK。
2. W1 的 catalog → W2 的結果圖出字。
3. W2 的廣告與 IAP → W4 的阻擋條件。
4. W3 的素材 → W4 的 Review Notes + 送審。
5. W4 送審 → W5 等待 → W6 上線 → W7 成長。

> **句子 gate（B9）是 Widget 內容來源，本身也是送審門檻**：先過 gate → 字串進 `xcstrings` → widget「現在的你」讀 present 型的句子 → B8 → W4。2026-12-13 更新為 v10：16 型 × 90 天 zh＋en 定稿，QuoteStore/SPM 接線完成；盲測＋人工 5/5＋兩反應測試併入 waiver 延至 TestFlight 補驗（見 `docs/guide/quotes-v10.md` §5.2），B9 依 waiver 勾選通過。與主圖示範、廣告／IAP／Wallet 並行，不要等前一項全做完才開始。

## 3. 送審阻擋（B1–B9，缺一不送審）

> 本節是**唯一**的阻擋勾選處；定義與理由見 `spec.md` §5（B1–B9）。實際操作步驟見 `todolist.md`；Wallet 定案見 `docs/guide/wallet.md`（待辦見 `docs/plan/add-to-wallet.md`），widget 見 `widget.md`。
>
> 排程決策（2026-12-13）：本輪已處理 B6 widget 部分（en 句長 ≤58 字元，checker 驗證；全畫面截斷 QA 仍待 W4）＋B8 接線＋B9 waiver；B3/B4/B5/B7 另排程或並行開工，不在本輪 scope。

- [x] **B1** 商標風險告知與接受留痕（`MBTI` 商標、風險自負；`todolist.md` §1 已勾）
- [x] **B2** `app-ads.txt` 抓取成功，`Developer Website` 與網域一致（2026-11-25；AdMob 爬蟲驗證待上架後）
- [x] **B3** `Restore Purchases` 實測通過（2026-12-19 沙盒：購買→刪 App→重裝啟動自動同步權益，AI 報告生成通，Worker 沙盒驗證 401 順序 bug 已修、沙盒開關已關）；IAP 商品 `com.fastmbti.remove_ads` 已建立（CREATED）隨版本一起送審；IAP = 去廣告＋報告＋全 16 型
- [x] **B4** 隱私標籤與 AdMob 行為相符（`Device ID` + `Advertising Data`，不寫 none）；不勾「Data Used to Track You」、不彈 ATT，仍誠實填 Device ID（2026-12-23 已發布：Device ID／Advertising Data／Diagnostics 三子類／Other User Content，皆 Not Linked、Not Tracking）
- [x] **B5** 分級 `13+`（新制 4+/9+/13+/16+/18+，`12+` 已廢）（2026-12-23 問卷計算 9+，Override 至 13+ 已存；172 國 13+、越南/韓國 12+、巴西 A14）
- [ ] **B6** 2 語切換無截斷（`ViewThatFits`，`en` 標題 +40%／按鈕 +30%）
- [x] **B7（第一版分階段，2026-12-18 改寫）** 256 組合主圖（單型 16＋雙型 256）上傳 CloudKit public DB、Worker `/sign` 即時簽（`combo + name`）成功、實機加入 Wallet（單型 Safari＋App 內已驗 2026-12-17/18）；三型 combo 回 notReady 明確文案（stage3 暫定不處理，4096 完整版待後續版本）；`generic` fallback 結構已實作（使用者決定不再驗證，2026-12-19）；離線給明確錯誤（已驗）；免費版 rewarded 解鎖後加入。定案與管線見 `docs/guide/wallet.md`，待辦見 `add-to-wallet.md`
- [ ] **B8** v1 單顆「現在的你」widget 顯示 present 最新型的當日句（未測 fallback）；extension 有自己的 `PrivacyInfo.xcprivacy`（單顆接線與 PrivacyInfo 已補；以前／別人眼中的你延後；widget 矩陣實測待 W4）
- [x] **B9** 每型 90 句（zh＋en 定稿）＋盲測/人工 5/5/兩反應測試 waiver 通過（見 `docs/guide/quotes-v10.md` §5.2，延至 TestFlight 補驗）；16 型各 90 句，IG 不列入

## 4. 上線 7 天指標（M1–M6）

> 本節是**唯一**的指標門檻數字出處；量測來源與報表切法見 `todolist.md` §上線後。

- [ ] **M1** 崩潰率 < 0.5%
- [ ] **M2** D1 留存 > 20%
- [ ] **M3** rewarded 填充率 > 80%
- [ ] **M4** 決策樹完成率 > 70%
- [ ] **M5** 結果頁到達率 > 90%
- [ ] **M6** `en`／`zh-Hant` 各自報表已建（D1、填充、IAP 轉換分開看）

> 首月**不改廣告頻次**，先建立 baseline；M1–M6 未達標先查地區組成與崩潰 log，不要先動廣告。

## 5. 每週卡點與對策

| 週 | 可能卡住 | 對策 | 詳細 |
|---|---|---|---|
| W0 | 收款銀行名不符、`app-ads.txt` 未佈署 | 個人帳號已開；PIN 達門檻才寄 | `spec.md` §7 |
| W1 | 2 語版面爆、catalog 缺 key | 先跑 153 key 再補 16 段 analysis；`ViewThatFits` | `todolist.md` §i18n |
| W2 | AdMob 測試 ID 不回調、StoreKit 沙盒卡、rewarded 沒填充 | 測試 ID 固定三組先跑通再換正式；連續失敗 2 次走 grace unlock | `todolist.md` §廣告與 IAP |
| W3 | 4.2/4.3 被判模板 | 備註寫差異點 + demo；不補功能 | `spec.md` §3 |
| W4 | 任一 B 項沒過 | 缺哪項補哪項，不要帶傷送審 | 本檔 §3 |
| W5 | 4.3 審查 2–4 週 | 同時備素材與 ASO，不空等 | `spec.md` §6 |
| W6 | 崩潰、填充不足 | 先修崩潰，廣告問題看地區組成 | 本檔 §4 |
