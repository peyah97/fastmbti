# 已確定規格

> 本檔保存已定案的產品規格，移自 `docs/plan/spec.md` §0、§0.5 及各節定案項。未完成事項仍留在 spec.md。

## 0.5 已鎖定規格（之後改動要改這張表）

| 項目 | 決定 |
|---|---|
| 主名 | `fast mbti`（已知含 `MBTI` 商標、風險自負；`Myers-Briggs`、`16Personalities` 不入名、不入 keyword） |
| Bundle ID | `app.fastmbti.ios`（上架前定案） |
| 最低版本 | **iOS 18.0**（不用 17；`iOS 26` 與 `iOS 27 posterGeneric` 專屬 API 只留 `@available` hook；pass 檔靠 `posterGeneric` + `generic` 雙樣式相容，不再拉高最低版本） |
| 語言 | 上架 **`en` / `zh-Hant`** 兩語同版送審（不分批），`String Catalog .xcstrings`，`Base = en`；`zh-Hans` 不做（舊 480 seed 已於 2026-11-25 移除）；`ja`/`ko` 已從 shipping catalog 刪除，譯文不另存（不進任何 target Resources／bundle，不產 `lproj`；日後要開需重譯），等 `en`/`zh-Hant` 完整再評估 |
| 測驗 | 同一棵決策樹 3–6 題直出 16 型；三次脈絡（以前／現在／別人眼中的你）可任意順序、可重測；根 `你奇怪嗎？`，分支即機制，無軸分/強度 |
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
| 隱私標籤（2026-11-24 定案） | 誠實勾 `Identifiers → Device ID`、`Usage Data → Advertising Data`、`Diagnostics`，用途 Third-Party Advertising；不放進「Data Used to Track You」，以 AdMob SDK manifest 實際宣告為準。 |
| 商標備案（2026-11-24 定案） | `5.2.1` 退件時 Name 改 `Fast Type`，subtitle／keywords／描述／截圖同步清 `MBTI`；Bundle ID `app.fastmbti.ios` 不變，不需重建 Identifier／App ID，以版本更新送審。 |
| 商標例外（2026-11-27） | Wallet pass 的 `organizationName`／footer 用 `fastmbti`（含 `MBTI`），使用者知情接受保留；`Fast Type` 仍為商店備案名，見 `docs/guide/wallet.md` Pass 內容定版。現名 `fast mbti` 含 `MBTI` 商標風險已告知、使用者決定採用、不找律師、風險自負。 |
| `app-ads.txt`（2026-11-25） | 抓取成功，Developer Website 與網域一致（launch B2 已勾）；AdMob 爬蟲驗證待上架後。 |
| 4.2 維持小 app（2026-11-21 定案） | 不補雜項功能，維持小 app；以三脈絡、2/3 脈絡報告、widget「現在的你」為差異點。被退才補 16 型圖鑑／結果解釋頁。 |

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
