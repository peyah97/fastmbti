# 16 型人格脈絡對照遊戲與報告完整計劃書（v1.2）

## 〇、相對 v1.1 的變更與衝突修正
1. 遊玩順序改為 `現在 → 以前 → 別人`，改 enum 順序＋`start(_:)` 門檻；免費與買斷都能完成三測。
2. 雙軌報告，一律手動按「看報告」才進：裝置報告免費看廣告解鎖（買斷免廣告）＋ AI 報告需 IAP 配額（§12）；購買成功回到原畫面，不自動進報告，玩家再按一次。
3. 報告入口兩處：完成第 2／3 步的結果頁、picker（已完成 ≥2 時）。
4. 同一份報告在完成第 3 步後長出第三層，不保留舊版、不做版本切換。
5. 視覺從「3 行 × 4 列膠囊」改為「4 軸 × 3 時間點」時間軸。
6. 維度聯動要做；報告可存照片（動態高度圖片），檔名代入型別。
7. 模板抽取改為固定種子；重測前提示存檔。
8. JSON 全修：繁體化、修正兩句錯向文案、修正 `trailingTemplates["2"]`、補徽章字串。
9. 閱讀節奏放寬為 60–90 秒，無計時器。
10. 語系分階段：目前開放 zh-Hant、en；ja/ko 不做、不再重開。未在清單中的語系隱藏報告入口與付費牆的報告條目。
11. 衝突修正：不持久化報告快取；時間段與視角段用不同種子；匯出維持有上限的單張圖，不自動分頁。
12. 卡片改漸進式揭露：picker 依完成進度逐一出現；hero 加三步說明，保留路線點。
13. 三階段結果頁按鈕依階段定義（免費／買斷差異只在生成卡片與報告頁內鎖定），三階段都有「生成卡片」。
14. 重測提示只在（買斷或該報告組合已看廣告解鎖）且曾看過報告時出現；報告頁解鎖後常駐存照片按鈕與小字提醒，離開時不彈提示。
15. 語系判斷改用 `Bundle.main.preferredLocalizations.first`。
16. 2 步報告檔名不含 `{others}`；收尾金句沿用視角段種子；報告用 sheet；`Info.plist` 文案不改。
17. 連接詞依語系：zh-Hant 用 `、`／`和`，英文用 `, `／` and `。
18. `hasViewedReport` 存 `UserDefaults`（`LocalDataStore.Key`），重開 App 後提示仍有效。
19. 重測提示：存檔成功或拒絕權限都繼續重測，其他寫入失敗才取消；`直接重測` 略過存檔。
20. ResultView 移除「切換」，最多 5 個按鈕（生成卡片、重測、繼續、購買／已購買、看報告；免費點看報告進預覽、頁內看廣告解鎖）。
21. 英文軸標籤首字大寫；en JSON 與 zh-Hant 版做 id parity 檢查。

## 一、核心玩法與順序
1. `Context` enum 宣告改為 `case present, past, social`；`allCases` 即遊玩順序，`rawValue` 不變，既有存檔與 widget key 免遷移。
2. `nextFocus` 改取第一個未完成的 `allCases`；`ContextPicker` 卡片、`playIntro` 動畫同步。
3. `start(_:)` 保留門檻作為安全網；已完成的仍可重測。IAP 不影響能否測試。
4. 完成第 1 步才能開第 2 步，完成第 2 步才能開第 3 步。第 2 步完成後報告入口出現。
5. 進入「以前的你」前顯示時間錨點輕引導；「別人眼中的你」文案明確為自我代入外界視角，不冒充第三方填答。
6. `ui.context.social.blurb` en 已改為自我代入外界視角（`Which type do you think others see in you?`）並隨 EN 開放；ja/ko 不做。
7. 卡片採漸進式揭露：picker 一開始只顯示「現在的你」，完成第 1 步後出現「以前的你」，完成第 2 步後出現「別人眼中的你」與「看報告」。上方保留 3 個路線點當進度圖，未完成的點不亮；hero 標題下加三步說明「現在的你 → 以前的你 → 別人眼中的你，完成一段才解鎖下一段」。

