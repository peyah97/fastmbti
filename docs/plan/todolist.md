# fast mbti — 進度勾選

> **本檔唯一職責：進度。** 只有勾選框與一行動作，不寫規則、不寫數字、不寫理由。
> 規則與決策 → `spec.md`；時間軸與 B1–B9／M1–M6 的數字 → `launch.md`；題庫 → `quiz/quiz_tree.md`；widget → `widget.md`；句子庫 → `quotes.md`；Wallet → `add-to-wallet.md`；ID 對帳 → `ids.md`。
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

- [x] App ID `app.fastmbti.ios`，只勾 App Groups 與 Pass Type IDs（值見 `ids.md` §7）
- [x] 簽名 + 產出 `Apple Distribution`（Release 用 `fastmbti_AppStore` profile 手動簽；Xcode 已自動產出 `Apple Development`；Archive 成功）
- [ ] Connect 建 App：`fast mbti`、English (U.S.)、SKU `fastmbti-001`、Lifestyle/Entertainment、`13+`、不開中國區（App 記錄已建，分類／分級待補）
- [x] 抄 10 位 `Apple ID`（見 `ids.md` §7）
- [x] AdMob：App ID + Rewarded `fastmbti_Card_Generate` + Banner `fastmbti_Banner`（ID 見 `ids.md` §7）
- [ ] IAP `com.fastmbti.remove_ads`（Non-Consumable、$2.99；去廣告＋報告＋全 16 型）
- [x] `Pass Type ID` + certificate + 私鑰（值與路徑見 `ids.md` §7；憑證已入 login Keychain）
- [ ] App entitlements 加 `com.apple.developer.pass-type-identifiers`（Wallet）
- [x] 全部回填 `ids.md` §7 對帳表（2026-11-25，含網域／ASC 網址）

## 3 i18n 與 catalog（W1）

- [x] 89 題庫 key 定稿（`quiz/quiz_tree.md` §5）
- [x] 建 `Localizable.xcstrings`（`sourceLanguage = en`；目前 153 key）
- [x] 貼 `en`/`zh-Hant` 值，state 全 `translated`（153 key；目前 4 語，ja/ko 待移除）
- [x] `extractionState: manual`（153 key 全 manual）
- [x] 4 個單按鈕 node 的 `o1` 用通用「嗯」按鈕
- [x] `xcrun xcstringstool print` 驗證 JSON（153 key OK）
- [ ] 全字串走 `String(localized:)` / `Text("key")`，禁硬編（widget 仍寫死）
- [ ] 數字/日期/時長用 `FormatStyle`
- [x] 台灣用語（設定／訊息／影片），不用大陸詞（设置／消息／视频）——catalog 已掃
- [ ] `zh-Hant` 人工寫、`en` 母語者校對
- [ ] `ja`／`ko` 從 shipping catalog 移除（翻譯存 sidecar），不產 `lproj`
- [ ] `CFBundleLocalizations` 只列 `en`、`zh-Hant`
- [ ] 每頁 `#Preview` 加 `zh-Hant` locale
- [ ] 膨脹測試：標題 +40%、按鈕 +30%，`ViewThatFits`，不寫死 `lineLimit`（要含 zh-Hant）
- [ ] `ImageRenderer` + `.environment(\.locale, …)`，不預存英文 PNG
- [ ] 翻譯流程走 `xcstrings` → `XLIFF` → `TranslationSession` → 人工複核
- [ ] 商品頁 2 語（subtitle／描述／keywords 各自寫，不直翻）
- [ ] 16 段 `type.<ID>.analysis`（zh-Hant）＋紅線掃描
- [ ] `type.<ID>.analysis` en 同步；catalog 到 169 key

## 4 決策樹與畫面（W1）

