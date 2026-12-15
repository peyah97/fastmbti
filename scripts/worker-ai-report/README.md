# FastMBTI AI Report Worker

MBTI 脈絡分析報告：Workers AI binding + prompt 組裝 + postprocess 確定性覆寫 + IAP 驗證 + KV 配額/防重生成。
規格來源：`docs/plan/report/report.md` §11（prompt 定義：`docs/plan/report/ai-report/prompt-v1.2.md`＋`prompt-v1.2.en.md`，`promptVersion: prompt-v1.2`／`prompt-v1.2-en`）。

## Scope

已實作：

- `POST /v1/report/generate`，request 欄位見 report.md §11.8（`locale` 分流 zh-Hant/en，其他語系回 400；`clientVersion` 未用；`transactionId` 為 StoreKit 2 transaction id，IAP 驗證用）
- Prompt 組裝：system = prompt §1＋§4＋§4.1＋§5，依 locale 選 zh 或 en 版（`src/system-prompt.txt`／`system-prompt.en.txt`＋`src/disclaimer.js`／`disclaimer.en.js`，由 prompt 檔經 `gen-system-prompt.py` 產生，改 prompt 後需重新產生）
- 模型 `@cf/zai-org/glm-4.7-flash`，`chat_template_kwargs: { enable_thinking: false }`、`max_tokens: 6000`、`temperature: 0.7`（retry 時 0.3）
- Postprocess：strip fence/尾隨字元 → 首個完整 JSON → 9 keys 與陣列 3–5 條驗證 → `disclaimer` 無條件覆寫、缺資料欄位覆寫（職涯分級：核心句＋偏好維度、禁具體職位推測）、`advice` 前綴補全（首條 `今天：`、其餘 `中期：`）、缺第二人稱短箋收尾時自動補句、功能代碼/輸入鍵名以中文詞替換、雞湯詞/age 斷言掃描命中 retry 1 次（帶中文修正指令）
- 輸入驗證：`past/present/others` 須符合 `^[EI][SN][TF][JP]$`、`jobSatisfaction` 1–5、`ageRange` 代碼白名單（`under-18`/`18-24`/`25-34`/`35-44`/`45-54`/`55+`）、自由文本各 ≤200 字，不符回 400

- IAP 驗證（App Store Server API）：以 ES256 JWT（`APPLE_ISSUER_ID`／`APPLE_KEY_ID`／`APPLE_PRIVATE_KEY` secret）呼叫 `GET /inApps/v1/transactions/{transactionId}`，檢查 `bundleId`（`APPLE_BUNDLE_ID=app.fastmbti.ios`）、`productId`（`APPLE_PRODUCT_ID=com.fastmbti.remove_ads`）、無 `revocationDate`、`environment=Production`；配額主體 = `originalTransactionId`。`transactionId` 須為十進位 string（Apple ID 超過 2^53，number 會失精度，一律 401）。Sandbox host 與 Sandbox/Xcode payload 僅在 `ALLOW_SANDBOX_IAP=1`（dev/TestFlight）放行，正式環境不得啟用，否則任何 sandbox tester 都能免費生成。驗證成功快取於 KV（`iap:{transactionId}`→subject，TTL 1 小時，退款後最多延遲 1 小時失效），cached 命中不再打 Apple API。未通過回 401，Apple 憑證未設定回 503（fail-closed）；驗證在欄位驗證之前，未授權請求只拿到 401/503。儲存寫入在生成 retry 迴圈之外，KV 失敗只 log、仍回已生成的報告。本機/測試可用 `AI_REPORT_DEV_KEY` secret + `x-ai-report-dev-key` header 繞過 IAP（`x-ai-report-subject` 指定主體，僅允許 `[A-Za-z0-9_-]`），該 secret 不得設在正式環境
- KV（`REPORT_KV`）配額與防重生成（report.md §11.4）：每主體只存一份目前報告（`report:{subject}`）。同 `past+present`（同 locale）回既有報告（`cached:true`，不計次）；首次補上 `others` 只換 `perspectiveGap`＋`advice` 末條、不計次（`grow`）；任一型別不同（重測）= 新生成計 1 次，日限 3／月限 20（UTC，超限 429）。KV 最終一致、讀改寫非原子，競態下可能少計，MVP 可接受
- 回應含 `reportId`、`generatedAt`、`cached`（cached 與 grow 時 `reportId`／`generatedAt` 沿用既有）

已實作錯誤碼：輸入不合法 400、IAP 驗證失敗 401、超限／CF 額度耗盡 429（不重試）、AI binding 或儲存 binding 缺失 500、IAP 未設定 503；每 attempt 30 秒 timeout（report.md §11.5）。

未實作／待辦：正式環境的 Apple secret 尚未設定（設定前正式版一律 503，fail-closed）；iOS 端尚未接線（送 `transactionId`、顯示 `cached`）；401 路徑待真實/sandbox transaction 實測。

## 本機執行

AI binding 在 `wrangler dev --local` 顯示 `not supported`（`Binding AI needs to be run remotely`），需用 remote dev：

```bash
npm install
# .dev.vars（已 gitignore）需含 AI_REPORT_DEV_KEY=<隨機值>，不得為正式環境的 secret
CLOUDFLARE_ACCOUNT_ID=<account-id> npx wrangler dev --port 8787
# another terminal:
AI_REPORT_DEV_KEY=<同 .dev.vars 的值> npm run test:regression
```

注意：`wrangler dev` 實測讀寫 preview KV namespace（`preview_id`），`wrangler kv key put --local` 種子不會進 dev server 看到的資料；種子測試請用 `--preview` 並在測後刪除測試鍵。

Regression 以 `docs/plan/report/ai-report/test-cases.json` 8 cases × 雙語（zh-Hant、en）共 16 次 POST，斷言覆寫後欄位，結果寫入 `docs/plan/report/ai-report/results-worker-v1.json`。測試腳本以 per-case `x-ai-report-subject` 隔離配額，避免互相觸發 429 或吃到 cache。正式 deploy：`npm run deploy`（`wrangler.toml` 已綁 `account_id`、KV 與 Apple vars）。
