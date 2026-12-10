'use strict';
// Upstash/Vercel KV REST istemcisi (bağımlılıksız) ve test için bellek içi eşdeğeri.
// Yalnızca kullandığımız komutlar: GET SET(EX,NX) DEL INCR EXPIRE HSET HGETALL HDEL MGET KEYS

function restStore(url, token) {
  return {
    async cmd(...args) {
      const r = await fetch(url, {
        method: 'POST',
        headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
        body: JSON.stringify(args.map(String)),
      });
      const j = await r.json();
      if (!r.ok || j.error) throw new Error(`KV hatası: ${j.error || r.status}`);
      return j.result;
    },
  };
}

function memoryStore(now = () => Date.now()) {
  const data = new Map(); // key -> {v, exp}
  const live = (k) => {
    const e = data.get(k);
    if (!e) return undefined;
    if (e.exp && e.exp <= now()) { data.delete(k); return undefined; }
    return e;
  };
  return {
    data,
    async cmd(...a) {
      const [c, ...r] = a.map((x, i) => (i === 0 ? String(x).toUpperCase() : String(x)));
      switch (c) {
        case 'GET': { const e = live(r[0]); return e ? e.v : null; }
        case 'SET': {
          const [k, v, ...opt] = r;
          let ex = 0, nx = false;
          for (let i = 0; i < opt.length; i++) {
            const o = opt[i].toUpperCase();
            if (o === 'EX') ex = Number(opt[++i]);
            if (o === 'NX') nx = true;
          }
          if (nx && live(k)) return null;
          data.set(k, { v, exp: ex ? now() + ex * 1000 : 0 });
          return 'OK';
        }
        case 'DEL': { let n = 0; for (const k of r) if (live(k)) { data.delete(k); n++; } return n; }
        case 'INCR': {
          const e = live(r[0]);
          const n = (e ? Number(e.v) : 0) + 1;
          data.set(r[0], { v: String(n), exp: e ? e.exp : 0 });
          return n;
        }
        case 'EXPIRE': { const e = live(r[0]); if (!e) return 0; e.exp = now() + Number(r[1]) * 1000; return 1; }
        case 'HSET': {
          const e = live(r[0]) || { v: {}, exp: 0 };
          for (let i = 1; i < r.length; i += 2) e.v[r[i]] = r[i + 1];
          data.set(r[0], e);
          return 1;
        }
        case 'HDEL': { const e = live(r[0]); if (!e) return 0; let n = 0; for (const f of r.slice(1)) if (f in e.v) { delete e.v[f]; n++; } return n; }
        case 'HGETALL': { const e = live(r[0]); return e ? Object.entries(e.v).flat() : []; }
        case 'MGET': return r.map((k) => { const e = live(k); return e ? e.v : null; });
        case 'KEYS': {
          const re = new RegExp('^' + r[0].replace(/[.+?^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '.*') + '$');
          return [...data.keys()].filter((k) => live(k) && re.test(k));
        }
        default: throw new Error(`Desteklenmeyen komut: ${c}`);
      }
    },
  };
}

// Kendi sunucusunda çalıştırmak için: bellek deposu + JSON dosyasına kalıcı kayıt (tek süreç).
// Yalnızca yazan komutlar dosyaya yazılır (kısa gecikmeyle, atomik: geçici dosya + yeniden adlandırma).
const WRITES = new Set(['SET', 'DEL', 'INCR', 'EXPIRE', 'HSET', 'HDEL']);
function fileStore(file, now = () => Date.now()) {
  const fs = require('fs');
  const path = require('path');
  const inner = memoryStore(now);
  try {
    const saved = JSON.parse(fs.readFileSync(file, 'utf8'));
    for (const [k, e] of saved) {
      if (!e.exp || e.exp > now()) inner.data.set(k, e);
    }
  } catch (e) {
    if (e.code !== 'ENOENT') throw new Error(`Veri dosyası okunamadı (${file}): ${e.message}`);
  }
  let timer = null;
  const flush = () => {
    timer = null;
    const tmp = file + '.tmp';
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.writeFileSync(tmp, JSON.stringify([...inner.data.entries()]), { mode: 0o600 });
    fs.renameSync(tmp, file);
  };
  return {
    data: inner.data,
    flush,
    async cmd(...a) {
      const r = await inner.cmd(...a);
      if (WRITES.has(String(a[0]).toUpperCase()) && !timer) timer = setTimeout(flush, 200);
      return r;
    },
  };
}

let shared;
function getStore() {
  if (shared) return shared;
  if (process.env.POLAT_DATA_FILE) {
    shared = fileStore(process.env.POLAT_DATA_FILE);
    process.on('exit', () => shared.flush());
    return shared;
  }
  const url = process.env.UPSTASH_REDIS_REST_URL || process.env.KV_REST_API_URL;
  const token = process.env.UPSTASH_REDIS_REST_TOKEN || process.env.KV_REST_API_TOKEN;
  if (!url || !token) throw new Error('Veritabanı ayarı yok (UPSTASH_REDIS_REST_URL / _TOKEN).');
  shared = restStore(url, token);
  return shared;
}

module.exports = { restStore, memoryStore, fileStore, getStore };