- [x] Xcode 26.x 建 SwiftUI App，`iOS 18.0` deployment target
- [x] `QuizEngine`：20 node 轉 Swift 資料（enum id + struct Node）
- [x] 遍歷 unit test：16 型可達、無孤兒、無迴圈、深度 3–6
- [x] 進度條不顯示（已定案）
- [ ] `ContextPicker` → `QuizView` → `ResultView` → `GenerateView` → 存相簿／Add to Wallet；`ReportView`
- [ ] 檔案：`QuizEngine`／`QuizProgressStore`／`QuizView`／`ResultView`／`ContextPicker`／`GenerateView`／`CardUnlockManager`／`OnDeviceGenerator`／`AdBannerView`／`AdsManager`／`StoreManager`／`ResultStore`／`ReportView`／`RewardService`／`WalletPassProvider`
- [x] node 題目 ≤ 12 繁中字
- [x] 三脈絡：以前／現在／別人眼中的你（任意順序、可重測、1/3–3/3）
- [ ] 結果頁翻卡動畫＋`accessibilityReduceMotion` 跳過
- [ ] 4 字母下顯示 `type.<ID>.title`／`text`／`analysis`，不加「玩梗性格解析」標題

## 5 生成圖與 Wallet（W2）

- [x] 只做 `4:5` `1080×1350`，4 字母 + 梗文案；不另做 9:16／貼文圖／Wallet strip
- [ ] 先做 1 張 `4:5` 主圖示範（16 型選 1 型），風格／10% 安全區／文字對比／QR 預留位驗收後再批量產 16 張（2026-11-24 定案）
- [ ] 16 張主圖（16 型各一張，單一風格）就位；同一張供 Wallet poster 與生成卡使用
- [ ] `seed = hash + time` 選框／排序
- [ ] Rewarded 一次解鎖一張卡；存相簿與 Add to Wallet 共用同一次解鎖
- [ ] 存相簿用 `UIImageWriteToSavedPhotosAlbum`；不做 `UIActivityViewController`／IG 分享
- [ ] 16 張預簽 `.pkpass` + `PKAddPassesViewController`
- [ ] 報告 `1080×1920` 存相簿
- [ ] 圖只寫 `tmp/`，答案不落盤

## 6 廣告（W2）

- [ ] 三組 Google 測試 ID 先跑通（App／Rewarded／Banner）
- [ ] Banner：測驗中 + 結果頁共用 1 unit
- [ ] Rewarded：`fastmbti_Card_Generate`，新型解鎖生成；同型解鎖後免費
- [ ] Rewarded 連續失敗 2 次 → grace unlock（所有使用者同一規則）
- [ ] `Info.plist`：`GADApplicationIdentifier` + `SKAdNetworkItems`
- [ ] UMP 同意（EEA/UK）+ 美國州別 opt-out
- [ ] `MaxAdContentRating = G`；不取 IDFA、不彈 ATT
- [ ] 獎勵回調成功後才切正式 ID（上線前切）

## 7 IAP（W2）

- [ ] 本機 `.storekit` 跑通購買
- [ ] `Restore Purchases` 按鈕
- [ ] 沙盒買過 → 刪 App → 重裝 → Restore 回來
- [ ] IAP = 去廣告 + 性格對照報告 + 全 16 型解鎖
- [x] 本機資料：`contextResults`／`unlockedTypes`／`walletAddedTypes`／`quizVersion`；`ads_removed` 只當 cache
- [x] `quiz_progress` 只存 `{context, currentID}`，重新開始／進結果頁清除；買 IAP 不清進度
- [ ] 不存答題過程、不上傳；只存型別＋時間；widget 每脈絡各自型別
- [ ] 無帳號：重開有記錄、刪 App 消失；報告可存圖；購買頁寫明需重測
- [ ] StoreKit `currentEntitlements` 當 IAP 真相

## 8 隱私（W2）

- [ ] `PrivacyInfo.xcprivacy`：一般 `UserDefaults` `CA92.1`；App Group `1C8F.1`
- [ ] App Privacy 標籤：`Device ID` + `Advertising Data` + `Diagnostics`
- [ ] `NSPrivacyTracking = false`
- [ ] `ITSAppUsesNonExemptEncryption = NO`
- [ ] `NSPhotoLibraryAddUsageDescription`（僅存圖時彈）

