# 圖片生成第二階段 — 操作流程與 Safari 自動化記錄

> **目前進度請看：`stage_2_progress_checkpoint.md`**（停在 Flow usage limit，詳見本文第 13 節）。

本文記錄如何在 Safari 操作 [Google Flow](https://flow.google.com/u/1/project/0d71ccef-ad68-4fe1-b5a7-8dfa511ce5e8)，把 16 張第一階段圖用同一個 prompt 生成第二階段圖，並下載、命名。

---

## 0. 環境與前置

- 平台：macOS，Safari 已登入 Google 帳號，目標專案分頁已開啟。
- 必要設定：Safari → 開發 → **允許來自 Apple Events 的 JavaScript**（`do JavaScript` 靠它）。
- 自動化方式：`osascript`（AppleScript）+ `System Events` 真實滑鼠／鍵盤 + JS 注入。
- 16 張來源圖已上傳到 Flow 專案（檔名 `INTJ.jpg`、`ENTJ.jpg`、…），不需要重新上傳。
- 本機備份：`out/stage1/`（16 張 .jpg），必要時可重新上傳或對應檢查。
- **每個 TYPE 有自己專屬的 Stage 2 prompt**，來源：`image generator/stage_2_complete_prompts_16_mbti_inner_motifs.txt`（16 段 `=== STAGE 2: XXXX ===`）。
- 每段 prompt 的 `representing inner {TYPE}` 與該段標題一致；做哪一型就用那一段，不可混用。

目標 URL：

```
https://flow.google.com/u/1/project/0d71ccef-ad68-4fe1-b5a7-8dfa511ce5e8
```

### Project 組織慣例

- **一個 work 用一個 Flow project**；同一個 work 的三個階段都在同一個 project 處理。
- 不同 work（例如「第二工作」）開另一個 project，不要混在同一個 project 裡。
- 原因：同 project 可直接 `@` 引用上一階段生成的圖，不用重新上傳；不同 work 隔開才不會互相污染 prompt / favorites / 資產。
- 目前這個 MBTI 三階段 work 的 project id：`0d71ccef-ad68-4fe1-b5a7-8dfa511ce5e8`。

### Stage 2 目前進度

| 型別 | 狀態 | 使用 prompt |
|------|------|-------------|
| INTJ | 已完成（x1 測試 + favorite 下載） | INTJ 段（正確） |
| 其他 15 型 | **需重做** | 先前誤用 INTJ 段，非各型專屬 prompt |
| INTP | **下一個要處理** | INTP 段 |

> 注意：先前從 Favorites 下載的 15 張 `MBTI_XXXxINTJ.jpg` 是共用 INTJ prompt 的結果，內層全是 INTJ 動機。改用各型專屬 prompt 後，第 2 段應是該型本身，命名也改回 `MBTI_{TYPE}x{TYPE}.jpg`。

---

## 1. 找出 Safari 目標分頁並執行 JavaScript

所有 JS 都透過這個 handler 注入。用 URL 比對找分頁，避免視窗標題變動導致失效：

```applescript
on runJS(jsCode)
    tell application "Safari"
        repeat with w in windows
            repeat with t in tabs of w
                if URL of t contains "0d71ccef" then
                    return do JavaScript jsCode in t
                end if
            end repeat
        end repeat
    end tell
    return "ERR"
end runJS
```

呼叫範例：

```applescript
osascript -e 'tell application "Safari" to do JavaScript "document.title" in tab 1 of window "Google Flow - Nov 30 - 17:09"'
```

---

## 2. Prompt 輸入框

Flow 的 prompt 輸入框是 ProseMirror `contenteditable`：

```js
document.querySelector('[role=textbox]')
```

插入純文字要用剪貼簿 + `cmd+V`，直接改 `innerHTML` 會破壞 ProseMirror state：

```applescript
set the clipboard to (read POSIX file "/tmp/flow_prefix.txt" as «class utf8»)
tell application "Safari" to do JavaScript "document.querySelector('[role=textbox]').focus()" in tab 1 of window "Google Flow - Nov 30 - 17:09"
tell application "System Events" to keystroke "a" using command down
tell application "System Events" to keystroke "v" using command down
```

Prompt 來源：`image generator/stage_2_complete_prompts_16_mbti_inner_motifs.txt`，每段格式：

```
=== STAGE 2: INTP ===
Based on the provided first-stage image, keep ... representing inner INTP. ...
```

在 `image` 後插入 `@{TYPE}.jpg`，所以拆成：

- prefix（16 型共用）：`Based on the provided first-stage image `
- mention chip：`{TYPE}.jpg`
- suffix（**每型不同**，取自該段 prompt 從 `, keep` 到結尾）

批次產生 16 組 prefix / suffix 檔：

```python
import re, os
src = 'image generator/stage_2_complete_prompts_16_mbti_inner_motifs.txt'
out = '/tmp/flow_prompts_stage2'
os.makedirs(out, exist_ok=True)
text = open(src).read()
for m in re.finditer(r'=== STAGE 2: ([A-Z]{4}) ===\n(.*?)(?=\n=== STAGE 2:|\Z)', text, re.S):
    typ, body = m.group(1), m.group(2).strip()
    prefix, rest = body.split(', keep', 1)
    open(f'{out}/{typ}_prefix.txt', 'w').write(prefix + ' ')
    open(f'{out}/{typ}_suffix.txt', 'w').write(', keep' + rest)
```

INTP 的 suffix 關鍵差異（其餘固定句相同）：

```
... miniature books, maze-like geometric pathways, interlocking gears, spirals, and constellation lines ... representing inner INTP. ...
```

---

## 3. 插入對應圖片（@ mention）

輸入 `@` 會開啟媒體選擇器，里面有 16 張已上傳圖片：

```applescript
tell application "System Events" to keystroke "@"
delay 1.0
```

**重要陷阱：媒體清單是 virtual scroll，DOM 只渲染可見的十幾筆。** 直接 `find(...)` 找檔名會找不到後面的項目（INTP / INTJ 等），導致選到錯誤的預設圖。解法：先用搜尋框過濾，再點選。

```js
(function(){
  var el = document.querySelector('input[placeholder="Search assets"]');
  var setter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype,'value').set;
  setter.call(el, 'INTP.jpg');
  el.dispatchEvent(new Event('input',{bubbles:true}));
})()
```

```js
(function(){
  var b = Array.from(document.querySelectorAll('button[role=option]'))
            .find(function(x){ return x.innerText.indexOf('INTP.jpg')>=0 });
  if (!b) return 'NOOPTION';
  b.click();
})()
```

```js
document.querySelector('.detail-add-to-prompt-btn').click()
```

驗證插入結果：

```js
document.querySelector('.mention-chip').innerText   // 應為 "INTP.jpg"
```

插入後 chip 後面會多一個空白，先 `BackSpace`（key code 51）再貼 suffix：

```applescript
tell application "System Events" to key code 51
```

---

## 4. 設定生成張數（x1 / x2）

點擊 settings trigger → 選 `x1`/`x2` → 再點一次關閉：

```js
document.querySelector('.settings-trigger-button').click()
```

```js
Array.from(document.querySelectorAll('button[role=radio]'))
  .find(function(b){ return b.innerText.trim()==='x2' }).click()
```

```js
document.querySelector('.settings-trigger-button').innerText
// "🍌 Nano Banana 2.1\ncrop_portrait\nx2"
```

測試階段用 `x1`，正式批次用 `x2`。

---

## 5. 送出生成（關鍵陷阱）

`document.querySelector('.generate-icon-button').click()` **無效**（Angular 忽略非 trusted event，prompt 不會送出）。必須用 `System Events` 真實滑鼠點擊。

按鈕座標取得方式：

```js
(function(){
  var r = document.querySelector('.generate-icon-button').getBoundingClientRect();
  return {x:r.x, y:r.y, w:r.width, h:r.height};
})()
// {x:1024, y:772, w:32, h:32}
```

螢幕座標換算：

```js
{sx:window.screenX, sy:window.screenY, ow:window.outerHeight, ih:window.innerHeight}
// sy=33, ow=923, ih=848 → viewport top = 33 + (923-848) = 108
```

所以按鈕中心螢幕座標約 `{1040, 896}`：

```applescript
tell application "Safari" to activate
tell application "System Events" to click at {1040, 896}
```

送出後 prompt 會清空，左上方出現進度卡（例如 `70%`），完成後進度消失並出現圖片。

---

## 6. 批次生成

> 更新：改用各型專屬 prompt，clipboard 路徑要換成 `/tmp/flow_prompts_stage2/{TYPE}_prefix.txt` 與 `{TYPE}_suffix.txt`（見第 2 節）。舊版 `/tmp/flow_batch.applescript` 共用 INTJ prompt，流程可參考但 prompt 不可再用。

核心邏輯：

```applescript
set typeList to {"INTP", "ENTJ", "ENTP", "INFJ", "INFP", "ENFJ", "ENFP", "ISTJ", "ISFJ", "ESTJ", "ESFJ", "ISTP", "ISFP", "ESTP", "ESFP"}

repeat with t in typeList
    set typeName to t as text
    set targetChip to typeName & ".jpg"

    -- prefix
    runJS("document.querySelector('[role=textbox]').focus()")
    tell application "System Events" to keystroke "a" using command down
    set the clipboard to (read POSIX file ("/tmp/flow_prompts_stage2/" & typeName & "_prefix.txt") as «class utf8»)
    tell application "System Events" to keystroke "v" using command down

    -- @ picker → 搜尋 → 選圖 → Add to prompt
    tell application "System Events" to keystroke "@"
    delay 1.0
    runJS(searchJS)   -- 見第 3 節
    delay 0.7
    runJS(clickJS)    -- 見第 3 節
    delay 0.6
    runJS("document.querySelector('.detail-add-to-prompt-btn').click()")

    -- 防止選錯：chip 不符就中止
    set chipText to runJS("(function(){var c=document.querySelector('.mention-chip');return c?c.innerText:'NONE'})()")
    if chipText is not targetChip then exit repeat

    -- suffix
    tell application "System Events" to key code 51
    set the clipboard to (read POSIX file ("/tmp/flow_prompts_stage2/" & typeName & "_suffix.txt") as «class utf8»)
    tell application "System Events" to keystroke "v" using command down

    -- 真實滑鼠送出
    tell application "Safari" to activate
    tell application "System Events" to click at {1040, 896}

    -- 等進度结束
    delay 25
    repeat 40 times
        set theStatus to runJS("document.body.innerText.indexOf('%')<0 ? 'DONE' : 'WAIT'")
        if theStatus is "DONE" then exit repeat
        delay 5
    end repeat
end repeat
```

**計數陷阱：** Flow gallery 也是 virtual scroll，`document.querySelectorAll('img.image').length` 會隨捲動增減（例如 45 → 40），不適合當完成判斷。用 `body.innerText` 是否還有 `%` 較可靠。

---

## 7. 從 Favorites 反查每張圖的 TYPE

點側欄 `Favorites` 按鈕（用文字節點往上找 `button`）：

```js
(function(){
  var s = Array.from(document.querySelectorAll('span'))
            .find(function(e){ return e.childElementCount===0 && e.textContent.trim()==='Favorites' });
  var p = s;
  for (var i=0;i<5;i++){ p=p.parentElement; if(p.tagName==='BUTTON') break; }
  p.click();
})()
```

每張 tile 用 `More options → Reuse prompt` 把 prompt 載回輸入框，再讀 mention chip，即可知道該圖的來源型：

```js
document.querySelectorAll('flow-image-tile')[i]
  .querySelector('[aria-label="More options"]').click()
```

```js
Array.from(document.querySelectorAll('[role=menuitem]'))
  .find(function(e){ return e.innerText.indexOf('Reuse prompt')>=0 }).click()
```

```js
document.querySelector('.mention-chip').innerText
```

清掉輸入框：

```js
document.querySelector('.clear-button').click()
```

完整腳本：`/tmp/flow_mapfav.applescript`。得到的對應表（tile 順序 → TYPE / media id）：

| # | TYPE | media id |
|---|------|----------|
| 0 | ESFP | 785cc48c |
| 1 | ESTP | aa0d8185 |
| 2 | ISFP | 5188c9a8 |
| 3 | ISTP | 4520ae91 |
| 4 | ESFJ | c20ff3f5 |
| 5 | ESTJ | 6eab1a29 |
| 6 | ISFJ | 954f3fa1 |
| 7 | ISTJ | 6d2786e9 |
| 8 | ENFP | a1940a34 |
| 9 | ENFJ | 919589d7 |
| 10 | INFP | 1a324f60 |
| 11 | INFJ | 838a7035 |
| 12 | ENTP | bd5f4911 |
| 13 | ENTJ | b2632d04 |
| 14 | INTP | aec959d9 |
| 15 | INTJ | a9f143ba |

---

## 8. 下載 16 張

`More options → Download` 會開子選單，需再點 `Original size` 才真的下載：

```js
Array.from(document.querySelectorAll('[role=menuitem]'))
  .find(function(e){ return e.innerText.indexOf('Download')>=0 }).click()
```

```js
Array.from(document.querySelectorAll('[role=menuitem]'))
  .find(function(e){ return e.innerText.indexOf('Original size')>=0 }).click()
```

完整腳本：`/tmp/flow_download.applescript`、`/tmp/flow_download_retry.applescript`。

下載檔名格式為 `Mannequin_<...>_<media-id前8碼>.jpg`，可用 media id 對應TYPE。注意檔名前綴不一定都是 `Mannequin`（也有 `Paper_mannequin_...`、`Modifying_...`），要比對 media id 而不是前綴。

---

## 9. 命名與輸出

命名規則：使用者指定 `MBTI_s1xs2xs3`，本批次只有兩階段，取前兩段。改用各型專屬 prompt 後，第二階段 s2 = 該型本身：

```
MBTI_{TYPE}x{TYPE}.jpg
```

例：`MBTI_INTPxINTP.jpg`、`MBTI_ESFPxESFP.jpg`。

> 目前 `out/stage2/` 裡的 `MBTI_XXXxINTJ.jpg` 是舊的共用 INTJ prompt 版本，重做後要改回 `MBTI_XXXxXXX.jpg`。

輸出資料夾：

```
/Users/pey/Antigravity/fastmbti/out/stage2/
```

批次重命名程式：

```python
import os, glob
d = '/Users/pey/Antigravity/fastmbti/out/stage2'
for p in sorted(glob.glob(os.path.join(d, 'MBTI_*.jpg'))):
    typ = os.path.basename(p).split('_')[1].split('x')[0]
    new = os.path.join(d, 'MBTI_%sx%s.jpg' % (typ, typ))
    if p != new:
        os.rename(p, new)
```

---

## 10. 常見問題整理

| 問題 | 原因 | 解法 |
|------|------|------|
| `do JavaScript` 失效 | Safari 未允許 Apple Events JS | 開發選單開啟允許 |
| `generate-icon-button.click()` 無效 | Angular 忽略非 trusted event | 用 `System Events click at {1040,896}` |
| `@` 選不到 INTP/INTJ | virtual scroll 只渲染部分 option | 先用 `Search assets` 過濾 |
| 下載沒檔案 | 只點到 `Download`，未點 `Original size` | 再點子選單項目 |
| 進度判斷不準 | gallery 圖片數量隨捲動變化 | 改偵測 `%` 是否消失 |
| `osascript` 報 `Expected expression but found "st"` | `st` 是 AppleScript 保留字 | 改名為 `theStatus` |

---

## 11. 最終產出（目標）

16 個檔案，位於 `out/stage2/`，改用各型專屬 prompt 後：

```
MBTI_ENFJxENFJ.jpg   MBTI_ENFPxENFP.jpg   MBTI_ENTJxENTJ.jpg   MBTI_ENTPxENTP.jpg
MBTI_ESFJxESFJ.jpg   MBTI_ESFPxESFP.jpg   MBTI_ESTJxESTJ.jpg   MBTI_ESTPxESTP.jpg
MBTI_INFJxINFJ.jpg   MBTI_INFPxINFP.jpg   MBTI_INTJxINTJ.jpg   MBTI_INTPxINTP.jpg
MBTI_ISFJxISFJ.jpg   MBTI_ISFPxISFP.jpg   MBTI_ISTJxISTJ.jpg   MBTI_ISTPxISTP.jpg
```

目前 `out/stage2/` 仍是舊的 `xINTJ` 版本，需重做後替换。INTJ 已完成；下一個是 INTP。

若第三階段要使用不同 prompt，規則可延伸為 `MBTI_{s1}x{s2}x{s3}`。

---

## 12. 第二工作（新 project）：16 張 stage1 × INTP prompt

- **新 project**：`https://flow.google.com/u/1/project/e0cc61b9-4e70-4589-93af-da9df58f166b`
- 做法：把 `out/stage1/` 的 16 張上傳到新 project，每一張都用**同一個 INTP prompt**（第 1 段 s1 = 來源型，第 2 段 s2 固定 INTP）。
- 設定：Nano Banana 2.1、x2，共 16 次生成 → 32 張圖。

### 上傳 16 張的方法

頁首 `Add media → Upload` 的 JS click 無法打開檔案選擇器；改用 `@` 選擇器內的 `Upload media`：

```js
document.querySelector('[role=textbox]').focus()   // 再 keystroke "@"
document.querySelector('.sidebar-upload-btn').click()
```

檔案選擇器出現後：

```
cmd+shift+G → 輸入 /Users/pey/Antigravity/fastmbti/out/stage1 → Return → cmd+A → Return
```

### 批次送出

腳本：`/tmp/flow_batch2.applescript`（runJS 改為比對 `e0cc61b9`）。16 次連續送出，每次間隔 1.2s，**不等完成**；Flow 約同時處理 4 個，其餘自動排隊。

結果：16 次全部完成，專案共 48 張圖（16 上傳 + 32 生成）。

### 命名（尚未下載）

```
MBTI_{來源型}xINTP.jpg
```

例：`MBTI_INFJxINTP.jpg`。等使用者挑選後再下載。

---

## 13. Stage 2 矩陣批次與 Flow limit

在 project `e0cc61b9`（第二工作）跑「16 prompt × 16 來源圖」交叉矩陣，每格 x2。

已完成的 prompt 列（每列 16 格）：

```
INTP（第一輪）、INTJ、ENTJ、ENTP、INFJ、INFP、ENFJ、ENFP、ISTJ
ISFJ：提交 6 格，第 6 格失敗
```

共提交 134 次（matrix 腳本 `/tmp/flow_matrix.applescript`），於 `ISFJxINFP` 觸發 limit：

```
warning Failed
You've reached your usage limit. Please try again later, or upgrade for higher limits.
You have not been charged for this generation.
```

- `generate-icon-button` 已 disabled，無法再送出。
- 失敗的 generation 不收費。
- DOM 可見 4 個 `Failed` 卡片（集中在最新一批）。
- 尚餘 prompt 列：`ISFJ`（剩 11 格）、`ESFJ`、`ISTP`、`ISFP`、`ESTP`、`ESFP`，共約 91 格待 limit 重置後補跑。

補跑方式：等 Flow 重置或升級後，把 `/tmp/flow_matrix.applescript` 的 `promptTypes` 改成剩餘列再執行；已完成的列不要重複送。
