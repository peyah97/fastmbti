# fast mbti — 進度勾選

> **本檔唯一職責：進度。** 只有勾選框與一行動作，不寫規則、不寫數字、不寫理由。
> 規則與決策 → `spec.md`；時間軸與 B1–B9／M1–M6 的數字 → `launch.md`；題庫 → `quiz/quiz_tree.md`；widget → `widget.md`；句子庫 → `docs/guide/quotes-v10.md`；Wallet 定案 → `docs/guide/wallet.md`、待辦 → `docs/plan/add-to-wallet.md`；ID 對帳 → `ids.md`。
> 勾選代表「做完」，改規則要去改對應的規格檔，不是改這裡。

## 1 帳號與法務（W0）

- [x] 商標風險已告知：採用 `fast mbti`（含 `MBTI`），不找律師、風險自負
- [x] Apple Developer Program（個人 $99／公司要 D-U-N-S；已啟用）
- [x] 權限確認為 `Admin`（個人為 `Account Holder`）
- [x] W-8BEN + 銀行帳戶（Agreements, Tax, and Banking；皆 `Active`）
- [x] Sandbox tester（重用既有 `sandbox1@whisperbutton.com`；可測 IAP `Restore`）
- [x] SBP（Small Business Program）—— 同一個 Team 之前已申請過（Team ID 見 `ids.md` §7），Team-wide 一次性，不用重送
- [x] AdMob 帳號 + 付款 profile（見 `ids.md` §7）
- [x] AdMob 稅表 `W-8BEN` + 收款銀行（2026-11-24 已提交；馬來西亞本地銀行）
- [x] 地址 PIN：改為收入達驗證門檻才觸發，現階段不需寄
- [x] 網域 `fastmbti.nobaggage2rome.com` + 靜態落地頁（2026-11-25，Cloudflare Pages `fastmbti-site`）
- [x] `app-ads.txt` 放網域根目錄，瀏覽器實測可抓（2026-11-25，curl 200）
- [x] 隱私政策頁 + 服務條款頁（2 語，含廣告與娛樂免責、裝置端生成；不寫「不收集」；2026-11-25 `/privacy`／`/terms` 已上線）
- [x] `EU DSA` 宣告 trader / non-trader（2026-11-25：ASC App Compliance 設為 `non-trader`）

## 2 ID 與憑證（W0）

- [x] App ID `app.fastmbti.ios`，勾 App Groups、Pass Type IDs 與 iCloud/CloudKit（container `iCloud.app.fastmbti.ios`，值見 `ids.md` §7）
- [x] 簽名 + 產出 `Apple Distribution`（Release 用 `fastmbti_AppStore` profile 手動簽；Xcode 已自動產出 `Apple Development`；Archive 成功）
- [x] Connect 建 App：`fast mbti`、English (U.S.)、SKU `fastmbti-001`、Primary `Lifestyle`／Secondary `Entertainment`（2026-12-19 決定，2026-12-23 已存）、`13+`（Override，2026-12-23）、不開中國區（App 記錄已建，分類／分級已補）
- [x] 抄 10 位 `Apple ID`（見 `ids.md` §7）
- [x] AdMob：App ID + Rewarded `fastmbti_Card_Generate` + Banner `fastmbti_Banner`（ID 見 `ids.md` §7）
- [x] IAP `com.fastmbti.remove_ads`（Non-Consumable、$2.99；去廣告＋報告＋全 16 型；2026-12-19 ASC 建立完成並沙盒實測通過）
- [x] `Pass Type ID` + certificate + 私鑰（值與路徑見 `ids.md` §7；憑證已入 login Keychain）
- [x] App entitlements 加 `com.apple.developer.pass-type-identifiers` + iCloud container／CloudKit services（`FastMBTI.entitlements`，`plutil -lint` 通過；container 仍需在 Developer Portal/Xcode 確認註冊）
- [x] 全部回填 `ids.md` §7 對帳表（2026-11-25，含網域／ASC 網址）

## 3 i18n 與 catalog（W1）

