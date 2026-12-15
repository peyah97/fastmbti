// EN stability test: run every case in test-cases.json ROUNDS times (locale=en)
// through the worker and report per-case pass rates.
// Usage: npx wrangler dev (remote, another terminal), then npm run test:stability-en
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const casesPath = path.join(here, '../../docs/plan/report/ai-report/test-cases.json');
const outPath = path.join(here, '../../docs/plan/report/ai-report/results-en-stability.json');
const base = process.env.BASE_URL || 'http://localhost:8787';
const ROUNDS = Number(process.env.ROUNDS || 3);
const cases = JSON.parse(fs.readFileSync(casesPath, 'utf8'));

const DISCLAIMER = 'This report is just here to help you sort out where you are right now — it is not psychological or medical advice. Whatever four letters you got, what matters most is finding a pace that feels comfortable and alive for you.';
const PERSPECTIVE_MISSING = 'Step 3 is not complete yet, so present and others cannot be compared; finish it to analyze the perspective gap.';
const ADVICE_MISSING = 'At Step 3, fill in "how you think others see you" for self-comparison; no third party needs to be invited.';
const JOBFIT_CORE = 'Job, satisfaction, or job-change information is incomplete, so a specific job match cannot be made.';
const KEYS = ['title', 'migrationNarrative', 'currentTendencies', 'jobFitAnalysis', 'perspectiveGap', 'strengths', 'growthEdges', 'advice', 'disclaimer'];
const BANNED = ['you definitely will', 'as long as you want it', 'the universe will provide', 'shine bright', 'break out of your cocoon', "lately you've been feeling", 'honestly', 'no wonder you'];
const FN_CODES = /\b(Ni|Ne|Ti|Te|Fi|Fe|Si|Se)\b/;
const INPUT_KEY = /\b(jobTitle|ageRange|lifeStatus|jobSatisfaction|consideringJobChange)\b/;
const FALSE_MISSING = ['were not given', 'not given', 'cannot be determined', 'insufficient information'];
const missing = (x) => x === null || x === undefined || x === '';

function check(c, report) {
  const fails = [];
  const keys = Object.keys(report).filter((k) => k !== 'generatedAt' && k !== 'reportId' && k !== 'cached');
  if (JSON.stringify(keys) !== JSON.stringify(KEYS)) fails.push(`keys=${keys.join(',')}`);
  if (typeof report.reportId !== 'string' || !report.reportId) fails.push('reportId missing');
  if (report.disclaimer !== DISCLAIMER) fails.push('disclaimer not overwritten');
  for (const k of ['strengths', 'growthEdges', 'advice']) {
    if (!Array.isArray(report[k]) || report[k].length < 3 || report[k].length > 5) fails.push(`${k} count`);
  }
  const adv = Array.isArray(report.advice) ? report.advice : [];
  if (!(adv[0] || '').startsWith('Today:')) fails.push('advice[0] prefix');
  adv.forEach((s, i) => {
    if (i > 0 && !(s.startsWith('Mid-term:') || s === ADVICE_MISSING)) fails.push(`advice[${i}] prefix`);
  });
  const jobMissing = missing(c.jobTitle) || missing(c.jobSatisfaction) || missing(c.consideringJobChange);
  if (jobMissing && !(report.jobFitAnalysis || '').startsWith(JOBFIT_CORE)) fails.push('jobFit core');
  if (!jobMissing && (report.jobFitAnalysis || '').startsWith(JOBFIT_CORE)) fails.push('jobFit core false positive');
  if (jobMissing && ['better suited to', 'would thrive', 'thrives in', 'roles such as', 'jobs such as', 'well suited to'].some((w) => (report.jobFitAnalysis || '').toLowerCase().includes(w))) fails.push('specific-role speculation');
  if (!jobMissing && FALSE_MISSING.some((w) => (report.jobFitAnalysis || '').toLowerCase().includes(w))) fails.push('false missing jobFit claim');
  const lastSentence = (s) => (s || '').split(/[.!?]/).filter((x) => x.trim()).pop() || '';
  if (missing(c.others)) {
    if (report.perspectiveGap !== PERSPECTIVE_MISSING) fails.push('perspective missing overwrite');
    if (adv[adv.length - 1] !== ADVICE_MISSING) fails.push('advice missing overwrite');
    if (!/\byou\b/i.test(lastSentence(report.migrationNarrative))) fails.push('migration snapshot missing');
  } else {
    if ((report.perspectiveGap || '').includes(PERSPECTIVE_MISSING)) fails.push('spurious fixed sentence');
    if (!/\byou\b/i.test(lastSentence(report.perspectiveGap))) fails.push('perspective snapshot missing');
  }
  if (!missing(c.others) && c.present === c.others && (report.perspectiveGap || '').includes('invisible burden')) {
    fails.push('equal-branch burden leak');
  }
  const text = JSON.stringify(report).replaceAll(PERSPECTIVE_MISSING, '').replaceAll(ADVICE_MISSING, '');
  const lower = text.toLowerCase();
  const banned = BANNED.filter((w) => lower.includes(w));
  if (banned.length) fails.push(`banned=${banned.join(',')}`);
  if (/\b(twenties|thirties|forties|fifties|teens)\b/i.test(text)) fails.push('verbal age leak');
  if (['introverted intuition', 'extraverted intuition', 'introverted thinking', 'extraverted thinking', 'introverted feeling', 'extraverted feeling', 'introverted sensing', 'extraverted sensing'].some((t) => text.toLowerCase().includes(t))) fails.push('theory-term leak');
  const codeCount = (text.match(/\b[EI][SN][TF][JP]\b/g) || []).length;
  if (codeCount > 4) fails.push(`mbti-code overuse=${codeCount}`);
  if (FN_CODES.test(text)) fails.push('function-code leak');
  if (INPUT_KEY.test(text)) fails.push('input-key leak');
  if (/\bthe user\b/i.test(text)) fails.push('third-person leak');
  return fails;
}

