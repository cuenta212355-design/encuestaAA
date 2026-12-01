'use strict';
// POST /api/license   { action: "activate" | "validate", key, machine, nonce }
//  - activate: la PRIMERA vez que se usa una key se ata a ese PC (machine). Otro PC => "used".
//  - validate: comprueba que la key sigue valida y atada a ESTE pc (la app lo hace al abrir).
// Responde { ok:true, payload, sig } firmado con RSA (la app solo tiene la clave publica).
const { PLAN_DAYS, redis, normalizeKey, isValidKeyFormat, signPayload, rateLimited, readJson, send } = require('../lib/common');

module.exports = async (req, res) => {
  if (req.method !== 'POST') return send(res, 405, { ok: false, error: 'method' });
  try {
    if (await rateLimited(req, 'lic', 40, 600)) return send(res, 429, { ok: false, error: 'rate' });

    const b = await readJson(req);
    const action = b.action === 'validate' ? 'validate' : 'activate';
    const key = normalizeKey(b.key);
    const machine = String(b.machine || '').toLowerCase();
    const nonce = String(b.nonce || '');
    if (!isValidKeyFormat(key)) return send(res, 200, { ok: false, error: 'invalid' });
    if (!/^[0-9a-f]{64}$/.test(machine) || !/^[A-Za-z0-9]{16,64}$/.test(nonce)) return send(res, 400, { ok: false, error: 'bad_request' });

    const raw = await redis(['GET', 'lic:' + key]);
    if (!raw) return send(res, 200, { ok: false, error: 'invalid' });
    const lic = JSON.parse(raw);
    if (lic.revoked) return send(res, 200, { ok: false, error: 'revoked' });

    const now = Math.floor(Date.now() / 1000);
    let bind = null;
    if (action === 'activate') {
      // SET NX es atomico: solo UNA peticion puede ganar la primera activacion
      const won = await redis(['SET', 'bind:' + key, JSON.stringify({ machine, act: now }), 'NX']);
      if (won === 'OK') bind = { machine, act: now };
    }
    if (!bind) {
      const braw = await redis(['GET', 'bind:' + key]);
      if (!braw) return send(res, 200, { ok: false, error: 'not_activated' });
      bind = JSON.parse(braw);
    }
    if (bind.machine !== machine) return send(res, 200, { ok: false, error: 'used' });

    const days = PLAN_DAYS[lic.plan] || 0;
    const exp = days > 0 ? bind.act + days * 86400 : 0;
    if (exp && now > exp) return send(res, 200, { ok: false, error: 'expired' });

    const payload = ['v1', key, lic.plan, machine, bind.act, exp, nonce, now].join('|');
    return send(res, 200, { ok: true, payload, sig: signPayload(payload) });
  } catch (e) {
    console.error(e);
    return send(res, 500, { ok: false, error: 'server' });
  }
};