## 二、報告入口與 IAP
1. 按鈕文案：免費與買斷皆為 `看報告`。免費進入裝置報告預覽（4×3 圖可看；有摘要句時可讀、無摘要的 1–2 維變化不顯示首段逐維句，逐維講解與視角段鎖定，頁內按「看廣告解鎖完整講解」）；已買斷進入完整裝置報告（免廣告）。AI 報告入口與配額見 §12，不在本節。
2. 點擊時才讀 `store.isPro`，不靠快取值。免費點擊 `看報告` 進預覽 sheet，不導 `PurchaseView`；廣告解鎖完成後停留在報告頁直接顯示完整內容。購買完成回到原畫面，不自動進報告，玩家再按一次。
3. `PurchaseView` 已有恢復購買流程，`dismiss: () -> Void` 不用改；`features` 中的 `ui.pro.feature.report`（文案：免廣告看完整報告）依第 5 點的語系旗標決定是否加入。
4. 按鈕放在完成第 2／3 步的 `ResultView`，以及 picker 已完成 ≥2 時。
5. 報告語系用單一旗標控管，現值 `AppModel.reportEnabledLocales: Set<String> = ["zh-Hant", "en"]`；實際判斷用 `Bundle.main.preferredLocalizations.first`，不要用 `Locale.current.language.languageCode`（繁中會回傳 `zh`）。ja/ko 不做、不在名單內。報告入口與 `PurchaseView.features` 都讀同一旗標；未列入的語系看不到入口，付費牆也不顯示 `ui.pro.feature.report`，避免廣告一個看不到的功能。
6. 報告本文不存 `UserDefaults`，只存三個 typeID；報告即時重算，明天再開內容相同（種子固定）。報告不會自己消失，只有重測拿到不同型別才讓舊報告算不出來。
   - 報告畫面解鎖後常駐「存照片」按鈕（鎖定預覽不顯示），底部一行小字「重測會更新報告，想留著請先存照片」；離開報告時不彈提示。匯出圖以同一鎖定狀態守衛：鎖定時只畫圖＋摘要段（`renderReport(report:isUnlocked:)`）。
   - 重測前提示只在（`store.isPro == true` 或該 `past+present` 組合已看廣告解鎖）且玩家曾按過「看報告」（`hasViewedReport`，存於 `UserDefaults`）時出現；重測任一已完成脈絡都提示（事先無法知道新結果是否不同）。按鈕：`先存照片`、`直接重測`、`取消`。
   - 提示後的行為：`先存照片` → 存檔成功或使用者拒絕權限都繼續重測；其他寫入失敗才取消重測。`直接重測` 略過存檔直接重測；`取消` 不重測。
   - 存照片流程定案：靜默寫入相簿，不秀 `CardView`（使用者已看過報告，額外一頁只擋重測）；權限被拒彈提示（含「去設定」鈕開啟系統設定，文案 `ui.report.photoDenied`），dismiss 後仍繼續重測；其他寫入失敗取消重測並提示（`ui.report.photoFailed`）。
   - 開始第 3 步前不提示；未解鎖且非買斷玩家永遠不提示。裝置報告解鎖鍵以 `past+present` 組合永久紀錄（仿 `unlockedTypes`），完成第 3 步長出視角層不重看廣告。
7. 結果頁按鈕（三階段都有「生成卡片」）：

   | 階段 | 免費玩家 | 買斷玩家 |
   | --- | --- | --- |
   | 現在的你 | 生成卡片／繼續：以前的你／重測 | 相同 |
   | 以前的你 | 生成卡片／繼續：別人眼中的你／看報告（頁內看廣告解鎖）／重測 | 生成卡片／繼續：別人眼中的你／看報告／重測 |
   | 別人眼中的你 | 生成卡片／看報告（頁內看廣告解鎖）／重測 | 生成卡片／看報告／重測 |

   「生成卡片」沿用既有規則：免費看廣告或已解鎖該型別，買斷直接生成。第 1 步沒有報告入口，第 2／3 步才有。「切換」按鈕移除，改由 picker 切換；ResultView 最多 5 個按鈕。
8. picker 與結果頁都顯示各脈絡最新的 typeID，免費與買斷皆然（存於 `ContextResults`，與 IAP 無關）。`unlockedTypes` 是「已解鎖可生成卡片的型別」權限紀錄，不是結果歷史；重測不會移除其中 ID，但也不會列出三次結果。舊結果想保留只能靠已存的照片或報告。

## 三、報告版面（自上而下）
1. **4×3 時間軸總覽**：4 軸為列，3 脈絡為欄，一眼看遷移方向與鎖定狀態。
2. **時間遷移解析**：以前的你 → 現在的你；含定調、逐維短句或 0 變卡、連帶收尾。
3. **視角落差解析**：完成第 3 步後長出，現在的你 vs 別人眼中的你＋1 句收尾金句。
4. **維度聯動**：點時間軸某一軸，平滑滾到下方對應短句並短暫高亮；給每軸穩定 id，用 `ScrollViewReader.scrollTo`。
5. 閱讀節奏 60–90 秒，無計時器、無自動關閉。

## 四、4×3 時間軸視覺規格
1. 每列：軸碼＋中文全名（`EI 社交與精力流向`、`SN 看事與接收資訊的視角`、`TF 做判斷與處理事情的方式`、`JP 安排生活與節奏的習慣`）；欄頭「以前／現在／別人」只在首列顯示。
2. 節點：36px 圓形、單一大寫字母、16px 粗體；中性灰底、時間變化黃底、視角落差藍底、未解鎖灰虛線框＋`?`。
3. 連線：以前→現在有變用黃色實線；現在→別人有落差用藍色虛線；不變用細灰線。
4. 標記：0 變顯示 `zeroChange.badgeText`；3／4 維顯示 `multiShift.badgeText["3"]`／`["4"]`。
5. 鎖定提示在表格下方「解鎖第 3 脈絡，看別人眼中的你」，可點擊直接開第 3 測（報告只在 ≥2 步後出現，因此此時條件必定成立）。
6. 深色模式用 Asset Catalog Color Set；VoiceOver 讀列名＋字母（如「以前 I, EI」），不另加中文字名（決策：字母含義使用者已知，免維護對照表）；支援 Dynamic Type 與 reduceMotion。
7. 匯出圖片與畫面共用同一套繪製常數與顏色，避免畫面與匯出不一致。

