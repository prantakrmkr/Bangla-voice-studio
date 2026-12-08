/*
 * Bangla Voice Studio — Backend Proxy Server
 * ------------------------------------------
 * আপনার Gemini / ElevenLabs API key এই সার্ভারেই থাকে (environment variable)।
 * অ্যাপ শুধু টোকেন দিয়ে এখানে কল করে — ইউজার কখনো key দেখে না।
 * প্রতি টোকেনে মাসিক ক্যারেক্টার কোটা — ফ্রিমিয়াম মডেলের ভিত্তি।
 *
 * চালানো:   GEMINI_API_KEY=... ELEVEN_API_KEY=... ADMIN_KEY=... node server.js
 * পোর্ট:     PORT (default 8787)
 *
 * শূন্য ডিপেন্ডেন্সি — Node.js ≥ 18 যথেষ্ট।
 */

'use strict';

const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

/* ---------------- কনফিগ ---------------- */
const GEMINI_API_KEY = process.env.GEMINI_API_KEY || '';
const ELEVEN_API_KEY = process.env.ELEVEN_API_KEY || '';
const ADMIN_KEY = process.env.ADMIN_KEY || '';
const PORT = parseInt(process.env.PORT || '8787', 10);
const DATA_DIR = path.join(__dirname, 'data');
const TOKENS_FILE = path.join(DATA_DIR, 'tokens.json');
const FREE_MONTHLY_CHARS = parseInt(process.env.FREE_MONTHLY_CHARS || '50000', 10);

if (!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, { recursive: true });
if (!fs.existsSync(TOKENS_FILE)) fs.writeFileSync(TOKENS_FILE, '{}');

function loadTokens() { try { return JSON.parse(fs.readFileSync(TOKENS_FILE, 'utf8')); } catch { return {}; } }
function saveTokens(t) { fs.writeFileSync(TOKENS_FILE, JSON.stringify(t, null, 2)); }

/* বর্তমান মাসের কী (যেমন 2026-12) — কোটা প্রতি মাসে রিসেট হয় */
function monthKey() { const d = new Date(); return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0'); }

/* ---------------- হেল্পার ---------------- */
function json(res, code, obj) {
  const body = JSON.stringify(obj);
  res.writeHead(code, { 'Content-Type': 'application/json; charset=utf-8', 'Access-Control-Allow-Origin': '*' });
  res.end(body);
}
function readBody(req, limitMB = 60) {
  return new Promise((resolve, reject) => {
    let size = 0; const chunks = [];
    req.on('data', (c) => {
      size += c.length;
      if (size > limitMB * 1024 * 1024) { reject(new Error('too large')); req.destroy(); return; }
      chunks.push(c);
    });
    req.on('end', () => resolve(Buffer.concat(chunks)));
    req.on('error', reject);
  });
}
async function readJson(req) {
  const buf = await readBody(req);
  try { return JSON.parse(buf.toString('utf8') || '{}'); } catch { throw new Error('invalid JSON'); }
}

/* কোটা চেক + ব্যবহার গণনা */
function checkQuota(token, chars) {
  const tokens = loadTokens();
  const t = tokens[token];
  if (!t) return { ok: false, code: 401, msg: 'token সঠিক নয়। সেটিংসে সার্ভার টোকেন চেক করুন।' };
  const mk = monthKey();
  if (t.month !== mk) { t.month = mk; t.used = 0; }
  const limit = t.limitChars || FREE_MONTHLY_CHARS;
  if (t.used + chars > limit) {
    return { ok: false, code: 429, msg: `মাসিক কোটা শেষ (${t.used}/${limit} ক্যারেক্টার)। পরের মাসে রিসেট হবে।` };
  }
  t.used += chars;
  saveTokens(tokens);
  return { ok: true, limit, used: t.used };
}
function quotaInfo(token) {
  const tokens = loadTokens();
  const t = tokens[token];
  if (!t) return null;
  const mk = monthKey();
  if (t.month !== mk) { t.month = mk; t.used = 0; saveTokens(tokens); }
  return { used: t.used, limit: t.limitChars || FREE_MONTHLY_CHARS, name: t.name || '' };
}

/* ---------------- Gemini TTS ---------------- */
async function geminiTts(text, voice) {
  const body = {
    contents: [{ parts: [{ text }] }],
    generationConfig: {
      responseModalities: ['AUDIO'],
      speechConfig: { voiceConfig: { prebuiltVoiceConfig: { voiceName: voice || 'Kore' } } }
    }
  };
  const r = await fetch('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-tts:generateContent?key=' + encodeURIComponent(GEMINI_API_KEY), {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body)
  });
  const txt = await r.text();
  if (!r.ok) throw { status: r.status, body: txt };
  const data = JSON.parse(txt);
  const inline = data.candidates?.[0]?.content?.parts?.[0]?.inlineData;
  if (!inline?.data) throw { status: 502, body: JSON.stringify({ error: { message: 'Gemini অডিও ফেরত দেয়নি' } }) };
  const rate = parseInt((inline.mimeType || '').match(/rate=(\d+)/)?.[1] || '24000');
  return { audio: inline.data, mimeType: inline.mimeType || 'audio/L16;rate=' + rate, rate };
}

