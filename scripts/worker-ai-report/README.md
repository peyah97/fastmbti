# FastMBTI AI Report Worker (minimal experiment build)

MBTI 脈絡分析報告的最小實作：Workers AI binding + prompt 組裝 + postprocess 確定性覆寫。
規格來源：`docs/plan/report/report.md` §11（prompt 定義：`docs/plan/report/ai-report/prompt-v1.2.md`＋`prompt-v1.2.en.md`，`promptVersion: prompt-v1.2`／`prompt-v1.2-en`）。

## Scope

已實作：

- `POST /v1/report/generate`，request 欄位見 report.md §11.8（`locale` 分流 zh-Hant/en，其他語系回 400；`clientVersion` 未用）
- Prompt 組裝：system = prompt §1＋§4＋§4.1＋§5，依 locale 選 zh 或 en 版（`src/system-prompt.txt`／`system-prompt.en.txt`＋`src/disclaimer.js`／`disclaimer.en.js`，由 prompt 檔經 `gen-system-prompt.py` 產生，改 prompt 後需重新產生）
- 模型 `@cf/zai-org/glm-4.7-flash`，`chat_template_kwargs: { enable_thinking: false }`、`max_tokens: 6000`、`temperature: 0.7`（retry 時 0.3）
- Postprocess：strip fence/尾隨字元 → 首個完整 JSON → 9 keys 與陣列 3–5 條驗證 → `disclaimer` 無條件覆寫、缺資料欄位覆寫（職涯分級：核心句＋偏好維度、禁具體職位推測）、`advice` 前綴補全（首條 `今天：`、其餘 `中期：`）、缺第二人稱短箋收尾時自動補句、功能代碼/輸入鍵名以中文詞替換、雞湯詞/age 斷言掃描命中 retry 1 次（帶中文修正指令）
- 輸入驗證：`past/present/others` 須符合 `^[EI][SN][TF][JP]$`、`jobSatisfaction` 1–5、`ageRange` 代碼白名單（`under-18`/`18-24`/`25-34`/`35-44`/`45-54`/`55+`）、自由文本各 ≤200 字，不符回 400

已實作錯誤碼：輸入不合法 400、AI binding 缺失 500、額度耗盡 429（不重試）、其餘生成失敗 500；每 attempt 30 秒 timeout（report.md §11.5）；回應含 `reportId`。

未實作：IAP 驗證（401）、限流（每日 3 次/每月 20 次）、輸入 hash 快取與伺服器端重新生成強制、維護狀態 503 細分、正式 deploy。

## 本機執行

AI binding 在 `wrangler dev --local` 顯示 `not supported`（`Binding AI needs to be run remotely`），需用 remote dev：

```bash
npm install
CLOUDFLARE_ACCOUNT_ID=<account-id> npx wrangler dev --port 8787
# another terminal:
npm run test:regression
```

Regression 以 `docs/plan/report/ai-report/test-cases.json` 7 cases × 雙語（zh-Hant、en）共 14 次 POST，斷言覆寫後欄位，結果寫入 `docs/plan/report/ai-report/results-worker-v1.json`。正式 deploy（`npm run deploy`）尚未執行，按決策等中英完整後再接 IAP 與限流。
