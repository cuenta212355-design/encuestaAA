'use strict';
const assert = require('assert');
const crypto = require('crypto');
const { startAll } = require('./local-server');

const post = async (url, body, headers = {}) => {
  const r = await fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json', ...headers }, body: JSON.stringify(body) });
  return { status: r.status, j: await r.json() };
};
const nonce = () => crypto.randomBytes(12).toString('hex');
const machine = (n) => crypto.createHash('sha256').update('pc' + n).digest('hex');

(async () => {
  const s = await startAll(8810, 8811);
  const api = 'http://127.0.0.1:8810/api';
  const adm = { Authorization: 'Bearer token-de-admin-de-prueba-123456' };
  try {
    // admin: sin token no entra
    assert.strictEqual((await post(api + '/admin', { action: 'list' })).status, 401);
    // crear keys
    const c = await post(api + '/admin', { action: 'create', plan: 'L', count: 3, note: 'test' }, adm);
    assert.ok(c.j.ok && c.j.keys.length === 3);
    const [k1, k2] = c.j.keys;
    assert.ok(k1.startsWith('L') && /^[A-HJ-NP-Z2-9]{5}(-[A-HJ-NP-Z2-9]{5}){3}$/.test(k1));

    // key inexistente
    assert.strictEqual((await post(api + '/license', { action: 'activate', key: 'LAAAA-AAAAA-AAAAA-AAAAA', machine: machine(1), nonce: nonce() })).j.error, 'invalid');

    // PRIMER uso en PC1: ok + firma valida
    const n1 = nonce();
    const a1 = await post(api + '/license', { action: 'activate', key: k1.toLowerCase(), machine: machine(1), nonce: n1 });
    assert.ok(a1.j.ok, JSON.stringify(a1.j));
    const ok = crypto.createVerify('RSA-SHA256').update(a1.j.payload).verify(s.publicKey, a1.j.sig, 'base64');
    assert.ok(ok, 'firma RSA valida');
    const f = a1.j.payload.split('|');
    assert.strictEqual(f[0], 'v1'); assert.strictEqual(f[1], k1); assert.strictEqual(f[2], 'L'); assert.strictEqual(f[3], machine(1)); assert.strictEqual(f[5], '0'); assert.strictEqual(f[6], n1);

    // MISMO pc otra vez (reinstalar): ok
    assert.ok((await post(api + '/license', { action: 'activate', key: k1, machine: machine(1), nonce: nonce() })).j.ok);
    // OTRO pc con la MISMA key: rechazada (un solo uso)
    assert.strictEqual((await post(api + '/license', { action: 'activate', key: k1, machine: machine(2), nonce: nonce() })).j.error, 'used');
    assert.strictEqual((await post(api + '/license', { action: 'validate', key: k1, machine: machine(2), nonce: nonce() })).j.error, 'used');
    // validate en pc dueño: ok
    assert.ok((await post(api + '/license', { action: 'validate', key: k1, machine: machine(1), nonce: nonce() })).j.ok);
    // validate de una key nunca activada
    assert.strictEqual((await post(api + '/license', { action: 'validate', key: k2, machine: machine(1), nonce: nonce() })).j.error, 'not_activated');

    // carrera: 5 PCs distintos activan la MISMA key a la vez -> solo UNO gana
    const k3 = c.j.keys[2];
    const race = await Promise.all([1, 2, 3, 4, 5].map((i) => post(api + '/license', { action: 'activate', key: k3, machine: machine(100 + i), nonce: nonce() })));
    assert.strictEqual(race.filter((r) => r.j.ok).length, 1, 'solo uno gana la carrera');

    // revocar
    assert.ok((await post(api + '/admin', { action: 'revoke', key: k1 }, adm)).j.ok);
    assert.strictEqual((await post(api + '/license', { action: 'validate', key: k1, machine: machine(1), nonce: nonce() })).j.error, 'revoked');
    // reset: se libera para otro pc
    assert.ok((await post(api + '/admin', { action: 'reset', key: k3 }, adm)).j.ok);
    // plan prueba (T) con expiracion calculada
    const t = await post(api + '/admin', { action: 'create', plan: 'T', count: 1 }, adm);
    const ta = await post(api + '/license', { action: 'activate', key: t.j.keys[0], machine: machine(7), nonce: nonce() });
    const tf = ta.j.payload.split('|');
    assert.strictEqual(Number(tf[5]) - Number(tf[4]), 3 * 86400);
    // lista
    const l = await post(api + '/admin', { action: 'list' }, adm);
    assert.strictEqual(l.j.total, 4);
    // payload manipulado -> la firma ya no valida
    const bad = a1.j.payload.replace('|L|', '|Y|');
    assert.ok(!crypto.createVerify('RSA-SHA256').update(bad).verify(s.publicKey, a1.j.sig, 'base64'));
    // ---- config: actualizaciones y ofertas ----
    const g0 = await (await fetch(api + '/config')).json();
    assert.ok(g0.ok && crypto.createVerify('RSA-SHA256').update(g0.payload).verify(s.publicKey, g0.sig, 'base64'), 'config firmada');
    assert.strictEqual(JSON.parse(g0.payload).offer.active, false);
    assert.strictEqual((await post(api + '/admin', { action: 'config_set', config: {} })).status, 401);
    assert.ok(!(await post(api + '/admin', { action: 'config_set', config: { latest_version: '5.4.0' } }, adm)).j.ok, 'version sin enlace se rechaza');
    assert.ok(!(await post(api + '/admin', { action: 'config_set', config: { latest_version: '5.4.0', download_url: 'http://x.com/a.exe' } }, adm)).j.ok, 'solo https');
    const sv = await post(api + '/admin', { action: 'config_set', config: { latest_version: '5.4.0', download_url: 'https://ejemplo.com/Setup.exe', update_notes: 'Nuevos tweaks', offer: { active: true, text: '-30% Premium', link: 'https://ejemplo.com/oferta', expires: 4102444800, only_free: true } } }, adm);
    assert.ok(sv.j.ok, JSON.stringify(sv.j));
    const g1 = await (await fetch(api + '/config')).json();
    assert.ok(crypto.createVerify('RSA-SHA256').update(g1.payload).verify(s.publicKey, g1.sig, 'base64'));
    const c1 = JSON.parse(g1.payload);
    assert.strictEqual(c1.latest_version, '5.4.0'); assert.strictEqual(c1.offer.text, '-30% Premium'); assert.strictEqual(c1.offer.active, true);
    assert.strictEqual((await post(api + '/admin', { action: 'config_get' }, adm)).j.config.download_url, 'https://ejemplo.com/Setup.exe');
    console.log('TODAS LAS PRUEBAS DEL SERVIDOR PASARON');
  } catch (e) { console.error('FALLO:', e); process.exitCode = 1; }
  s.api.close(); s.redisSrv.close(); setTimeout(() => process.exit(), 100);
})();