/* ---------------- ElevenLabs ---------------- */
async function elCloneAdd(name, audioBase64) {
  const boundary = '----BVS' + crypto.randomBytes(8).toString('hex');
  const fileBuf = Buffer.from(audioBase64, 'base64');
  const parts = [];
  parts.push(Buffer.from(
    `--${boundary}\r\nContent-Disposition: form-data; name="name"\r\n\r\n${name}\r\n` +
    `--${boundary}\r\nContent-Disposition: form-data; name="files"; filename="sample.wav"\r\nContent-Type: audio/wav\r\n\r\n`));
  parts.push(fileBuf);
  parts.push(Buffer.from(`\r\n--${boundary}--\r\n`));
  const body = Buffer.concat(parts);
  const r = await fetch('https://api.elevenlabs.io/v1/voices/add', {
    method: 'POST',
    headers: { 'xi-api-key': ELEVEN_API_KEY, 'Content-Type': 'multipart/form-data; boundary=' + boundary },
    body
  });
  const txt = await r.text();
  if (!r.ok) throw { status: r.status, body: txt };
  return JSON.parse(txt);
}
async function elTts(voiceId, text, model) {
  const r = await fetch('https://api.elevenlabs.io/v1/text-to-speech/' + encodeURIComponent(voiceId) + '?output_format=mp3_44100_128', {
    method: 'POST',
    headers: { 'xi-api-key': ELEVEN_API_KEY, 'Content-Type': 'application/json', 'Accept': 'audio/mpeg' },
    body: JSON.stringify({ text, model_id: model || 'eleven_v3' })
  });
  if (!r.ok) throw { status: r.status, body: await r.text() };
  const buf = Buffer.from(await r.arrayBuffer());
  return buf.toString('base64');
}
async function elVoices() {
  const r = await fetch('https://api.elevenlabs.io/v1/voices', { headers: { 'xi-api-key': ELEVEN_API_KEY } });
  if (!r.ok) throw { status: r.status, body: await r.text() };
  const data = JSON.parse(await r.text());
  return (data.voices || []).filter(v => v.category === 'cloned' || v.category === 'generated')
    .map(v => ({ voice_id: v.voice_id, name: v.name }));
}