## 五、演算法與拼接
1. `diffTypes(a, b)` 按 `["EI","SN","TF","JP"]` 逐位比對，變化時生成 `{axis, from, to, directionKey}`。
2. 0 變：依固定種子取 1 條 `zeroChange.templates`，代入 `{past}`／`{present}`，跳過逐維拆解。
3. 1–2 變：每個變化依固定種子取 1 條 `timeShiftTemplates`。
4. 3–4 變：取 1 條 `summaryTemplates[count]`；按 `TF → EI → JP → SN` 取前 2 維寫短句；其餘 1–2 維按 `axesOrder` 排序，連接詞依語系選擇：zh-Hant 用 `、` 與 `和`，英文用 `, ` 與 ` and `，代入 `{remainingLabels}` 生成收尾句。英文 trailing 句不加 `your`，改用 `On top of that, {remainingLabels} shifted too...`，避免 `how you...` 前面加 `your` 的文法問題。
5. 第 3 步完成後比對 `present` 與 `others`：0 變用 `zeroDiffText`，≥1 變逐項用對應 `perspectiveDiffText`，最後接 1 句 `closingQuotes`；收尾金句沿用視角段種子（`present+others`），不另外抽。
6. 固定種子分工：**時間段**用 `past+present`，**視角段**用 `present+others`。若把 `others` 放進時間段種子，玩家完成第 3 步時時間段文案會跟著變，違反「同一份報告直接長出第三層」。同一作答組合永遠同一句；缺模板時回退該組首條或通用兜底句。
7. 不持久化報告快取。`AppModel` 只保留當次計算結果；任何重測都重新計算，重測 past 只影響時間段，重測 others 只影響視角段。

## 六、匯出圖片
1. `CardRenderer` 新增報告繪製：寬 1080，先以 `NSString.boundingRect(with: .usesLineFragmentOrigin)` 量每段，再算總高，動態建立 `UIGraphicsImageRenderer`。
2. 高度上限約 4000px；若超額，縮小字級重繪，**始終輸出單張圖片**，不自動分頁（分頁會變成多張照片，與「存照片」流程衝突）。以 190–390 字實務上碰不到上限。量測與繪製用同一字型參數，避免低估裁字。
3. 存照片用 `PHPhotoLibrary.performChanges`（取代無完成回呼的 `UIImageWriteToSavedPhotosAlbum`，以便執行 §2.6 三分流：存檔成功／拒絕權限／其他失敗）；流程為請求授權 → 寫入原圖 → 以 completion 結果分流。`Info.plist` 已有 `NSPhotoLibraryAddUsageDescription`，文案維持不變，不需新增 key；拒絕權限時彈提示（文案 `ui.report.photoDenied`，含「去設定」鈕開啟系統設定）；其他寫入失敗提示 `ui.report.photoFailed` 並取消進行中的重測。
4. 檔名：2 步（`others` 未完成）用 `fastmbti-{past}-{present}.png`，例如 `fastmbti-INTJ-ENTP.png`；3 步用 `fastmbti-{past}-{present}-{others}.png`，例如 `fastmbti-INTJ-ENFP-ENTJ.png`。因模板種子固定，型別組合可唯一識別報告內容。以 `UIImage` 建立的相簿 asset 不帶自訂檔名（iOS 照片 App 亦不顯示檔名），故檔名規範適用於暫存／匯出檔案，相簿存檔不保證 asset 檔名。
5. 型別卡維持原 1080×1350 與原有廣告／Pro 解鎖，不改。

## 七、完整 JSON 文案庫（`reportTemplates.json` v1.2）

