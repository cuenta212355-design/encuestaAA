'use strict';
// Genera TU par de claves RSA (una sola vez).
//  - La clave PRIVADA se queda en el servidor (variable LICENSE_PRIVATE_KEY de Vercel).
//  - La clave PUBLICA se escribe sola dentro de EmmanuelOptimizer.ps1 (la app solo verifica, no puede firmar).
// Uso:  node scripts/setup-keys.js
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const { publicKey, privateKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
const jwk = publicKey.export({ format: 'jwk' });
const b64 = (u) => Buffer.from(u, 'base64url').toString('base64');   // JWK base64url -> base64 normal
const N = b64(jwk.n), E = b64(jwk.e);
const pem = privateKey.export({ type: 'pkcs8', format: 'pem' });

const outDir = path.join(__dirname, '..');
fs.writeFileSync(path.join(outDir, 'private_key.pem'), pem);
fs.writeFileSync(path.join(outDir, 'LICENSE_PRIVATE_KEY.txt'), pem.trim().replace(/\r?\n/g, '\\n'));

const app = path.join(outDir, '..', 'EmmanuelOptimizer.ps1');
let txt = fs.readFileSync(app, 'utf8');
const reN = /\$global:LicPubN\s*=\s*'[^']*'/, reE = /\$global:LicPubE\s*=\s*'[^']*'/;
if (!reN.test(txt) || !reE.test(txt)) { console.error('No encontre $global:LicPubN / $global:LicPubE en EmmanuelOptimizer.ps1'); process.exit(1); }
txt = txt.replace(reN, "$$global:LicPubN = '" + N + "'").replace(reE, "$$global:LicPubE = '" + E + "'");
fs.writeFileSync(app, txt);

console.log('Listo.');
console.log(' 1) Clave publica escrita en EmmanuelOptimizer.ps1 (ya no hace falta tocar nada ahi).');
console.log(' 2) Abre  server/LICENSE_PRIVATE_KEY.txt , copia TODO su contenido y pegalo en Vercel como');
console.log('    variable de entorno  LICENSE_PRIVATE_KEY .');
console.log(' 3) Despues GUARDA una copia de private_key.pem en un lugar seguro y NO la subas a internet ni la compartas.');
console.log('    Si la pierdes tendras que generar otra y todas las apps ya vendidas dejarian de validar.');
