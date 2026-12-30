# 已確定規格

> 本檔保存已定案的產品規格，移自 `docs/plan/spec.md` §0、§0.5 及各節定案項。未完成事項仍留在 spec.md。

## 0.5 已鎖定規格（之後改動要改這張表）

| 項目 | 決定 |
|---|---|
| UI／UX 改版方向（2026-12-28 定案，待實作） | 溫暖紙藝風格，保留 iOS 原生操作。三視角固定依「現在 → 以前 → 別人眼中」完成。 |
| 結果頁主操作 | 1/3 測以前、2/3 測別人眼中的自己（保留初步報告入口）、3/3 查看完整比較報告。卡片、Pro、重測為次要操作。 |
| 卡片預覽 | 卡背固定顯示 Logo 封面；未解鎖不顯示完整卡片，看廣告後取得完整卡片、存圖與 Wallet。已解鎖該型或 Pro 可直接取得。 |
| 同型專屬解讀 | 以前與現在同型時，免費摘要先說明相同之處；看廣告解鎖新增的同型專屬分析。報告已解鎖或 Pro 直接閱讀。2/3 即須有新增內容，不能依賴第三視角。 |
| 完成三視角後的首頁 | 顯示三視角人格總覽與「現在的你」每日金句，主操作為查看比較報告。首頁與 Widget 共用 `QuoteTimeline`；跨日、回前景、切換語言及重測後重新取得當日句。 |
| 深色模式（待實作） | 介面跟隨系統淺色／深色外觀，紙藝卡片保留淺色原圖。 |
| 介面配色 | 全 App 使用 2–3 個和諧色系：暖米白、深棕、陶土棕。深淺模式沿用同色系調整明度。首頁與報告不按視角分色；以現在為基準，相同面向的相同字母同色，只標示有差異的字母並加底線。三型相同時整組同色。 |
| 比較報告摘要 | 2/3 只比較以前與現在；3/3 在同一段摘要中加入「你推測的『別人眼中的你』」與現在的異同。依實際結果區分三者相同、以前與現在相同但第三視角不同、以前與現在不同但第三視角與現在相同、兩組比較皆有差異。第三視角不代表他人實際評價。 |
| 主名 | `fast mbti`（已知含 `MBTI` 商標、風險自負；`Myers-Briggs`、`16Personalities` 不入名、不入 keyword） |
| Bundle ID | `app.fastmbti.ios`（上架前定案） |
| 最低版本 | **iOS 18.0**（不用 17；`iOS 26` 與 `iOS 27 posterGeneric` 專屬 API 只留 `@available` hook；pass 檔靠 `posterGeneric` + `generic` 雙樣式相容，不再拉高最低版本） |
| 語言 | 上架 **`en` / `zh-Hant`** 兩語同版送審（不分批），`String Catalog .xcstrings`，`Base = en`；`zh-Hans` 不做（舊 480 seed 已於 2026-11-25 移除）；`ja`/`ko` 已從 shipping catalog 刪除，譯文不另存（不進任何 target Resources／bundle，不產 `lproj`），之後也不再重開（2026-12-27 定） |
| 測驗 V2（方向定案，待試測與實作） | [Quiz V2](../plan/quiz/quiz_v2.md)：每視角 16–24 題，四軸獨立計分與動態補題；兩個情境選項＋都差不多；三視角同概念不同情境；主要人格、四軸依據與相近型。 |
| 測驗 V1（現行程式） | 同一棵決策樹 3–6 題直出 16 型；三脈絡依現在→以前→別人眼中完成，完成後可重測；根 `你奇怪嗎？`，分支即機制，無軸分/強度 |
| 測驗分支決策 D1–D3（2026-12-28 定） | D1：`easygoing` 先分 E/I，自己靜一靜 → `ISFJ`、找人聊聊天 → `school`。D3：`school` 用人文社科閱讀情境分 N/S，背後的模式 → `ENFJ`、具體的事例 → `ESFJ`；`type.ESFJ.text` 改為「小事都記得，人情滿分。／You remember the little things.」。D2：`cry`／`stone`／`money`／`impose` 保留單按鈕過場，改用吐槽題目＋接梗按鈕，不提供分類資訊。分支只對齊候選型偏好，不宣稱測驗準確率；題庫文案與拓樸以 `docs/plan/quiz/quiz_tree.md` 為準。 |
| 弱代理分支重設計（2026-12-29 定） | `horoscope` 改問先看感應（F→`ENFP`）或證據（T→`ENTP`）；`machine` 改問先查哪裡壞了（S→`ISTP`）或為何壞掉（N→`INTP`）；`loud` 改問先說出來（E→`ESTJ`）或先想一想（I→`ISTJ`）。保留 node ID 與分支；單題仍屬推測，不宣稱準確率。 |
| 定位 | **純娛樂玩梗**：16 型梗文案＋結果分析＋Wallet；禁寫「精準／很準／MBTI 診斷」 |
| 結果 | 翻卡動畫→4 字母→`title`／`text`／`analysis` 段落＋免責；**無強度、無不穩/亂答標記**；不做分享卡 |
| 變現 | AdMob Banner（測驗中＋結果頁）＋ Rewarded 1 點（`fastmbti_Card_Generate`，新型解鎖生成）＋ StoreKit 2 `$2.99`（去廣告＋性格對照報告＋AI 個人化報告每日 3 次／每月 20 次＋全 16 型解鎖；2026-12-19 定案） |
| 廣告解鎖 | 免費版每個**新型**看一次 rewarded；同型解鎖後無限生成／存圖／加 Wallet；連續失敗 2 次顯示 grace unlock（所有使用者同一規則） |
| 報告 | 2 個脈絡即可生成；3 個脈絡完整三視角；不以不同型數當解鎖條件，同型另走同型報告；免費看類型差距 teaser，IAP 解鎖完整矩陣／解釋／結論；`1080×1920` 可存相簿 |
| 資料 | 三脈絡結果／`unlockedTypes`／`walletAddedTypes` 存本機；無帳號；重開有記錄、刪 App 消失；報告可存圖；IAP `restore` 只恢復資格，不恢復結果。**例外：加入 Wallet 時玩家名字會傳到 Cloudflare Worker 簽章（User Content），Worker 不留檔；配方不保存（刪 App 隨本機資料消失，需重測；2026-12-19 決定不做 private DB）**。詳見 `docs/guide/wallet.md` 隱私與 IAP 定版 |
| 圖片 | 第一版 **256 張** `4:5` 主圖（單型 16＋雙型 256；三型 3840 張 stage3 暫定不處理，見 `docs/plan/add-to-wallet.md`；Wallet poster 與生成卡共用母圖概念，存 CloudKit public DB）；單一 **Collage（拼貼風）**；主圖為**純背景，不含文字／字母／QR，也不留 QR 空白區**；底色紙紋乾淨延伸到四周；生圖工具若只能 3:4，先產 ≥1536×2048 再裁；**pass 無 QR／無條碼**；**不另做 9:16／strip／貼文專用尺寸**；Wallet 圖版定版 C 案（原圖全屏，底部面板半透明毛玻璃）與轉檔管線見 `docs/guide/wallet.md` |
| Wallet 架構（2026-11-26 改案，2026-12-18 分階段定版） | **CloudKit public DB 存圖＋Cloudflare Worker 即時簽章（Worker 代抓圖）；不用 R2；一定要網路**（確保 Rewarded 曝光）；私鑰在 Worker secrets 且必須 Apple 真憑證。第一版 256 組合，三型待後續版本。詳見 `docs/guide/wallet.md` |
| 輸出 | 只做「存相簿」＋「Add to Wallet」；**不做 IG／Facebook 直接分享**，也不做 `UIActivityViewController` |
| Widget | v1 單顆「現在的你」（`FastMBTIWidgetPresent`），只讀 present 最新型；未測 fallback；`small`／`medium`；玩家手動加；零廣告；以前／別人眼中的你兩顆延後（見 `docs/guide/widget.md`） |
| 平台 | **iPhone only**（不做 iPad／Catalyst／原生 macOS；Mac 另行決定） |
| 地區 | 首發**不開中國區**，不買量 |

