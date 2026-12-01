'use strict';
// POST /api/admin   (header  Authorization: Bearer <ADMIN_TOKEN>)
//   { action:"create", plan:"L|Y|M|T", count:5, note:"cliente x" }  -> crea keys nuevas
//   { action:"list" }                                               -> lista todas con su estado
//   { action:"info",   key }                                        -> estado de una key
//   { action:"revoke", key }                                        -> la anula (deja de funcionar)
//   { action:"reset",  key }                                        -> la libera para usarla en OTRO pc
//   { action:"config_get" }                                         -> lee version / oferta publicadas
//   { action:"config_set", config:{...} }                            -> publica version / oferta (la app lo lee en /api/config)
const { DEFAULT_CONFIG, cleanConfig, PLAN_DAYS, redis, normalizeKey, isValidKeyFormat, newKey, rateLimited, readJson, send, safeEqual } = require('../lib/common');

async function describe(key) {
  const lraw = await redis(['GET', 'lic:' + key]);
  if (!lraw) return null;
  const lic = JSON.parse(lraw);
  const braw = await redis(['GET', 'bind:' + key]);
  const bind = braw ? JSON.parse(braw) : null;
  let estado = 'libre';
  if (lic.revoked) estado = 'revocada';
  else if (bind) estado = 'usada';
  const days = PLAN_DAYS[lic.plan] || 0;
  return {
    key, plan: lic.plan, estado, nota: lic.note || '',
    creada: new Date(lic.created * 1000).toISOString(),
    activada: bind ? new Date(bind.act * 1000).toISOString() : null,
    vence: bind && days ? new Date((bind.act + days * 86400) * 1000).toISOString() : null,
    pc: bind ? bind.machine.slice(0, 8) : null
  };
}

module.exports = async (req, res) => {
  if (req.method !== 'POST') return send(res, 405, { ok: false, error: 'method' });
  try {
    const admin = process.env.ADMIN_TOKEN || '';
    const auth = String(req.headers.authorization || '').replace(/^Bearer\s+/i, '');
    if (!admin || admin.length < 16) return send(res, 500, { ok: false, error: 'ADMIN_TOKEN no configurado (minimo 16 caracteres)' });
    if (!safeEqual(auth, admin)) {
      // cada intento fallido cuenta; tras 10 en 15 min se bloquea esa IP un rato
      if (await rateLimited(req, 'adminfail', 10, 900)) return send(res, 429, { ok: false, error: 'rate' });
      return send(res, 401, { ok: false, error: 'unauthorized' });
    }

    const b = await readJson(req);
    const action = String(b.action || '');

    if (action === 'create') {
      const plan = String(b.plan || 'L').toUpperCase();
      if (!(plan in PLAN_DAYS)) return send(res, 400, { ok: false, error: 'plan debe ser L, Y, M o T' });
      const count = Math.max(1, Math.min(200, parseInt(b.count || 1, 10) || 1));
      const keys = [];
      while (keys.length < count) {
        const k = newKey(plan);
        const rec = JSON.stringify({ plan, created: Math.floor(Date.now() / 1000), note: String(b.note || '').slice(0, 80), revoked: false });
        if ((await redis(['SET', 'lic:' + k, rec, 'NX'])) === 'OK') { await redis(['SADD', 'keys', k]); keys.push(k); }
      }
      return send(res, 200, { ok: true, keys });
    }

    if (action === 'config_get') {
      const raw = await redis(['GET', 'cfg']);
      let cfg = DEFAULT_CONFIG(); if (raw) { try { cfg = cleanConfig(JSON.parse(raw)); } catch (e) {} }
      return send(res, 200, { ok: true, config: cfg });
    }
    if (action === 'config_set') {
      const cfg = cleanConfig(b.config);
      const raw = b.config || {};
      if (String(raw.latest_version || '').trim() && !cfg.latest_version) return send(res, 400, { ok: false, error: 'La version debe verse asi: 5.4.0' });
      if (String(raw.min_version || '').trim() && !cfg.min_version) return send(res, 400, { ok: false, error: 'La version minima debe verse asi: 5.2.0' });
      if (String(raw.download_url || '').trim() && !cfg.download_url) return send(res, 400, { ok: false, error: 'El enlace de descarga debe empezar por https://' });
      if (cfg.latest_version && !cfg.download_url) return send(res, 400, { ok: false, error: 'Si publicas una version nueva, pon tambien el enlace de descarga' });
      if (String((raw.offer || {}).link || '').trim() && !cfg.offer.link) return send(res, 400, { ok: false, error: 'El enlace de la oferta debe empezar por https://' });
      if (cfg.offer.active && !cfg.offer.text) return send(res, 400, { ok: false, error: 'Escribe el texto de la oferta' });
      await redis(['SET', 'cfg', JSON.stringify(cfg)]);
      return send(res, 200, { ok: true, config: cfg });
    }

    if (action === 'list') {
      const all = (await redis(['SMEMBERS', 'keys'])) || [];
      const out = [];
      for (const k of all.sort()) { const d = await describe(k); if (d) out.push(d); }
      return send(res, 200, { ok: true, total: out.length, keys: out });
    }

    const key = normalizeKey(b.key);
    if (!isValidKeyFormat(key)) return send(res, 400, { ok: false, error: 'key invalida' });
    const d = await describe(key);
    if (!d) return send(res, 404, { ok: false, error: 'esa key no existe' });

    if (action === 'info') return send(res, 200, { ok: true, key: d });

    if (action === 'revoke') {
      const lic = JSON.parse(await redis(['GET', 'lic:' + key]));
      lic.revoked = true;
      await redis(['SET', 'lic:' + key, JSON.stringify(lic)]);
      return send(res, 200, { ok: true, key: await describe(key) });
    }
    if (action === 'reset') {
      await redis(['DEL', 'bind:' + key]);
      return send(res, 200, { ok: true, key: await describe(key) });
    }
    return send(res, 400, { ok: false, error: 'accion desconocida' });
  } catch (e) {
    console.error(e);
    return send(res, 500, { ok: false, error: 'server' });
  }
};
