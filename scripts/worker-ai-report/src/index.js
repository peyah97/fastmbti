// Cloudflare Worker: MBTI AI report.
// Scope: AI binding (zh-Hant + en prompt routing) + deterministic postprocess
// + App Store Server API IAP verification (fail-closed) + KV quota/cache
// (see docs/plan/report/report.md §11.4, §11.8).
// Local dev / tests may bypass IAP only via the AI_REPORT_DEV_KEY header;
// that secret must never be set in production.

import systemPromptZh from './system-prompt.txt';
import systemPromptEn from './system-prompt.en.txt';
import { DISCLAIMER as DISCLAIMER_ZH } from './disclaimer.js';
import { DISCLAIMER as DISCLAIMER_EN } from './disclaimer.en.js';

const MODEL = '@cf/zai-org/glm-4.7-flash';
const MODEL_TIMEOUT_MS = 30000; // per report.md §11.5

function withTimeout(promise, ms) {
  let timer;
  const timeout = new Promise((_, reject) => {
    timer = setTimeout(() => reject(new Error(`model timeout after ${ms}ms`)), ms);
  });
  return Promise.race([promise, timeout]).finally(() => clearTimeout(timer));
}
const KEYS = ['title', 'migrationNarrative', 'currentTendencies', 'jobFitAnalysis', 'perspectiveGap', 'strengths', 'growthEdges', 'advice', 'disclaimer'];
const SCHEMA = {
  title: 'string',
  migrationNarrative: 'string',
  currentTendencies: 'string',
  jobFitAnalysis: 'string',
  perspectiveGap: 'string',
  strengths: ['string'],
  growthEdges: ['string'],
  advice: ['string'],
  disclaimer: 'string',
};
const AGE_CODES = new Set(['under-18', '18-24', '25-34', '35-44', '45-54', '55+']);
const MBTI_RE = /^[EI][SN][TF][JP]$/;
const FN_CODE = /\b(Ni|Ne|Ti|Te|Fi|Fe|Si|Se)\b/;

const isMissing = (x) => x === null || x === undefined || x === '';
const normalizeAgeRange = (v) => String(v).trim().replace(/[–—~～]/g, '-').replace(/\s+/g, '');

