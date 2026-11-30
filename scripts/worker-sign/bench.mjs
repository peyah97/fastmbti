// Local CPU benchmark for the Worker signer. Uses throwaway self-signed certs,
// so the resulting .pkpass is for timing only (Wallet will reject it).
// Run: node bench.mjs

import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import worker from './src/index.js';

const dir = mkdtempSync(path.join(tmpdir(), 'fastmbti-worker-bench-'));
const run = (args) => execFileSync('openssl', args, { cwd: dir, stdio: 'ignore' });
run(['req', '-x509', '-newkey', 'rsa:2048', '-keyout', 'signer.key.pem', '-out', 'signer.cert.pem', '-days', '1', '-nodes', '-subj', '/CN=Bench Signer']);
run(['pkcs8', '-topk8', '-nocrypt', '-in', 'signer.key.pem', '-out', 'signer.key8.pem']);
run(['req', '-x509', '-newkey', 'rsa:2048', '-keyout', 'wwdr.key.pem', '-out', 'wwdr.cert.pem', '-days', '1', '-nodes', '-subj', '/CN=Bench WWDR']);

const env = {
  SIGNER_CERT_PEM: readFileSync(path.join(dir, 'signer.cert.pem'), 'utf8'),
  SIGNER_KEY_PKCS8_PEM: readFileSync(path.join(dir, 'signer.key8.pem'), 'utf8'),
  WWDR_PEM: readFileSync(path.join(dir, 'wwdr.cert.pem'), 'utf8'),
  APP_STORE_URL: 'https://apps.apple.com/app/id6838271103',
};

const samples = [];
for (let i = 0; i < 6; i++) {
  const res = await worker.fetch(new Request('http://localhost/bench'), env);
  const ms = Number(res.headers.get('X-CPU-Ms'));
  samples.push(ms);
  console.log(`run ${i + 1}: ${ms.toFixed(2)} ms  (${res.headers.get('X-CPU-Breakdown')})`);
  await res.arrayBuffer();
}
const warm = samples.slice(1);
console.log(`cold: ${samples[0].toFixed(2)} ms | warm avg: ${(warm.reduce((a, b) => a + b, 0) / warm.length).toFixed(2)} ms | free limit: 10 ms`);
