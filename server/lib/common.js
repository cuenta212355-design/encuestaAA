'use strict';
const crypto = require('crypto');

const ALPHA = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const PLAN_DAYS = { L: 0, Y: 365, M: 30, T: 3 };
const KEY_RE = /^[A-HJ-NP-Z2-9]{5}(-[A-HJ-NP-Z2-9]{5}){3}$/;

// ---------- Redis (Upstash, por REST). Acepta los nombres de Upstash y de Vercel KV ----------
async function redis(args) {
  const url = process.env.UPSTASH_REDIS_REST_URL || process.env.KV_REST_API_URL;
  const token = process.env.UPSTASH_REDIS_REST_TOKEN || process.env.KV_REST_API_TOKEN;
  if (!url || !token) throw new Error('Falta configurar la base de datos (UPSTASH_REDIS_REST_URL / UPSTASH_REDIS_REST_TOKEN)');
  const r = await fetch(url, {
    method: 'POST',
    headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
    body: JSON.stringify(args)
  });
  const j = await r.json();
  if (j.error) throw new Error('Redis: ' + j.error);
  return j.result;
}

// ---------- utilidades ----------
function normalizeKey(k) { return String(k || '').toUpperCase().replace(/\s+/g, ''); }
function isValidKeyFormat(k) { return KEY_RE.test(k); }

function newKey(plan) {
  const bytes = crypto.randomBytes(19);
  let body = plan;
  for (const b of bytes) body += ALPHA[b % 32];
  return body.slice(0, 5) + '-' + body.slice(5, 10) + '-' + body.slice(10, 15) + '-' + body.slice(15, 20);
}

function privateKeyPem() {
  const raw = process.env.LICENSE_PRIVATE_KEY || '';
  if (!raw) throw new Error('Falta LICENSE_PRIVATE_KEY');
  return raw.replace(/\\n/g, '\n');
}
function signPayload(payload) {
  return crypto.createSign('RSA-SHA256').update(payload, 'utf8').sign(privateKeyPem(), 'base64');
}


// ---------- Configuracion publica (actualizaciones y ofertas) ----------
function DEFAULT_CONFIG() {
  return {
    latest_version: '', min_version: '', download_url: '', update_notes: '',
    offer: { active: false, text: '', link: '', expires: 0, only_free: true }
  };
}
const cut = (v, n) => String(v == null ? '' : v).trim().slice(0, n);
const verOk = (v) => /^\d{1,3}(\.\d{1,3}){1,3}$/.test(v) ? v : '';
const urlOk = (u) => /^https:\/\/[^\s"'<>]{4,500}$/i.test(u) ? u : '';
// Limpia y valida lo que llega del panel (solo versiones tipo 5.4.0 y enlaces https)
function cleanConfig(c) {
  c = c || {}; const o = c.offer || {}; const d = DEFAULT_CONFIG();
  d.latest_version = verOk(cut(c.latest_version, 20));
  d.min_version = verOk(cut(c.min_version, 20));
  d.download_url = urlOk(cut(c.download_url, 500));
  d.update_notes = cut(c.update_notes, 300);
  d.offer.active = o.active === true;
  d.offer.text = cut(o.text, 120);
  d.offer.link = urlOk(cut(o.link, 500));
  d.offer.expires = Math.max(0, parseInt(o.expires, 10) || 0);
  d.offer.only_free = o.only_free !== false;
  return d;
}

function clientIp(req) {
  const xf = req.headers['x-forwarded-for'];
  if (xf) return String(xf).split(',')[0].trim();
  return (req.socket && req.socket.remoteAddress) || 'unknown';
}
// limite de intentos por IP (anti fuerza bruta). Devuelve true si se pasa del limite.
async function rateLimited(req, bucket, max, windowSec) {
  const k = 'rl:' + bucket + ':' + clientIp(req);
  const n = await redis(['INCR', k]);
  if (n === 1) await redis(['EXPIRE', k, String(windowSec)]);
  return n > max;
}

async function readJson(req) {
  if (req.body && typeof req.body === 'object') return req.body;
  if (typeof req.body === 'string') { try { return JSON.parse(req.body); } catch { return {}; } }
  const chunks = [];
  for await (const c of req) chunks.push(c);
  try { return JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}'); } catch { return {}; }
}

function send(res, status, obj) {
  res.statusCode = status;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store');
  res.end(JSON.stringify(obj));
}

function safeEqual(a, b) {
  const ha = crypto.createHash('sha256').update(String(a)).digest();
  const hb = crypto.createHash('sha256').update(String(b)).digest();
  return crypto.timingSafeEqual(ha, hb);
}

module.exports = { DEFAULT_CONFIG, cleanConfig, ALPHA, PLAN_DAYS, redis, normalizeKey, isValidKeyFormat, newKey, signPayload, rateLimited, readJson, send, safeEqual, clientIp };