- [x] 89 題庫 key 定稿（`quiz/quiz_tree.md` §5）
- [x] 建 `Localizable.xcstrings`（`sourceLanguage = en`；目前 266 key）
- [x] 貼 `en`/`zh-Hant` 值，state 全 `translated`（266 key 全 en/zh-Hant；ja/ko 已刪）
- [x] `extractionState: manual`（266 key 全 manual）
- [x] 4 個單按鈕 node 的 `o1` 用通用「嗯」按鈕
- [x] `xcrun xcstringstool print` 驗證 JSON（266 key OK）
- [x] 全字串走 `String(localized:)` / `Text("key")`，禁硬編（widget 已改走 catalog `WidgetCopy`；語言名與 bullet 用 `Text(verbatim:)`）
- [x] 數字/日期/時長用 `FormatStyle`（progress/step 數字、WidgetGuide 步驟號、`WalletService` 日期）
- [x] 台灣用語（設定／訊息／影片），不用大陸詞（设置／消息／视频）——catalog 已掃
- [x] `zh-Hant` 人工寫、`en` 母語者校對（2026-12-19 決定：自己＋AI 校對，不另找母語者；2026-12-27 首輪校對完成，規則見 `docs/guide/spec.md` §2）
- [x] `ja`／`ko` 從 shipping catalog 刪除（譯文不另存，不進任何 target Resources），不產 `lproj`
- [x] `CFBundleLocalizations` 只列 `en`、`zh-Hant`（App 與 widget Info.plist）
- [x] 每頁 `#Preview` 加 `zh-Hant` locale（AdBannerView 為 representable 非頁面，未加）
- [ ] 膨脹測試：標題 +40%、按鈕 +30%，`ViewThatFits`，不寫死 `lineLimit`（要含 zh-Hant）
- [x] `ImageRenderer` + `.environment(\.locale, …)`，不預存英文 PNG（卡片/報告文字皆執行時以在地化字串繪製，底圖無文字）
- [ ] 翻譯流程走 `xcstrings` → `XLIFF` → `TranslationSession` → 人工複核
- [ ] 商品頁 2 語（subtitle／描述／keywords 各自寫，不直翻）
- [x] 16 段 `type.<ID>.analysis`（zh-Hant）＋紅線掃描
- [x] `type.<ID>.analysis` en 同步；catalog 到 282 key

## 4 決策樹與畫面（W1）

- [x] Xcode 26.x 建 SwiftUI App，`iOS 18.0` deployment target
- [x] `QuizEngine`：20 node 轉 Swift 資料（enum id + struct Node）
- [x] 遍歷 unit test：16 型可達、無孤兒、無迴圈、深度 3–6
- [x] 進度條不顯示（已定案）
- [ ] `ContextPicker` → `QuizView` → `ResultView` → `GenerateView` → 存相簿／Add to Wallet；`ReportView`
- [ ] 檔案：`QuizEngine`／`QuizProgressStore`／`QuizView`／`ResultView`／`ContextPicker`／`GenerateView`／`CardUnlockManager`／`OnDeviceGenerator`／`AdBannerView`／`AdsManager`／`StoreManager`／`ResultStore`／`ReportView`／`RewardService`／`WalletPassProvider`
- [x] node 題目 ≤ 12 繁中字
- [x] 三脈絡：以前／現在／別人眼中的你（任意順序、可重測、1/3–3/3）
- [x] 結果頁翻卡動畫＋`accessibilityReduceMotion` 跳過
- [x] 4 字母下顯示 `type.<ID>.title`／`text`／`analysis`，不加「玩梗性格解析」標題

## 5 生成圖與 Wallet（W2）

- [x] 只做 `4:5` `1080×1350`，4 字母 + 梗文案；不另做 9:16／貼文圖／Wallet strip
- [ ] 先做 1 張 `4:5` 主圖示範（16 型選 1 型，**Collage 拼貼風、純背景無文字／字母／QR、不留 QR 空白區**），主體中間 65–70%／底色延伸到四周／文字對比驗收後再批量產 16 張；生圖工具若只能 3:4，先產 ≥1536×2048 再裁成 1080×1350（見 `docs/guide/wallet.md` 圖片管線定版）；pass 無 QR／無條碼，App Store／Privacy 改放 backFields（Stage 1 共 16 張＋Stage 2 共 256 張已生成並上傳 Production，見下項；Stage 3 暫定不處理，2026-12-18 決定）
- [ ] 4096 張主圖（三脈絡 16³ combo，單一風格）就位並上傳 CloudKit public DB；同一張供 Wallet poster 與生成卡使用（2026-12-15 已上傳 272/4096：Stage 1 全 16＋Stage 2 全 256＋shared-icons，Stage 3 待生成；2026-12-17 全量 272 筆已更新為 pngquant PNG＋真憑證，實機加入通過，Stage 3 暫定不處理（2026-12-18 決定））
- [ ] `seed = hash + time` 選框／排序
- [x] Rewarded 一次解鎖一張卡；存相簿已接；Add to Wallet 程式完成（2026-12-17 Safari 路徑實機加入通過、2026-12-18 App 內 `PKAddPassesViewController` 實機加入通過）
- [x] 存相簿用 `UIImageWriteToSavedPhotosAlbum`；不做 `UIActivityViewController`／IG 分享
- [ ] CloudKit records + server-to-server key + Worker `/sign`（combo + 名字）+ `PKAddPassesViewController`；一定要網路，離線給明確錯誤（2026-12-17 更正：Worker secrets 原為 Bench 自簽憑證，真機拒絕所有 pass；已換 Apple Pass Type ID 真憑證＋WWDR G4 並實機加入通過；Stage 3 records 待定；離線錯誤文案已驗 2026-12-18（飛航模式彈窗與文案一致）；App 內實機流程已驗 2026-12-18；圖版定版 C 案 2026-12-18，原圖全屏，底部面板半透明毛玻璃，雙腳於面板後半透可見）
- [x] 報告存相簿（寬 1080 動態高度，解鎖後常駐，靜默寫入）
- [ ] 圖只寫 `tmp/`，答案不落盤

