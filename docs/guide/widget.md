# widget guide：已實作事實

> 事實基準：working tree code（2026-12-17）。未實作事項見 `docs/plan/widget.md`。

## Target

- bundle id `app.fastmbti.ios.widget`；deployment target iOS 18.0（主 App 與 widget 同為 18.0，widget Info.plist `MinimumOSVersion` 18.0）。
- 版本變數 `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` 主 App 與 widget 同值，目前 1.0 / 1；widget Info.plist 以變數引用。
- `CFBundleDisplayName` = `today's meme`。
- Entitlements：主 App 與 widget 皆含 `group.app.fastmbti.ios`。
- Widget target 只 link `FastMBTICore`；widget Resources = `PrivacyInfo.xcprivacy` + `quotes.json`。
- `PrivacyInfo.xcprivacy` 主 App 與 widget 各一份，皆在各自 target Resources；`NSPrivacyAccessedAPICategoryUserDefaults` reason 目前兩邊皆 `CA92.1`。
- `WidgetBundle` 註冊三個 `StaticConfiguration`，kind 由 `Context.widgetKind` 提供：`FastMBTIWidgetPast` / `FastMBTIWidgetPresent` / `FastMBTIWidgetSocial`；顯示名依序為「以前的你」「現在的你」「別人眼中的你」；`supportedFamilies` = `.systemSmall` + `.accessoryRectangular`；無 selector、無 intent。
- 三個 widget 共用 `FastMBTIWidgetProvider(context:)`，只換 context；畫面描述文字「每天一句，陪你認識自己的型。」

## 資料寫入

- 唯一寫入點：`AppModel.answer()` 測驗完成分支（`ContentView.swift`），同一次完成依序執行 `results.record`、`store.saveContextResults`、`QuoteCycle.record`、`WidgetCenter.shared.reloadTimelines(ofKind:)`（只該 context 的 `widgetKind`）、`store.clearQuizProgress()`；重測走同一路徑。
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

- `QuoteCycle.current` 為 nil（該脈絡未測）時 entry 為 fallback：zh「完成測驗後，每天一句等你。」／ en「Finish the quiz for a quote a day.」，`type` = ""，`isFallback` = true。已測 entry 的 `isFallback` = false。
- 僅 fallback entry 套 `.widgetURL(WidgetAppLink.openApp)`，URL = `fastmbti://`；無單脈絡 deep link 參數。
- Scheme 註冊：App `Info.plist` 的 `CFBundleURLTypes`（Viewer、名稱 `app.fastmbti.ios`、`fastmbti`）。
- App 端 `onOpenURL` 忽略 URL 內容，呼叫 `showPickerFromWidgetLink()`：`screen = .picker`、`resultSnapshot = nil`、`active` 保留（picker 可 resume）。

## 畫面現行

- 標題 `today's meme`（`.caption2`、secondary）；句子字體 14pt semibold、`lineLimit(3)`、`minimumScaleFactor(0.8)`；型別與日期（`.date` 樣式）為 `.caption2` secondary。
- 背景：`.containerBackground(.fill.tertiary, for: .widget)`。
- Placeholder：句子「今天先不要當好人。」、型別 `INTJ`。

## Timeline 現行

- `getTimeline`：自今日 `startOfDay` 起 8 筆 entries（offset 0..<8），`policy = .atEnd`。
- `getSnapshot`：回傳 `entry(for: Date())`。

## 範圍邊界

- 型別來源：該脈絡最新完成結果；完成或重測只寫入該脈絡的鍵、只重排該脈絡的 widget。
- 不做：streak、收藏、多風格、medium-large、伺服器、APNs、selector、互動按鈕元件（fallback 的整顆 `widgetURL` 除外，見上）。
