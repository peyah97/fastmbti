// Batch-upload pass artwork to CloudKit Production public DB.
//
// Sources (already generated, no generation here):
//   out/stage1/{TYPE}.jpg                          -> recordName "{TYPE}"
//   out/stage2_matrix/{PAST}/MBTI_{PRESENT}x{PAST}.jpg -> recordName "{PRESENT}-{PAST}"
// Each record: Artwork { artwork, artwork2x, artwork3x } resized to
// 358 / 716 / 1074 px wide (4:5 crop). Plus Icons record "shared-icons"
// from the app icon when found. Server-to-server key signs requests;
// asset flow: md5 token -> assets/upload URL -> multipart POST -> receipt
// -> records/modify with { size, fileChecksum: <returned>, receipt }.
//
// Usage:
//   node scripts/upload-pass-artwork.mjs [--only INTJ] [--limit N] [--dry-run]
//   CK_KEY_ID is read from env or defaults to the Production key in ids.md.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';

const ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const TMP = '/private/var/folders/2s/1qg0pfd16jx9r04hfmj9gbp80000gn/T/opencode/pass-assets';
fs.mkdirSync(TMP, { recursive: true });

const PRIV = fs.readFileSync(process.env.HOME + '/.keys/fastmbti-cloudkit/eckey8.pem', 'utf8');
const KEY_ID = process.env.CK_KEY_ID || '326c061d164e59426ec5cf686c8de712212ab51cac1887412be395de7bc83491';
const ENV = 'production';
const CONTAINER = 'iCloud.app.fastmbti.ios';
const FIELD_WIDTHS = [['artwork', 358], ['artwork2x', 716], ['artwork3x', 1074]];

const args = process.argv.slice(2);
const only = args.includes('--only') ? args[args.indexOf('--only') + 1] : null;
const limit = args.includes('--limit') ? Number(args[args.indexOf('--limit') + 1]) : Infinity;
const dryRun = args.includes('--dry-run');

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

function resizeTo(source, recordName, width, cropH = 2240, cropW = 1792) {
  const out = path.join(TMP, `${recordName}-${width}.jpg`);
  if (fs.existsSync(out)) return out;
  const crop = path.join(TMP, `${recordName}-crop.jpg`);
  if (!fs.existsSync(crop)) {
    execFileSync('sips', ['-c', String(cropH), String(cropW), source, '--out', crop], { stdio: 'ignore' });
  }
  execFileSync('sips', ['--resampleWidth', String(width), crop, '--out', out], { stdio: 'ignore' });
  return out;
}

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
  form.append('file', new Blob([bytes], { type: 'image/jpeg' }), path.basename(filePath));
  const r2 = await fetch(url, { method: 'POST', body: form });
  const j2 = await r2.json();
  if (!j2.singleFile?.receipt) throw new Error(`upload failed ${recordName}/${fieldName}: ${JSON.stringify(j2).slice(0, 200)}`);
  return { size: bytes.length, fileChecksum: j2.singleFile.fileChecksum, receipt: j2.singleFile.receipt };
}

async function processRecord(recordName, source, recordType = 'Artwork', widths = FIELD_WIDTHS) {
  const fieldNames = widths.map(([f]) => f);
  const existing = await lookup(recordName, fieldNames);
  const haveAll = fieldNames.every(f => existing?.fields?.[f]?.value?.downloadURL);
  if (haveAll) return 'skip';
  const uploaded = {};
  for (const [field, width] of widths) {
    const resized = resizeTo(source, recordName === 'shared-icons' ? 'shared-icons' : recordName, width,
      recordType === 'Icons' ? 1792 : 2240, recordType === 'Icons' ? 1792 : 1792);
    uploaded[field] = { value: await uploadAsset(recordName, recordType, field, resized) };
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
  const s1 = path.join(ROOT, 'out/stage1');
  for (const f of fs.readdirSync(s1).filter(f => f.endsWith('.jpg')).sort()) {
    items.push({ recordName: f.replace(/\.jpg$/, ''), source: path.join(s1, f) });
  }
  const s2 = path.join(ROOT, 'out/stage2_matrix');
  for (const past of fs.readdirSync(s2).sort()) {
    const dir = path.join(s2, past);
    if (!fs.statSync(dir).isDirectory()) continue;
    for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.jpg')).sort()) {
      const m = f.match(/^MBTI_([A-Z]{4})x([A-Z]{4})\.jpg$/);
      if (!m) continue;
      items.push({ recordName: `${m[1]}-${m[2]}`, source: path.join(dir, f) });
    }
  }
  return items;
}

const all = inventory().filter(it => !only || it.recordName === only).slice(0, limit);
console.log(`records to process: ${all.length}${dryRun ? ' (dry-run)' : ''}`);
if (dryRun) { all.slice(0, 5).forEach(it => console.log(' ', it.recordName, it.source)); process.exit(0); }

const failures = [];
let done = 0, skipped = 0, finished = 0;
const CONCURRENCY = 4;
async function worker(queue) {
  while (queue.length) {
    const it = queue.shift();
    try {
      const r = await processRecord(it.recordName, it.source);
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
// Icons: no app-icon asset in repo yet; placeholder from stage1 INTJ center crop.
try {
  const iconSource = path.join(ROOT, 'out/stage1/INTJ.jpg');
  const iconWidths = [['icon', 87], ['icon2x', 174], ['icon3x', 261]];
  const r = await processRecord('shared-icons', iconSource, 'Icons', iconWidths);
  console.log(`icons: ${r}`);
} catch (e) {
  failures.push(`shared-icons: ${e.message}`);
  console.log(`icons FAILED: ${e.message}`);
}
console.log(`DONE done=${done} skipped=${skipped} failed=${failures.length}`);
failures.slice(0, 20).forEach(f => console.log('FAIL', f));
process.exit(failures.length ? 1 : 0);