## 6 廣告（W2）

- [x] 三組 Google 測試 ID 跑通（2026-12-28 模擬器實測）：Banner 於測驗中與結果頁顯示、Rewarded 看完 Reward granted → 回調解鎖 → 卡片 sheet 出現（INFJ 路徑）；App ID 測試值由 Debug build 設定自動套用
- [x] Banner：測驗中 + 結果頁共用 1 unit（`.safeAreaInset(edge: .bottom)`；welcome/picker 不載入）
- [x] Rewarded：`fastmbti_Card_Generate`，新型解鎖生成（生成卡與 Wallet 同 combo master artwork，經 Worker `/artwork` 取圖，2026-12-26）；同型解鎖後免費
- [x] Rewarded 連續失敗 2 次 → grace unlock（所有使用者同一規則）
- [x] `Info.plist`：`GADApplicationIdentifier`（Debug 測試 ID／Release 正式 ID）+ `SKAdNetworkItems`（官方 50 個 ID）
- [x] UMP App 端（2026-12-27）：啟動更新、必要時顯示表單、首頁廣告隱私選項；更新失敗或 `canRequestAds=false` 時停止 Banner／Rewarded，廣告請求帶 `npa=1`。Debug 模擬器 `UMP_REGION=EEA`／`US`／`OTHER` 用 Google 範例 App ID，確認歐洲表單、美國選項入口、其他地區不要求入口。
- [x] AdMob → Privacy & messaging（2026-12-28 已發布並驗證）：European regulations（EEA+UK+Switzerland、Do not consent 全國開啟、Close Off）與 US state regulations（All current and future supported US States）均綁 `fastmbti`；專案 App ID＋測試單元實測：EEA 顯示 fast mbti 同意表單（含 Do not consent）、US `requiresOptions=true` 且首頁顯示 Ad privacy options、OTHER `canRequestAds=true`。2026-12-28 真機（Ahpey）點擊流程全數驗證：EEA 表單跳出 → Consent → 首頁 Ad privacy options 重開 → 關閉兩目的開關 → Confirm choices；US 首頁按鈕 → Don't sell or share → Save and close。Debug 真機以 IDFV 自動註冊 UMP 測試裝置。
- [x] `MaxAdContentRating = G`（2026-12-28 code：`AdConsent.finish()` 啟動 SDK 前設定，Debug 編譯通過）；不取 IDFA、不彈 ATT（code 經 grep 確認無 `AppTrackingTransparency`／TFCD 設定，預設即不標 child-directed）
- [x] 封鎖敏感類別（2026-12-28）：AdMob `fastmbti` Blocking controls，Standard 11 類＋Restricted（Gambling & Betting）全 Blocked
- [x] 正式 ID 切換機制（2026-12-28 確認）：`AdMobConfig` 以 `#if DEBUG` 自動分流測試／正式 App·Banner·Rewarded ID，Release build 即正式值，無需手動切換；上線前最終確認 Release 產物 ID 即可

## 7 IAP（W2）

- [x] 本機 `.storekit` 跑通購買
- [x] `Restore Purchases` 按鈕
- [x] 沙盒買過 → 刪 App → 重裝 → Restore 回來（2026-12-19 實測：重裝啟動自動同步權益，不需手動點 Restore）
- [ ] IAP = 去廣告 + 性格對照報告 + AI 個人化報告（每日 3 次／每月 20 次配額）+ 全 16 型解鎖（2026-12-19 決定保留 AI 報告；ASC IAP description／審核截圖要列到）
- [x] 本機資料：`contextResults`／`unlockedTypes`／`walletAddedTypes`／`quizVersion`；`ads_removed` 只當 cache
- [x] `quiz_progress` 只存 `{context, currentID}`，重新開始／進結果頁清除；買 IAP 不清進度
- [ ] 不存答題過程、不上傳；只存型別＋時間；App Group 型別按脈絡存（v1 widget 只讀 present）
- [ ] 無帳號：重開有記錄、刪 App 消失；報告可存圖；購買頁寫明需重測
- [x] StoreKit `currentEntitlements` 當 IAP 真相

