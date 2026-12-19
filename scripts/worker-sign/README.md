# fast mbti pass signer Worker

Cloudflare Worker：從 **CloudKit public DB** 抓 artwork/icon → 組 `pass.json` → 算 manifest → 用 Apple Pass Type ID 憑證簽 PKCS#7 → 回傳 `.pkpass`。**不用 R2**，Cloudflare 不存任何檔案。

## 1. CloudKit 設定

1. CloudKit Console 建 container，例如 `iCloud.app.fastmbti.ios`。
2. 建 record type `Artwork`，欄位（都是 CKAsset）：`artwork`、`artwork2x`、`artwork3x`。recordName = combo（例如 `INTJ-ISTJ-ENFP`）。
3. 建 record type `Icons`，欄位 `icon`、`icon2x`、`icon3x`；recordName 固定 `shared-icons`。寬版 lockup `primaryLogo`/`logo` 不入 CloudKit（schema 無欄位且不可 API 擴充），內嵌 Worker `src/lockups.js`（`scripts/make_lockups.py` 生成）。
4. 兩個 record type 的讀取權限給 `World`（public DB，只放非個資圖片）。
5. 上傳 4096 張（建議 PNG 先量化到 <1 MB/張）＋一份共用 icons。

## 2. Server-to-server key（Worker 讀 public DB 用）

```bash
openssl ecparam -name prime256v1 -genkey -noout -out eckey.pem
openssl ec -in eckey.pem -pubout              # 貼到 CloudKit Console > API Access > Server-to-Server Keys
openssl pkcs8 -topk8 -nocrypt -in eckey.pem -out eckey8.pem
```

Console 產生的 **Key ID** 要記下來。私鑰 `eckey8.pem` 放 Worker secret，不進 repo。

## 3. Pass 簽章憑證

需要三件：Pass Type ID certificate PEM、對應私鑰 PKCS#8 PEM、Apple WWDR intermediate PEM。由 `.p12` 轉：

```bash
openssl pkcs12 -in fastmbti-pass.p12 -clcerts -nokeys -out signer.cert.pem
openssl pkcs12 -in fastmbti-pass.p12 -nocerts -nodes -out signer.key.pem
openssl pkcs8 -topk8 -nocrypt -in signer.key.pem -out signer.key8.pem
```

## 4. Secrets

部署時用 `wrangler secret put NAME`，本機用 `.dev.vars`（已 gitignore）：

```
CK_CONTAINER=iCloud.app.fastmbti.ios
CK_ENV=production
CK_KEY_ID=<CloudKit Key ID>
CK_PRIVATE_KEY_PEM=<eckey8.pem 內容>
SIGNER_CERT_PEM=<signer.cert.pem 內容>
SIGNER_KEY_PKCS8_PEM=<signer.key8.pem 內容>
WWDR_PEM=<WWDR PEM 內容>
```

`wrangler.toml` 已放非機密的 `ICON_RECORD_NAME` 與 `APP_STORE_URL`。

## 5. 測 CPU（不需要真憑證、不需要 CloudKit）

```bash
npm install
node bench.mjs       # 用自簽測試憑證 + 合成 1.7MB 素材，只量 CPU
npx wrangler dev --local
curl http://localhost:8787/bench -i | grep -i x-cpu
```

回應 header：`X-CPU-Ms`、`X-CPU-Breakdown=manifest=... sign=... zip=...`。Workers Free 上限是 **10 ms CPU/請求**；CloudKit 的 `fetch` 等待不算 CPU。

## 6. 真正加 Wallet

```bash
curl -X POST http://localhost:8787/sign \
  -H 'content-type: application/json' \
  -d '{"combo":"INTJ-ISTP-INTP","name":"Pey","generatedAt":"2026-11-27"}' \
  -o test.pkpass
```

`/bench` 的檔是 self-signed，只能計時，Wallet 會拒絕；`/sign` 用真憑證才能加。

最終欄位（2026-11-27）：`organizationName`／footer = `fastmbti`；header = 三型（`INTJ·ISTP·INTP`，以 `·` 分隔）；primary 3 格 = 名字／TYPE（combo 第一段＝現在）／CTX（`1/3`–`3/3`）；backFields 5 項 = 免責／contact／App Store／Privacy／建立日期；**無 QR／barcode／featuredActions**。

## 7. 限制

- ZIP 用 `level:0`（STORE）；deflate 會把 CPU 拉到 4 倍以上。
- PKCS#7 套件每次呼叫會重新解析 PEM；若 CPU 超標，第一步是快取解析後的 cert/key/DER。
- 冷啟動比暖機慢；Free 10 ms 很臨界，超標就升 Workers Paid（$5/月，預設 30 秒 CPU）。
