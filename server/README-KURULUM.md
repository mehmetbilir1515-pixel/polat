# POLAT R&D — Sunucu Kurulum Notu (IT için)

Uygulama: web tabanlı hesaplama / makine bilgisi aracı. Bu paket, ek bağımlılık gerektirmeden **tek bir Node.js süreci** olarak çalışır
(statik site + küçük bir giriş API'si). Dış servis gerekmez; kullanıcı verisi yerel bir JSON dosyasında tutulur.

## Gereksinimler
- Node.js 18 veya üstü (LTS önerilir). `npm install` GEREKMEZ.
- Dışarıdan erişim için bir ters vekil (reverse proxy: nginx / IIS-ARR / Apache) ve HTTPS sertifikası.
- Hedef adres: `https://rd.polatas.com.tr` (alt alan adı; DNS kaydı BT'de).

## Kurulum
1. Klasörü sunucuya kopyalayın (örn. `/opt/polat-rd` veya `D:\polat-rd`).
2. `.env.example` dosyasını `.env` olarak kopyalayıp doldurun:
   - `SEED_SECRET` ve `ADMIN_PASSWORD`: uygulama sahibi (Mehmet Bilir) güvenli kanaldan verir. **Değiştirmeyin / yeniden üretmeyin**:
     SEED_SECRET değişirse tüm kullanıcıların ilk şifreleri değişir.
   - `PORT` (varsayılan 3000), `HOST` (varsayılan 127.0.0.1: yalnızca yerel; dışarıya ters vekil açar).
3. Başlatın: `node server.js` → "POLAT R&D dinleniyor: http://127.0.0.1:3000".
4. Kalıcı çalıştırma (biri yeterli):
   - Linux: systemd servisi (`ExecStart=/usr/bin/node /opt/polat-rd/server.js`, `WorkingDirectory=/opt/polat-rd`, `Restart=always`) veya `pm2 start server.js --name polat-rd`.
   - Windows: NSSM ya da `pm2` ile servis.
5. Ters vekili ayarlayın (nginx örneği):

```nginx
server {
    listen 443 ssl;
    server_name rd.polatas.com.tr;
    # ssl_certificate ... ; ssl_certificate_key ... ;
    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $remote_addr;   # önemli: istemci IP'sini DOĞRU iletin (yanlış denemelerde kilitleme bunu kullanır)
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```
   IIS için: URL Rewrite + ARR ile aynı mantık (`X-Forwarded-For` başlığı eklenmeli). HTTP→HTTPS yönlendirmesi önerilir.

## Veri ve yedek
- Kullanıcı verisi (şifre sıfırlamaları, oturumlar, yönetici şifresi): `data/polat-data.json` (veya `POLAT_DATA_FILE`). **Bu dosyayı yedekleyin.**
- Dosya yalnızca sunucu süreci tarafından okunup yazılmalı (izin: yalnızca servis hesabı). Tek süreç çalıştırın (birden fazla kopya açmayın).

## Güvenlik notları
- Paketteki dosyalar herkese açıktır (derlenmiş site); gizli değer yalnızca `.env` içindedir. `.env` ve `data/` klasörünü web üzerinden sunmayın
  (sunucu yalnızca `public/` klasörünü sunar).
- Yönetici ekranı: `https://rd.polatas.com.tr/admin/` (giriş sayfasında kullanıcı adı `admin`).
- Giriş denemeleri sınırlıdır (8 hatalı deneme → 15 dk kilit).

## Güncelleme
Yeni paket geldiğinde: servisi durdurun → `public/`, `server.js` dosyalarını değiştirin (`.env` ve `data/` kalsın) → servisi başlatın.

## Hızlı kontrol
- `https://rd.polatas.com.tr/` giriş sayfası açılmalı.
- Giriş: kullanıcı adı `admin` + `ADMIN_PASSWORD` → yönetici ekranı.