## 8 隱私（W2）

- [x] `PrivacyInfo.xcprivacy`：一般 `UserDefaults` `CA92.1`；App Group `1C8F.1`（2026-12-23 補 CA92.1 並 lint 通過，下次 build 帶入）
- [x] App Privacy 標籤：`Device ID` + `Advertising Data` + `Diagnostics` + **User Content**（加入 Wallet 的名字與 AI 報告表單的工作／滿意度／興趣／人生狀態／年齡區間傳 Worker；Worker 不留檔，配方不保存（刪 App 需重測）；2026-12-23 已發布）
- [x] `NSPrivacyTracking = false`
- [x] `ITSAppUsesNonExemptEncryption = NO`
- [x] `NSPhotoLibraryAddUsageDescription`（僅存圖時彈）

## 9 商店素材與 ASO（W3）

- [x] Icon 1024×1024（無 alpha、無圓角）：2026-12-19 定版 B 案（抱閃電紙偶），母檔 `AppIcon-1024.png`、13 檔已覆蓋；CloudKit `shared-icons` 已同步換同圖，Production 簽章驗證通過（見 `wallet.md`）
- [ ] 截圖 6.9" + 6.5"，各 4–6 張，真機畫面，`en`／`zh-Hant` 各一組
- [ ] App Preview（選配；2026-12-19 決定 v1 不做）
- [ ] 名稱不翻譯；subtitle／描述各自寫（功能 → 報告／Wallet → 免責 → 廣告說明）
- [ ] keywords 各 ≤100 字、不含商標
- [ ] 分級問卷（含 Advertising 能力）→ `13+`
- [ ] Review Notes：三脈絡、2/3 脈絡報告、Banner／Rewarded／IAP 位置、widget「現在的你」、grace unlock、免責位置

## 10 QA 與送審（W4）

- [ ] 三脈絡 × 18 路徑重點實機各走一遍
- [ ] 舊機測試：iPhone SE 3、iPhone 12（發熱、記憶體）
- [ ] 崩潰率、2 語切換、AdMob 填充、Restore、Reduce Motion 全測
- [ ] 同型不二次廣告、新型才廣告、連續失敗 grace unlock
- [ ] 2/3 脈絡報告、3/3 升級、IAP 解鎖、報告存圖
- [ ] widget「現在的你」：已測 present 型別、未測 fallback、重測更新
- [ ] 送審前逐項核對 `launch.md` §3 的 B1–B9
- [ ] Archive → TestFlight 內部 → Review Notes → 送審
- [ ] 正式 AdMob ID 已切換（測試 ID 不能上線）
- [ ] 確認不靠遠端開關功能（送審內容 = 上線內容）

## 11 上線後（W6+）

- [ ] 7 天指標看板建好（門檻數字見 `launch.md` §4）
- [ ] AdMob app 驗證通過、`app-ads.txt` 已抓
- [ ] `en`／`zh-Hant` 報表分開建（D1、填充、IAP 轉換）
- [ ] 首月不改廣告頻次，先建立 baseline
- [ ] 收款驗證當獨立里程碑（第一次出帳 2–3 個月）
- [ ] ASO＋pass 背面 App Store 連結迭代開始跑（無 Wallet QR、無 IG 分享迴圈）
- [x] `ja`／`ko` 不再重開，之後也不做（2026-12-27 定）

## 12 題庫（對照 `quiz/quiz_tree.md`）

- [x] 20 node、18 路徑、16 型全可達
- [x] 89 key en/zh-Hant 完成（ja/ko 143 key 已刪，不上架）、敏感詞全替換
- [x] 16 段 `type.<ID>.analysis` 紅線掃描（無 MBTI／精準／很準）
- [x] 266 key 現況 → 加 16 analysis → 282 key 進 catalog
- [x] 結果頁翻卡＋分析段落實機截圖

## 13 widget（逐步驟見 `widget.md`）