/* ---------------- সার্ভার ---------------- */
const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://x');
  const p = url.pathname;
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET,POST,OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type'
    });
    return res.end();
  }

  try {
    /* --- টোকেন তৈরি (শুধু অ্যাডমিন) --- */
    if (p === '/api/admin/token' && req.method === 'POST') {
      const b = await readJson(req);
      if (!ADMIN_KEY || b.adminKey !== ADMIN_KEY) return json(res, 403, { error: 'adminKey ভুল' });
      const token = 'bvs_' + crypto.randomBytes(16).toString('hex');
      const tokens = loadTokens();
      tokens[token] = { name: b.name || 'user', limitChars: b.limitChars || FREE_MONTHLY_CHARS, month: monthKey(), used: 0, createdAt: new Date().toISOString() };
      saveTokens(tokens);
      return json(res, 200, { token, limitChars: tokens[token].limitChars });
    }

    /* --- কোটা দেখা --- */
    if (p === '/api/quota' && req.method === 'GET') {
      const info = quotaInfo(url.searchParams.get('token') || '');
      if (!info) return json(res, 401, { error: 'token সঠিক নয়' });
      return json(res, 200, info);
    }

    /* --- Gemini TTS প্রক্সি --- */
    if (p === '/api/tts' && req.method === 'POST') {
      const b = await readJson(req);
      const text = (b.text || '').trim();
      if (!text) return json(res, 400, { error: 'text খালি' });
      const q = checkQuota(b.token || '', text.length);
      if (!q.ok) return json(res, q.code, { error: q.msg });
      try {
        const out = await geminiTts(text, b.voice);
        return json(res, 200, Object.assign({ used: q.used, limit: q.limit }, out));
      } catch (e) {
        return json(res, e.status || 502, { error: 'Gemini সমস্যা', detail: (e.body || '').slice(0, 500) });
      }
    }

    /* --- ক্লোনড ভয়েস লিস্ট --- */
    if (p === '/api/voices' && req.method === 'GET') {
      const q = checkQuota(url.searchParams.get('token') || '', 0);
      if (!q.ok) return json(res, q.code, { error: q.msg });
      return json(res, 200, { voices: await elVoices() });
    }

    /* --- ক্লোন তৈরি --- */
    if (p === '/api/clone/add' && req.method === 'POST') {
      const b = await readJson(req);
      const q = checkQuota(b.token || '', 0);
      if (!q.ok) return json(res, q.code, { error: q.msg });
      if (!b.name || !b.audioBase64) return json(res, 400, { error: 'name ও audioBase64 দরকার' });
      try { return json(res, 200, await elCloneAdd(b.name, b.audioBase64)); }
      catch (e) { return json(res, e.status || 502, { error: 'ElevenLabs সমস্যা', detail: (e.body || '').slice(0, 500) }); }
    }

    /* --- ক্লোনড ভয়েসে TTS --- */
    if (p === '/api/clone/tts' && req.method === 'POST') {
      const b = await readJson(req);
      const text = (b.text || '').trim();
      if (!text || !b.voiceId) return json(res, 400, { error: 'text ও voiceId দরকার' });
      const q = checkQuota(b.token || '', text.length);
      if (!q.ok) return json(res, q.code, { error: q.msg });
      try { return json(res, 200, { audio: await elTts(b.voiceId, text, b.model), used: q.used, limit: q.limit }); }
      catch (e) { return json(res, e.status || 502, { error: 'ElevenLabs সমস্যা', detail: (e.body || '').slice(0, 500) }); }
    }

    /* --- স্বাস্থ্য পরীক্ষা --- */
    if (p === '/' || p === '/health') return json(res, 200, { ok: true, service: 'bangla-voice-studio-proxy' });

    json(res, 404, { error: 'not found' });
  } catch (e) {
    json(res, 500, { error: e.message || 'server error' });
  }
});

server.listen(PORT, () => {
  console.log('✓ Bangla Voice Studio proxy চলছে — পোর্ট ' + PORT);
  console.log('  Gemini key: ' + (GEMINI_API_KEY ? 'সেট করা আছে ✓' : '✗ নেই (GEMINI_API_KEY env)'));
  console.log('  ElevenLabs key: ' + (ELEVEN_API_KEY ? 'সেট করা আছে ✓' : '✗ নেই (ELEVEN_API_KEY env)'));
  console.log('  Admin key: ' + (ADMIN_KEY ? 'সেট করা আছে ✓' : '✗ নেই (ADMIN_KEY env)'));
  console.log('  ফ্রি মাসিক কোটা/টোকেন: ' + FREE_MONTHLY_CHARS + ' ক্যারেক্টার');
});
