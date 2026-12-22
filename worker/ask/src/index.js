// «اسأل أوبة» (T-71) — POST /ask {q, lang, device}
//
// app → this Worker (keys are secrets here, never in the app)
//     → Qaf search (book passages only) → model answers from them → app
//
// Privacy: the question is never stored or logged. The only thing kept is a
// per-day counter under a salted hash of the app's random install id, which
// expires after two days.

import {
  PASSAGES,
  buildMessages,
  checkAnswer,
  cleanQuestion,
  langOf,
  modelText,
  sources,
} from './answer.js';

const QAF = 'https://api.qaf.ai/v1';
const QAF_TIMEOUT = 20000;

export default {
  async fetch(req, env, ctx) {
    const cors = corsFor(req, env);
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
    const url = new URL(req.url);
    if (url.pathname === '/health') return json({ ok: true }, 200, cors);
    if (url.pathname !== '/ask' || req.method !== 'POST') {
      return json({ status: 'error', code: 'not_found' }, 404, cors);
    }
    if (Number(req.headers.get('content-length') || 0) > 4096) {
      return json({ status: 'error', code: 'too_large' }, 413, cors);
    }
    let body;
    try {
      body = await req.json();
    } catch {
      return json({ status: 'error', code: 'bad_request' }, 400, cors);
    }
    const q = cleanQuestion(body?.q);
    const device = typeof body?.device === 'string' ? body.device.slice(0, 64) : '';
    if (!q) return json({ status: 'error', code: 'bad_question' }, 400, cors);
    if (!/^[A-Za-z0-9-]{16,64}$/.test(device)) {
      return json({ status: 'error', code: 'bad_request' }, 400, cors);
    }
    const lang = langOf(body?.lang);

    const limit = await checkLimits(env, device);
    if (limit.blocked) return json({ status: 'limited', code: limit.blocked }, 429, cors);

    // 1) passages from Qaf
    let passages;
    try {
      passages = await qafSearch(env, q);
    } catch (e) {
      const code = e?.code === 'week' || e?.code === 'minute' ? 'busy' : 'source_down';
      return json({ status: code === 'busy' ? 'limited' : 'error', code }, 503, cors);
    }
    // only a search that reached the books counts toward the daily caps
    ctx.waitUntil(limit.count());
    if (!passages.length) return json({ status: 'notFound', sources: [] }, 200, cors);

    // 2) the model answers from them only
    let raw = '';
    try {
      const out = await env.AI.run(env.MODEL, {
        messages: buildMessages(q, passages, lang),
        max_tokens: 900,
        temperature: 0.2,
        ...modelOpts(env),
      });
      raw = modelText(out);
    } catch {
      return json({ status: 'error', code: 'model_down' }, 503, cors);
    }
    const checked = checkAnswer(raw, passages);
    if (checked.status !== 'ok') {
      return json({ status: 'notFound', sources: [] }, 200, cors);
    }
    return json(
      {
        status: 'ok',
        answer: checked.answer,
        sources: sources(passages, checked.cited),
        attribution: 'qaf.ai',
      },
      200,
      cors,
    );
  },
};

/** Per-model switches (e.g. thinking off) from the MODEL_OPTS var. */
function modelOpts(env) {
  try {
    const o = JSON.parse(env.MODEL_OPTS || '{}');
    return o && typeof o === 'object' && !Array.isArray(o) ? o : {};
  } catch {
    return {};
  }
}

async function qafSearch(env, q) {
  if (!env.QAF_API_KEY) throw Object.assign(new Error('no key'), { code: 'nokey' });
  const res = await fetch(`${QAF}/search`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${env.QAF_API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ query: q, limit: PASSAGES, locale: 'ar' }),
    signal: AbortSignal.timeout(QAF_TIMEOUT),
  });
  if (res.status === 429) {
    const j = await res.json().catch(() => ({}));
    throw Object.assign(new Error('rate'), { code: j?.data?.reason || 'minute' });
  }
  if (!res.ok) throw Object.assign(new Error(`qaf ${res.status}`), { code: 'down' });
  const j = await res.json();
  return (Array.isArray(j?.results) ? j.results : [])
    .filter((p) => typeof p?.text === 'string' && p.text.trim())
    .slice(0, PASSAGES);
}

/** Per-device and whole-app daily caps (protects Qaf's weekly allowance).
 *  Returns what blocks the question, and `count()` to run once it searched. */
async function checkLimits(env, device) {
  const none = { blocked: null, count: async () => {} };
  if (env.BURST) {
    const { success } = await env.BURST.limit({ key: device });
    if (!success) return { ...none, blocked: 'slow_down' };
  }
  if (!env.COUNTS) return none;
  const day = new Date().toISOString().slice(0, 10);
  const id = await sha256(`${env.DEVICE_SALT || ''}:${device}`);
  const dKey = `d:${day}:${id.slice(0, 32)}`;
  const aKey = `a:${day}`;
  const [d, a] = await Promise.all([env.COUNTS.get(dKey), env.COUNTS.get(aKey)]);
  if (Number(d || 0) >= Number(env.PER_DEVICE_DAY || 15)) return { ...none, blocked: 'device_day' };
  if (Number(a || 0) >= Number(env.ALL_DAY || 300)) return { ...none, blocked: 'all_day' };
  const ttl = { expirationTtl: 172800 };
  return {
    blocked: null,
    count: () =>
      Promise.all([
        env.COUNTS.put(dKey, String(Number(d || 0) + 1), ttl),
        env.COUNTS.put(aKey, String(Number(a || 0) + 1), ttl),
      ]),
  };
}

async function sha256(s) {
  const b = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s));
  return [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');
}

function corsFor(req, env) {
  const origin = req.headers.get('Origin') || '';
  const allowed = String(env.ALLOWED_ORIGINS || '').split(',').map((s) => s.trim());
  const h = {
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Access-Control-Max-Age': '86400',
    Vary: 'Origin',
  };
  if (allowed.includes(origin)) h['Access-Control-Allow-Origin'] = origin;
  return h;
}

function json(obj, status, headers) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: {
      ...headers,
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
      'X-Content-Type-Options': 'nosniff',
    },
  });
}