```json
{
  "meta": {
    "version": "1.2.0",
    "axesOrder": ["EI", "SN", "TF", "JP"],
    "priorityOrderForMultiShift": ["TF", "EI", "JP", "SN"],
    "axisLabels": {
      "EI": "社交與精力流向",
      "SN": "看事與接收資訊的視角",
      "TF": "做判斷與處理事情的方式",
      "JP": "安排生活與節奏的習慣"
    },
    "placeholders": {
      "past": "以前的 16 型代碼（如 INFP）",
      "present": "現在的 16 型代碼（如 INTJ）",
      "others": "別人眼中的 16 型代碼（如 ENTJ）",
      "remainingLabels": "3～4 維變化時剩餘未單獨拆解的維度中文名稱"
    }
  },
  "zeroChange": {
    "badgeText": "底色一致 · 0 維變化",
    "templates": [
      {
        "id": "zero_core_stability",
        "angle": "內核穩固視角",
        "text": "從以前的 {past} 到現在的 {present}，你的 4 個核心維度一個都沒變。大概是這些年的經歷沒有推翻你原本的底色，反而讓你更確定自己適合用什麼方式生活。"
      },
      {
        "id": "zero_maturity_upgrade",
        "angle": "成熟度升級視角",
        "text": "表面上看 4 個字母和以前一模一樣，但現在的你只是把這套性格用得更順手了。以前的青澀試探變成了現在的自覺選擇，知道自己要什麼，也知道怎麼保護自己。"
      },
      {
        "id": "zero_anti_drift",
        "angle": "抗干擾視角",
        "text": "繞了一圈，你的底層節奏依然穩穩留在 {present}。可能是外界環境變了很多，但你心裡始終守著自己那套判斷標準，沒輕易被帶偏。"
      }
    ]
  },
  "multiShift": {
    "maxDetailedAxes": 2,
    "badgeText": {
      "3": "3/4 維轉向",
      "4": "4/4 維全換頻道"
    },
    "summaryTemplates": {
      "3": [
        {
          "id": "multi3_reshuffle",
          "angle": "重塑感視角",
          "text": "從以前的 {past} 到現在的 {present}，你幾乎把自己的處事方式重新洗牌了一遍。大概是經歷過一輪不小的環境切換或人生節點，讓你換了一套更適合當下的活法。"
        },
        {
          "id": "multi3_iteration",
          "angle": "自我迭代視角",
          "text": "一次跨度很大的轉向——4 個維度裡變了 3 個。可能是以前的模式在某個階段已經不夠用了，你乾脆打破舊習慣，重新長出現在的自己。"
        },
        {
          "id": "multi3_contrast",
          "angle": "反差感視角",
          "text": "如果把以前的你和現在的你放在一起，幾乎像是兩個不同頻道的人。不是你變得面目全非，而是生活推著你把原本藏在背面的另一面逼了出來。"
        }
      ],
      "4": [
        {
          "id": "multi4_reshuffle",
          "angle": "重塑感視角",
          "text": "從以前的 {past} 到現在的 {present}，你幾乎把自己的處事方式重新洗牌了一遍。大概是經歷過一輪不小的環境切換或人生節點，讓你換了一套更適合當下的活法。"
        },
        {
          "id": "multi4_iteration",
          "angle": "自我迭代視角",
          "text": "一次跨度很大的轉向——4 個維度裡變了 4 個。可能是以前的模式在某個階段已經不夠用了，你乾脆打破舊習慣，重新長出現在的自己。"
        },
        {
          "id": "multi4_contrast",
          "angle": "反差感視角",
          "text": "如果把以前的你和現在的你放在一起，幾乎像是兩個不同頻道的人。不是你變得面目全非，而是生活推著你把原本藏在背面的另一面逼了出來。"
        }
      ]
    },
    "trailingTemplates": {
      "1": {
        "id": "trail_one_left",
        "text": "連帶你的 {remainingLabels} 也跟著一起轉向，整套習慣從裡到外都重新對齊了一遍。"
      },
      "2": {
        "id": "trail_two_left",
        "text": "除此之外，你的 {remainingLabels} 也跟著一起換了頻道，等於把整套生活習慣從裡到外重新調了一遍。"
      }
    }
  },
  "perspectiveSection": {
    "zeroDiffText": "你覺得別人眼中的你是 {others}，和現在的 {present} 完全一致。說明你平時展現出來的狀態很真實，大家看到的和你自己感受的差不多。",
    "closingQuotes": [
      {
        "id": "quote_stage_vs_backstage",
        "text": "外人看到的是鏡頭裡的你，但鏡頭外的底牌和節奏，始終在你自己手裡。"
      },
      {
        "id": "quote_impression_vs_truth",
        "text": "別人記住的往往是你的順手反應，而你真正想成為的樣子，只有你自己最清楚。"
      },
      {
        "id": "quote_quiet_choice",
        "text": "不必每次都把內心戲演給所有人看，按舒服的方式相處就已經很夠用了。"
      }
    ]
  },
  "axisTransitions": {
    "E_TO_I": {
      "axis": "EI", "from": "E", "to": "I",
      "headline": "從外放社交轉向收回精力",
      "timeShiftTemplates": [
        { "id": "ei_to_i_1", "angle": "社交電量視角", "text": "以前熱鬧局裡總少不了你，現在越來越喜歡獨處和安靜空間。大概是社交消耗變大、精力預算變緊，你開始更懂得把電量留給自己。" },
        { "id": "ei_to_i_2", "angle": "生活節奏視角", "text": "以前出門聚會是常態，現在放假更想一個人待著恢復狀態。可能是忙完一陣子後發現，真正能充電的還是不被打擾的獨處時間。" },
        { "id": "ei_to_i_3", "angle": "人際篩選視角", "text": "以前什麼局都願意湊一湊，現在更傾向只和少數舒服的人往來。大概是經歷多了之後，你不想再把力氣花在客套和寒暄上。" }
      ],
      "perspectiveDiffText": "別人眼中的你可能比你想像中更安靜、更往內收，但你其實仍然能在需要時熱絡起來，只是現在更習慣把力氣留給少數人。"
    },
    "I_TO_E": {
      "axis": "EI", "from": "I", "to": "E",
      "headline": "從慢熱內收轉向主動表達",
      "timeShiftTemplates": [
        { "id": "i_to_e_1", "angle": "表達意願視角", "text": "以前很多話都悶在心裡，現在更願意主動開口、對外連接。可能是遇到了一群對頻的人，也可能是經歷過幾次「不說出來就會錯過」的事。" },
        { "id": "i_to_e_2", "angle": "場合適應視角", "text": "以前在人多的地方容易退縮，現在慢慢能自然接話、參與互動了。大概是底氣和熟悉感上來了，面對人群不再像以前那樣緊繃。" },
        { "id": "i_to_e_3", "angle": "關係主動性視角", "text": "以前等別人來找你，現在偶爾也會主動約人、分享近況。可能是看開了一些顧慮，覺得喜歡或想念就直說也沒什麼不好。" }
      ],
      "perspectiveDiffText": "別人眼中的你可能比你以為的更健談、更合群，因為你在需要溝通或帶節奏時已經能自然接住場子。"
    },
    "S_TO_N": {
      "axis": "SN", "from": "S", "to": "N",
      "headline": "從看重眼前細節轉向看大方向與可能性",
      "timeShiftTemplates": [
        { "id": "s_to_n_1", "angle": "長遠推演視角", "text": "以前你更盯緊眼前的實務和細節，現在更容易先看整體走向和各種可能性。大概是經驗多了之後，你開始習慣先問「這往後會變成什麼樣」，而不只看當下這一步。" },
        { "id": "s_to_n_2", "angle": "跳出框架視角", "text": "以前習慣照著現成做法一步步來，現在更容易聯想到別的路徑或新玩法。可能是接觸了更多不同經驗，腦子裡開始常冒出「換個角度會不會更好」的念頭。" },
        { "id": "s_to_n_3", "angle": "重心轉移視角", "text": "以前很在意眼下每一件小事的準度，現在更先抓大方向再決定要不要深摳。大概是時間變得珍貴，你學會了先看清整盤棋再落子。" }
      ],
      "perspectiveDiffText": "別人眼中的你可能更像個愛想點子、看長遠的人，但你自己其實依然很在意事情能不能落地。"
    },
    "N_TO_S": {
      "axis": "SN", "from": "N", "to": "S",
      "headline": "從發散腦洞轉向務實落地",
      "timeShiftTemplates": [
        { "id": "n_to_s_1", "angle": "現實落地視角", "text": "以前腦子裡有很多跳躍的想法和設想，現在更看重實際可行、看得見摸得著的結果。可能是現實生活教了你幾課，讓你明白再好的想法也得落到實處才算。" },
        { "id": "n_to_s_2", "angle": "執行細節視角", "text": "以前喜歡暢想各種可能，現在更關心預算、時間和具體步驟能不能走通。大概是經歷過不少「想得很美但卡在執行」的時刻，慢慢變得更腳踏實地。" },
        { "id": "n_to_s_3", "angle": "日常選擇視角", "text": "以前容易被新鮮概念吸引，現在挑東西或做決定更看重實用和耐用。可能是生活閱歷變厚，你越來越喜歡經得起日常檢驗的實在感。" }
      ],
      "perspectiveDiffText": "別人眼中的你可能非常務實、靠得住，但心裡偶爾還是會閃過一些天馬行空的念頭。"
    },
    "T_TO_F": {
      "axis": "TF", "from": "T", "to": "F",
      "headline": "從重邏輯效率轉向重感受與人情",
      "timeShiftTemplates": [
        { "id": "t_to_f_1", "angle": "關係溫度視角", "text": "以前做判斷更看重對錯、效率和邏輯，現在會更先顧及人的感受和關係溫度。大概是經歷過「贏了道理、傷了感情」的時刻，讓你開始把人心和氛圍算進成本裡。" },
        { "id": "t_to_f_2", "angle": "溝通分寸視角", "text": "以前有什麼直說什麼，現在開口前會先想一想對方聽完舒不舒服。可能是成熟之後明白，把話說得讓人接得住，事情往往推進得更順。" },
        { "id": "t_to_f_3", "angle": "價值排序視角", "text": "以前覺得把事算清楚最重要，現在有時寧願多讓一步也要保住默契與和氣。大概是越來越清楚，有些關係和狀態比一時輸贏更值得守住。" }
      ],
      "perspectiveDiffText": "別人眼中的你可能比你想像中更溫柔體貼，因為你在意別人的情緒時，往往已經悄悄放軟了說話方式。"
    },
    "F_TO_T": {
      "axis": "TF", "from": "F", "to": "T",
      "headline": "從重感受氛圍轉向重理性與可行性",
      "timeShiftTemplates": [
        { "id": "f_to_t_1", "angle": "現實結果視角", "text": "以前你更容易先照顧情緒和氛圍，現在遇到問題會先看邏輯、利弊和能不能走通。大概是踩過幾次「只靠感覺硬扛卻沒結果」的坑，也可能是現實壓力逼著你先把事做對。" },
        { "id": "f_to_t_2", "angle": "情緒抽離視角", "text": "以前很容易被別人的情緒或氣氛帶偏，現在慢慢學會先冷靜拆解問題再回應。可能是經歷過幾次情緒內耗，你開始更懂得替自己留一道理性緩衝。" },
        { "id": "f_to_t_3", "angle": "決策準則視角", "text": "以前心軟占上風的時候多，現在做選擇更看重規則、成本和長遠划算度。大概是長大後扛的責任變重，你不得不把「行不行得通」放在「舒不舒服」前面。" }
      ],
      "perspectiveDiffText": "別人眼中的你可能顯得更冷靜、講道理甚至有點客觀克制，但你心裡未必真的沒有情緒，只是習慣先理清再說。"
    },
    "J_TO_P": {
      "axis": "JP", "from": "J", "to": "P",
      "headline": "從按部就班轉向彈性隨緣",
      "timeShiftTemplates": [
        { "id": "j_to_p_1", "angle": "計畫彈性視角", "text": "以前習慣把事情排好、按計畫走，現在更接受留白、順勢調整。可能是看多了計畫趕不上變化，你學會了不被固定日程綁死，留一點呼吸空間。" },
        { "id": "j_to_p_2", "angle": "壓力調節視角", "text": "以前沒照進度走就會焦慮，現在偶爾慢下來或改主意也能接受了。大概是明白生活不是考卷，允許自己鬆一點，反而走得更穩。" },
        { "id": "j_to_p_3", "angle": "機會應變視角", "text": "以前喜歡提前定死所有細節，現在更願意邊走邊看、隨時接住新變化。可能是發現臨時冒出來的機會往往最有意思，不想把自己框得太死。" }
      ],
      "perspectiveDiffText": "別人眼中的你可能比你想像中更隨性、更好說話，但你心裡其實仍然喜歡有個大致的節奏，只是不太執著於照表操課。"
    },
    "P_TO_J": {
      "axis": "JP", "from": "P", "to": "J",
      "headline": "從隨性彈性轉向結構規劃",
      "timeShiftTemplates": [
        { "id": "p_to_j_1", "angle": "避免救火視角", "text": "以前你喜歡留白、臨場發揮，現在更習慣定好方向、按計畫推進。可能是長大後不想再把精力耗在臨時救火上，也可能是你越來越清楚自己想要什麼結果。" },
        { "id": "p_to_j_2", "angle": "掌控感視角", "text": "以前走一步算一步挺自在，現在事情一多就想列清單、排順序把節奏抓穩。大概是生活事務變雜之後，提前安排好能讓你少很多慌亂。" },
        { "id": "p_to_j_3", "angle": "目標推進視角", "text": "以前容易拖到最後再衝刺，現在更傾向把大目標拆成每天能完成的小步子。可能是試過幾次穩扎穩打的甜頭，發現有節奏反而更省力。" }
      ],
      "perspectiveDiffText": "別人眼中的你可能顯得很有條理、有規劃感，但你自己知道，有些秩序其實是怕亂、怕踩坑才立起來的。"
    }
  }
}
```