## 9 商店素材與 ASO（W3）

- [ ] Icon 1024×1024（無 alpha、無圓角）
- [ ] 截圖 6.9" + 6.5"，各 4–6 張，真機畫面，`en`／`zh-Hant` 各一組
- [ ] App Preview（選配，必須 app 實錄）
- [ ] 名稱不翻譯；subtitle／描述各自寫（功能 → 報告／Wallet → 免責 → 廣告說明）
- [ ] keywords 各 ≤100 字、不含商標
- [ ] 分級問卷（含 Advertising 能力）→ `13+`
- [ ] Review Notes：三脈絡、2/3 脈絡報告、Banner／Rewarded／IAP 位置、三個 widget、grace unlock、免責位置

## 10 QA 與送審（W4）

- [ ] 三脈絡 × 18 路徑重點實機各走一遍
- [ ] 舊機測試：iPhone SE 3、iPhone 12（發熱、記憶體）
- [ ] 崩潰率、2 語切換、AdMob 填充、Restore、Reduce Motion 全測
- [ ] 同型不二次廣告、新型才廣告、連續失敗 grace unlock
- [ ] 2/3 脈絡報告、3/3 升級、IAP 解鎖、報告存圖
- [ ] 三個 widget 各自脈絡、未測 fallback、重測更新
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
- [ ] ASO＋Wallet QR 迭代開始跑（無 IG 分享迴圈）
- [ ] `ja`／`ko` 評估是否開（等 en/zh-Hant 完整再補）

## 12 題庫（對照 `quiz/quiz_tree.md`）

- [x] 20 node、18 路徑、16 型全可達
- [x] 89 key 四語表完成、敏感詞全替換
- [ ] 16 段 `type.<ID>.analysis` 紅線掃描（無 MBTI／精準／很準）
- [ ] 153 key 現況 → 加 16 analysis → 169 key 進 catalog
- [ ] 結果頁翻卡＋分析段落實機截圖

## 13 widget（逐步驟見 `widget.md`）

- [x] 前置：`git init`（`c5482ce`）、App Group `group.app.fastmbti.ios`、widget bundle id `app.fastmbti.ios.widget`（Developer Portal 已註冊）
- [x] 骨架：extension target（2026-11-23，`FastMBTIWidget`，含 Embed Foundation Extensions）、App Group capability（主 App 與 widget 都有 entitlements）、版本號一致（1.0 / 1）；`xcodebuild` Debug 模擬器 build 通過
- [x] 實機（2026-11-23／24）：Ahpey（iPhone 15 Pro, iOS 27.2.1）註冊到 Developer、開 Developer Mode、`devicectl` 裝機；主畫面與鎖屏都加得到 widget，顯示 `today's meme`／寫死句子／INTJ／日期，無裁切（§3 step 5）
- [ ] 留 v1 確認（2026-11-24）：widget 列首發，對應 `launch.md` B8，不降 v1.1
- [ ] 三個 widget：以前／現在／別人眼中的你，各自讀 App Group `widgetType.past/.present/.social`；不做 selector
- [ ] 玩家手動加入主畫面；App 提供三個 widget 的加入說明
- [ ] 資料：`FastMBTICore` 加句子庫 resources（SPM `Bundle.module`）+ `QuoteStore`；`day-of-year`（1–365）+ 型別 → 固定 key（`quotes.md` §9），禁隨機
- [ ] 資料：每個脈絡完成／重測只更新該脈絡型別，並重排該 widget timeline
- [ ] 資料：未測脈絡 fallback 句 + 導向 60 秒測驗（`widget.md` §4 step 3）
- [ ] 畫面：`small`、`rectangular`、深色、Clear／Tinted、`containerBackground`、`widgetAccentable()`；最長句不截斷、不縮成螞蟻字
- [ ] 換句：一次交 365 天 entries、`policy = .after(第 365 天)`、啟動比對 >300 天重交；跨年到 day-of-year 1 不跳號、偽時間、跨時區、低耗電測試
- [ ] 通知：權限在「測驗完成、看到結果卡片之後」請求（2026-11-24 定案）；09:00 排程、內容=「現在的你」當天句、關閉開關；被拒不影響 widget
- [ ] 合規：App Group UserDefaults 用 `1C8F.1`、extension 自己的 `PrivacyInfo.xcprivacy`、不 link `AdsManager`（`2.5.18` 零廣告）
- [ ] 實機後續：換型後 widget 是否即時更新、飛航模式、低耗電（widget.md §9 測試矩陣）
- [ ] 送審：測試矩陣、截圖、TestFlight
- [ ] **B8 驗收**：三個 widget 各自脈絡的型＋`small`／`rectangular` 正常＋extension manifest 齊 → 才能勾 `launch.md` B8

