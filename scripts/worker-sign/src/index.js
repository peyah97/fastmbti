// Cloudflare Worker: fetch artwork from CloudKit public DB, build + sign a Wallet pass.
// Network fetch time is NOT counted by Cloudflare's CPU limit; CPU work is measured
// explicitly and returned in the X-CPU-Ms header.

import { zipSync, strToU8 } from 'fflate';
import { createOpenSslCompatiblePkcs7Signature } from '@swapnanildhol/passkit-pkcs7-signature';
import { LOCKUPS_B64 } from './lockups.js';

// CloudKit Icons schema has only icon fields; wide lockups are embedded in
// the Worker bundle (src/lockups.js, generated from shared-icons PNGs).
let lockupsCache;
function lockups() {
  if (!lockupsCache) {
    lockupsCache = {};
    for (const [k, v] of Object.entries(LOCKUPS_B64)) {
      lockupsCache[k] = Uint8Array.from(atob(v), (c) => c.charCodeAt(0));
    }
  }
  return lockupsCache;
}

const encoder = new TextEncoder();
let ckKeyPromise; // cache imported CryptoKey across invocations
let signerCache;  // cache PEM -> strings (the pkcs7 package still parses per call)

function pemToBytes(pem) {
  const b64 = pem.replace(/-----[^-]+-----/g, '').replace(/\s+/g, '');
  const bin = atob(b64);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

function bytesToBase64(bytes) {
  let s = '';
  for (let i = 0; i < bytes.length; i += 0x8000) {
    s += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  }
  return btoa(s);
}

function hex(bytes) {
  return [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

// WebCrypto returns raw P1363 (r||s); CloudKit expects a DER-encoded ECDSA signature.
function rawSignatureToDer(raw) {
  if (raw.length !== 64) throw new Error(`unexpected ECDSA signature length: ${raw.length}`);
  const r = new Uint8Array(raw.subarray(0, 32));
  const s = new Uint8Array(raw.subarray(32));
  const strip = (b) => { let i = 0; while (i < b.length - 1 && b[i] === 0) i++; return b.subarray(i); };
  const encInt = (b) => {
    let v = strip(b);
    if (v[0] & 0x80) v = new Uint8Array([0, ...v]);
    return new Uint8Array([0x02, v.length, ...v]);
  };
  const rInt = encInt(r);
  const sInt = encInt(s);
  const len = rInt.length + sInt.length;
  const lenBytes = len < 128 ? [len] : [0x81, len];
  return new Uint8Array([0x30, ...lenBytes, ...rInt, ...sInt]);
}

async function cloudkitRequest(subpath, body, env) {
  if (!ckKeyPromise) {
    ckKeyPromise = crypto.subtle.importKey(
      'pkcs8',
      pemToBytes(env.CK_PRIVATE_KEY_PEM),
      { name: 'ECDSA', namedCurve: 'P-256' },
      false,
      ['sign'],
    );
  }
  const key = await ckKeyPromise;
  const date = new Date().toISOString().replace(/\.\d{3}Z$/, 'Z');
  const bodyHash = await crypto.subtle.digest('SHA-256', encoder.encode(body));
  const message = `${date}:${bytesToBase64(new Uint8Array(bodyHash))}:${subpath}`;
  const raw = await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, key, encoder.encode(message));
  const signature = bytesToBase64(rawSignatureToDer(new Uint8Array(raw)));

  const res = await fetch(`https://api.apple-cloudkit.com${subpath}`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      'X-Apple-CloudKit-Request-KeyID': env.CK_KEY_ID,
      'X-Apple-CloudKit-Request-ISO8601Date': date,
      'X-Apple-CloudKit-Request-SignatureV1': signature,
    },
    body,
  });
  if (!res.ok) throw new Error(`CloudKit ${res.status}: ${await res.text()}`);
  return res.json();
}

async function fetchAssets(combo, env) {
  const container = env.CK_CONTAINER;
  const environment = env.CK_ENV || 'production';
  const subpath = `/database/1/${container}/${environment}/public/records/lookup`;
  const iconRecord = env.ICON_RECORD_NAME || 'shared-icons';
  const keys = ['artwork', 'artwork2x', 'artwork3x', 'icon', 'icon2x', 'icon3x'];
  const body = JSON.stringify({
    records: [
      { recordName: combo, desiredKeys: keys.slice(0, 3) },
      { recordName: iconRecord, desiredKeys: keys.slice(3) },
    ],
  });
  const json = await cloudkitRequest(subpath, body, env);
  const entries = await Promise.all(keys.map(async (key, i) => {
    const record = json.records?.[i < 3 ? 0 : 1];
    if (record?.serverErrorCode) throw new Error(`CloudKit ${record.recordName}: ${record.serverErrorCode}`);
    const url = record?.fields?.[key]?.value?.downloadURL;
    if (!url) throw new Error(`No downloadURL for ${key}`);
    const res = await fetch(url);
    if (!res.ok) throw new Error(`${key} download ${res.status}`);
    return [key, new Uint8Array(await res.arrayBuffer())];
  }));
  return Object.fromEntries(entries);
}

