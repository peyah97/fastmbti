# widget guide：已實作事實

> 事實基準：working tree code（2026-12-17）。未實作事項見 `docs/plan/widget.md`。
> 2026-12-17 §5 定案見下方「定案規格」；v1 code 已實作，字級等視覺細節待 Xcode 預覽看圖調整。

## 定案規格（§5 設計，v1 已實作）

> 以下定案取代舊寫法；現行數值見下方各節。

- Widget 只做一顆「現在的你」：`WidgetBundle` 只註冊 present，加入選項名「現在的你」。
- 大小只做 Home `systemSmall` + `systemMedium`；不做鎖屏、`large`、`extraLarge`。
- 名稱：`CFBundleDisplayName` = `today's quote`（棄用 `today's meme`）；畫面內無標頭。
- 內容：只顯示型別＋句子；無日期、無標頭。未測 present 的 fallback 照現行引導句。
- 背景簡單純色；字級／行數／長句收縮／深色／Clear・Tinted 細節留設計預覽調整，定版後回填。

## Target

- bundle id `app.fastmbti.ios.widget`；deployment target iOS 18.0（主 App 與 widget 同為 18.0，widget Info.plist `MinimumOSVersion` 18.0）。
- 版本變數 `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` 主 App 與 widget 同值，目前 1.0 / 1；widget Info.plist 以變數引用。
- `CFBundleDisplayName` = `today's quote`。
- Entitlements：主 App 與 widget 皆含 `group.app.fastmbti.ios`。
- Widget target 只 link `FastMBTICore`；widget Resources = `PrivacyInfo.xcprivacy` + `quotes.json` + `Localizable.xcstrings`（catalog 同時綁 App 與 widget 兩個 target，appex 內編譯為 `en`／`zh-Hant` 的 `Localizable.strings`）。
- `PrivacyInfo.xcprivacy` 主 App 與 widget 各一份，皆在各自 target Resources；`NSPrivacyAccessedAPICategoryUserDefaults` reason 兩邊皆 `1C8F.1`。
- `WidgetBundle` 只註冊 present 一個 `StaticConfiguration`，kind = `Context.present.widgetKind`（`FastMBTIWidgetPresent`），顯示名「現在的你」；`supportedFamilies` = `.systemSmall` + `.systemMedium`；無 selector、無 intent。
- Provider 為 `FastMBTIWidgetProvider(context: .present)`；選項名與描述依 App 語言設定（`AppLanguageStore.current()`）讀 catalog（`ui.widget.present.name`／`ui.widget.present.description`），以已解析字串的 `Text(verbatim:)` 傳入 `configurationDisplayName`／`description`，不走系統 locale 的 `LocalizedStringKey` 重複 localize：en 顯示「Present You」／「A quote a day, from your current lens.」，其餘顯示「現在的你」／「每天一句，陪你認識自己的型。」

## 資料寫入

- `AppModel.answer()` 測驗完成分支（`ContentView.swift`）依序執行 `results.record`、`store.saveContextResults`、`QuoteCycle.record`、`WidgetTimelineRefresh.reload(for:)`、`store.clearQuizProgress()`；重測走同一路徑。三視角各自保存型別與週期，僅 present 觸發 WidgetKit 刷新。
- 啟動時若 App Group 缺少 present 資料或型別不符，以本機最新結果與其完成日期補回並請求刷新；已有同型週期時保留原起點。
- App Group suite = `group.app.fastmbti.ios`；suite 建立失敗時 fallback `UserDefaults.standard`。
- 鍵：`quoteTypeID.present` / `.past` / `.social`；`quoteCycleStartDate.<context rawValue>` 存 `Date`（`startOfDay`）。
- `QuoteCycle.record` 語意：同型且錨點存在 = 不寫；換型 = 寫型別並以 `startOfDay(now)` 重置錨點；同型但錨點缺失 = 補寫錨點。

## 句子查詢

- 句子庫：`FastMBTI/Sources/FastMBTICore/Resources/quotes.json`，16 型 × zh 90 句 / en 90 句（SPM `.copy` 註冊於 `Package.swift`）。
- Widget 讀法：`QuoteStore.load(bundle: .main)`，讀 appex 內複製的 `quotes.json`；appex 內無 SPM resource bundle，不使用 `Bundle.module`（`swift test` 與 App 需 `Bundle.module` 時走預設參數路徑）。
- `dayIndex` = `startOfDay(目標日) − startOfDay(錨點日)` 的天數差；陣列 index = `dayIndex mod list.count`（目前 90）。
- 語言：locale identifier 以 `en` 開頭取 `en`，其餘取 `zh`。
- 型別不存在時取排序第一型（`ENFJ`）的 zh 列表；整庫為空時回傳「今天先不要當好人。」；`load` 失敗時 widget 以 `.empty` 走同一佔位句。

