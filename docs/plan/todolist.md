# fast mbti — 未完成進度

> **本檔唯一職責：未完成進度。** 只有勾選框與一行動作，不寫規則、不寫數字、不寫理由。
> 已完成項與定案已移入 `docs/guide/spec.md`（含 Wallet／widget／句子庫各專檔），ID 對帳見 `ids.md`，門檻見 `launch.md`（2026-12-28 整理）。

## Quiz V2｜[判定規格](quiz/quiz_v2.md)・[繁中題庫](quiz/quiz_v2_zh.md)

### 樣題試玩

- [ ] 用繁中對照樣題製作紙藝角色與分段進度條原型
- [ ] 試玩連續補題，確認玩家看得懂已答題數與剩餘範圍
- [ ] 訪談試玩者，確認笑點、選擇理由與視角理解
- [ ] 依試玩結果修訂題幹語氣與回合回饋

### 題庫與試測

- [ ] 逐題審查偏好軸、情境干擾與選項對等性
- [ ] 依試玩回饋修訂「現在的你」基本題與共用旁白
- [ ] 改寫其餘視角基本題與全部補題
- [ ] 試測完整流程，分開分析遊戲體驗與回答偏移
- [ ] 依試測結果校準補題、未定與相近型規則
- [ ] 完成英文在地化與雙語理解訪談
- [ ] 用獨立樣本驗證重測穩定性、外部效度與雙語可比性

### App 實作與驗收

- [ ] 同步雙語 catalog 與題庫計分對照
- [ ] 實作四軸計分、補題及自動測試
- [ ] 串接回合介面、改答、續測與舊版進度
- [ ] 串接回答依據、相近型與跨視角報告
- [ ] 驗收未定結果、卡片、Wallet、Widget 與既有權益
- [ ] 定版後同步商店截圖與題數文案

## UI／UX｜第二輪設計

- [ ] 首頁與結果頁套用溫暖紙藝風格，結果頁卡背固定 Logo 封面，未解鎖看廣告取得完整卡片，已解鎖或 Pro 可直接取得
- [ ] 支援系統深色模式，保留淺色紙藝卡片；檢查文字、按鈕、進度及廣告區對比
- [ ] 報告先呈現摘要再顯示四軸差異，確認完成第三視角與重測後摘要立即更新
- [ ] 統一 Pro 入口與購買頁文案，列出一次購買、解鎖內容、AI 額度與恢復購買
- [ ] 主流程驗收後再評估卡片原生分享、觸覺回饋與轉場動畫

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

- [ ] 實機驗收三視角基本題、補題、平手、續測與重測
- [ ] 舊機測試：iPhone SE 3、iPhone 12（發熱、記憶體）
- [ ] 崩潰率、2 語切換、AdMob 填充、Restore、Reduce Motion 全測
- [ ] 同型不二次廣告、新型才廣告、連續失敗 grace unlock
- [ ] 重跑完整 `FastMBTIUITests`（scheme StoreKit 路徑修正前為 39 passed／1 skipped／0 failed，skip 為缺 dev key 的 `testAIGenerateSuccessWithForceProAndDevKey`）
- [ ] 實機重驗 Rewarded 中途關閉不解鎖（`.cancelled` 路徑；Google 測試素材無 X／Skip，需正式可跳過素材）
- [ ] Release／TestFlight 實機驗正式 AdMob ID 與真實沙盒 StoreKit 購買／Restore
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

- [ ] 實機比對首頁與 Widget 跨日、換語言、重測換型後的當日句，驗證飛航模式及低耗電（`widget.md` §9 測試矩陣）
- [ ] 送審：測試矩陣、截圖、TestFlight
- [ ] **B8 驗收**：單顆「現在的你」widget 顯示 present 最新型當日句（未測 fallback）＋`small`／`medium` 正常＋extension manifest 齊 → 才能勾 `launch.md` B8（以前／別人眼中的你延後）

## 14 句子庫（對照 `docs/guide/quotes-v10.md`）

- [ ] 每型至少 3 句給該型本人確認（看得懂／被說中）（B9 waiver 延至 TestFlight 補驗）