## 14 句子庫（對照 `quotes.md`）

- [x] 範圍定案（2026-11-24）：每型 365 句、`day-of-year` 定址；`en`／`zh-Hant` 各 5,840 句；`zh-Hans` 不同步擴寫
- [ ] **A1 重寫（2026-11-25 定案寫法）**：舊 5,840 句模板草稿已作廢；按「單句內心 OS」規則重寫每型 365 句，寫入 `quotes.md` §7.1
- [x] 批次 prompt pipeline 就位（`quotes.prompt.md`、`scripts/quotes_prompt.py`、`scripts/quotes_check.py`；單型 × ≤20 句，day/scenario 由腳本配）
- [ ] INTJ 365 句聲音確認（已產、21 批 checker PASS；`quotes.md` §7.1）
- [ ] INTP 365 句聲音確認（已產、21 批 checker PASS；`quotes.md` §7.1）
- [ ] 其餘 14 型 365 句（舊示範句一併重產）；每完成一型先抽 5 句確認再繼續
- [ ] 場景卡重建：`quotes.scenes.md` 改為 `場合 | 自我欺騙 | 荒謬角度`，每型 30 場合 × 12 角度 = 360 組合
- [ ] `en` 5,840 條逐句跑六條驗收（2026-11-23 已跑 seed 480 的衝突／標籤／重複三種檢查並修 25 條）
- [x] `zh-Hant` seed 480 條照場景卡重寫（2026-11-23，台灣腔 · 嗆 · 最長 22 字、零重複、零簡體詞）
- [ ] `zh-Hant` 5,840 條逐句驗收（重寫後仍待逐句過六條驗收＋兩反應測試）
- [ ] **硬 gate**：兩反應抽讀（`quotes.md` §12.1，每語 16 句／每型 1 句，兩語分開由不同受測者測，合計 32 句，達標率 ≥ 70%）。**未通過不得進 `xcstrings`**
- [ ] 語氣門檻：`en`／`zh-Hant` 各抽 5 條給使用者確認
- [x] 場景卡 480 張（`quotes.scenes.md`，16 型各 30 張，嘲點角度覆蓋已驗證，保留為 seed）
- [ ] 場景卡改組合式（型別聲音 × 標籤動作 × 場景槽），覆蓋每型 365 句（2026-11-24 定案）
- [ ] 每條標 `spicy`／`clean`（5,840 列全部要有值）
- [ ] 進 `xcstrings`（`quote.<type>.<label>.<idx>`，`en`／`zh-Hant`，state `translated`；`zh-Hans` 不進）；**前置：硬 gate 必須已通過**
- [x] `zh-Hans` 480 條已寫滿（保留不上架、不擴寫）
- [ ] 最長／最短句各 3 條做 `small` 與鎖屏截斷測試
- [ ] **B9 驗收**：句子庫 `en`／`zh-Hant` 各 5,840 條六條驗收＋兩反應測試通過 → 才能勾 `launch.md` B9
