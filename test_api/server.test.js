'use strict';
// Kendi sunucuda çalışan paket (server/server.js + dosya deposu) için uçtan uca test.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { initialPassword } = require('../api/_lib/core');
const { fileStore } = require('../api/_lib/store');

const ROOT = path.join(__dirname, '..');
const SECRET = 'test-secret';

function prepare() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'polat-pkg-'));
  fs.copyFileSync(path.join(ROOT, 'server', 'server.js'), path.join(dir, 'server.js'));
  fs.cpSync(path.join(ROOT, 'site'), path.join(dir, 'public'), { recursive: true });
  fs.cpSync(path.join(ROOT, 'api'), path.join(dir, 'public', 'api'), { recursive: true });
  return dir;
}

function start(dir, port) {
  const child = spawn(process.execPath, [path.join(dir, 'server.js')], {
    env: { ...process.env, PORT: String(port), SEED_SECRET: SECRET, ADMIN_PASSWORD: 'test-admin', POLAT_DATA_FILE: path.join(dir, 'data', 'd.json') },
    stdio: ['ignore', 'pipe', 'inherit'],
  });
  return new Promise((resolve, reject) => {
    child.stdout.on('data', (b) => { if (String(b).includes('dinleniyor')) resolve(child); });
    child.on('error', reject);
  });
}
const stop = (child) => new Promise((r) => { child.on('exit', r); child.kill('SIGTERM'); });
const post = (port, name, body) => fetch(`http://127.0.0.1:${port}/api/${name}`, {
  method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body),
});

test('fileStore: yazılan veri yeniden açılışta korunur, süresi dolan atılır', async () => {
  const f = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'polat-fs-')), 'x.json');
  let t = 1000;
  const a = fileStore(f, () => t);
  await a.cmd('SET', 'k', 'v');
  await a.cmd('SET', 'gecici', '1', 'EX', 10);
  await a.cmd('HSET', 'h', 'a', '1');
  a.flush();
  t += 20_000;
  const b = fileStore(f, () => t);
  assert.equal(await b.cmd('GET', 'k'), 'v');
  assert.equal(await b.cmd('GET', 'gecici'), null);
  assert.deepEqual(await b.cmd('HGETALL', 'h'), ['a', '1']);
});

test('sunucu: site, yönetici girişi, kullanıcı oturumu kalıcılığı ve güvenlik', async () => {
  const dir = prepare();
  const port = 34000 + Math.floor(Math.random() * 1000);
  let child = await start(dir, port);
  try {
    const home = await fetch(`http://127.0.0.1:${port}/`);
    assert.equal(home.status, 200);
    assert.match(home.headers.get('content-type'), /text\/html/);
    const adm = await fetch(`http://127.0.0.1:${port}/admin`, { redirect: 'manual' });
    assert.equal(adm.status, 301);
    assert.equal((await fetch(`http://127.0.0.1:${port}/admin/`)).status, 200);
    assert.ok([403, 404].includes((await fetch(`http://127.0.0.1:${port}/..%2f..%2fetc/passwd`)).status));
    assert.equal((await fetch(`http://127.0.0.1:${port}/api/yok`)).status, 404);
    assert.equal((await fetch(`http://127.0.0.1:${port}/api/login`)).status, 405);

    const bad = await post(port, 'login', { username: 'admin', password: 'yanlis' });
    assert.equal(bad.status, 401);
    const ok = await post(port, 'login', { username: 'admin', password: 'test-admin' });
    assert.equal(ok.status, 200);
    assert.equal((await ok.json()).role, 'admin');

    const pw = initialPassword(SECRET, 'polat0001');
    const u1 = await post(port, 'login', { username: 'polat0001', password: pw });
    assert.equal(u1.status, 200);
    assert.equal((await post(port, 'login', { username: 'polat0001', password: pw })).status, 409);

    await new Promise((r) => setTimeout(r, 400)); // yazma gecikmesi
    await stop(child);
    child = await start(dir, port);
    // Oturum kaydı diskten geri yüklendi: aynı hesap hâlâ "kullanımda".
    assert.equal((await post(port, 'login', { username: 'polat0001', password: pw })).status, 409);
  } finally {
    await stop(child);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