## 八、實作位置與本地化
1. JSON 放 `FastMBTI/Sources/FastMBTICore/Resources/reportTemplates.json`，`Package.swift` 加 `.copy(...)`，`Bundle.module` 載入；EN 階段另加同目錄 `reportTemplates.en.json`，id／placeholder 與 zh-Hant 版一致，`axisLabels` 與 `{remainingLabels}` 用首字大寫的英文片語（如 `How you get your energy`）。
2. 比對／拼接引擎放 `FastMBTICore`，新增 `ReportEngine.swift`、`ReportInput.swift`；4×3 時間軸放 `FastMBTI/App/FastMBTI/TimelineComparisonView.swift`。
3. 匯出繪製放 `CardRenderer.swift` 擴充；存檔走靜默寫入相簿（§2.6 定案，不秀 `CardView`），`CardView` 僅型別卡使用；報告畫面本身用 sheet 呈現（`DeviceReportView`，與既有卡片一致），不用 push。
4. 新增 key 進 `Localizable.xcstrings`：`ui.report.view`、`ui.report.lockedDetail`、`ui.report.unlockAd`、`ui.report.unlockHint`、`ui.report.savePhoto`、`ui.report.retakeWarning`、`ui.report.retakeSave`、`ui.report.retakeDirect`、`ui.report.retakeNote`、`ui.report.photoDenied`、`ui.report.photoFailed`、`ui.report.openSettings`、`ui.report.unlockOthers`、`ui.report.col.past`／`present`／`others`，及 `ui.result.continueNext`（不再用 `ui.report.unlock`／`ui.report.paywall.title`）。`xcstrings` 的 sourceLanguage 是 en，每個 key 都要填 en 值並附 zh-Hant；ja/ko 不做，catalog 只填 en 與 zh-Hant。
5. `StoreManager` 的 `isPro` 為付款狀態來源，不新增快取。`hasViewedReport` 加進 `LocalDataStore.Key`，以 `UserDefaults` 持久化。
6. en 與 zh-Hant JSON 的 id／template key parity 由 `ReportEngineTests`（XCTest）覆蓋，確保雙語模板一一對應。