const LOCALES = {
  'zh-Hant': {
    promptVersion: 'prompt-v1.2',
    system: systemPromptZh,
    disclaimer: DISCLAIMER_ZH,
    perspectiveMissing: '未完成第 3 步，目前無法比對 present 與 others；完成後可分析視角落差。',
    adviceMissing: '完成第 3 步時，可填寫「你認為別人眼中的你」，用於自我對照，不必邀請第三方。',
    jobfitCore: '職位、滿意度或轉職考量未完整提供，無法做特定職務匹配。',
    todayPrefix: '今天：',
    midPrefix: '中期：',
    prefixStrip: /^(今天|中期)[:：]\s*/,
    banned: ['你一定會', '只要你願意', '宇宙會安排', '發光發熱', '破繭而出', '你最近是不是覺得', '老實說', '這也難怪你會'],
    theoryTerms: ['內傾直覺', '外傾直覺', '內傾思考', '外傾思考', '內傾情感', '外傾情感', '內傾感受', '外傾感受'],
    othersMarkers: ['別人', '同事', '旁人', '身邊', '大家', '他人', '團隊', '眼中'],
    scrub: {
      Ni: '內在直覺', Ne: '外在直覺', Ti: '內在邏輯', Te: '外在邏輯',
      Fi: '內在價值', Fe: '外在情感', Si: '內在感受', Se: '外在感受',
      past: '過去', present: '現在', others: '他人眼中的自己',
      jobTitle: '職位', ageRange: '年齡範圍', lifeStatus: '生活狀態',
      interests: '興趣', jobSatisfaction: '工作滿意度', consideringJobChange: '是否考慮轉職',
    },
    scrubRe: /\b(Ni|Ne|Ti|Te|Fi|Fe|Si|Se|past|present|others|jobTitle|ageRange|lifeStatus|interests|jobSatisfaction|consideringJobChange)\b/g,
    inputKeyTest: /\b(past|present|others|jobTitle|ageRange|lifeStatus|interests|jobSatisfaction|consideringJobChange)\b/,
    ageRe: /(?<![0-9\-–—~～至])\d{1,3}\s*歲(?![\-–—~～])|(?<!至)(?:十|二十|三十|四十|五十|六十|七十|八十|九十)(?:一|二|三|四|五|六|七|八|九)?歲/,
    sentenceSplit: /[。！？]/,
    closingPunct: ['。', '！', '？'],
    hasSnapshotWord: (s) => s.includes('你'),
    snapshotMig: (present) => `你目前正帶著 ${present} 的傾向，仍在邊走邊調整的摸索期。`,
    snapshotPer: () => '你願意帶著這樣的自己，慢慢理清下一步。',
    transition: (input) => {
      if (!isMissing(input.interests)) return `可先從 ${input.past} 到 ${input.present} 的變化，以及「${input.interests}」目前在日常節奏中的位置，觀察高耗能與回血情境。`;
      if (!isMissing(input.lifeStatus)) return `可先從 ${input.past} 到 ${input.present} 的變化與目前的生活節奏，觀察高耗能與回血情境。`;
      return `可先從 ${input.past} 到 ${input.present} 的變化與目前傾向，觀察日常節奏與能量變化。`;
    },
    fallbackNotProvided: '未提供',
    fallbackNotComplete: '未完成',
    sendLabel: '請生成 JSON，欄位如下：',
    busyError: '伺服器繁忙，明天再試',
    unauthorized: 'IAP 驗證失敗',
  },
  en: {
    promptVersion: 'prompt-v1.2-en',
    system: systemPromptEn,
    disclaimer: DISCLAIMER_EN,
    perspectiveMissing: 'Step 3 is not complete yet, so present and others cannot be compared; finish it to analyze the perspective gap.',
    adviceMissing: 'At Step 3, fill in "how you think others see you" for self-comparison; no third party needs to be invited.',
    jobfitCore: 'Job, satisfaction, or job-change information is incomplete, so a specific job match cannot be made.',
    todayPrefix: 'Today:',
    midPrefix: 'Mid-term:',
    prefixStrip: /^(Today|Mid-term)[:：]\s*/i,
    banned: ['you definitely will', 'as long as you want it', 'the universe will provide', 'shine bright', 'break out of your cocoon', "lately you've been feeling", 'honestly', 'no wonder you'],
    theoryTerms: ['introverted intuition', 'extraverted intuition', 'introverted thinking', 'extraverted thinking', 'introverted feeling', 'extraverted feeling', 'introverted sensing', 'extraverted sensing'],
    othersMarkers: ['others', 'colleagues', 'peers', 'team', 'people around', 'perceived by', 'seen as'],
    scrub: {
      Ni: 'inner pattern sense', Ne: 'outer idea flow', Ti: 'inner logic', Te: 'outer logic',
      Fi: 'inner values', Fe: 'outer feelings', Si: 'inner sensation', Se: 'outer sensation',
      jobTitle: 'job', ageRange: 'age range', lifeStatus: 'life situation',
      jobSatisfaction: 'job satisfaction', consideringJobChange: 'considering a job change',
    },
    scrubRe: /\b(Ni|Ne|Ti|Te|Fi|Fe|Si|Se|jobTitle|ageRange|lifeStatus|jobSatisfaction|consideringJobChange)\b/g,
    inputKeyTest: /\b(jobTitle|ageRange|lifeStatus|jobSatisfaction|consideringJobChange)\b/,
    ageRe: /(?<![0-9\-–—~～])\d{1,3}\s*(?:years old|yo)\b/i,
    sentenceSplit: /[.!?]/,
    closingPunct: ['.', '!', '?'],
    hasSnapshotWord: (s) => /\byou\b/i.test(s),
    snapshotMig: (present) => `You are currently carrying the ${present} tendency, still finding your way one step at a time.`,
    snapshotPer: () => 'You are willing to carry yourself as you are and slowly sort out the next step.',
    transition: (input) => {
      if (!isMissing(input.interests)) return `Start from the shift from ${input.past} to ${input.present} and where "${input.interests}" currently sits in your daily rhythm, and notice draining versus recharging situations.`;
      if (!isMissing(input.lifeStatus)) return `Start from the shift from ${input.past} to ${input.present} and your current life situation, and notice draining versus recharging situations.`;
      return `Start from the shift from ${input.past} to ${input.present} and your current tendencies, and notice daily rhythm and energy changes.`;
    },
    fallbackNotProvided: 'not provided',
    fallbackNotComplete: 'not complete',
    sendLabel: 'Generate JSON with the following fields:',
    busyError: 'Server busy, please try again tomorrow',
    unauthorized: 'IAP verification failed',
  },
};

function resolveLocale(raw) {
  if (isMissing(raw)) return 'zh-Hant';
  const v = String(raw).trim().replace(/_/g, '-').toLowerCase();
  if (v.startsWith('zh')) return 'zh-Hant';
  if (v.startsWith('en')) return 'en';
  return null;
}

