'use strict';
// Sunucu kuralları testi. İlk şifre beklentileri tools/gen_users.py'nin Python (hmac) hesabından,
// koddan bağımsız üretilmiştir (SEED_SECRET=test-secret).
const test = require('node:test');
const assert = require('node:assert/strict');
const { makeCore, initialPassword, allUsernames, normalizePassword } = require('../api/_lib/core');
const { memoryStore } = require('../api/_lib/store');

const ENV = { SEED_SECRET: 'test-secret', ADMIN_PASSWORD: 'mbilir' };
function setup() {
  let t = 1_000_000;
  const clock = { now: () => t, advance: (s) => { t += s * 1000; } };
  const store = memoryStore(clock.now);
  const core = makeCore({ store, env: ENV, now: clock.now });
  return { core, store, clock };
}
const L = (core, username, password, ip = '1.1.1.1') => core.login({ username, password, ip });

test('ilk şifreler Python hesabıyla aynı ve 9999 kullanıcıda tekrarsız', () => {
  assert.equal(initialPassword('test-secret', 'polat0001'), '3P7HRUL9BB');
  assert.equal(initialPassword('test-secret', 'polat0042'), 'GDZ4C9QCZH');
  assert.equal(initialPassword('test-secret', 'polat9999'), 'ZHJZ5UUW2B');
  const set = new Set(allUsernames().map((u) => initialPassword('test-secret', u)));
  assert.equal(set.size, 9999);
});

test('şifre normalleştirme: tire, boşluk, küçük harf', () => {
  assert.equal(normalizePassword(' 3p7hr-ul9bb '), '3P7HRUL9BB');
});

test('doğru giriş, yanlış şifre, geçersiz kullanıcı', async () => {
  const { core } = setup();
  const first = await L(core, 'polat0001', '3P7HR-UL9BB');
  assert.equal(first.status, 200);
  await core.logout({ token: first.body.token });
  assert.equal((await L(core, 'polat0002', '3P7HRUL9BB')).status, 401);
  assert.equal((await L(core, 'polat0000', 'x')).status, 401);
  assert.equal((await L(core, 'polat10000', 'x')).status, 401);
  assert.equal((await L(core, 'POLAT0001', '3p7hrul9bb', '2.2.2.2')).status, 200); // büyük/küçük harf farkı yok
});

test('tek oturum: ikinci giriş engellenir; çıkış sonrası girilir', async () => {
  const { core } = setup();
  const a = await L(core, 'polat0001', '3P7HRUL9BB');
  assert.equal(a.status, 200);
  const b = await L(core, 'polat0001', '3P7HRUL9BB', '3.3.3.3');
  assert.equal(b.status, 409);
  await core.logout({ token: a.body.token });
  assert.equal((await L(core, 'polat0001', '3P7HRUL9BB', '3.3.3.3')).status, 200);
});

test('işaret (ping) oturumu canlı tutar; 10 dk kesilirse hesap serbest kalır', async () => {
  const { core, clock } = setup();
  const a = await L(core, 'polat0001', '3P7HRUL9BB');
  clock.advance(8 * 60);
  assert.equal((await core.ping({ token: a.body.token })).status, 200);
  clock.advance(8 * 60);
  assert.equal((await core.ping({ token: a.body.token })).status, 200);
  assert.equal((await L(core, 'polat0001', '3P7HRUL9BB', '4.4.4.4')).status, 409);
  clock.advance(11 * 60); // işaret yok
  const b = await L(core, 'polat0001', '3P7HRUL9BB', '4.4.4.4');
  assert.equal(b.status, 200);
  assert.equal((await core.ping({ token: a.body.token })).status, 401); // eski cihaz atıldı
  assert.equal((await core.ping({ token: b.body.token })).status, 200);
});

test('işaret kesilse de kimse almadıysa aynı cihaz hesabı geri alır', async () => {
  const { core, clock } = setup();
  const a = await L(core, 'polat0001', '3P7HRUL9BB');
  clock.advance(30 * 60);
  assert.equal((await core.ping({ token: a.body.token })).status, 200);
  assert.equal((await L(core, 'polat0001', '3P7HRUL9BB', '5.5.5.5')).status, 409);
});

test('7 gün sonra belirteç geçersiz', async () => {
  const { core, clock } = setup();
  const a = await L(core, 'polat0001', '3P7HRUL9BB');
  clock.advance(7 * 24 * 3600 + 5);
  assert.equal((await core.ping({ token: a.body.token })).status, 401);
});

test('deneme sınırı: 8 hatadan sonra doğru şifre bile 15 dk kilitli', async () => {
  const { core, clock } = setup();
  for (let i = 0; i < 9; i++) await L(core, 'polat0001', 'YANLIS');
  assert.equal((await L(core, 'polat0001', '3P7HRUL9BB')).status, 429);
  assert.equal((await L(core, 'polat0001', '3P7HRUL9BB', '9.9.9.9')).status, 200); // başka IP etkilenmez
  clock.advance(16 * 60);
  assert.equal((await L(core, 'polat0001', '3P7HRUL9BB')).status, 200); // kilit açıldı (diğer oturum 10 dk işaretsiz kaldığı için serbest)
});

