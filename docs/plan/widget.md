# widget.md — widget 每日一句：未完成事項

> 2026-12-17 清理：已實作且已確定的事實移至 `docs/guide/widget.md`；本檔只留未完成事項與驗收門檻，節號保留原編號。
> 分工不變：句子內容與寫作規格見 `docs/guide/quotes-v10.md`；上架規則見 `spec.md`；進度勾選見 `todolist.md` §widget。

## 1. 範圍（未完成部分）

- 每天 09:00 本地通知用「現在的你」型：未實作，見 §7。
- **首發 v1**：widget 留在 v1，對應 `launch.md` B8；不降到 v1.1。B8 待 §9 驗收完成。

## 5. 畫面（剩餘）

1. 鎖屏 `rectangular`：同一句，字級降一級。
2. 深色 + `iOS 26` `Clear`／`Tinted` 各出一版單色設計（`containerBackground` 必備）。
3. `widgetAccentable()` / `widgetAccentedRenderingMode` 調過，clear 模式不變一坨白。
4. 最長句子（22 字）在 `small` 不截斷、不縮成螞蟻字。

## 6. 換句

1. 一次交目前可用的天數 entries（v10：90 天），`policy = .after(最後一天)`；365 天版本待句子庫擴充。
2. App 啟動比對上次交件日，超過目前天數（v10：90 天）就重交（防凍結）。
3. 偽時間測試：裝置日期推過最後一天仍正常續句；接回第 1 天不跳號（先測 90 天循環）。
4. 跨時區／跨日測試：不重複、不跳號。
5. 低耗電模式測一次，確認不是靠背景更新換句。

## 7. 通知

1. 權限請求放在**測驗完成、看到結果卡片之後**（2026-11-24 定案）：此時型別已寫入 App Group、widget 已有第一句可顯示。不在一開 App 就彈，也不在 `QuizView` 中途彈。
2. 09:00 本地排程，內容 =「現在的你」當天那句，一天一則。
3. App 內關閉開關；換型後重排對應 widget／通知。
4. 通知被拒不得影響 widget（兩者獨立）。
5. 文案直接放句子，不寫「快回來看看」。

## 8. 合規（剩餘）

1. `PrivacyInfo.xcprivacy` 的 `NSPrivacyAccessedAPICategoryUserDefaults` 改用 **`1C8F.1`**（App Group 跨 App/extension；`CA92.1` 只涵蓋 App 本身，寫 App Group suite 屬不符）。
2. 通知內零廣告、零推銷（`2.5.18` 明列 extensions／widgets／notifications）。
3. `App Store` keywords 不塞 `Myers-Briggs`、`16personalities`、`MBTI test`（`2.3.7`）。
4. 送審 Notes 具體描述 widget 功能（`2.3.1`）；句子不得宣稱準確——`1.1.6` 明說「entertainment only」不能免責。
5. 粗口不影響分級：`頻繁的粗口／粗俗幽默` = `13+`（`16+` 只由無限制網頁瀏覽、頻繁醫療資訊、頻繁成熟主題觸發），**維持 `13+`**。
6. 商店文案與截圖**不得出現粗口**（`2.3.8` 要求 metadata 適齡 `4+`），截圖用 `clean` 版句子。

## 9. 送審

1. 測試矩陣：全新安裝、只測一個脈絡、三個脈絡、重測換型、深色、Clear／Tinted、鎖屏、飛航、三個 widget 並存。
2. 截圖含主畫面 widget 實照（三個 context 名稱清楚）；描述提 widget；build 號往上跳，不沿用已送審 build。
3. `TestFlight` 外部測試一輪（驗簽章與版本號）。

## 10. 驗收條件

1. 三個 widget（以前／現在／別人眼中）各自顯示該脈絡最新型的當日句；`small`、`rectangular` 正常；跨裝置同型同錨點日一致（錨點制見 `docs/guide/widget.md`）。
2. v10 的 90 天不凍結；App 超過 90 天未開仍能續句；目前就是 90 天（2026-12-16 確認），365 天版本暫不開。
3. 未測脈絡有 fallback 句 + 導引，不是空白。
4. widget target 不含任何廣告程式碼；extension manifest 齊全。
5. `small` 最長句不截斷；Clear／Tinted 可讀。
6. 重測只更新該脈絡 widget，其他兩個不變；不做 selector／intent。
