# fast mbti — 未完成進度

> **本檔唯一職責：未完成進度。** 只有勾選框與一行動作，不寫規則、不寫數字、不寫理由。
> 已完成項與定案已移入 `docs/guide/spec.md`（含 Wallet／widget／句子庫各專檔），ID 對帳見 `ids.md`，門檻見 `launch.md`（2026-12-28 整理）。

## 3 i18n 與 catalog（W1）

- [ ] 膨脹測試：標題 +40%、按鈕 +30%，`ViewThatFits`，不寫死 `lineLimit`（要含 zh-Hant）（B6）
- [ ] 翻譯流程走 `xcstrings` → `XLIFF` → `TranslationSession` → 人工複核（新字串適用）
- [ ] 商品頁 2 語（subtitle／描述／keywords 各自寫，不直翻）

## 5 生成圖與 Wallet（W2）

- [ ] `seed = hash + time` 選框／排序

## 7 IAP（W2）

- [ ] ASC IAP description／審核截圖要列到 AI 個人化報告（每日 3 次／每月 20 次配額）（送審前）

## 9 商店素材與 ASO（W3）

- [ ] 截圖 6.9" + 6.5"，各 4–6 張，真機畫面，`en`／`zh-Hant` 各一組
- [ ] 名稱不翻譯；subtitle／描述各自寫（功能 → 報告／Wallet → 免責 → 廣告說明）
- [ ] keywords 各 ≤100 字、不含商標
- [ ] Review Notes：三脈絡、2/3 脈絡報告、Banner／Rewarded／IAP 位置、widget「現在的你」、grace unlock、免責位置

## 10 QA 與送審（W4）

- [ ] 三脈絡 × 18 路徑重點實機各走一遍
- [ ] 舊機測試：iPhone SE 3、iPhone 12（發熱、記憶體）
- [ ] 崩潰率、2 語切換、AdMob 填充、Restore、Reduce Motion 全測
- [ ] 同型不二次廣告、新型才廣告、連續失敗 grace unlock
- [ ] 2/3 脈絡報告、3/3 升級、IAP 解鎖、報告存圖
- [ ] widget「現在的你」：已測 present 型別、未測 fallback、重測更新
- [ ] 送審前逐項核對 `launch.md` §3 的 B6、B8（B1–B5、B7、B9 已完成）
- [ ] Archive → TestFlight 內部 → Review Notes → 送審
- [ ] 送審前確認 Release 產物 AdMob App／Banner／Rewarded ID 為正式值（機制已自動分流，見 `docs/guide/spec.md` §1）
- [ ] 確認不靠遠端開關功能（送審內容 = 上線內容）
- [ ] Archive 驗證 `PrivacyInfo.xcprivacy` 與 `ITSAppUsesNonExemptEncryption` 實際帶入（規格見 `docs/guide/spec.md` §1）

## 11 上線後（W6+）

- [ ] 7 天指標看板建好（門檻數字見 `launch.md` §4）
- [ ] AdMob app 驗證通過、`app-ads.txt` 已抓
- [ ] `en`／`zh-Hant` 報表分開建（D1、填充、IAP 轉換）
- [ ] 首月不改廣告頻次，先建立 baseline
- [ ] 收款驗證當獨立里程碑（第一次出帳 2–3 個月）
- [ ] ASO＋pass 背面 App Store 連結迭代開始跑（無 Wallet QR、無 IG 分享迴圈）

## 13 widget（逐步驟見 `docs/guide/widget.md`）

- [ ] 實機後續：換型後 widget 是否即時更新、飛航模式、低耗電（`widget.md` §9 測試矩陣）
- [ ] 送審：測試矩陣、截圖、TestFlight
- [ ] **B8 驗收**：單顆「現在的你」widget 顯示 present 最新型當日句（未測 fallback）＋`small`／`medium` 正常＋extension manifest 齊 → 才能勾 `launch.md` B8（以前／別人眼中的你延後）

## 14 句子庫（對照 `docs/guide/quotes-v10.md`）

- [ ] 每型至少 3 句給該型本人確認（看得懂／被說中）（B9 waiver 延至 TestFlight 補驗）