## 1 定案補充

| 項目 | 決定 |
|---|---|
| 定價方式（2026-11-24 定案） | App Store Connect 以 USD price tier 設 `$2.99`，其他地區由 Apple 自動匯率換算，不手動逐區改價。調價門檻：實測轉換率 <1.3% 才降回 `$1.99`；>2.5% 可測 `$3.49`。 |
| 隱私標籤＋manifest（2026-12-23 定版，已發布） | App Privacy：`Device ID`＋`Advertising Data`＋`Diagnostics`＋**User Content**（加入 Wallet 的名字與 AI 報告表單的工作／滿意度／興趣／人生狀態／年齡區間傳 Worker；Worker 不留檔，配方不保存，刪 App 需重測），皆 Not Linked、Not Tracking；不勾「Data Used to Track You」、不彈 ATT，以 AdMob SDK manifest 實際宣告為準。`PrivacyInfo.xcprivacy`：App 本體 UserDefaults `CA92.1`、widget App Group `1C8F.1`；`NSPrivacyTracking=false`、`ITSAppUsesNonExemptEncryption=NO`、`NSPhotoLibraryAddUsageDescription` 僅存圖時彈（code 已就緒，待 Archive 驗證實際帶入）。 |
| 商標備案（2026-11-24 定案） | `5.2.1` 退件時 Name 改 `Fast Type`，subtitle／keywords／描述／截圖同步清 `MBTI`；Bundle ID `app.fastmbti.ios` 不變，不需重建 Identifier／App ID，以版本更新送審。 |
| 商標例外（2026-11-27） | Wallet pass 的 `organizationName`／footer 用 `fastmbti`（含 `MBTI`），使用者知情接受保留；`Fast Type` 仍為商店備案名，見 `docs/guide/wallet.md` Pass 內容定版。現名 `fast mbti` 含 `MBTI` 商標風險已告知、使用者決定採用、不找律師、風險自負。 |
| `app-ads.txt`（2026-11-25） | 抓取成功，Developer Website 與網域一致（launch B2 已勾）；AdMob 爬蟲驗證待上架後。 |
| 4.2 維持小 app（2026-11-21 定案） | 不補雜項功能，維持小 app；以三脈絡、2/3 脈絡報告、widget「現在的你」為差異點。被退才補 16 型圖鑑／結果解釋頁。 |
| 廣告合規（2026-12-28 定版） | UMP：App 啟動先更新同意狀態，通過 `canRequestAds` 才啟動 MobileAds；EEA/UK/瑞士顯示同意表單（Consent／Do not consent／Manage options）、美國受管制州顯示隱私選項（首頁 `Ad privacy options`），其他地區不顯示；更新失敗或 `canRequestAds=false` 時不載 Banner／Rewarded；廣告請求帶 `npa=1`（非個人化）。`MaxAdContentRating = G`；不取 IDFA、不彈 ATT、不標 child-directed（不進 Kids 類別）；敏感類別全封鎖（Standard 11 類＋Gambling & Betting）。Banner 只在測驗中＋結果頁（picker 不載），Rewarded 新型解鎖、同型免費、連續失敗 2 次 grace unlock。AdMob 後台 Privacy & messaging：European regulations（EEA+UK+Switzerland、Do not consent 全國開啟、Close Off）與 US state regulations（All current and future supported US States）均綁 `fastmbti` 並已發布。Debug／Release 以 `#if DEBUG` 自動分流測試／正式 ID；Debug 真機以 IDFV 自動註冊 UMP 測試裝置（環境變數 `UMP_REGION`／`UMP_TEST_ID` 僅 Debug）。 |
| 資料儲存（2026-12-29 更新） | 本機 UserDefaults：`contextResults`（脈絡→型別＋時間）、`unlockedTypes`、`walletAddedTypes`、`quizVersion`；`ads_removed` 只當 cache，IAP 真相是 StoreKit `currentEntitlements`。`quiz_progress` 暫存 `{context, currentID, path}`，`path` 為已走過的節點 ID，可推知選擇；重新開始／完成該次測驗清除，買 IAP 不清。不上傳路徑或答案；App Group 型別按脈絡存，v1 widget 只讀 present。無帳號：重開有記錄、刪 App 消失（配方不保存、刪 App 需重測，購買頁明示）。IAP Restore 沙盒實測（2026-12-19）：購買→刪 App→重裝啟動自動同步權益，不需手動點 Restore（按鈕保留）。圖只寫 `tmp/`。 |
| 測驗導航 V1 | 回首頁保留進度；上一題跳過單選項過場並移除後續路徑。已答題數只計多選項節點，與視角進度分列。舊進度只回推唯一可確定的歷史；合流點 `cry` 可續測，隱藏未知題數並停用上一題。 |
| 第一輪版面驗收（2026-12-29） | iPhone SE 3 模擬器（iOS 26.2、AccessibilityXL）：英文報告 `Past / Now / Others` 同行且無重疊。測驗長題按可用寬度調整字級；使用 50 pt 測試 Banner，`en`、`zh-Hant` 各 20 個節點、37 個選項均可捲至廣告上方並通過 `isHittable`。正式廣告填充與全畫面 B6 另驗。 |
| ASC 定案（2026-12-23 已存） | 分類 Primary `Lifestyle`／Secondary `Entertainment`；分級 `13+`（問卷計算 9+，Override 至 13+）；首發不開中國區。值與網址見 `docs/plan/ids.md` §7。商店截圖規格：真機畫面 6.9"（1320×2868）＋6.5"（1242×2688），各 4–6 張、`en`／`zh-Hant` 各一組，不做 6.7"；App Preview v1 不做（2026-12-19 定；若要做需 15–30 秒 app 實錄）。 |

