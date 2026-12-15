// Bilingual regression: POST each case in test-cases.json to the local worker
// twice (zh-Hant, en) and assert postprocess guarantees per locale.
// Usage: npx wrangler dev (remote, another terminal), then npm run test:regression.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const casesPath = path.join(here, '../../docs/plan/report/ai-report/test-cases.json');
const outPath = path.join(here, '../../docs/plan/report/ai-report/results-worker-v1.json');
const base = process.env.BASE_URL || 'http://localhost:8787';
const cases = JSON.parse(fs.readFileSync(casesPath, 'utf8'));

const LOCALES = {
  'zh-Hant': {
    disclaimer: '這份報告只是陪你梳理現在的狀態，不是心理或醫療建議；不管結果是哪四個字母，能讓你活得自在、有熱情的步調才最重要。',
    perspectiveMissing: '未完成第 3 步，目前無法比對 present 與 others；完成後可分析視角落差。',
    adviceMissing: '完成第 3 步時，可填寫「你認為別人眼中的你」，用於自我對照，不必邀請第三方。',
    jobfitCore: '職位、滿意度或轉職考量未完整提供，無法做特定職務匹配。',
    todayPrefix: '今天：',
    midPrefix: '中期：',
    banned: ['你一定會', '只要你願意', '宇宙會安排', '發光發熱', '破繭而出', '你最近是不是覺得', '老實說', '這也難怪你會'],
    inputKeyRe: /\b(past|present|others|jobTitle|ageRange|lifeStatus|interests|jobSatisfaction|consideringJobChange)\b/,
    sentenceSplit: /[。！？]/,
    snapshotWord: (s) => s.includes('你'),
  },
  en: {
    disclaimer: 'This report is just here to help you sort out where you are right now — it is not psychological or medical advice. Whatever four letters you got, what matters most is finding a pace that feels comfortable and alive for you.',
    perspectiveMissing: 'Step 3 is not complete yet, so present and others cannot be compared; finish it to analyze the perspective gap.',
    adviceMissing: 'At Step 3, fill in "how you think others see you" for self-comparison; no third party needs to be invited.',
    jobfitCore: 'Job, satisfaction, or job-change information is incomplete, so a specific job match cannot be made.',
    todayPrefix: 'Today:',
    midPrefix: 'Mid-term:',
    banned: ['you definitely will', 'as long as you want it', 'the universe will provide', 'shine bright', 'break out of your cocoon', "lately you've been feeling", 'honestly', 'no wonder you'],
    inputKeyRe: /\b(jobTitle|ageRange|lifeStatus|jobSatisfaction|consideringJobChange)\b/,
    sentenceSplit: /[.!?]/,
    snapshotWord: (s) => /\byou\b/i.test(s),
  },
};
const KEYS = ['title', 'migrationNarrative', 'currentTendencies', 'jobFitAnalysis', 'perspectiveGap', 'strengths', 'growthEdges', 'advice', 'disclaimer'];
const FN_CODES = /\b(Ni|Ne|Ti|Te|Fi|Fe|Si|Se)\b/;
const missing = (x) => x === null || x === undefined || x === '';

