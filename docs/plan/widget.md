# widget.md — widget 每日一句：未完成事項

> 2026-12-17 清理：已實作且已確定的事實移至 `docs/guide/widget.md`；本檔只留未完成事項與驗收門檻，節號保留原編號。
> 分工不變：句子內容與寫作規格見 `docs/guide/quotes-v10.md`；上架規則見 `spec.md`；進度勾選見 `todolist.md` §widget。

## 1. 範圍（未完成部分）

- **首發 v1**：widget 留在 v1，對應 `launch.md` B8；v1 只做單顆「現在的你」（`FastMBTIWidgetPresent`，`small`／`medium`，見 `docs/guide/widget.md`），以前／別人眼中的你延後；不降到 v1.1。B8 待 §9 驗收完成。

## 8. 合規（剩餘）

1. `App Store` keywords 不塞 `Myers-Briggs`、`16personalities`、`MBTI test`（`2.3.7`）。（待使用者在 App Store Connect 填入）
2. 送審 Notes 草稿（`2.3.1`），§9 送審時貼入；句子不宣稱準確（`1.1.6`）：

> Widget: Add the 'Present You' widget (today's quote) to the Home Screen in small or medium size. After completing the 'Present You' quiz in the app, the widget shows your latest result type and that type's quote for the day; the quote rotates daily on a 90-day cycle and is generated entirely on device. Before the quiz is completed, the widget shows a short prompt that opens the app to the quiz picker. The widget has no ads, buttons, or in-widget controls. Quiz results never leave this device. Quotes are for entertainment only and do not claim psychological accuracy, diagnosis, or treatment.

3. 粗口不影響分級：`頻繁的粗口／粗俗幽默` = `13+`（`16+` 只由無限制網頁瀏覽、頻繁醫療資訊、頻繁成熟主題觸發），**維持 `13+`**。（待使用者在 App Store Connect 分級問卷設定）
4. 商店文案與截圖**不得出現粗口**（`2.3.8` 要求 metadata 適齡 `4+`），截圖用以下 `clean` 選句，正式拍攝留 §9：
   - zh（ISTP）：「朋友傳來說找不到開瓶器，我教他用打火機撬開。」
   - zh（ISTP）：「他打不開罐頭，我拿橡皮筋套一圈轉開。」
   - en（ISTP）："The sink leaked, I took it apart before asking."
   - en（ISTP）："New bike, I rode it and figured it out."

## 9. 送審

1. 測試矩陣（單顆「現在的你」widget）：全新安裝、未測的 fallback、已測 present、重測換型、深色、Clear／Tinted、飛航、多個同款 widget 並存；app 端另驗三脈絡／2–3 脈絡報告。
2. 截圖含主畫面「現在的你」widget 實照；描述提 widget；build 號往上跳，不沿用已送審 build。
3. `TestFlight` 外部測試一輪（驗簽章與版本號）。

## 10. 驗收條件

1. v1 單顆「現在的你」widget 顯示 present 最新型的當日句；`small`、`medium` 正常；未測 present 顯示 fallback；以前／別人眼中的你兩顆延後（見 `docs/guide/widget.md`）；跨裝置同型同錨點日一致（錨點制見 `docs/guide/widget.md`）。
2. v10 的 90 天不凍結；App 超過 90 天未開仍能續句；目前就是 90 天（2026-12-16 確認），365 天版本暫不開。
3. 未測 present 有 fallback 句 + 導引（`widgetURL` 開 App 測驗選擇頁），不是空白。
4. widget target 不含任何廣告程式碼；extension manifest 齊全。
5. `small` 最長句不截斷；Clear／Tinted 可讀。
6. 重測只更新「現在的你」widget；不做 selector／intent。