function buildUser(input, L) {
  const v = (x, fallback) => (isMissing(x) ? fallback : String(x));
  return [
    `past=${v(input.past, L.fallbackNotProvided)}`,
    `present=${v(input.present, L.fallbackNotProvided)}`,
    `others=${v(input.others, L.fallbackNotComplete)}`,
    `jobTitle=${v(input.jobTitle, L.fallbackNotProvided)}`,
    `ageRange=${v(input.ageRange, L.fallbackNotProvided)}`,
    `lifeStatus=${v(input.lifeStatus, L.fallbackNotProvided)}`,
    `interests=${v(input.interests, L.fallbackNotProvided)}`,
    `jobSatisfaction=${v(input.jobSatisfaction, L.fallbackNotProvided)}`,
    `consideringJobChange=${v(input.consideringJobChange, L.fallbackNotProvided)}`,
    '',
    L.sendLabel,
    JSON.stringify(SCHEMA, null, 2),
  ].join('\n');
}

// Extract the first complete JSON object, tolerating code fences and trailing junk.
function extractJson(text) {
  let start = -1;
  let depth = 0;
  let inString = false;
  let escaped = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (start === -1) {
      if (ch === '{') { start = i; depth = 1; }
      continue;
    }
    if (inString) {
      if (escaped) escaped = false;
      else if (ch === '\\') escaped = true;
      else if (ch === '"') inString = false;
      continue;
    }
    if (ch === '"') inString = true;
    else if (ch === '{') depth++;
    else if (ch === '}') {
      depth--;
      if (depth === 0) return text.slice(start, i + 1);
    }
  }
  throw new Error('no complete JSON object found');
}