function check(c, report, L) {
  const fails = [];
  const keys = Object.keys(report).filter((k) => k !== 'generatedAt' && k !== 'reportId' && k !== 'cached');
  if (JSON.stringify(keys) !== JSON.stringify(KEYS)) fails.push(`keys=${keys.join(',')}`);
  if (typeof report.reportId !== 'string' || !report.reportId) fails.push('reportId missing');
  if (report.disclaimer !== L.disclaimer) fails.push('disclaimer not overwritten');
  for (const k of ['strengths', 'growthEdges', 'advice']) {
    if (!Array.isArray(report[k]) || report[k].length < 3 || report[k].length > 5) fails.push(`${k} count`);
  }
  const adv = Array.isArray(report.advice) ? report.advice : [];
  if (!(adv[0] || '').startsWith(L.todayPrefix)) fails.push('advice[0] prefix');
  adv.forEach((s, i) => {
    if (i > 0 && !(s.startsWith(L.midPrefix) || s === L.adviceMissing)) fails.push(`advice[${i}] prefix`);
  });
  const jobMissing = missing(c.jobTitle) || missing(c.jobSatisfaction) || missing(c.consideringJobChange);
  if (jobMissing && !(report.jobFitAnalysis || '').startsWith(L.jobfitCore)) fails.push('jobFit core');
  if (!jobMissing && (report.jobFitAnalysis || '').startsWith(L.jobfitCore)) fails.push('jobFit core false positive');
  if (jobMissing) {
    const rolePhrases = L === LOCALES.en
      ? ['better suited to', 'would thrive', 'thrives in', 'roles such as', 'jobs such as', 'well suited to']
      : ['更適合', '適合從事', '可以考慮從事', '建議從事', '理想職位', '熱門職位'];
    const jf = (report.jobFitAnalysis || '').toLowerCase();
    if (rolePhrases.some((w) => jf.includes(w))) fails.push('specific-role speculation');
  }
  const lastSentence = (s) => (s || '').split(L.sentenceSplit).filter((x) => x.trim()).pop() || '';
  if (missing(c.others)) {
    if (report.perspectiveGap !== L.perspectiveMissing) fails.push('perspective missing overwrite');
    if (adv[adv.length - 1] !== L.adviceMissing) fails.push('advice missing overwrite');
    if (!L.snapshotWord(lastSentence(report.migrationNarrative))) fails.push('migration snapshot missing');
  } else if (!L.snapshotWord(lastSentence(report.perspectiveGap))) {
    fails.push('perspective snapshot missing');
  }
  if (!missing(c.others) && (report.perspectiveGap || '').includes(L.perspectiveMissing)) fails.push('spurious fixed sentence in perspectiveGap');
  const rawText = JSON.stringify(report);
  if (L === LOCALES.en && /\bthe user\b/i.test(rawText)) fails.push('third-person leak');
  const falseMissing = L === LOCALES.en
    ? ['were not given', 'not given', 'cannot be determined', 'insufficient information']
    : ['未提供職位', '無法判斷'];
  if (!jobMissing && falseMissing.some((w) => rawText.includes(w))) fails.push('false missing jobFit claim');
  if (!missing(c.others) && c.present === c.others) {
    const burden = L === LOCALES.en ? ['invisible burden'] : ['隱形負擔'];
    if (burden.some((w) => (report.perspectiveGap || '').includes(w))) fails.push('equal-branch burden leak');
  }
  const text = JSON.stringify(report).replaceAll(L.perspectiveMissing, '').replaceAll(L.adviceMissing, '');
  const lower = text.toLowerCase();
  const banned = L.banned.filter((w) => lower.includes(w.toLowerCase()));
  if (banned.length) fails.push(`banned=${banned.join(',')}`);
  const verbalAge = L === LOCALES.en
    ? /\b(twenties|thirties|forties|fifties|teens)\b/i.test(rawText)
    : /(二十|三十|四十|五十|六十|七十|八十|九十)多歲|(?:二十|三十|四十|五十)歲上下|弱冠|而立之年|不惑之年/.test(rawText);
  if (verbalAge) fails.push('verbal age leak');
  const theoryTerms = L === LOCALES.en
    ? ['introverted intuition', 'extraverted intuition', 'introverted thinking', 'extraverted thinking', 'introverted feeling', 'extraverted feeling', 'introverted sensing', 'extraverted sensing']
    : ['內傾直覺', '外傾直覺', '內傾思考', '外傾思考', '內傾情感', '外傾情感', '內傾感受', '外傾感受'];
  if (theoryTerms.some((t) => text.toLowerCase().includes(t))) fails.push('theory-term leak');
  if (!missing(c.others)) {
    const markers = L === LOCALES.en
      ? ['others', 'colleagues', 'peers', 'team', 'people around', 'perceived by', 'seen as']
      : ['別人', '同事', '旁人', '身邊', '大家', '他人', '團隊', '眼中'];
    const per = report.perspectiveGap || '';
    if (!markers.some((m) => (L === LOCALES.en ? per.toLowerCase().includes(m) : per.includes(m)))) fails.push('perspective others-view missing');
  }
  const codeCount = (text.match(/\b[EI][SN][TF][JP]\b/g) || []).length;
  if (codeCount > 4) fails.push(`mbti-code overuse=${codeCount}`);
  if (FN_CODES.test(text)) fails.push('function-code leak');
  if (L.inputKeyRe.test(text)) fails.push('input-key leak');
  return fails;
}

const results = [];
let allPass = true;
for (const localeKey of Object.keys(LOCALES)) {
  const L = LOCALES[localeKey];
  for (const c of cases) {
    const label = `${c.name} [${localeKey}]`;
    process.stdout.write(`${label} ... `);
    try {
      const headers = { 'Content-Type': 'application/json' };
      if (process.env.AI_REPORT_DEV_KEY) {
        headers['x-ai-report-dev-key'] = process.env.AI_REPORT_DEV_KEY;
        // Unique subject per case+locale: each generation counts against the
        // per-subject quota, and a repeated subject would return the cache.
        headers['x-ai-report-subject'] = `regression-${c.name}-${localeKey}`;
      }
      const res = await fetch(`${base}/v1/report/generate`, {
        method: 'POST',
        headers,
        body: JSON.stringify({ ...c, locale: localeKey }),
        signal: AbortSignal.timeout(240000),
      });
      const body = await res.json();
      if (res.status !== 200) {
        console.log(`HTTP ${res.status}`);
        results.push({ case: c.name, locale: localeKey, http: res.status, body });
        allPass = false;
        continue;
      }
      const fails = check(c, body, L);
      console.log(fails.length ? `FAIL ${fails.join('; ')}` : 'PASS');
      if (fails.length) allPass = false;
      results.push({ case: c.name, locale: localeKey, http: 200, fails, report: body });
    } catch (e) {
      console.log('EXCEPTION', e?.message || e);
      results.push({ case: c.name, locale: localeKey, error: String(e?.message || e) });
      allPass = false;
    }
  }
}
fs.writeFileSync(outPath, JSON.stringify({ base, generatedAt: new Date().toISOString(), allPass, results }, null, 2));
console.log('wrote', outPath, 'allPass=', allPass);
process.exit(allPass ? 0 : 1);
