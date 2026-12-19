// Batch-upload pass artwork PNGs to CloudKit Production public DB.
//
// Sources (already converted by scripts/convert_pass_pngquant.py; no sips
// resize/crop here, files are uploaded as-is):
//   out/pass_assets_png/{recordName}/artwork.png    -> field artwork   (358x448)
//   out/pass_assets_png/{recordName}/artwork@2x.png -> field artwork2x (716x896)
//   out/pass_assets_png/{recordName}/artwork@3x.png -> field artwork3x (1074x1344)
// Records are updated in place (existing JPEG assets are replaced by PNG).
// Icons (shared-icons) are SKIPPED unless --with-icons. Final logo was
// finalized 2026-12-19 (master: AppIcon-1024.png); replacing the existing
// icons record needs --force, and --limit 0 uploads icons only.
//
// Usage:
//   node scripts/upload-pass-artwork.mjs [--only INTJ] [--limit N] [--dry-run]
//                                        [--force] [--with-icons]
//   --force: re-upload even when the record already has all fields
//            (needed to replace the old JPEG assets with PNGs).
//   CK_KEY_ID is read from env or defaults to the Production key in ids.md.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const ASSETS_DIR = path.join(ROOT, 'out', 'pass_assets_png');

const PRIV = fs.readFileSync(process.env.HOME + '/.keys/fastmbti-cloudkit/eckey8.pem', 'utf8');
const KEY_ID = process.env.CK_KEY_ID || '326c061d164e59426ec5cf686c8de712212ab51cac1887412be395de7bc83491';
const ENV = 'production';
const CONTAINER = 'iCloud.app.fastmbti.ios';
const FIELD_FILES = publicFields();

function publicFields() {
  return {
    artwork: 'artwork.png',
    artwork2x: 'artwork@2x.png',
    artwork3x: 'artwork@3x.png',
  };
}
const ICON_FIELD_FILES = {
  icon: 'icon.png',
  icon2x: 'icon@2x.png',
  icon3x: 'icon@3x.png',
};

const args = process.argv.slice(2);
const only = args.includes('--only') ? args[args.indexOf('--only') + 1] : null;
const limit = args.includes('--limit') ? Number(args[args.indexOf('--limit') + 1]) : Infinity;
const dryRun = args.includes('--dry-run');
const force = args.includes('--force');
const withIcons = args.includes('--with-icons');

async function signedFetch(pathname, bodyStr) {
  const date = new Date().toISOString().replace(/\.\d{3}Z$/, 'Z');
  const hash = crypto.createHash('sha256').update(bodyStr).digest('base64');
  const sig = crypto.sign('sha256', Buffer.from(`${date}:${hash}:${pathname}`), privSafe()).toString('base64');
  return fetch('https://api.apple-cloudkit.com' + pathname, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      'X-Apple-CloudKit-Request-KeyID': KEY_ID,
      'X-Apple-CloudKit-Request-ISO8601Date': date,
      'X-Apple-CloudKit-Request-SignatureV1': sig,
    },
    body: bodyStr,
  });
}
function privSafe() { return PRIV; }

async function lookup(recordName, desiredKeys) {
  const p = `/database/1/${CONTAINER}/${ENV}/public/records/lookup`;
  const res = await signedFetch(p, JSON.stringify({ records: [{ recordName, desiredKeys }] }));
  const j = await res.json();
  return j.records?.[0];
}

async function uploadAsset(recordName, recordType, fieldName, filePath) {
  const bytes = fs.readFileSync(filePath);
  const token = crypto.createHash('md5').update(bytes).digest('base64');
  const p = `/database/1/${CONTAINER}/${ENV}/public/assets/upload`;
  const r1 = await signedFetch(p, JSON.stringify({
    tokens: [{ recordName, recordType, fieldName, token }]
  }));
  const url = (await r1.json()).tokens?.[0]?.url;
  if (!url) throw new Error(`no upload URL for ${recordName}/${fieldName}`);
  const form = new FormData();
  form.append('file', new Blob([bytes], { type: 'image/png' }), path.basename(filePath));
  const r2 = await fetch(url, { method: 'POST', body: form });
  const j2 = await r2.json();
  if (!j2.singleFile?.receipt) throw new Error(`upload failed ${recordName}/${fieldName}: ${JSON.stringify(j2).slice(0, 200)}`);
  return { size: bytes.length, fileChecksum: j2.singleFile.fileChecksum, receipt: j2.singleFile.receipt };
}

