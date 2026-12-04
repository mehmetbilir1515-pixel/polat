'use strict';
// POLAT R&D giriş çekirdeği. Tüm kurallar burada; api/*.js yalnızca HTTP kabuğudur.
//
// Kullanıcılar polat0001 … polat9999. İlk şifreler SEED_SECRET'tan deterministik türetilir
// (veritabanına 9999 kayıt yazmak gerekmez). Yönetici bir şifreyi sıfırlayınca/yenileyince
// o kullanıcı için veritabanına bir "geçersiz kılma" kaydı yazılır; ilk şifre artık geçmez.
// Tek oturum: bir hesap aynı anda tek cihazda açık olabilir (10 dk işaret gelmezse serbest kalır).

const crypto = require('node:crypto');

const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // 32 karakter; 0/O/1/I yok
const SESSION_TTL = 10 * 60;            // saniye: işaret (ping) kesilirse hesap serbest kalır
const USER_TOKEN_TTL = 7 * 24 * 3600;   // 7 günde bir yeniden giriş
const ADMIN_TOKEN_TTL = 12 * 3600;
const MAX_FAILS = 8;
const LOCK_SECONDS = 15 * 60;
const USER_RE = /^polat(\d{4})$/;

const sha256 = (s) => crypto.createHash('sha256').update(s).digest('hex');
const safeEq = (a, b) => {
  const x = Buffer.from(String(a)), y = Buffer.from(String(b));
  return x.length === y.length && crypto.timingSafeEqual(x, y);
};

/** Şifre: boşluk/tire silinir, büyük harfe çevrilir (telefonda yazım kolaylığı). */
function normalizePassword(p) {
  return String(p || '').replace(/[\s-]/g, '').toUpperCase();
}

function formatPassword(raw) {
  return raw.length === 10 ? `${raw.slice(0, 5)}-${raw.slice(5)}` : raw;
}

/** SEED_SECRET'tan kullanıcının ilk şifresi (10 karakter, 50 bit). tools/gen_users.py ile aynıdır. */
function initialPassword(secret, username) {
  const mac = crypto.createHmac('sha256', secret).update(username).digest();
  let out = '';
  for (let i = 0; i < 10; i++) out += ALPHABET[mac[i] % 32];
  return out;
}

function randomPassword() {
  let out = '';
  for (let i = 0; i < 10; i++) out += ALPHABET[crypto.randomInt(32)];
  return out;
}

function hashSecret(plain) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.scryptSync(plain, salt, 32).toString('hex');
  return JSON.stringify({ salt, hash });
}

function checkHash(stored, plain) {
  try {
    const { salt, hash } = JSON.parse(stored);
    return safeEq(crypto.scryptSync(plain, salt, 32).toString('hex'), hash);
  } catch { return false; }
}

function isUsername(u) {
  const m = USER_RE.exec(u);
  return !!m && Number(m[1]) >= 1 && Number(m[1]) <= 9999;
}

function allUsernames() {
  const a = [];
  for (let i = 1; i <= 9999; i++) a.push('polat' + String(i).padStart(4, '0'));
  return a;
}