function postprocess(parsed, input, localeKey) {
  const L = LOCALES[localeKey];
  if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) throw new Error('parsed is not an object');
  const keys = Object.keys(parsed);
  if (keys.length !== KEYS.length || !KEYS.every((k) => k in parsed)) {
    throw new Error(`schema keys mismatch: ${keys.join(',')}`);
  }
  for (const k of ['title', 'migrationNarrative', 'currentTendencies', 'jobFitAnalysis', 'perspectiveGap', 'disclaimer']) {
    if (typeof parsed[k] !== 'string') throw new Error(`${k} is not a string`);
  }
  for (const k of ['strengths', 'growthEdges', 'advice']) {
    if (!Array.isArray(parsed[k]) || parsed[k].some((s) => typeof s !== 'string')) throw new Error(`${k} is not string[]`);
    if (parsed[k].length < 3 || parsed[k].length > 5) throw new Error(`${k} length out of range: ${parsed[k].length}`);
  }

  const jobMissing = isMissing(input.jobTitle) || isMissing(input.jobSatisfaction) || isMissing(input.consideringJobChange);
  if (jobMissing && !parsed.jobFitAnalysis.startsWith(L.jobfitCore)) {
    parsed.jobFitAnalysis = `${L.jobfitCore}${L.transition(input)}`;
  }
  if (!jobMissing && parsed.jobFitAnalysis.startsWith(L.jobfitCore)) {
    const stripped = parsed.jobFitAnalysis.slice(L.jobfitCore.length).trim();
    if (!stripped) throw new Error('jobFitAnalysis empty after core strip');
    parsed.jobFitAnalysis = stripped;
  }

  const othersMissing = isMissing(input.others);
  if (othersMissing) {
    parsed.perspectiveGap = L.perspectiveMissing;
    parsed.advice[parsed.advice.length - 1] = L.adviceMissing;
  } else {
    // Strip a spuriously appended missing-fixed sentence (observed in zh/en outputs).
    const variants = localeKey === 'en'
      ? [L.perspectiveMissing]
      : [L.perspectiveMissing, '未完成第 3 步，目前無法比對 現在 與 他人眼中的自己；完成後可分析視角落差。'];
    for (const v of variants) parsed.perspectiveGap = parsed.perspectiveGap.split(v).join('');
    parsed.perspectiveGap = parsed.perspectiveGap.replace(/ {2,}/g, ' ').replace(/ ([.!?])/g, '$1').trim();
    if (!parsed.perspectiveGap) throw new Error('perspectiveGap empty after fixed-sentence strip');
  }

  parsed.advice = parsed.advice.map((item, idx) => {
    if (othersMissing && idx === parsed.advice.length - 1) return item;
    const stripped = item.replace(L.prefixStrip, '');
    return idx === 0 ? `${L.todayPrefix}${stripped}` : `${L.midPrefix}${stripped}`;
  });

  parsed.disclaimer = L.disclaimer;

  const lastSentence = (s) => s.split(L.sentenceSplit).filter((x) => x.trim()).pop() || '';
  const ensureClosing = (s, sentence) => {
    if (L.hasSnapshotWord(lastSentence(s))) return s;
    const t = s.trim();
    const base = L.closingPunct.some((p) => t.endsWith(p)) ? t : `${t}${L.closingPunct[0]}`;
    return `${base}${localeKey === 'en' ? ' ' : ''}${sentence}`;
  };
  if (othersMissing) {
    parsed.migrationNarrative = ensureClosing(parsed.migrationNarrative, L.snapshotMig(input.present));
  } else {
    parsed.perspectiveGap = ensureClosing(parsed.perspectiveGap, L.snapshotPer());
  }

  // pre-scrub checks: spelled-out theory terms anywhere; perspectiveGap must mention others' view.
  const preScanText = KEYS.map((k) => (Array.isArray(parsed[k]) ? parsed[k].join('\n') : parsed[k])).join('\n');
  const preLower = localeKey === 'en' ? preScanText.toLowerCase() : preScanText;
  const theoryHit = L.theoryTerms.find((t) => preLower.includes(t.toLowerCase()));
  if (theoryHit) throw new Error(`theory-term leak: ${theoryHit}`);
  if (!othersMissing) {
    const per = parsed.perspectiveGap;
    const hasMarker = L.othersMarkers.some((m) => (localeKey === 'en' ? per.toLowerCase().includes(m) : per.includes(m)));
    if (!hasMarker) throw new Error('perspective others-view missing');
  }

  const ageCode = isMissing(input.ageRange) ? null : normalizeAgeRange(input.ageRange);
  const scrubVerbalAge = (s) => {
    if (localeKey === 'en') {
      return s
        .replace(/\bin\s+(?:your|his|her)\s+(?:late|early|mid[-\s]?)?(twenties|thirties|forties|fifties|teens)\b/gi, ageCode ? `in your ${ageCode} age range` : 'in your current life stage')
        .replace(/\b(?:late|early|mid[-\s]?)?\s*(twenties|thirties|forties|fifties|teens)\b/gi, ageCode ? `${ageCode} age range` : 'current life stage');
    }
    const repl = ageCode ? `${ageCode}歲` : '該年齡區間';
    return s.replace(/(二十|三十|四十|五十|六十|七十|八十|九十)多歲|(?:二十|三十|四十|五十)歲上下|弱冠|而立之年|不惑之年/g, repl);
  };
  const scrubText = (s) => scrubVerbalAge(s.replace(L.scrubRe, (m) => L.scrub[m]));
  for (const k of KEYS) {
    if (othersMissing && k === 'perspectiveGap') continue;
    const val = parsed[k];
    if (Array.isArray(val)) {
      parsed[k] = val.map((s, i) => (othersMissing && k === 'advice' && i === val.length - 1 ? s : scrubText(s)));
    } else {
      parsed[k] = scrubText(val);
    }
  }

  const scanParts = [];
  for (const k of KEYS) {
    if (othersMissing && k === 'perspectiveGap') continue;
    const val = parsed[k];
    if (Array.isArray(val)) {
      val.forEach((s, i) => {
        if (othersMissing && k === 'advice' && i === val.length - 1) return;
        scanParts.push(s);
      });
    } else {
      scanParts.push(val);
    }
  }
  const scanText = scanParts.join('\n');
  const scanLower = localeKey === 'en' ? scanText.toLowerCase() : scanText;
  for (const w of L.banned) if (scanLower.includes(w.toLowerCase())) throw new Error(`banned word leak: ${w}`);
  const fn = scanText.match(FN_CODE);
  if (fn) throw new Error(`function-code leak: ${fn[0]}`);
  const ik = scanText.match(L.inputKeyTest);
  if (ik) throw new Error(`input-key leak: ${ik[0]}`);
  const age = scanText.match(L.ageRe);
  if (age) throw new Error(`age assertion leak: ${age[0]}`);
  const codeCount = (scanText.match(/\b[EI][SN][TF][JP]\b/g) || []).length;
  if (codeCount > 4) throw new Error(`mbti-code overuse: ${codeCount} mentions`);
  const verbalAge = localeKey === 'en'
    ? scanText.match(/\b(twenties|thirties|forties|fifties|teens)\b/i)
    : scanText.match(/(二十|三十|四十|五十|六十|七十|八十|九十)多歲|(?:二十|三十|四十|五十)歲上下|弱冠|而立之年|不惑之年/);
  if (verbalAge) throw new Error(`age assertion leak: ${verbalAge[0]}`);
  if (localeKey === 'en' && /\bthe user\b/i.test(scanText)) throw new Error('third-person leak: the user');
  if (!jobMissing) {
    const falseMissing = localeKey === 'en'
      ? ['were not given', 'not given', 'cannot be determined', 'insufficient information', 'precise fit analysis is not possible', 'not possible to analyze']
      : ['未提供職位', '無法判斷', '資訊不足，無法'];
    const hit = falseMissing.find((w) => scanLower.includes(w));
    if (hit) throw new Error(`false missing jobFit claim: ${hit}`);
  }
  if (jobMissing) {
    const specificRole = localeKey === 'en'
      ? ['better suited to', 'would thrive', 'thrives in', 'roles such as', 'jobs such as', 'pursue a role', 'target roles', 'well suited to']
      : ['更適合', '適合從事', '可以考慮從事', '建議從事', '理想職位', '熱門職位'];
    const roleHit = specificRole.find((w) => (localeKey === 'en' ? scanLower.includes(w) : scanText.includes(w)));
    if (roleHit) throw new Error(`specific-role speculation leak: ${roleHit}`);
  }
  if (!othersMissing && String(input.present) === String(input.others)) {
    const burden = localeKey === 'en' ? ['invisible burden'] : ['隱形負擔'];
    if (burden.some((w) => parsed.perspectiveGap.includes(w))) throw new Error('equal-branch burden leak');
  }
  return parsed;
}