// files: { fieldName: localPngPath }
async function processRecord(recordName, files, recordType = 'Artwork') {
  const fieldNames = Object.keys(files);
  const existing = await lookup(recordName, fieldNames);
  const haveAll = fieldNames.every(f => existing?.fields?.[f]?.value?.downloadURL);
  if (haveAll && !force) return 'skip';
  const uploaded = {};
  for (const [field, filePath] of Object.entries(files)) {
    uploaded[field] = { value: await uploadAsset(recordName, recordType, field, filePath) };
  }
  const p = `/database/1/${CONTAINER}/${ENV}/public/records/modify`;
  const body = JSON.stringify({
    operations: [{
      operationType: existing?.serverErrorCode ? 'create' : 'update',
      record: {
        recordName, recordType, fields: uploaded,
        ...(existing?.recordChangeTag ? { recordChangeTag: existing.recordChangeTag } : {})
      }
    }]
  });
  const res = await signedFetch(p, body);
  const j = await res.json();
  const rec = j.records?.[0];
  if (rec?.serverErrorCode) throw new Error(`${recordName}: ${rec.reason || rec.serverErrorCode}`);
  return 'done';
}

function inventory() {
  const items = [];
  for (const dir of fs.readdirSync(ASSETS_DIR).sort()) {
    if (dir === 'shared-icons') continue;
    const base = path.join(ASSETS_DIR, dir);
    if (!fs.statSync(base).isDirectory()) continue;
    const files = {};
    for (const [field, fn] of Object.entries(FIELD_FILES)) {
      const fp = path.join(base, fn);
      if (!fs.existsSync(fp)) throw new Error(`missing ${fp}`);
      files[field] = fp;
    }
    items.push({ recordName: dir, files, recordType: 'Artwork' });
  }
  return items;
}

const all = inventory().filter(it => !only || it.recordName === only).slice(0, limit);
console.log(`records to process: ${all.length}${dryRun ? ' (dry-run)' : ''}${force ? ' (force)' : ''}`);
if (dryRun) { all.slice(0, 5).forEach(it => console.log(' ', it.recordName, it.files)); process.exit(0); }

const failures = [];
let done = 0, skipped = 0, finished = 0;
const CONCURRENCY = 4;
async function worker(queue) {
  while (queue.length) {
    const it = queue.shift();
    try {
      const r = await processRecord(it.recordName, it.files, it.recordType);
      if (r === 'skip') skipped++; else done++;
    } catch (e) {
      failures.push(`${it.recordName}: ${e.message}`);
    }
    finished++;
    if (finished % 16 === 0 || finished === all.length) {
      console.log(`progress ${finished}/${all.length} done=${done} skip=${skipped} fail=${failures.length}`);
    }
  }
}
const queue = [...all];
await Promise.all(Array.from({ length: CONCURRENCY }, () => worker(queue)));

// Icons skipped by default; pass --with-icons to upload the finalized logo
// icons (add --force to replace the existing record, --limit 0 for icons only).
if (withIcons) {
  try {
    const iconBase = path.join(ASSETS_DIR, 'shared-icons');
    const iconFiles = {};
    for (const [field, fn] of Object.entries(ICON_FIELD_FILES)) {
      iconFiles[field] = path.join(iconBase, fn);
    }
    const r = await processRecord('shared-icons', iconFiles, 'Icons');
    console.log(`icons: ${r}`);
  } catch (e) {
    failures.push(`shared-icons: ${e.message}`);
    console.log(`icons FAILED: ${e.message}`);
  }
} else {
  console.log('icons: skipped (use --with-icons to upload final logo icons)');
}
console.log(`DONE done=${done} skipped=${skipped} failed=${failures.length}`);
failures.slice(0, 20).forEach(f => console.log('FAIL', f));
process.exit(failures.length ? 1 : 0);
