// POLAT R&D oturum yardımcıları (giriş sayfası ve uygulama paylaşır).
// Oturum 7 gün geçerlidir; süre dolunca yeniden giriş istenir.
(function () {
  var KEY = 'polat_rd_auth_until';
  var DAYS = 7;
  window.polatAuthValid = function () {
    try {
      var until = parseInt(localStorage.getItem(KEY) || '0', 10);
      return until > Date.now();
    } catch (e) { return false; }
  };
  window.polatLogin = function () {
    try { localStorage.setItem(KEY, String(Date.now() + DAYS * 24 * 60 * 60 * 1000)); } catch (e) {}
  };
  window.polatLogout = function () {
    try { localStorage.removeItem(KEY); } catch (e) {}
    location.replace('../');
  };
})();