function correctiveHint(errorMessage, localeKey) {
  const m = String(errorMessage || '');
  if (localeKey === 'en') {
    if (m.includes('migrationNarrative missing')) return 'The last sentence of migrationNarrative must contain "you" and close with a second-person snapshot sentence.';
    if (m.includes('perspectiveGap missing')) return 'The last sentence of perspectiveGap must contain "you" and close with a second-person snapshot sentence.';
    if (m.includes('age assertion')) return `Never write "${m.split(': ').pop()}"; mention age only by quoting the exact selected range digits once (e.g. 25-34), or omit age entirely.`;
    if (m.includes('third-person')) return 'Address the user as "you" throughout; never write "the user".';
    if (m.includes('theory-term')) return 'Do not name cognitive functions or theory terms; describe concrete daily behavior instead.';
    if (m.includes('others-view')) return 'perspectiveGap must describe how others or colleagues see you in a daily scene, not a past-vs-present inner tug-of-war.';
    if (m.includes('false missing')) return 'All job fields were provided; write the career-fit analysis directly and never claim information is missing.';
    if (m.includes('equal-branch')) return 'present equals others: write only perceived consistency and privacy room; do not write any gap or invisible-burden scene.';
    if (m.includes('specific-role')) return 'Job information is incomplete: discuss preference dimensions only (structure, people contact, pacing); never name or recommend specific occupations.';
    if (m.includes('mbti-code')) return 'Four-letter codes may appear at most 4 times in total including the title; elsewhere write "your former self / your current self / how others see you" or describe behavior.';
    if (m.includes('leak')) return 'No value may contain function codes, camelCase field names, or banned phrases; write in English only.';
    if (m.includes('schema keys')) return 'Output exactly the 9 specified fields, no more, no fewer.';
    if (m.includes('length out of range')) return 'strengths, growthEdges, and advice must each have 3 to 5 items.';
    return 'Fix the format and rewrite.';
  }
  if (m.includes('migrationNarrative missing')) return 'migrationNarrative 最後一句必須含「你」，用一句第二人稱現況縮影收尾。';
  if (m.includes('perspectiveGap missing')) return 'perspectiveGap 最後一句必須含「你」，用一句第二人稱現況縮影收尾。';
  if (m.includes('age assertion')) return `不可寫「${m.split(': ').pop()}」；年齡只能原樣引用所選區間數字一次（如 25-34），或完全不提。`;
  if (m.includes('false missing')) return '職涯三欄位皆已提供，直接寫職涯匹配分析，不可宣稱資訊不足。';
  if (m.includes('theory-term')) return '不要寫出認知功能或理論術語全稱，改寫成具體的日常行為與場景。';
  if (m.includes('others-view')) return 'perspectiveGap 必須寫同事/旁人如何看你與期待你的日常場景，不要寫成過去 vs 現在的自我拉扯。';
  if (m.includes('equal-branch')) return 'present 與 others 完全相同：只寫自認一致的坦然與保留空間，不要寫落差或隱形負擔場景。';
  if (m.includes('specific-role')) return '職涯資訊不完整：只能談偏好維度（結構、人群接觸、步調），不可點名或推薦具體職位。';
  if (m.includes('mbti-code')) return '四字母代碼全篇（含標題）最多 4 次，其餘改用「以前的你／現在的你／別人眼中的你」或行為描述。';
  if (m.includes('leak')) return '所有 value 不可出現功能代碼、輸入鍵名與雞湯禁止詞彙，只用 zh-Hant 敘述。';
  if (m.includes('schema keys')) return '只輸出 9 個指定欄位，不可增減欄位。';
  if (m.includes('length out of range')) return 'strengths、growthEdges、advice 每個必須 3 到 5 條。';
  return '請修正格式後重寫。';
}