function makeCore({ store, env = process.env, now = () => Date.now() }) {
  const cmd = (...a) => store.cmd(...a);
  const seed = () => {
    if (!env.SEED_SECRET) throw new Error('SEED_SECRET ayarı yok.');
    return env.SEED_SECRET;
  };
  const fail = (status, error) => ({ status, body: { error } });

  async function adminPasswordOk(plain) {
    const stored = await cmd('GET', 'admin:hash');
    if (stored) return checkHash(stored, plain);
    return !!env.ADMIN_PASSWORD && safeEq(plain, env.ADMIN_PASSWORD);
  }

  async function userPasswordOk(username, plain) {
    const norm = normalizePassword(plain);
    const override = await cmd('GET', 'u:' + username);
    if (override) return checkHash(override, norm);
    return safeEq(norm, initialPassword(seed(), username));
  }

  async function adminVersion() { return Number((await cmd('GET', 'admin:v')) || 0); }
  async function userVersion(u) { return Number((await cmd('GET', 'v:' + u)) || 0); }

  async function issueToken(info, ttl) {
    const token = crypto.randomBytes(32).toString('hex');
    await cmd('SET', 't:' + sha256(token), JSON.stringify(info), 'EX', ttl);
    return token;
  }

  async function throttle(ip, username) {
    const key = `rl:${ip}:${username}`;
    const n = await cmd('INCR', key);
    if (n === 1) await cmd('EXPIRE', key, LOCK_SECONDS);
    return n > MAX_FAILS;
  }

  async function login({ username, password, ip = '?' }) {
    const u = String(username || '').trim().toLowerCase();
    const pw = String(password || '');
    if (!u || !pw) return fail(400, 'Kullanıcı adı ve şifre gerekli.');
    const rl = `rl:${ip}:${u}`;
    const tries = Number((await cmd('GET', rl)) || 0);
    if (tries > MAX_FAILS) return fail(429, 'Çok fazla hatalı deneme. 15 dakika sonra tekrar deneyin.');

    if (u === 'admin') {
      if (!(await adminPasswordOk(pw))) {
        if (await throttle(ip, u)) return fail(429, 'Çok fazla hatalı deneme. 15 dakika sonra tekrar deneyin.');
        return fail(401, 'Kullanıcı adı veya şifre hatalı.');
      }
      const token = await issueToken({ u: 'admin', role: 'admin', v: await adminVersion() }, ADMIN_TOKEN_TTL);
      return { status: 200, body: { role: 'admin', user: 'admin', token, ttl: ADMIN_TOKEN_TTL } };
    }

    if (!isUsername(u) || !(await userPasswordOk(u, pw))) {
      if (await throttle(ip, u)) return fail(429, 'Çok fazla hatalı deneme. 15 dakika sonra tekrar deneyin.');
      return fail(401, 'Kullanıcı adı veya şifre hatalı.');
    }
    const v = await userVersion(u);
    const token = await issueToken({ u, role: 'user', v }, USER_TOKEN_TTL);
    const hash = sha256(token);
    // Hesap başka cihazda açıksa ikinci giriş engellenir (NX = yalnızca boşsa al).
    const got = await cmd('SET', 's:' + u, hash, 'EX', SESSION_TTL, 'NX');
    if (got !== 'OK') {
      await cmd('DEL', 't:' + hash);
      return fail(409, 'Bu hesap şu anda başka bir cihazda kullanılıyor.');
    }
    await cmd('DEL', rl);
    return { status: 200, body: { role: 'user', user: u, token, ttl: USER_TOKEN_TTL } };
  }

  /** Belirteci doğrular; geçerliyse {info, hash}, değilse null. Kullanıcıda oturum süresini yeniler. */
  async function authenticate(token, { refresh = true } = {}) {
    if (!token || typeof token !== 'string') return null;
    const hash = sha256(token);
    const raw = await cmd('GET', 't:' + hash);
    if (!raw) return null;
    const info = JSON.parse(raw);
    if (info.role === 'admin') {
      return info.v === (await adminVersion()) ? { info, hash } : null;
    }
    if (info.v !== (await userVersion(info.u))) return null;
    const cur = await cmd('GET', 's:' + info.u);
    if (cur === hash) {
      if (refresh) await cmd('EXPIRE', 's:' + info.u, SESSION_TTL);
    } else if (cur === null) {
      // Hesap işaret kesildiği için serbest kalmıştı ve kimse almadı: geri al.
      const got = await cmd('SET', 's:' + info.u, hash, 'EX', SESSION_TTL, 'NX');
      if (got !== 'OK') return null;
    } else {
      return null; // başka cihaz almış
    }
    return { info, hash };
  }

  async function ping({ token }) {
    const a = await authenticate(token);
    if (!a) return fail(401, 'Oturum sonlandırıldı.');
    return { status: 200, body: { ok: true, role: a.info.role, user: a.info.u } };
  }

  async function logout({ token }) {
    if (!token || typeof token !== 'string') return { status: 200, body: { ok: true } };
    const hash = sha256(token);
    const raw = await cmd('GET', 't:' + hash);
    if (raw) {
      const info = JSON.parse(raw);
      if (info.role === 'user' && (await cmd('GET', 's:' + info.u)) === hash) await cmd('DEL', 's:' + info.u);
      await cmd('DEL', 't:' + hash);
    }
    return { status: 200, body: { ok: true } };
  }

  // ---------------- yönetici ----------------
  async function requireAdmin(token) {
    const a = await authenticate(token, { refresh: false });
    return a && a.info.role === 'admin' ? a : null;
  }

  async function kickUser(u) {
    await cmd('INCR', 'v:' + u);
    await cmd('DEL', 's:' + u);
  }

  async function admin({ token, action, ...p }) {
    const a = await requireAdmin(token);
    if (!a) return fail(401, 'Yönetici oturumu gerekli.');
    const user = String(p.username || '').trim().toLowerCase();
    const needUser = () => (isUsername(user) ? null : fail(400, 'Geçersiz kullanıcı adı (polat0001 – polat9999).'));

    switch (action) {
      case 'list': {
        const q = String(p.q || '').trim().toLowerCase();
        const filter = String(p.filter || 'all');
        const page = Math.max(0, Number(p.page) || 0);
        const size = 50;
        const names = {};
        const flat = await cmd('HGETALL', 'names');
        for (let i = 0; i < flat.length; i += 2) names[flat[i]] = flat[i + 1];
        const active = new Set((await cmd('KEYS', 's:*')).map((k) => k.slice(2)));
        const changed = new Set((await cmd('KEYS', 'u:*')).map((k) => k.slice(2)));
        let list = allUsernames();
        if (q) list = list.filter((u) => u.includes(q) || (names[u] || '').toLowerCase().includes(q));
        if (filter === 'active') list = list.filter((u) => active.has(u));
        if (filter === 'changed') list = list.filter((u) => changed.has(u));
        if (filter === 'named') list = list.filter((u) => names[u]);
        const total = list.length;
        const rows = list.slice(page * size, page * size + size).map((u) => ({
          username: u, name: names[u] || '', active: active.has(u), changed: changed.has(u),
        }));
        return { status: 200, body: { total, page, size, rows, activeCount: active.size } };
      }
      case 'reset': { // yeni rastgele şifre üret, kullanıcıyı at
        const bad = needUser(); if (bad) return bad;
        const pw = randomPassword();
        await cmd('SET', 'u:' + user, hashSecret(pw));
        await kickUser(user);
        return { status: 200, body: { username: user, password: formatPassword(pw) } };
      }
      case 'set-password': { // yönetici şifreyi kendisi belirler, kullanıcıyı at
        const bad = needUser(); if (bad) return bad;
        const norm = normalizePassword(p.password);
        if (norm.length < 6) return fail(400, 'Şifre en az 6 karakter olmalı.');
        await cmd('SET', 'u:' + user, hashSecret(norm));
        await kickUser(user);
        return { status: 200, body: { username: user, password: String(p.password) } };
      }
      case 'kick': { // şifre aynı kalır, yalnızca oturum sonlanır
        const bad = needUser(); if (bad) return bad;
        await kickUser(user);
        return { status: 200, body: { ok: true } };
      }
      case 'restore-initial': { // ilk (Excel'deki) şifreye dön
        const bad = needUser(); if (bad) return bad;
        await cmd('DEL', 'u:' + user);
        await kickUser(user);
        return { status: 200, body: { username: user, password: formatPassword(initialPassword(seed(), user)) } };
      }
      case 'set-name': {
        const bad = needUser(); if (bad) return bad;
        const name = String(p.name || '').trim().slice(0, 80);
        if (name) await cmd('HSET', 'names', user, name); else await cmd('HDEL', 'names', user);
        return { status: 200, body: { ok: true } };
      }
      case 'change-admin-password': {
        const cur = String(p.current || ''), next = String(p.next || '');
        if (!(await adminPasswordOk(cur))) return fail(403, 'Mevcut yönetici şifresi hatalı.');
        if (next.length < 8) return fail(400, 'Yeni yönetici şifresi en az 8 karakter olmalı.');
        await cmd('SET', 'admin:hash', hashSecret(next));
        await cmd('INCR', 'admin:v'); // eski tüm yönetici oturumları düşer
        const token = await issueToken({ u: 'admin', role: 'admin', v: await adminVersion() }, ADMIN_TOKEN_TTL);
        return { status: 200, body: { ok: true, token } };
      }
      case 'logout-all-admins': { // yönetici şifresi başkasına geçtiyse: tüm yönetici oturumlarını düşür
        await cmd('INCR', 'admin:v');
        const token = await issueToken({ u: 'admin', role: 'admin', v: await adminVersion() }, ADMIN_TOKEN_TTL);
        return { status: 200, body: { ok: true, token } };
      }
      default: return fail(400, 'Bilinmeyen işlem.');
    }
  }

  return { login, ping, logout, admin };
}

module.exports = {
  makeCore, initialPassword, randomPassword, normalizePassword, formatPassword, isUsername,
  allUsernames, ALPHABET, SESSION_TTL,
};