## 九、測試與驗收
1. 引擎單元測試：0／1／2／3／4 維、優先序前 2 維、`{remainingLabels}` 代入與雙語連接詞、8 個 directionKey、視角 0 差異與 ≥1 差異、缺模板回退、固定種子一致性、雙語 id parity，以及「完成第 3 步後時間段文案不變」。
2. 狀態測試：順序門檻與漸進式揭露、三結果頁按鈕矩陣（無「切換」，最多 5 個）、免費／買斷都能完成三測、報告按鈕文案（免費／買斷同為「看報告」，免費頁內廣告解鎖）、付費牆與取消、重測提示（（`isPro` 或廣告解鎖組合）＋持久化的 `hasViewedReport`）三種結果（存檔成功／拒絕權限／其他失敗）、重測重算（分 past／others）、語系旗標（`Bundle.main.preferredLocalizations.first`）控制入口與付費牆條目。
3. UI 測試：三種視覺狀態、維度聯動捲動、鎖定提示點擊跳轉、hero 三步說明與路線點、Dynamic Type、VoiceOver identifier、匯出圖無裁切、2 步／3 步檔名正確。
4. 驗收：完成 ≥2 步後可手動進報告（免費預覽、看廣告或買斷解鎖全文）；第 3 步完成後第三層長出且時間段不變；報告可存照片；重測前提示只對看過報告且（買斷或已廣告解鎖）的玩家；目前 zh-Hant、en 看得到報告入口與付費牆報告條目，ja/ko 不開放。

## 十、建議執行順序
1. 導入 v1.2 JSON＋`ReportEngine`，跑測試矩陣與文案 id parity 檢查。
2. 改 enum 順序與順序門檻，接報告入口、IAP 閘道、維度聯動、4×3 時間軸，並接上語系旗標。
3. 完成匯出圖片（動態高度）、重測提示、UI／快照測試；再補 EN（`reportTemplates.en.json`、en blurb、語系旗標與雙語 parity）；ja/ko 不做。

## 十一、AI 報告服務（Cloudflare Workers AI）