async function callModel(input, attempt, env, hint, localeKey) {
  const L = LOCALES[localeKey];
  const base = buildUser(input, L);
  const userContent = attempt === 0
    ? base
    : localeKey === 'en'
      ? `${base}\nNote: the previous output failed validation. ${correctiveHint(hint, localeKey)} Please rewrite it correctly, still outputting JSON only.`
      : `${base}\n注意：上次輸出未通過驗證。${correctiveHint(hint, localeKey)}請修正後重寫，仍只輸出 JSON。`;
  const result = await env.AI.run(MODEL, {
    messages: [
      { role: 'system', content: L.system },
      { role: 'user', content: userContent },
    ],
    temperature: attempt === 0 ? 0.7 : 0.3,
    max_tokens: 6000,
    chat_template_kwargs: { enable_thinking: false },
  });
  console.log('usage', JSON.stringify(result?.usage ?? null));
  const msg = result?.choices?.[0]?.message;
  const content = typeof msg?.content === 'string' ? msg.content : (typeof result?.response === 'string' ? result.response : '');
  if (!content) throw new Error('empty model content');
  return content;
}

// --- IAP verification (App Store Server API) + KV quota/cache (§11.4) ---
const DAY_LIMIT = 3;
const MONTH_LIMIT = 20;
const DAY_TTL = 2 * 24 * 3600;
const MONTH_TTL = 62 * 24 * 3600;

function b64url(bytes) {
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}
function b64urlJson(obj) {
  return b64url(new TextEncoder().encode(JSON.stringify(obj)));
}
function decodeJwtPayload(jwt) {
  const part = String(jwt).split('.')[1];
  const b64 = part.replace(/-/g, '+').replace(/_/g, '/') + '='.repeat((4 - (part.length % 4)) % 4);
  return JSON.parse(atob(b64));
}

async function signAppleJwt(env) {
  const header = b64urlJson({ alg: 'ES256', kid: env.APPLE_KEY_ID, typ: 'JWT' });
  const now = Math.floor(Date.now() / 1000);
  const payload = b64urlJson({ iss: env.APPLE_ISSUER_ID, iat: now, exp: now + 300, aud: 'appstoreconnect-v1', bid: env.APPLE_BUNDLE_ID });
  const input = `${header}.${payload}`;
  const pem = String(env.APPLE_PRIVATE_KEY).replace(/\\n/g, '\n');
  const der = Uint8Array.from(
    atob(pem.replace(/-----BEGIN PRIVATE KEY-----/, '').replace(/-----END PRIVATE KEY-----/, '').replace(/\s+/g, '')),
    (c) => c.charCodeAt(0),
  );
  const key = await crypto.subtle.importKey('pkcs8', der, { name: 'ECDSA', namedCurve: 'P-256' }, false, ['sign']);
  const sig = await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, key, new TextEncoder().encode(input));
  return `${input}.${b64url(new Uint8Array(sig))}`;
}

// The JWT's payload is trusted because it arrives over TLS from Apple in
// response to our authenticated request; no local chain validation needed.
// Sandbox host is only queried when ALLOW_SANDBOX_IAP=1 (dev/TestFlight);
// otherwise sandbox transactions must never grant production reports.
async function fetchAppleTransaction(transactionId, env) {
  const jwt = await signAppleJwt(env);
  const hosts = env.ALLOW_SANDBOX_IAP === '1'
    ? ['api.storekit-sandbox.itunes.apple.com', 'api.storekit.itunes.apple.com']
    : ['api.storekit.itunes.apple.com'];
  for (const host of hosts) {
    const res = await fetch(`https://${host}/inApps/v1/transactions/${encodeURIComponent(transactionId)}`, {
      headers: { Authorization: `Bearer ${jwt}` },
    });
    // Wrong-environment transaction ids return 401 (not 404) on some
    // endpoints; try the next host instead of failing the whole lookup.
    if (res.status === 404 || res.status === 401) continue;
    if (!res.ok) throw new Error(`apple api http ${res.status}`);
    const body = await res.json();
    if (!body.signedTransactionInfo) throw new Error('apple api: signedTransactionInfo missing');
    return decodeJwtPayload(body.signedTransactionInfo);
  }
  throw new Error('apple api: transaction not found');
}

