# fast mbti — Add to Wallet 待辦（僅未定案/未處理）

> 本檔只保留**尚未處理**事項。已定案規格、管線參數與驗證紀錄全部在 `docs/guide/wallet.md`，不重述；進度勾選在 `todolist.md`，B7 已完成（定案見 `docs/guide/wallet.md`）。

## 待辦

- [ ] **stage3 三型圖（3840 張）暫定不處理**（2026-12-18 決定）：續跑或永久砍範圍待後續版本再定；現行第一版為 256 組合，三型 combo 回 `notReady` 文案。若續跑：以現有 256 張為輸入生成三型母檔 → 擴充 `convert_pass_pngquant.py` inventory → `upload-pass-artwork.mjs --force` 補傳（同 serial 規則不變）。生成流程與停機前進度見 `image generator/stage_3_progress_checkpoint.md`（已暫停存檔，207 張試產圖已刪）。

- [ ] **Review Notes（送審前）**：寫 Wallet 用途（結果卡回看、非票券）、背面連結用途、三型圖卡整理中是分階段上架、網路必需原因（Rewarded 曝光 + 即時簽章）、`fastmbti` 商標字知情接受留痕。隱私標籤已於 2026-12-23 發布，不在此項（見 `docs/guide/wallet.md` 隱私與 IAP 定版）。細節見 `docs/guide/spec.md` §1 與 `todolist.md` §9–§10。

- [ ] **Workers Free CPU 上限觀察**：冷啟動實測曾超 10ms Free 上限（暖機 5–6ms）；上線後若 `/sign` 出現 CPU exceeded 失敗，改付費 $5/月並重部署（`wrangler.toml` 已補 `account_id`，deploy 指令見 `scripts/worker-sign/README.md`）。