### 11.1 模型與成本
- 主力模型：`@cf/zai-org/glm-4.7-flash`（多語言、Function calling、Reasoning、Zero data retention）。
- 不切換模型；品質不足時先優化 Prompt，不切換。
- 免費額度：10,000 neurons/天（全帳號共享）。
- 額度用完：顯示「服務器繁忙，明天再試」，不重試。
- 呼叫參數（2026-12-10 REST 實測）：`chat_template_kwargs: { enable_thinking: false }`、`temperature: 0.7`、`max_tokens: 6000`。未關閉 thinking 時 reasoning 暴增（completion 3900–5000 tokens、平均 169 neurons/份，`max_tokens < 6000` 會截斷至 content 為空）；`reasoning_effort: minimal` 與 `thinking: { type: disabled }` 經 REST 實測無效。Worker binding 經 remote dev 實測可透傳（`scripts/worker-ai-report`）。
- 實測單份報告：REST 僅 §1 實驗關閉 thinking 平均 ~40 neurons（`ai-report/results-v2.json`）；Worker 完整 prompt（§1＋§4＋§4.1＋§5）雙語 regression 實測 zh-Hant 平均約 77 neurons/call（Input ~3840 tokens）、en 平均約 44 neurons/call（Input ~3010 tokens），retry 約 15% 另計（`ai-report/results-worker-v1.json` committed 版為額度用罄那次 `allPass=false`、16×503，下方數字來自更早的全過 run，待 quota 重置後重跑 regression 確認）；未關閉 thinking 時 ~169 neurons/份（`results-v1.json`），不可上線。
- 免費日產量：zh 約 115–130 份/天、en 約 200–225 份/天（單次 call 均值推估，未含 retry 攤提）。

### 11.2 服務架構
- iOS → Cloudflare Worker → LLM → Worker → iOS。
- Worker 職責：IAP 驗證、限流、輸入清洗、Prompt 組裝、LLM 调用、JSON schema 驗證、postprocess 確定性覆寫、錯誤處理。
- Postprocess（以 `scripts/worker-ai-report/src/index.js` 為準；LLM 輸出僅第一線，覆寫為準；實測 `disclaimer` 自創、`advice` 前綴與缺資料固定句皆系統性不遵守）：輸入驗證先行（`past/present/others` 符合 `^[EI][SN][TF][JP]$`、`jobSatisfaction` 1–5、自由文本各 ≤200 字，不符回 400）→ strip code fence 與尾隨多餘字元、取首個完整 JSON → 驗證 9 keys 與陣列 3–5 條，失敗 retry 1 次（降 temperature 並附中文修正指令）；`disclaimer` 由 Worker 常數覆寫（常數經 `gen-system-prompt.py` 從 prompt §6 產生，模型填空字串）；`others` 缺失時 `perspectiveGap` 整欄覆寫固定句、`advice` 末條覆寫固定句；職位／滿意度／轉職考量任一缺時 `jobFitAnalysis` 強制核心句開頭（未照寫以核心句＋模板過渡保底；照寫則保留偏好維度分析，但點名/推薦具體職位產業的措辭命中即 retry），三項皆提供時若模型誤寫核心句則 strip；`advice` 前綴 strip 後依位置重組（首條 `今天：`、其餘 `中期：`，恰好一條「今天」）；結尾短箋缺第二人稱收尾時自動補範本句（`others` 缺失時補在 `migrationNarrative` 結尾，否則補在 `perspectiveGap` 結尾）；功能代碼與輸入鍵名以中文詞替換；雞湯詞與確切歲數斷言掃描命中 → retry。
- API key 存於 Worker Secret，iOS 不接觸。

### 11.3 輸入與 Prompt
- 生成前填寫窗口：全部下拉單選、全部 optional（不選也能生成，窗口須註明「提供越多，報告越能引用你的職涯與生活情境、越個人化」）；每欄另有不提供空缺省，不選即走 prompt §4.1 缺資料規則：
  - `jobTitle` 職位/行業：學生 / 一般上班族 / 工程師・資訊 / 產品・設計 / 教育 / 醫療・照護 / 業務・行銷・客服 / 創業・自營 / 自由接案 / 退休 / 其他
  - `ageRange` 年齡範圍：18 歲以下 / 18–24 / 25–34 / 35–44 / 45–54 / 55 歲以上（只送區間代碼 `under-18`/`18-24`/`25-34`/`35-44`/`45-54`/`55+`，不送確切年齡；Worker 白名單驗證，不符回 400）
  - `lifeStatus` 生活狀態：剛搬到新城市 / 最近換工作或新工作不久 / 生活穩定 / 工作忙碌 / 照顧家人 / 正在求職 / 退休生活 / 其他
  - `interests` 興趣/愛好（單選一個）：閱讀 / 健行・戶外 / 寫作 / 程式・科技 / 運動 / 音樂・藝術 / 旅行 / 烹飪 / 遊戲 / 其他
  - `jobSatisfaction` 工作滿意度：1 很不滿意 / 2 不太滿意 / 3 普通 / 4 滿意 / 5 很滿意（送出整數 1–5）
  - `consideringJobChange` 是否考慮換工作：是 / 否 / 不確定（送出 `yes`/`no`/`unsure`）
  - 下拉顯示文字依 locale；`jobTitle`/`ageRange`/`lifeStatus`/`interests` 送出目前語系顯示標籤，不另建代碼表。
