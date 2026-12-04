// POLAT R&D oturum yardımcıları (giriş sayfası, yönetici ekranı ve uygulama paylaşır).
// İki mod (site/config.js): eski yerel mod ve sunucu modu (kişiye özel hesap, tek oturum).
(function () {
  var script = document.currentScript;
  var ROOT = script ? new URL('.', script.src).href : location.href;
  var API = window.POLAT_API || '';
  var SERVER = !!API;
  var KEY = SERVER ? 'polat_rd_session' : 'polat_rd_auth_until';
  var DAYS = 7;
  var PING_MS = 60 * 1000;

  function read() {
    try { return JSON.parse(localStorage.getItem('polat_rd_session') || 'null'); } catch (e) { return null; }
  }

  function post(path, body, token) {
    return fetch(new URL(API + path, ROOT).href, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(Object.assign({}, body, token ? { token: token } : {})),
      keepalive: true,
    }).then(function (r) {
      return r.json().catch(function () { return {}; }).then(function (j) { return { status: r.status, body: j }; });
    });
  }

  window.polatServerMode = SERVER;
  window.polatRoot = ROOT;

  window.polatAuthValid = function () {
    try {
      if (!SERVER) return parseInt(localStorage.getItem(KEY) || '0', 10) > Date.now();
      var s = read();
      return !!(s && s.token && s.until > Date.now());
    } catch (e) { return false; }
  };

  window.polatSession = function () { return SERVER ? read() : null; };

  // Eski mod: yerel giriş. Sunucu modunda giriş polatServerLogin ile yapılır.
  window.polatLogin = function () {
    try { localStorage.setItem(KEY, String(Date.now() + DAYS * 24 * 60 * 60 * 1000)); } catch (e) {}
  };

  window.polatServerLogin = function (username, password) {
    return post('login', { username: username, password: password }).then(function (r) {
      if (r.status === 200) {
        try {
          localStorage.setItem('polat_rd_session', JSON.stringify({
            token: r.body.token, role: r.body.role, user: r.body.user,
            until: Date.now() + Math.min(r.body.ttl || 0, DAYS * 86400) * 1000,
          }));
        } catch (e) {}
      }
      return r;
    });
  };

  window.polatApi = function (path, body) {
    var s = read();
    return post(path, body, s && s.token);
  };

  function clear() { try { localStorage.removeItem(KEY); } catch (e) {} }

  window.polatLogout = function (reason) {
    var s = SERVER ? read() : null;
    if (s && s.token) { post('logout', {}, s.token).catch(function () {}); }
    clear();
    location.replace(ROOT + (reason ? '?m=' + reason : ''));
  };

  // Uygulamada: düzenli işaret. Sunucu oturumu sonlandırdıysa (şifre sıfırlama, başka cihaz) giriş sayfasına döner.
  window.polatStartHeartbeat = function () {
    if (!SERVER) return;
    function ping() {
      var s = read();
      if (!s || !s.token) { return; }
      post('ping', {}, s.token).then(function (r) {
        if (r.status === 401) { clear(); location.replace(ROOT + '?m=kicked'); }
      }).catch(function () { /* çevrimdışı: atma */ });
    }
    ping();
    setInterval(ping, PING_MS);
    document.addEventListener('visibilitychange', function () { if (!document.hidden) ping(); });
  };
})();