const results = [];
for (let round = 1; round <= ROUNDS; round++) {
  for (const c of cases) {
    const label = `round${round} ${c.name} [en]`;
    process.stdout.write(`${label} ... `);
    try {
      const headers = { 'Content-Type': 'application/json' };
      if (process.env.AI_REPORT_DEV_KEY) {
        headers['x-ai-report-dev-key'] = process.env.AI_REPORT_DEV_KEY;
        // Unique subject per round+case: same subject+combo would return the
        // cached report instead of a fresh generation to measure.
        headers['x-ai-report-subject'] = `stability-r${round}-${c.name}`;
      }
      const res = await fetch(`${base}/v1/report/generate`, {
        method: 'POST',
        headers,
        body: JSON.stringify({ ...c, locale: 'en' }),
        signal: AbortSignal.timeout(240000),
      });
      const body = await res.json();
      if (res.status !== 200) {
        console.log(`HTTP ${res.status}`);
        results.push({ round, case: c.name, locale: 'en', http: res.status, fails: [`http-${res.status}`], body });
        continue;
      }
      const fails = check(c, body);
      console.log(fails.length ? `FAIL ${fails.join('; ')}` : 'PASS');
      results.push({ round, case: c.name, locale: 'en', http: 200, fails, report: body });
    } catch (e) {
      console.log('EXCEPTION', e?.message || e);
      results.push({ round, case: c.name, locale: 'en', error: String(e?.message || e), fails: ['exception'] });
    }
  }
}

const byCase = {};
const byFailType = {};
let pass = 0;
for (const r of results) {
  byCase[r.case] ??= { runs: 0, passes: 0 };
  byCase[r.case].runs++;
  if (r.http === 200 && (!r.fails || r.fails.length === 0)) { byCase[r.case].passes++; pass++; }
  for (const f of r.fails || []) {
    const type = f.split('=')[0].replace(/\[\d+\]/, '[n]');
    byFailType[type] = (byFailType[type] || 0) + 1;
  }
}
const summary = {
  rounds: ROUNDS,
  total: results.length,
  pass,
  passRate: results.length ? pass / results.length : 0,
  byCase,
  byFailType,
};
fs.writeFileSync(outPath, JSON.stringify({ base, generatedAt: new Date().toISOString(), summary, results }, null, 2));
console.log('summary', JSON.stringify(summary, null, 1));
console.log('wrote', outPath);