- Prompt 包含：MBTI 代碼（past/present/others）、用戶填寫內容、語言。
- Prompt 組裝：system = prompt 的 §1＋§4＋§4.1＋§5（不得只送 §1：2026-12-10 實驗 harness 僅送 §1＋§2＋§3 時，§4 的前綴、能量對照、短箋規則全數不遵守）；user = §2 模板填值＋§3 schema。依 `locale` 選 zh 版（`prompt-v1.2.md`）或 en 版（`prompt-v1.2.en.md`），其他語系回 400。§6 免責聲明不送模型，經 gen 脚本產生 Worker 常數覆寫。
- AI 生成：遷移敘事、當前傾向、工作匹配分析、他人視角、優勢、缺點/成長邊界、建議、免責聲明。

### 11.4 限流與請求條件
- IAP 用戶：每日 3 次、每月 20 次。
- 只在完成 **≥2 個脈絡**（past + present）後才可請求；完成第 3 個（others）後報告多一層。
- 報告生成後不可重新生成：同一個已生成 type 組合（`past/present/others`）只能生成一次，之後再按生成、或更改選填欄位都不重新生成（回傳既有報告或提示已生成）；輸入 hash 僅供同次請求防重，不作解鎖條件。
- 例外：任一脈絡重測拿到與生成時不同的 `typeID`，才解鎖重新生成一次；重測拿到相同 `typeID` 不解鎖。改選填欄位（hash 不同）不解鎖。
- 第 3 脈絡首次完成後為既有報告長出第三層（perspective 段），不算重新生成、不另計次數，長出後仍受上兩條約束。
- 超額或服務繁忙：顯示「服務器繁忙，明天再試」，不重試。

### 11.5 錯誤處理
- 超時：30 秒。
- 失敗重試 1 次。
- 若收到 429/餘額不足，不重試，直接顯示「服務器繁忙，明天再試」。
- 其他錯誤：顯示重試按鈕。

### 11.6 隱私與同意
- 首次生成前弹窗：
  > 為了生成個人化報告，我們會將你的測驗結果與你填寫的職位、興趣等內容傳送至 Cloudflare Workers AI（第三方 AI 服務）進行處理。我們不會傳送姓名、公司名稱、精確年齡等個人身份資訊。這些資料僅用於生成報告，不會用於其他目的。繼續即表示你同意。
- App Store 隐私标签：声明数据发送给第三方 AI 服务。

### 11.7 Prompt 版本（僅後端/Git，不回傳給客戶端）
- Prompt 模板存於 Git，每次修改 bump 版本號（例如 `prompt-v1.2`，檔名 `prompt-v1.2.md` 與版號一致）。
- 版本號僅用於後端日誌與除錯，不回傳給客戶端，用戶無感知。
- 用途：追蹤 Prompt 迭代、排查品質問題、A/B 測試。

### 11.8 服務契約（API）
- `POST /v1/report/generate`
- Request: `{ past, present, others, jobTitle, ageRange, lifeStatus, interests, jobSatisfaction, consideringJobChange, locale, clientVersion, transactionId }`（`transactionId` = StoreKit 2 transaction id 的十進位 string（Apple ID 超過 2^53，number 失精度一律 401），供 App Store Server API 驗證；iOS 尚未接線）
- Response: `{ reportId, title, migrationNarrative, currentTendencies, jobFitAnalysis, perspectiveGap, strengths, growthEdges, advice, disclaimer, generatedAt, cached }`（§11.4 實作：KV 以 `originalTransactionId` 為主體存一份目前報告，同組合回既有（`cached:true`）、首次補 `others` 只長 `perspectiveGap`＋`advice` 末條不計次、任一型別不同計 1 次（日 3／月 20）；驗證在欄位驗證之前（未授權只回 401/503）；驗證成功 KV 快取 1 小時；IAP 憑證未設定回 503 fail-closed）
- IAP 細節（`c679ab4` 已部署 `b78aac7e`）：正式環境只認 `environment=Production`，Sandbox host／payload 僅 `ALLOW_SANDBOX_IAP=1`（dev/TestFlight）放行；KV 寫入在生成 retry 之外，儲存失敗只 log、仍回已生成的報告
- 錯誤碼：400（輸入不合法）、401（IAP 驗證失敗）、429（超限）、500（服務失敗）、503（服務維護／IAP 未設定）。"

## 十二、產品定位與 MVP 決策（2026-12-09）

1. 裝置報告（廣告變現）：4×3 時間軸＋摘要句免費預覽，逐維講解看獎勵廣告解鎖（以 `past+present` 組合永久紀錄）；買斷免廣告。此份不是 AI 報告。
2. IAP $2.99：解鎖 AI 個人化報告配額（每日 3 次 / 每月 20 次）+ 裝置報告免廣告 + 去廣告 + 全 16 型。
3. AI 報告聚焦：自我變化（past→present）+ 視角落差（present vs others），非單一 MBTI 分析；純文字段落，不含 4×3 圖。
4. MVP 順序：先交付裝置報告（`ReportEngine`＋UI＋匯出已完成，`746f979`）；AI 報告第二階段（Prompt + Schema + Worker 已完成並部署，IAP 驗證＋KV 限流已實作，見 §11.8 實作註；正式環境 Apple secret 未設定前回 503 fail-closed，待設定後接 iOS）。
5. 成本：免費額度 10,000 neurons/天 ≈ zh 115–130 份/en 200–225 份（完整 prompt 實測 zh ~77、en ~44 neurons/call、關閉 thinking，未含 retry，見 §11.1）；超額顯示「服務器繁忙，明天再試」。