- [x] 前置：`git init`（`c5482ce`）、App Group `group.app.fastmbti.ios`、widget bundle id `app.fastmbti.ios.widget`（Developer Portal 已註冊）
- [x] 骨架：extension target（2026-11-23，`FastMBTIWidget`，含 Embed Foundation Extensions）、App Group capability（主 App 與 widget 都有 entitlements）、版本號一致（1.0 / 1）；`xcodebuild` Debug 模擬器 build 通過
- [x] 實機（2026-11-23／24）：Ahpey（iPhone 15 Pro, iOS 27.2.1）註冊到 Developer、開 Developer Mode、`devicectl` 裝機；主畫面與鎖屏都加得到 widget，顯示 `today's meme`／寫死句子／INTJ／日期，無裁切（§3 step 5）
- [ ] 留 v1 確認（2026-11-24）：widget 列首發，對應 `launch.md` B8，不降 v1.1
- [x] v1 單顆「現在的你」widget：只註冊 present、讀 App Group `quoteTypeID.present`；App Group 仍存 `quoteTypeID.past/.present/.social`；不做 selector（以前／別人眼中的你延後，見 `docs/guide/widget.md`）
- [x] 玩家手動加入主畫面；App 提供「現在的你」widget 加入說明（首頁按鈕開 `WidgetGuideView`，2026-12-19；首發只註冊 present 一顆，見 `docs/guide/widget.md`）
- [x] 資料：`FastMBTICore` 加句子庫 resources（SPM `Bundle.module`）+ `QuoteStore`；以「錨點日序 + 型別」取固定句子（`docs/guide/quotes-v10.md` §2、§5.1，90 天循環），禁隨機（2026-12-17 定案 A 案：個人進程制）
- [x] 資料：每個脈絡完成／重測只更新該脈絡型別；完成時以 `reloadTimelines(ofKind:)` 重排該脈絡 kind（v1 只註冊 present，只有「現在的你」有 widget）
- [x] 資料：未測 present fallback 句 + `widgetURL` 導向 App 測驗選擇頁（定案 A 案；事實見 `docs/guide/widget.md`）
- [x] 畫面：`small`+`medium`、深色、Clear／Tinted、`containerBackground`、`widgetAccentable()`；最長句版面（small 4 行／medium 3 行），實機版面確認（2026-12-17）
- [x] 換句：一次交 90 天 entries、`.after(最後一天)`、啟動比對（≥90 天或語言改變）重交；偽時間、跨時區、低耗電實機測試通過（2026-12-17）
- [x] 合規：App Group UserDefaults 用 `1C8F.1`、extension 自己的 `PrivacyInfo.xcprivacy`、不 link `AdsManager`（`2.5.18` 零廣告）
- [ ] 實機後續：換型後 widget 是否即時更新、飛航模式、低耗電（widget.md §9 測試矩陣）
- [ ] 送審：測試矩陣、截圖、TestFlight
- [ ] **B8 驗收**：單顆「現在的你」widget 顯示 present 最新型當日句（未測 fallback）＋`small`／`medium` 正常＋extension manifest 齊 → 才能勾 `launch.md` B8（以前／別人眼中的你延後）

## 14 句子庫（對照 `docs/guide/quotes-v10.md`；v9 檔案已於 2026-12-06 移除，以下 [x] 為歷史紀錄）

- [x] 格式定案（2026-11-27）：每型 7 天，誅心 2／場景 OS 3／反常識 2；15–22 字；只產 `zh-Hant`
- [x] prompt v9 就位（`quotes.prompt.md`）
- [x] 舊批次庫、場景卡、舊稿與批次 JSON 已於 2026-11-27 移除
- [x] INTJ 7 天定稿（LOCKED）
- [x] 其餘 15 型各 7 天（已由 365 D1–7 覆蓋，不另產；見 `quotes365.md`）
- [ ] 每型至少 3 句給該型本人確認（看得懂／被說中）
- [x] `en` 4 型 D1–365（2,000 句池）＋ 同 `(type, day)` 的 kind/scene 對齊（`check_quotes_align.py`）
- [x] 補平衡：ENTJ D91–120 補獨處、INTJ D331–360 補交通；`check_quotes365.py` 加每塊 8 場景齊全＋en 美式拼字規則
- [x] 其餘 12 型 D11–365（`gen_<TYPE>.py` → `assemble_coverage.py`，16 型 × 365 皆就位）
- [x] **B9 驗收**：v10 每型 90 天 zh＋en 定稿（`docs/guide/quotes-v10.md` §5.2）；盲測/人工 5/5/兩反應測試 waiver 延至 TestFlight 補驗 → 已勾 `launch.md` B9（2026-12-13）
