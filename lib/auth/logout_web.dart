import 'dart:js_interop';

@JS('polatLogout')
external void _polatLogout();

/// Web uygulaması giriş sayfasının arkasında çalışır; çıkış düğmesi gösterilir.
const bool logoutSupported = true;

/// Oturumu siler ve giriş sayfasına döner (`site/auth.js`).
void logout() => _polatLogout();