async function adminToken(core) {
  const r = await L(core, 'admin', 'mbilir', '7.7.7.7');
  assert.equal(r.status, 200);
  assert.equal(r.body.role, 'admin');
  return r.body.token;
}

test('yönetici: yanlış şifre reddedilir, kullanıcı belirteci yönetici işlemi yapamaz', async () => {
  const { core } = setup();
  assert.equal((await L(core, 'admin', 'baska')).status, 401);
  const u = await L(core, 'polat0001', '3P7HRUL9BB');
  assert.equal((await core.admin({ token: u.body.token, action: 'list' })).status, 401);
});

test('yönetici: şifre sıfırla -> kullanıcı atılır, eski şifre geçmez, yeni şifre girer', async () => {
  const { core } = setup();
  const u = await L(core, 'polat0001', '3P7HRUL9BB');
  const at = await adminToken(core);
  const r = await core.admin({ token: at, action: 'reset', username: 'polat0001' });
  assert.equal(r.status, 200);
  assert.match(r.body.password, /^[A-Z2-9]{5}-[A-Z2-9]{5}$/);
  assert.equal((await core.ping({ token: u.body.token })).status, 401);
  assert.equal((await L(core, 'polat0001', '3P7HRUL9BB', '8.8.8.8')).status, 401);
  assert.equal((await L(core, 'polat0001', r.body.password, '8.8.8.8')).status, 200);
});

test('yönetici: kendi şifresini ver, sonra ilk şifreye dön', async () => {
  const { core } = setup();
  const at = await adminToken(core);
  assert.equal((await core.admin({ token: at, action: 'set-password', username: 'polat0007', password: 'abc' })).status, 400);
  assert.equal((await core.admin({ token: at, action: 'set-password', username: 'polat0007', password: 'Yeni-Sifre1' })).status, 200);
  assert.equal((await L(core, 'polat0007', 'yenisifre1')).status, 200);
  const first = initialPassword('test-secret', 'polat0007');
  await core.admin({ token: at, action: 'restore-initial', username: 'polat0007' });
  assert.equal((await L(core, 'polat0007', first, '6.6.6.6')).status, 200);
});

test('yönetici: kick şifreyi değiştirmeden oturumu bitirir', async () => {
  const { core } = setup();
  const u = await L(core, 'polat0001', '3P7HRUL9BB');
  const at = await adminToken(core);
  await core.admin({ token: at, action: 'kick', username: 'polat0001' });
  assert.equal((await core.ping({ token: u.body.token })).status, 401);
  assert.equal((await L(core, 'polat0001', '3P7HRUL9BB', '2.2.2.2')).status, 200);
});

test('yönetici: liste, aktiflik, isim, arama, süzgeç', async () => {
  const { core } = setup();
  await L(core, 'polat0001', '3P7HRUL9BB');
  const at = await adminToken(core);
  await core.admin({ token: at, action: 'set-name', username: 'polat0001', name: 'Mehmet Bilir' });
  let r = await core.admin({ token: at, action: 'list' });
  assert.equal(r.body.total, 9999);
  assert.equal(r.body.rows.length, 50);
  assert.deepEqual(r.body.rows[0], { username: 'polat0001', name: 'Mehmet Bilir', active: true, changed: false });
  r = await core.admin({ token: at, action: 'list', q: 'mehmet' });
  assert.equal(r.body.total, 1);
  r = await core.admin({ token: at, action: 'list', filter: 'active' });
  assert.equal(r.body.total, 1);
  r = await core.admin({ token: at, action: 'list', q: '0042' });
  assert.equal(r.body.rows[0].username, 'polat0042');
});

test('yönetici şifresi değişimi: eski şifre ve eski yönetici oturumları geçersiz', async () => {
  const { core } = setup();
  const t1 = await adminToken(core);
  const t2r = await L(core, 'admin', 'mbilir', '1.2.3.4');
  const bad = await core.admin({ token: t1, action: 'change-admin-password', current: 'yanlis', next: 'YeniGucluSifre1' });
  assert.equal(bad.status, 403);
  assert.equal((await core.admin({ token: t1, action: 'change-admin-password', current: 'mbilir', next: 'kisa' })).status, 400);
  const ok = await core.admin({ token: t1, action: 'change-admin-password', current: 'mbilir', next: 'YeniGucluSifre1' });
  assert.equal(ok.status, 200);
  assert.equal((await core.admin({ token: t2r.body.token, action: 'list' })).status, 401); // diğer yönetici oturumu düştü
  assert.equal((await core.admin({ token: ok.body.token, action: 'list' })).status, 200);
  assert.equal((await L(core, 'admin', 'mbilir', '5.5.5.5')).status, 401);
  assert.equal((await L(core, 'admin', 'YeniGucluSifre1', '5.5.5.5')).status, 200);
});

test('yönetici: tüm yönetici oturumlarını düşür', async () => {
  const { core } = setup();
  const t1 = await adminToken(core);
  const t2 = (await L(core, 'admin', 'mbilir', '1.2.3.4')).body.token;
  const r = await core.admin({ token: t1, action: 'logout-all-admins' });
  assert.equal((await core.admin({ token: t2, action: 'list' })).status, 401);
  assert.equal((await core.admin({ token: t1, action: 'list' })).status, 401);
  assert.equal((await core.admin({ token: r.body.token, action: 'list' })).status, 200);
});
