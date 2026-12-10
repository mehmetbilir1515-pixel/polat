'use strict';
// POLAT R&D — kendi sunucuda çalıştırma (bağımlılıksız Node sunucusu, Node 18+).
// public/ klasöründeki siteyi sunar ve public/api/*.js işlevlerini /api/<ad> adresinde çalıştırır.
// Ortam değişkenleri: bkz. .env.example. Başlatma: node server.js

const http = require('http');
const fs = require('fs');
const path = require('path');

// Basit .env okuyucu (zaten tanımlı ortam değişkenlerini ezmez).
try {
  for (const line of fs.readFileSync(path.join(__dirname, '.env'), 'utf8').split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$/);
    if (m && !line.trim().startsWith('#') && process.env[m[1]] === undefined && m[2] !== '') {
      process.env[m[1]] = m[2].replace(/^(['"])(.*)\1$/, '$2');
    }
  }
} catch { /* .env yok: ortam değişkenleri başka yoldan verilmiş olabilir */ }

const PORT = Number(process.env.PORT || 3000);
const HOST = process.env.HOST || '127.0.0.1';
const PUBLIC = path.join(__dirname, 'public');
const API_NAMES = new Set(['login', 'ping', 'logout', 'admin']);
if (!process.env.POLAT_DATA_FILE && !(process.env.UPSTASH_REDIS_REST_URL || process.env.KV_REST_API_URL)) {
  process.env.POLAT_DATA_FILE = path.join(__dirname, 'data', 'polat-data.json');
}

const MIME = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8', '.css': 'text/css; charset=utf-8', '.png': 'image/png', '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml', '.ico': 'image/x-icon', '.wasm': 'application/wasm', '.ttf': 'font/ttf', '.otf': 'font/otf',
  '.woff': 'font/woff', '.woff2': 'font/woff2', '.txt': 'text/plain; charset=utf-8', '.map': 'application/json',
};

function readBody(req, limit = 64 * 1024) {
  return new Promise((resolve, reject) => {
    let size = 0;
    const chunks = [];
    req.on('data', (c) => {
      size += c.length;
      if (size > limit) { reject(new Error('too large')); req.destroy(); return; }
      chunks.push(c);
    });
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')));
    req.on('error', reject);
  });
}

// Vercel işlevlerinin kullandığı res.status().json() arayüzü.
function shim(res) {
  res.status = (code) => { res.statusCode = code; return res; };
  res.json = (obj) => {
    res.setHeader('Content-Type', 'application/json; charset=utf-8');
    res.end(JSON.stringify(obj));
  };
  return res;
}

async function handleApi(name, req, res) {
  if (!API_NAMES.has(name)) { res.statusCode = 404; res.end('Bulunamadı'); return; }
  try {
    const raw = req.method === 'POST' ? await readBody(req) : '';
    req.body = raw;
    const handler = require(path.join(PUBLIC, 'api', name + '.js'));
    await handler(req, shim(res));
  } catch (e) {
    console.error('api hatası:', name, e.message);
    if (!res.headersSent) { res.statusCode = 500; res.end(JSON.stringify({ error: 'Sunucu hatası.' })); }
  }
}

function serveFile(file, req, res) {
  const ext = path.extname(file).toLowerCase();
  res.setHeader('Content-Type', MIME[ext] || 'application/octet-stream');
  res.setHeader('Cache-Control', ['.html', '.js', '.json'].includes(ext) ? 'no-cache' : 'public, max-age=3600');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  if (file.includes(path.sep + 'admin' + path.sep)) res.setHeader('X-Robots-Tag', 'noindex');
  fs.createReadStream(file).on('error', () => { res.statusCode = 500; res.end(); }).pipe(res);
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://x');
  let pathname;
  try { pathname = decodeURIComponent(url.pathname); } catch { res.statusCode = 400; res.end(); return; }

  const m = pathname.match(/^\/api\/([a-z]+)\/?$/);
  if (m) { await handleApi(m[1], req, res); return; }
  if (pathname.startsWith('/api')) { res.statusCode = 404; res.end('Bulunamadı'); return; }
  if (req.method !== 'GET' && req.method !== 'HEAD') { res.statusCode = 405; res.end(); return; }

  let file = path.normalize(path.join(PUBLIC, pathname));
  if (file !== PUBLIC && !file.startsWith(PUBLIC + path.sep)) { res.statusCode = 403; res.end(); return; }
  let st;
  try { st = fs.statSync(file); } catch { st = null; }
  if (st && st.isDirectory()) {
    if (!pathname.endsWith('/')) { res.statusCode = 301; res.setHeader('Location', pathname + '/' + url.search); res.end(); return; }
    file = path.join(file, 'index.html');
    try { st = fs.statSync(file); } catch { st = null; }
  }
  if (!st || !st.isFile()) { res.statusCode = 404; res.setHeader('Content-Type', 'text/plain; charset=utf-8'); res.end('Bulunamadı'); return; }
  serveFile(file, req, res);
});

if (require.main === module) {
  server.listen(PORT, HOST, () => console.log(`POLAT R&D dinleniyor: http://${HOST}:${PORT}`));
  for (const sig of ['SIGINT', 'SIGTERM']) process.on(sig, () => process.exit(0));
}
module.exports = { server };
