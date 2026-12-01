'use strict';
// Servidor local de PRUEBA: un Redis falso (API REST estilo Upstash) + los endpoints reales.
const http = require('http');
const crypto = require('crypto');

function startMockRedis(port) {
  const store = new Map(), sets = new Map();
  return new Promise((resolve) => {
    const srv = http.createServer((req, res) => {
      let d = ''; req.on('data', (c) => (d += c)); req.on('end', () => {
        const [cmd, ...a] = JSON.parse(d); let r = null;
        switch (String(cmd).toUpperCase()) {
          case 'GET': r = store.has(a[0]) ? store.get(a[0]) : null; break;
          case 'SET': if (a[2] === 'NX' && store.has(a[0])) r = null; else { store.set(a[0], a[1]); r = 'OK'; } break;
          case 'DEL': r = store.delete(a[0]) ? 1 : 0; break;
          case 'INCR': { const n = (parseInt(store.get(a[0]) || '0', 10) || 0) + 1; store.set(a[0], String(n)); r = n; break; }
          case 'EXPIRE': r = 1; break;
          case 'SADD': { if (!sets.has(a[0])) sets.set(a[0], new Set()); sets.get(a[0]).add(a[1]); r = 1; break; }
          case 'SMEMBERS': r = [...(sets.get(a[0]) || [])]; break;
        }
        res.setHeader('Content-Type', 'application/json'); res.end(JSON.stringify({ result: r }));
      });
    });
    srv.listen(port, '127.0.0.1', () => resolve(srv));
  });
}

async function startAll(apiPort, redisPort) {
  const kp = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
  process.env.UPSTASH_REDIS_REST_URL = 'http://127.0.0.1:' + redisPort;
  process.env.UPSTASH_REDIS_REST_TOKEN = 'x';
  process.env.ADMIN_TOKEN = 'token-de-admin-de-prueba-123456';
  process.env.LICENSE_PRIVATE_KEY = kp.privateKey.export({ type: 'pkcs8', format: 'pem' }).trim().replace(/\r?\n/g, '\\n');
  const jwk = kp.publicKey.export({ format: 'jwk' });
  const handlers = { '/api/license': require('../api/license'), '/api/admin': require('../api/admin'), '/api/config': require('../api/config') };
  const redisSrv = await startMockRedis(redisPort);
  const api = http.createServer((req, res) => {
    const h = handlers[req.url.split('?')[0]];
    if (!h) { res.statusCode = 404; return res.end('{}'); }
    h(req, res);
  });
  await new Promise((r) => api.listen(apiPort, '127.0.0.1', r));
  return { api, redisSrv, pubN: Buffer.from(jwk.n, 'base64url').toString('base64'), pubE: Buffer.from(jwk.e, 'base64url').toString('base64'), publicKey: kp.publicKey };
}
module.exports = { startAll };
if (require.main === module) {
  startAll(8800, 8801).then((s) => { console.log('API http://127.0.0.1:8800/api  N=' + s.pubN + ' E=' + s.pubE); });
}