## Fallback 與連結

- `QuoteCycle.current` 為 nil（該脈絡未測）時 entry 為 fallback（catalog `ui.widget.fallback`）：zh「完成測驗後，每天一句等你。」／ en「Finish the quiz for a quote a day.」，`type` = ""，`isFallback` = true。已測 entry 的 `isFallback` = false。
- 僅 fallback entry 套 `.widgetURL(WidgetAppLink.openApp)`，URL = `fastmbti://`；無單脈絡 deep link 參數。
- Scheme 註冊：App `Info.plist` 的 `CFBundleURLTypes`（Viewer、名稱 `app.fastmbti.ios`、`fastmbti`）。
- App 端 `onOpenURL` 忽略 URL 內容，呼叫 `showPickerFromWidgetLink()`：`screen = .picker`、`resultSnapshot = nil`、`active` 保留（picker 可 resume）。

## 畫面現行

- 內容只兩元素：型別（非空時顯示，11pt bold、secondary）在上，句子在下；無標頭、無日期。句子字體 `small` 14pt / `medium` 17pt semibold，`minimumScaleFactor(0.75)`，行數上限 `small` 4 / `medium` 3。
- 版面：型別在最上方中央，句子以整個 widget 高度置中（`ZStack` 全幅 `center`、水平置中對齊，不扣除型別列）、`widgetAccentable()`；背景純色系統底 `.containerBackground(.fill.tertiary, for: .widget)`：全彩模式顯示此底，染色／透明（Liquid Glass）模式由系統以玻璃／染色底取代並把 accentable 內容轉單色，不另寫玻璃材質。
- Placeholder：句子讀 catalog `ui.widget.placeholder`（zh「今天先不要當好人。」／ en「Don't be too nice today.」）、型別 `INTJ`。
- 內建 5 個 `#Preview`：`small`（zh 最長句、en 最長句、fallback）與 `medium`（zh 最長句、en 最長句）。

## Timeline 現行

- `getTimeline`：以 `QuoteCycle.timelineDates(from:)` 自今日起交連續 90 筆 `startOfDay` entries，`policy = .after(最後一筆日期)`。每次請求由 `QuoteTimeline` 讀取一次型別、週期起點與語言，共用一次解析的句子庫；未測時直接使用 fallback，不載入句子庫。
- 啟動重交：App 啟動時 `WidgetTimelineRefresh.refreshIfStaleOnLaunch()` 檢查 App Group `widgetTimelineSubmittedDate` 與 `widgetTimelineLanguageIdentifier`，無紀錄、距今 ≥90 天、或語言組別改變（en↔非 en）時重排 present widget 並寫入當日日期與目前語言；只有 present 的刷新請求可更新這組戳記。
- `getSnapshot`：回傳 `entry(for: Date())`。
- 實機驗證（2026-12-17）：偽時間、改時區、低耗電三項通過。

## 語言現行

- 設定存 App Group `appLanguagePreference`（`zh-Hant` / `en`）；未設定時以裝置語言為初始值，設定後只跟 App 設定、不跟電話語言。
- App 首頁語言切換（`ContextPicker` 的 segmented picker）變更時：寫入設定、同步 `ContextCopy.locale` 與根目錄 `\.locale` environment、重排 present widget 並寫入 timeline 戳記。
- `ContextCopy.string` 直接讀取所選語言的 `Localizable.strings`（`String(localized:locale:)` 實測不切換字串表，查無 key 時才 fallback 系統字串）。
- Widget 的句子、fallback、選項名、描述讀同一設定；fallback／placeholder／選項名／描述不寫死，改由 `WidgetCopy`（`FastMBTIWidget.swift`）仿 `ContextCopy` 直接讀 appex 內所選語言的 `Localizable.strings`；報告與卡片的 locale 來源亦改讀此設定（`AppLanguageStore.current()`）。App 與 widget Info.plist 的 `CFBundleLocalizations` 只列 `en`、`zh-Hant`（不產 `ja`／`ko` 的 `lproj`）。

## 範圍邊界

- 型別來源：該脈絡最新完成結果；完成或重測只寫入該脈絡的鍵、只重排該脈絡的 widget。
- 不做：streak、收藏、多風格、鎖屏 `accessory*`、`large`/`extraLarge`、伺服器、APNs、每日本地通知（2026-12-17 取消）、selector、互動按鈕元件（fallback 的整顆 `widgetURL` 除外，見上）；日期顯示與畫面標頭。