## 2 文案紅線（違反任一項就不上架）

- 不出現 `MBTI`、`Myers-Briggs`、`16Personalities`、`Enneagram`（名稱、subtitle、keywords、描述、截圖、App 內都算）。
- 不寫「精準」「科學」「準確率 X%」「很準」；只寫「玩梗用，非心理診斷」＋ `entertainment only`。
- 圖片不得合成、不得標價、不得放其他平台 logo。
- 商店截圖與 metadata 不出現粗口（`2.3.8`）。
- 結果頁 `type.<ID>.analysis` 只做「玩梗性格特寫」，不寫心理診斷、分數、百分比重；「別人眼中的你」保留標題，但不得寫成他人實際評價。

### en 文案校對規則（2026-12-27 首輪校對定版）

- 流程：`zh-Hant` 人工寫定稿；`en` 由 AI 翻譯後逐句校對（自己＋AI，不另找母語者，2026-12-19 定），改動清單經確認才寫入 catalog（首輪 282 keys 中修訂 21 keys）。
- 完整句：`en` 用完整自然句（「Watch an ad to generate a card」），不用電報式省略（「Watch ad to generate」）。
- 標點：完整句以句號結尾；短按鈕詞不加句號（`Yep`/`Nope`）；同組錯誤訊息句式一致。
- 命名平行：脈絡標題 `Present you` / `Past you` / `How others see you`（sentence case）；`type.*.title` 用短名詞標籤（Title Case）且保留 zh 的梗（星座信徒 → `Star Believer`，不寫 `True Believer`）。
- 美式與在地用詞：`en` 用美式拼字與詞彙（如 `cilantro` 不用 `coriander`）；`zh` 用台灣詞（伺服器、設定、訊息、影片），不用陸語（服務器、设置、消息、视频）。
- 用語連動紅線：不寫 `MBTI results`（consent 用 `quiz results`／測驗結果）；免責只寫「玩梗用，非心理診斷」。
- `analysis` 英譯：保留 zh 的比喻系統（script／story 等梗不換題），en 字元數約為 zh 的 3 倍為正常，以排版可讀為準。
- 死字串：catalog key 若無 Swift 引用應刪除，不留孤兒字串（`ui.privacy.note` 前例）。