// /artwork only needs the largest rendition — avoid fetchAssets' six
// sequential downloads (lookup + 1 asset instead of lookup + 6).
async function fetchArtwork3x(combo, env) {
  const container = env.CK_CONTAINER;
  const environment = env.CK_ENV || 'production';
  const subpath = `/database/1/${container}/${environment}/public/records/lookup`;
  const body = JSON.stringify({
    records: [{ recordName: combo, desiredKeys: ['artwork3x'] }],
  });
  const json = await cloudkitRequest(subpath, body, env);
  const record = json.records?.[0];
  if (record?.serverErrorCode) throw new Error(`CloudKit ${record.recordName}: ${record.serverErrorCode}`);
  const url = record?.fields?.artwork3x?.value?.downloadURL;
  if (!url) throw new Error('No downloadURL for artwork3x');
  const res = await fetch(url);
  if (!res.ok) throw new Error(`artwork3x download ${res.status}`);
  return new Uint8Array(await res.arrayBuffer());
}

function passJson(combo, name, serial, env, generatedAt) {
  const types = combo.split('-').filter(Boolean);
  const header = types.join('·');           // 三型；單型時就是該型
  const nowType = types[0] || '';           // 測試順序固定：現在是第一個
  const ctx = `${types.length}/3`;
  const appStoreURL = env.APP_STORE_URL;
  const back = [
    { key: 'disclaimer', label: 'DISCLAIMER_LABEL', value: 'DISCLAIMER_TEXT' },
    { key: 'contact', label: 'SUPPORT_LABEL', value: 'support@fastmbti.nobaggage2rome.com' },
    { key: 'appstore', label: 'APPSTORE_LABEL', value: appStoreURL },
    { key: 'privacy', label: 'PRIVACY_LABEL', value: 'https://fastmbti.nobaggage2rome.com/privacy' },
    { key: 'created', label: 'CREATED_LABEL', value: generatedAt },
  ];
  return {
    formatVersion: 1,
    passTypeIdentifier: 'pass.fastmbti.result',
    teamIdentifier: 'AMX7659GJJ',
    serialNumber: serial,
    organizationName: 'fastmbti',
    description: 'Result card',
    labelColor: 'rgb(146, 64, 38)',
    foregroundColor: 'rgb(38, 40, 48)',
    backgroundColor: 'rgb(240, 236, 228)',
    posterGeneric: {
      headerFields: [{ key: 'types', label: '', value: header }],
      primaryFields: [
        { key: 'name', label: 'NAME', value: name || '' },
        { key: 'type', label: 'TYPE NOW', value: nowType },
        { key: 'ctx', label: 'CTX', value: ctx },
      ],
      footerFields: [{ key: 'brand', label: 'BRAND_LABEL', value: 'fastmbti' }],
      backFields: back,
    },
    generic: {
      primaryFields: [{ key: 'name', label: 'NAME', value: name || '' }],
      secondaryFields: [{ key: 'types', label: 'TYPE', value: header }],
      auxiliaryFields: [{ key: 'ctx', label: 'CTX', value: ctx }],
      backFields: back,
    },
  };
}

function utf16Strings(table) {
  // Wallet .strings must be UTF-16LE with BOM; strToU8 would emit UTF-8.
  const s = '\ufeff' + Object.entries(table).map(([k, v]) => `"${k}" = "${v}";\n`).join('');
  const bytes = new Uint8Array(s.length * 2);
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    bytes[i * 2] = c & 0xff;
    bytes[i * 2 + 1] = (c >> 8) & 0xff;
  }
  return bytes;
}

