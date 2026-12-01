'use strict';
// GET /api/config  (publico)  -> { ok:true, payload, sig }
//  - payload es un JSON (texto) con: version de la app, enlace de descarga, notas y la oferta activa.
//  - sig es la firma RSA del payload con TU clave privada: la app comprueba la firma, asi nadie puede
//    inventar avisos ni enlaces falsos aunque suplante tu servidor.
// Lo que se publica aqui lo edita el panel (/panel) -> seccion "Actualizaciones y ofertas".
const { redis, signPayload, rateLimited, send, DEFAULT_CONFIG, cleanConfig } = require('../lib/common');

module.exports = async (req, res) => {
  if (req.method !== 'GET' && req.method !== 'POST') return send(res, 405, { ok: false, error: 'method' });
  try {
    if (await rateLimited(req, 'cfg', 120, 600)) return send(res, 429, { ok: false, error: 'rate' });
    let cfg = DEFAULT_CONFIG();
    const raw = await redis(['GET', 'cfg']);
    if (raw) { try { cfg = cleanConfig(JSON.parse(raw)); } catch (e) { cfg = DEFAULT_CONFIG(); } }
    cfg.issued = Math.floor(Date.now() / 1000);
    const payload = JSON.stringify(cfg);
    return send(res, 200, { ok: true, payload, sig: signPayload(payload) });
  } catch (e) {
    console.error(e);
    return send(res, 500, { ok: false, error: 'server' });
  }
};
