# fast mbti — Add to Wallet 待辦（僅未定案/未處理）

> 本檔只保留**尚未處理**事項。已定案規格、管線參數與驗證紀錄全部在 `docs/guide/wallet.md`，不重述；進度勾選在 `todolist.md`，送審門檻在 `launch.md` B7。

## 待辦

- [ ] **stage3 三型圖（3840 張）暫定不處理**（2026-12-18 決定）：續跑或永久砍範圍待後續版本再定；現行第一版為 256 組合，三型 combo 回 `notReady` 文案。若續跑：以現有 256 張為輸入生成三型母檔 → 擴充 `convert_pass_pngquant.py` inventory → `upload-pass-artwork.mjs --force` 補傳（同 serial 規則不變）。生成流程與停機前進度見 `image generator/stage_3_progress_checkpoint.md`（已暫停存檔，207 張試產圖已刪）。

- [x] **雙型 App 內加入實機驗證（可選，低風險）**（2026-12-23 使用者真機驗證通過，無問題）：雙型 `/sign` bytes 已驗證與本地 PNG 一致，App 路徑與單型相同程式碼。

- [ ] **ASC 隱私標籤 + Review Notes（送審前）**：App Privacy 勾 User Content（名字傳 Worker 簽章、不保留）；Review Notes 寫 Wallet 用途（結果卡回看、非票券）、背面連結用途、三型圖卡整理中是分階段上架、網路必需原因（Rewarded 曝光 + 即時簽章）、`fastmbti` 商標字知情接受留痕。細節見 `launch.md` B4 與 `todolist.md` §9–§10。

- [ ] **Workers Free CPU 上限觀察**：冷啟動實測曾超 10ms Free 上限（暖機 5–6ms）；上線後若 `/sign` 出現 CPU exceeded 失敗，改付費 $5/月並重部署（`wrangler.toml` 已補 `account_id`，deploy 指令見 `scripts/worker-sign/README.md`）。

- [ ] **JPG 母檔處置待定**：`out/stage1/` + `out/stage2_matrix/` 共 272 張（gitignore，約 229MB）為重轉來源；CloudKit 已全量 PNG 化且真機驗證通過；2026-12-19 決定原樣保留（不刪不封存）。

- [x] **本機 `.dev.vars` 憑證同步（小項）**（2026-12-23 完成）：已換 Production 真憑證（`~/.keys/fastmbti-pass/pass.pem` + `pass.key` 轉 PKCS#8）+ WWDR G4（Apple PKI 下載）+ CloudKit keys（`CK_*`，私鑰 `~/.keys/fastmbti-cloudkit/eckey8.pem`、`CK_KEY_ID` 見 `ids.md`）；本地 `wrangler dev --local` 單/雙型 `/sign` 實測 HTTP 200，manifest 與 artwork bytes 與本地 PNG 一致；舊 Bench 備份在 `~/.keys/fastmbti-pass/.dev.vars.bench.bak`。