async function buildPass(assets, combo, name, env, generatedAt) {
  const t0 = performance.now();
  const manifest = {};
  const passBytes = strToU8(JSON.stringify(passJson(combo, name, `FASTMBTI-${combo}`, env, generatedAt)));
  const L = lockups();
  const files = {
    'pass.json': passBytes,
    'artwork.png': assets.artwork,
    'artwork@2x.png': assets.artwork2x,
    'artwork@3x.png': assets.artwork3x,
    'icon.png': assets.icon,
    'icon@2x.png': assets.icon2x,
    'icon@3x.png': assets.icon3x,
    'primaryLogo.png': L.primaryLogo,
    'primaryLogo@2x.png': L.primaryLogo2x,
    'primaryLogo@3x.png': L.primaryLogo3x,
    'logo.png': L.logo,
    'logo@2x.png': L.logo2x,
    'logo@3x.png': L.logo3x,
    'l10n/en.lproj/pass.strings': utf16Strings({
      BRAND_LABEL: 'Brand', APPSTORE_LABEL: 'App Store',
      PRIVACY_LABEL: 'Privacy', CREATED_LABEL: 'Created',
      DISCLAIMER_LABEL: 'Disclaimer', SUPPORT_LABEL: 'Contact',
      DISCLAIMER_TEXT: 'Entertainment only; not a psychological assessment.',
    }),
    'l10n/zh-Hant.lproj/pass.strings': utf16Strings({
      BRAND_LABEL: '品牌', APPSTORE_LABEL: 'App Store',
      PRIVACY_LABEL: '隱私權', CREATED_LABEL: '建立日期',
      DISCLAIMER_LABEL: '免責聲明', SUPPORT_LABEL: '聯絡',
      DISCLAIMER_TEXT: '玩梗用，非心理測驗。',
    }),
  };
  for (const [path, bytes] of Object.entries(files)) {
    manifest[path] = hex(await crypto.subtle.digest('SHA-1', bytes));
  }
  const manifestStr = JSON.stringify(manifest, null, 2);
  const tManifest = performance.now() - t0;

  const t1 = performance.now();
  const signature = await createOpenSslCompatiblePkcs7Signature({
    manifest: manifestStr,
    signerCertPem: env.SIGNER_CERT_PEM,
    privateKeyPkcs8Pem: env.SIGNER_KEY_PKCS8_PEM,
    wwdrPem: env.WWDR_PEM,
  });
  const tSign = performance.now() - t1;

  const t2 = performance.now();
  const zip = zipSync(
    { ...files, 'manifest.json': strToU8(manifestStr), signature },
    { level: 0 }, // STORE: PNG is already compressed; deflate costs ~7x CPU
  );
  const tZip = performance.now() - t2;

  return { zip, cpu: { manifestMs: tManifest, signMs: tSign, zipMs: tZip, totalMs: tManifest + tSign + tZip } };
}

function cpuHeaders(cpu) {
  return {
    'X-CPU-Ms': cpu.totalMs.toFixed(2),
    'X-CPU-Breakdown': `manifest=${cpu.manifestMs.toFixed(2)} sign=${cpu.signMs.toFixed(2)} zip=${cpu.zipMs.toFixed(2)}`,
  };
}

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    if (url.pathname === '/bench') {
      // CPU-only benchmark with realistic asset sizes (no CloudKit, no network).
      const pad = (n) => new Uint8Array(n).fill(7);
      const assets = {
        artwork: pad(128_000), artwork2x: pad(500_000), artwork3x: pad(1_100_000),
        icon: pad(2_000), icon2x: pad(6_000), icon3x: pad(12_000),
      };
      const { cpu, zip } = await buildPass(assets, 'INTJ-ISTP-INTP', 'Pey', {
        ...env, APP_STORE_URL: env.APP_STORE_URL || 'https://apps.apple.com/app/id6838271103',
      }, '2026-11-27');
      return new Response(zip, { headers: { 'content-type': 'application/vnd.apple.pkpass', ...cpuHeaders(cpu) } });
    }
    if (url.pathname === '/artwork') {
      const combo = url.searchParams.get('combo') || '';
      if (!/^[EI][SN][TF][JP](-[EI][SN][TF][JP]){0,2}$/.test(combo)) {
        return Response.json({ error: 'invalid combo' }, { status: 400 });
      }
      try {
        const cache = caches.default;
        const cached = await cache.match(request).catch(() => null);
        if (cached) return cached;
        const artwork3x = await fetchArtwork3x(combo, env);
        const resp = new Response(artwork3x, {
          headers: {
            'content-type': 'image/png',
            'cache-control': 'public, max-age=3600',
          },
        });
        ctx.waitUntil(cache.put(request, resp.clone()).catch(() => {}));
        return resp;
      } catch (e) {
        const msg = String(e?.message || e);
        return Response.json({ error: msg }, { status: msg.includes('NOT_FOUND') ? 404 : 502 });
      }
    }
    if (url.pathname !== '/sign') return new Response('use /sign, /artwork or /bench', { status: 404 });

    try {
      const { combo, name, generatedAt } = await request.json();
      if (!combo) return new Response('combo is required', { status: 400 });
      if (!/^[EI][SN][TF][JP](-[EI][SN][TF][JP]){0,2}$/.test(combo)) {
        return Response.json({ error: 'invalid combo' }, { status: 400 });
      }
      const safeName = String(name || '').slice(0, 50);
      const assets = await fetchAssets(combo, env); // network wait does not count as CPU
      const { zip, cpu } = await buildPass(assets, combo, safeName, env, generatedAt || new Date().toISOString().slice(0, 10));
      return new Response(zip, {
        headers: {
          'content-type': 'application/vnd.apple.pkpass',
          'content-disposition': `attachment; filename="${combo}.pkpass"`,
          ...cpuHeaders(cpu),
        },
      });
    } catch (e) {
      return Response.json({ error: String(e?.message || e) }, { status: 502 });
    }
  },
};