// Returns { subject } on success, or { status } (401 bad/missing transaction,
// 503 Apple credentials not configured) — fail-closed either way.
// Successful verifications are cached in KV (transactionId -> subject, 1h) so
// cached-report hits do not call Apple every time; a refund can therefore
// pass for up to 1h after verification. Acceptable for MVP quota purposes.
const IAP_CACHE_TTL = 3600;
async function authenticate(request, input, env) {
  const devKey = env.AI_REPORT_DEV_KEY;
  if (devKey && request.headers.get('x-ai-report-dev-key') === devKey) {
    const raw = request.headers.get('x-ai-report-subject') || 'dev-user';
    return { subject: raw.replace(/[^A-Za-z0-9_-]/g, '_').slice(0, 128) || 'dev-user' };
  }
  if (!env.APPLE_ISSUER_ID || !env.APPLE_KEY_ID || !env.APPLE_PRIVATE_KEY || !env.APPLE_BUNDLE_ID) {
    return { status: 503 };
  }
  // Apple transaction ids exceed 2^53: JSON numbers lose precision, so the
  // contract requires a decimal string.
  const tid = input.transactionId;
  if (typeof tid !== 'string' || !/^\d{1,32}$/.test(tid)) return { status: 401 };
  if (env.REPORT_KV) {
    try {
      const cached = await env.REPORT_KV.get(`iap:${tid}`);
      if (cached) return { subject: cached };
    } catch (e) {
      console.error('iap cache read failed', String(e?.message || e));
    }
  }
  let payload;
  try {
    payload = await fetchAppleTransaction(tid, env);
  } catch (e) {
    console.error('iap verification failed', String(e?.message || e));
    return { status: 401 };
  }
  const sandboxAllowed = env.ALLOW_SANDBOX_IAP === '1';
  if (!payload || payload.bundleId !== env.APPLE_BUNDLE_ID || payload.productId !== env.APPLE_PRODUCT_ID || payload.revocationDate) {
    return { status: 401 };
  }
  if (!sandboxAllowed && payload.environment && payload.environment !== 'Production') {
    return { status: 401 };
  }
  const subject = String(payload.originalTransactionId || tid);
  if (env.REPORT_KV) {
    try {
      await env.REPORT_KV.put(`iap:${tid}`, subject, { expirationTtl: IAP_CACHE_TTL });
    } catch (e) {
      console.error('iap cache write failed', String(e?.message || e));
    }
  }
  return { subject };
}