## 3 Debug 真機驗證紀錄（2026-12-30）

- 裝置：iPhone 15 Pro「Ahpey」（UDID `00008130-001818D92230001C`，iOS 27.2.1）。
- StoreKit 設定：`FastMBTI.xcscheme`／`FastMBTIUITests.xcscheme` 的 `.storekit` 參照改為 `../../App/FastMBTI/FastMBTI.storekit`（相對於 `.xcodeproj/project.xcworkspace/`）；Xcode Issue 消失，本機 `.storekit` 在 Debug 生效。
- 結果頁卡背固定 `Image("Logo")` 封面；角色圖只出現在解鎖／Pro 的卡片 sheet。實機確認卡背為 Logo、生成卡片有真實圖片。
- 實機 Debug AdMob（測試 ID）：首頁無 Banner、結果頁有 Banner；完整看完 Rewarded 解鎖 ESTJ（`unlockedTypes` 寫入）。
- 廣告逾時與 grace unlock：以 Debug launch arg `-uiTestAdTimeout` 重現卡片生成逾時 Alert「卡片生成逾時，要再試一次嗎？」，按「重試」第 2 次連續失敗觸發 grace unlock ENFP；測後已從 scheme 移除 arg。`prefs.plist` 最終 `unlockedTypes = ["ENFP","ESTJ"]`、`ads_removed = false`。
- 自動測試：`xcodebuild build` 成功；卡片／逾時／結果頁 5 個＋付款頁／Restore／AI 購買提示 3 個 UI tests 共 8/8 通過；scheme 修正前完整 `FastMBTIUITests` 為 39 passed／1 skipped（缺 dev key）／0 failed。
- 已知限制：Google 測試 Rewarded 廣告無 X／Skip 鈕，無法重現中途關閉；播放完整即自動關閉並發獎勵。Release／TestFlight 的正式 AdMob ID 與真實沙盒 StoreKit 購買／Restore 尚未實機驗。