function quotaKeys(subject, now = new Date()) {
  return {
    dayKey: `quota:${subject}:${now.toISOString().slice(0, 10)}`,
    monthKey: `quota:${subject}:${now.toISOString().slice(0, 7)}`,
  };
}
async function readQuota(env, subject) {
  const { dayKey, monthKey } = quotaKeys(subject);
  const [d, m] = await Promise.all([env.REPORT_KV.get(dayKey), env.REPORT_KV.get(monthKey)]);
  return { day: parseInt(d || '0', 10) || 0, month: parseInt(m || '0', 10) || 0, dayKey, monthKey };
}
// KV is eventually consistent and read-modify-write is not atomic; races can
// undercount quota slightly. Acceptable for the MVP quota (see §11.4).
async function bumpQuota(env, subject) {
  const q = await readQuota(env, subject);
  await Promise.all([
    env.REPORT_KV.put(q.dayKey, String(q.day + 1), { expirationTtl: DAY_TTL }),
    env.REPORT_KV.put(q.monthKey, String(q.month + 1), { expirationTtl: MONTH_TTL }),
  ]);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === 'GET' && url.pathname === '/health') {
      return Response.json({
        ok: true,
        model: MODEL,
        promptVersions: { 'zh-Hant': LOCALES['zh-Hant'].promptVersion, en: LOCALES.en.promptVersion },
      });
    }
    if (request.method !== 'POST' || url.pathname !== '/v1/report/generate') {
      return Response.json({ error: 'not found' }, { status: 404 });
    }
    if (!env.AI) return Response.json({ error: 'AI binding missing' }, { status: 500 });

    let input;
    try {
      input = await request.json();
    } catch {
      return Response.json({ error: 'invalid JSON body' }, { status: 400 });
    }
    const localeKey = resolveLocale(input.locale);
    // Authenticate before detailed input validation so unauthenticated
    // probes only learn 401/503, not per-field validation errors.
    const msgL = LOCALES[localeKey || 'zh-Hant'];
    if (!env.REPORT_KV) return Response.json({ error: 'storage binding missing' }, { status: 500 });
    const auth = await authenticate(request, input, env);
    if (!auth.subject) {
      return auth.status === 503
        ? Response.json({ error: 'IAP verification not configured' }, { status: 503 })
        : Response.json({ error: msgL.unauthorized }, { status: 401 });
    }
    const subject = auth.subject;
    if (!localeKey) return Response.json({ error: 'unsupported locale' }, { status: 400 });
    const L = LOCALES[localeKey];

    if (isMissing(input.past) || isMissing(input.present)) {
      return Response.json({ error: 'past and present are required' }, { status: 400 });
    }
    for (const [k, v] of [['past', input.past], ['present', input.present], ['others', input.others]]) {
      if (!isMissing(v) && !MBTI_RE.test(String(v).trim())) {
        return Response.json({ error: `invalid ${k}` }, { status: 400 });
      }
    }
    if (!isMissing(input.jobSatisfaction)) {
      const n = Number(input.jobSatisfaction);
      if (!Number.isInteger(n) || n < 1 || n > 5) return Response.json({ error: 'invalid jobSatisfaction' }, { status: 400 });
    }
    if (!isMissing(input.ageRange) && !AGE_CODES.has(normalizeAgeRange(input.ageRange))) {
      return Response.json({ error: 'invalid ageRange' }, { status: 400 });
    }
    for (const k of ['jobTitle', 'lifeStatus', 'interests', 'consideringJobChange']) {
      if (!isMissing(input[k]) && typeof input[k] !== 'string') {
        return Response.json({ error: `invalid ${k}` }, { status: 400 });
      }
      if (typeof input[k] === 'string' && input[k].length > 200) {
        return Response.json({ error: `${k} too long` }, { status: 400 });
      }
    }
    if (!isMissing(input.consideringJobChange) && !['yes', 'no', 'unsure'].includes(input.consideringJobChange)) {
      return Response.json({ error: 'invalid consideringJobChange' }, { status: 400 });
    }

    const trimMbti = (v) => (isMissing(v) ? null : String(v).trim());
    const reqOthers = trimMbti(input.others);
    let stored = null;
    try {
      stored = await env.REPORT_KV.get(`report:${subject}`, 'json');
    } catch (e) {
      console.error('kv read failed', String(e?.message || e));
    }
    // One generated report per subject (§11.4): same past+present returns the
    // stored report; adding `others` for the first time grows only the
    // perspective layer and does not count against quota; any changed type
    // (retest) is a new generation and counts once.
    let mode = 'generate';
    if (stored && stored.report && stored.past === trimMbti(input.past) && stored.present === trimMbti(input.present) && stored.locale === localeKey) {
      if (!reqOthers || (stored.others && stored.others === reqOthers)) mode = 'cached';
      else if (!stored.others) mode = 'grow';
    }
    if (mode === 'cached') {
      return Response.json({ ...stored.report, cached: true });
    }
    if (mode === 'generate') {
      let q;
      try {
        q = await readQuota(env, subject);
      } catch (e) {
        console.error('quota read failed', String(e?.message || e));
        return Response.json({ error: 'storage unavailable' }, { status: 500 });
      }
      if (q.day >= DAY_LIMIT || q.month >= MONTH_LIMIT) {
        return Response.json({ error: L.busyError }, { status: 429 });
      }
    }

    let lastError = null;
    let quotaExceeded = false;
    let successReport = null;
    for (let attempt = 0; attempt < 2; attempt++) {
      try {
        const content = await withTimeout(
          callModel(input, attempt, env, lastError?.message, localeKey),
          MODEL_TIMEOUT_MS,
        );
        const parsed = JSON.parse(extractJson(content));
        successReport = postprocess(parsed, input, localeKey);
        break;
      } catch (e) {
        lastError = e;
        console.error(`attempt ${attempt} failed`, String(e?.message || e));
        // Quota exhausted (CF error 4006 / 429): do not retry, per report.md §11.5.
        if (/4006|daily free allocation|429/.test(String(e?.message || e))) {
          quotaExceeded = true;
          break;
        }
      }
    }
    if (!successReport) {
      console.error('all attempts failed', String(lastError?.message || lastError));
      if (quotaExceeded) return Response.json({ error: L.busyError }, { status: 429 });
      return Response.json({ error: 'report generation failed' }, { status: 500 });
    }

    // Persist outside the retry loop: a storage failure must not retrigger
    // model calls (burns neurons) or turn a generated report into a 500.
    let responseReport;
    if (mode === 'grow') {
      // Third context completed: keep the stored report, grow only the
      // perspective layer (+ final advice item). No quota charge (§11.4).
      const prevAdvice = Array.isArray(stored.report.advice) ? stored.report.advice : [];
      responseReport = {
        ...stored.report,
        perspectiveGap: successReport.perspectiveGap,
        advice: prevAdvice.length
          ? [...prevAdvice.slice(0, -1), successReport.advice[successReport.advice.length - 1]]
          : successReport.advice,
      };
    } else {
      responseReport = { reportId: crypto.randomUUID(), ...successReport, generatedAt: new Date().toISOString() };
    }
    try {
      await env.REPORT_KV.put(`report:${subject}`, JSON.stringify({
        past: trimMbti(input.past), present: trimMbti(input.present), others: reqOthers,
        locale: localeKey, report: responseReport, updatedAt: new Date().toISOString(),
      }));
    } catch (e) {
      console.error('report persist failed', String(e?.message || e));
    }
    if (mode === 'generate') {
      try {
        await bumpQuota(env, subject);
      } catch (e) {
        console.error('quota bump failed', String(e?.message || e));
      }
    }
    return Response.json({ ...responseReport, cached: false });
  },
};
