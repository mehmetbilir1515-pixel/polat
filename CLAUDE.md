# CLAUDE.md

Bu dosya, bu depoda çalışan yapay zekâ asistanı için kuralları içerir.

## Onay politikası

- `git commit`, `git push`, dal birleştirme veya Pull Request açma işlemlerinden ÖNCE değişiklikleri kullanıcıya göster ve açık onay al.
- Onay olmadan GitHub'a hiçbir şey gönderme.
- Dosya silme veya geçmişi yeniden yazma (force push, reset --hard) işlemlerini önce sor.

## Proje

- Uygulama adı: **POLAT R&D** — Android ve iOS için mobil hesaplama araçları uygulaması.
- Teknoloji: Flutter (Dart). Paket adı: `polat_rd`.
- İlk araç seti, santrifüj ve mekanik hesaplayıcılardır: G-Force (RCF), diferansiyel hız, debi dönüştürücü, kasnak hızı, kayış uzunluğu, throughput, kasnak boyutu.
- Kullanıcı Windows 11 kullanıyor; komut örneklerinde PowerShell uyumluluğunu gözet. Kullanıcı mümkün olduğunca fareyle ilerlemeyi tercih ediyor; terminal gerektiren adımları en aza indir.

## Yapı

- `lib/calculators/`: saf hesaplama fonksiyonları (arayüzden bağımsız, test edilebilir). Geçersiz girdide `CalculationException` fırlatır.
- `lib/models/calculator_spec.dart`: araç tanımı modelleri (girdi alanları, birimler, sonuçlar).
- `lib/calculator_specs.dart`: 7 aracın arayüz tanımları. Yeni araç = yeni hesap fonksiyonu + yeni `CalculatorSpec` + test.
- `lib/screens/`: ana ekran, tanımdan otomatik üretilen hesaplama ekranı ve özel `mass_balance_screen.dart` (dekantör kütle denkliği; anlık hesap, bölümlü sayfa).
- `lib/calculators/mass_balance.dart`: dekantör kütle denkliği. C = F·(f − s)/(c − s). "Yakalama verimi" (besleme−sentrat)/besleme formülüyle verilir (kullanıcının hesap sayfasıyla uyumlu); kütle bazlı katı geri kazanımı ayrıca gösterilir.
- `lib/calculators/decanter_3000g.dart` ve `lib/screens/decanter_3000g_screen.dart`: Dekantör 3000G Verileri kontrol ekranı (eski adı POLAT DECANTER 3000G). Model verisi ve kurallar kullanıcının HTML sayfasından alınmıştır (limit >= hedef devir ise geçer; Sb ≥ 1,5, Sf ≥ 1,3). Veri değişirse HTML'deki tablo kaynak alınır ve `test/decanter_3000g_test.dart` beklentileri HTML'in kendi koduyla yeniden üretilir.
- `lib/calculators/decanter_specs.dart` ve `lib/screens/decanter_specs_screen.dart`: model seçince çalışma devri, gövde devri, hidrolik kapasite, katı çıkış çapı ve helezon boru çapını gösteren ekran (veri kullanıcının tablolarından; çaplar `DiameterSet` ile, 10°/15° modellerde iki kayıt, tek model girişinde birlikte gösterilir). `lib/widgets/model_selector.dart`: iki ekranın ortak model seçicisi. Yeni model eklenirse hem `decanter_specs.dart` hem (varsa) `decanter_3000g.dart` güncellenmeli; testler maks. devrin tutarlılığını kontrol eder.
- `lib/calculators/bearing_lubrication.dart` ve `lib/screens/{bearing_lubrication,scroll_bearing_lubrication,main_bearing_lubrication}_screen.dart`: Dekantör Yağlama Bilgisi. Akış: Main/Helezon Rulmanı → (Endüstriyel | Zeytinyağı) → model. Veri kullanıcının "Rulman Yağlama Bilgisi" HTML'inden alınmıştır; o HTML'deki başlıklar "helezon rulmanları" olduğundan **Helezon Rulmanı** verisidir. **Main Bearing verisi kullanıcıdan gelecek**; gelince `main_bearing_lubrication_screen.dart` Helezon Rulmanı ekranıyla aynı akışa getirilir. Veri satırları HTML'den Node ile üretilir, test beklentileri de oradan çıkarılır (elle yazma).
- `lib/calculators/rotation_direction.dart` ve `lib/screens/rotation_direction_screen.dart`: Dekantör Motor Dönüş Yönü. Veri kullanıcının "Dekantör Dönüş Yönü Talimatı" (AG-TL-09 Rev.04) HTML'inden alınmıştır (40 satır; model, şanzıman, motor, yön, açıklama). Satırlar HTML'den Node ile üretilir; test beklentileri (216 süzgeç birleşiminin kayıt sayısı + satır içerikleri) HTML'in kendi `renderTable()` kodu DOM taklidiyle çalıştırılarak çıkarılır (elle yazma). Veri değişirse yeniden üret.
- `lib/calculators/drive_config.dart` ve `lib/screens/drive_config_screen.dart`: Dekantör Şanzıman Motor Bilgisi. Veri kullanıcının "DEKANTÖR MODELLER - ŞANZ.MOTOR BİLGİSİ" Excel dosyasındaki "Konfigürasyon" sayfasından alınmıştır (87 satır; boşluklar temizlenir, birebir aynı 6 satır tek kayda iner -> 81 kayıt). Kullanıcı yalnızca A sütununu (seri kodu, tambur çapı) seçer; aynı seçimin tüm satırları kart olarak listelenir. Satırlar Excel'den betikle üretilir; test beklentileri ham XML'den ayrı bir betikle çıkarılır (elle yazma). Excel'deki "X" tire, "YOK" olduğu gibi gösterilir. `ModelSelector` başlığı parametredir. Excel değişirse yeniden üret.
- `lib/calculators/gearbox_torque.dart` ve `lib/screens/gearbox_torque_screen.dart`: Şanzıman Tork ve Yağlama Bilgisi (eski adı Şanzıman Tork Bilgisi). Şanzıman tipini seçince maks. tork dayanımı (Nm), yağ bilgisi (Gres/Sıvı), yağ miktarı (gres kg, sıvı L) ve her seçimin altında sabit gres/sıvı yağ kodu bilgisi gösterilir. Veri kullanıcının gönderdiği "Şanzıman Tipi / Şanzıman Torku / Yağ Bilgisi / Yağ Miktarı" tablosundan alınmıştır (28 şanzıman, tablo sırasıyla); satırlar tablodan betikle üretilir, test beklentileri tablonun ham metninden ayrıca ayrıştırılır. Test ayrıca `drive_config.dart` içindeki şanzıman tipi/tork değerleriyle tutarlılığı doğrular. Tablo değişirse yeniden üret. "Maks. Tork Dayanımı" kartındaki "Canlı Tork Değerini Hesapla" düğmesi `lib/widgets/live_torque_panel.dart` panelini açar (invertör tork % → motor ve şanzıman çıkış momenti, kullanım oranı, limite denk gelen %, hızlı karşılaştırma); formüller kullanıcının "Motor – Şanzıman Tork Hesaplayıcı" HTML'inden, saf hesap `lib/calculators/live_torque.dart` (test: `test/live_torque_test.dart`, beklentiler bağımsız Python betiğinden). Limit seçilen şanzımandan, oran yalnızca tek sayılı adlardan (ZS612/87 → 87) otomatik gelir, aksi halde HTML'deki 59; nominal moment/verim/% HTML başlangıç değerleridir (240,4 Nm, %95, %50).
- `lib/calculators/gearbox_lubrication_guide.dart`, `lib/calculators/lubrication_figures.dart` ve `lib/widgets/gearbox_lubrication_guide.dart`: Şanzıman Tork ve Yağlama Bilgisi ekranının altındaki yağlama kılavuzu (kullanıcının "Teknik Kılavuz ve Yağlayıcılar" HTML'i: yağ banyosu ile yağlama, gres yağlama, önerilen yağlayıcılar). Metin/tablo verisi ve SVG şekil koordinatları (Şekil 2 ve Şek. 6; `CustomPaint` ile çizilir) HTML'den betikle üretilir; `test/gearbox_lubrication_guide_test.dart` beklentileri HTML'den bs4 ile ayrıca çıkarılmıştır (elle yazma). HTML değişirse yeniden üret.
- `lib/calculators/olive_decanter_params.dart`, `olive_decanter_filter.dart`, `olive_decanter_figures.dart` ve `lib/screens/olive_decanter_params_screen.dart`: Zeytinyağı Dekantör Çalışma Parametreleri (ana ekranda EN ÜSTTE). Akış: PX Serisi / PXZ Serisi seçimi (Excel sayfa adlarıyla: "PX ÇALIŞMA DEĞERLERİ", "PXZ ÇALIŞMA DEĞERLERİ") → seri ekranı: tüm satırlar kart olarak listelenir, yalnızca "Dekantör Modeli" ve "Faz" ile süzülür (varsayılan süzme yok; ipucu "... SEÇİNİZ...", ilk seçenek "Tümü"). Altında "Ürün Giriş Borusu" ve "Su Ayar Sacı" ölçü şekilleri (`FigureView`). Veri kullanıcının "PX-PXZ DEKANTÖR ÇALIŞMA DEĞERLERİ" Excel dosyasından betikle üretilir (PX 32 satır/20 sütun, PXZ 16 satır/23 sütun); hücre değerleri HİÇ değiştirilmez (Excel'in gösterdiği biçim, ondalık virgül; boş hücre `null`, kartta gösterilmez). PXZ'de Faz hücresi "3"/"2" olduğundan yalnızca filtre listesinde "3 FAZ"/"2 FAZ" etiketi kullanılır. Şekil koordinatları kullanıcının SVG'lerinden betikle üretilir (`FigureShape`'e rrect/path/renk eklendi). Test beklentileri ham XML'den ayrı betikle çıkarılır (Excel 15 anlamlı basamak kuralı). İstisna (kullanıcı düzeltmesi, 2026-11-30): "PXZ 500" 2 FAZ satırında Su Ayar Sacı Ölçüsü 286, Kapak Üstü Arası 100 (Excel'deki eski 358/64 yerine); veri dosyası ve test beklentisi buna göre. Excel/SVG değişirse yeniden üret.
- Ana ekran sırası `lib/screens/home_screen.dart` içindeki `buildHomeEntries()` ile belirlenir (14 kart: zeytinyağı dekantör çalışma parametreleri, model değerleri, diferansiyel hız, şanzıman motor bilgisi, şanzıman tork ve yağlama, G-Force, motor dönüş yönü, kayış uzunluğu, kasnak, 3000G verileri, yağlama, kütle denkliği, kuru katı madde, debi); sıra kullanıcıya aittir, `test/widget_test.dart` sırayı doğrular. Kasnak boyutu ve kasnak hızı tek "Kasnak Hesaplayıcı" ekranıdır (iki mod). `Santrifüj Throughput` adı artık "Kuru Katı Madde Hesaplayıcı". Debi dönüştürücüde varsayılan birim m³/h, 13 birim (`flow_rate.dart`). Çoklu mod için `NumberFieldSpec/ChoiceFieldSpec.showWhen` ve `ChoiceFieldSpec.defaultValue` kullanılır.
- Birimler: debi m³/h, yoğunluk kg/m³ (throughput ve kütle denkliği). ABD birimleri (GPM, lb/gal) yalnızca debi dönüştürücüde bulunur.
- `lib/theme.dart`: renk teması. Ana renk RAL 5004 (siyah mavi), vurgu rengi RAL 1003 (sinyal sarısı).
- Tasarım sistemi (Apple HIG / apple-design ilhamlı; yalnızca arayüz, veri ve renk kodları değişmez): `lib/theme.dart` açık tema (renkler birebir korunur) ve türetilmiş koyu tema (`ThemeMode.system`), boyuta özgü harf aralığı, yuvarlatılmış kart/alan/düğme, iOS tarzı sayfa geçişi (kenardan geri kaydırma). Açık temadaki sabit gri tonlar `mutedColor/subtleColor/noteBlueColor/footnoteColor(context)` ile okunur (açıkta eski değerler, koyuda okunur karşılıkları); ekranlarda yeni sabit gri yazma. `lib/design/motion.dart`: `PressableScale` (dokunma anında yaylı geri bildirim, kesilebilir), `EntranceFade` (zamanlayıcısız sıralı belirme), `reduceMotion(context)` (hareketi azalt açıkken kayma/ölçek yok). Tema seçimi: `lib/theme_controller.dart` (`themeModeNotifier`, varsayılan AÇIK; Ana ekran AppBar'ındaki "Görünüm" menüsünden Açık/Koyu/Sistem; `shared_preferences` ile saklanır). `ModelSelector` boşken "<BAŞLIK>..." ipucunu gösterir (ör. "ŞANZIMAN TİPİ SEÇİNİZ..."). Test: `test/theme_test.dart`.
- `assets/icon/`: P harfi logosu (uygulama simgesi). CI, `flutter_launcher_icons` ile Android/iOS simgelerini üretir.
- Terminoloji: arayüzde "kasa" yerine **"tambur"** yazılır (G-Force aracında "Tambur iç çapı").
- `test/`: birim ve widget testleri.
- `.github/workflows/android.yml`: testleri çalıştırır ve Android APK'yı bulutta derler.
- `.github/workflows/ios.yml`: iOS sürümünü macOS'ta derler (imzasız .ipa).
- `.github/workflows/pages.yml`: GitHub Pages'e yayınlar. Kök sayfa `site/index.html` (telefona göre yönlendiren paylaşım sayfası), `/app/` Flutter web (iPhone için PWA), `/polat-rd.apk` Android APK. Adres `https://mehmetbilir1515-pixel.github.io/polat/`.
- `site/index.html`: paylaşım sayfası. Alan adı ayarı kullanıcı tarafından yapılmadıkça şirket alan adına (polatas.com.tr) dokunma; hedef adres `rd.polatas.com.tr`, DNS kaydı BT tarafından eklenecek.

## Çalışma biçimi

- Küçük, anlaşılır adımlarla ilerle; büyük değişikliklerden önce kısa bir plan sun.
- Yeni davranış eklerken ilgili testi de yaz. Test beklentilerini koddan değil, bağımsız bir hesaptan (ör. ayrı bir referans betik) türet.
- Yanıtlar ve açıklamalar Türkçe olsun; kod ve değişken adları İngilizce kalsın. Arayüz metinleri Türkçe.
- Gizli bilgileri (API anahtarı, parola, imzalama anahtarı) asla koda veya commit'e koyma.
- centrifugeco.com sitesinden yalnızca hangi araçların var olduğu ve genel girdi/çıktı mantığı referans alınır; sitenin metinleri, tasarımı veya görselleri kopyalanmaz.
- Bulut çalışma alanında Flutter SDK indirilemiyor; Dart kodu orada çalıştırılamaz. Doğrulama GitHub Actions üzerinde yapılır; Actions sonucunu kontrol etmeden "çalışıyor" deme.

## Komutlar

```powershell
flutter create --platforms=android,ios --org com.polat --project-name polat_rd .   # android/ ve ios/ klasörlerini üretir (bir kez)
flutter pub get
flutter test                  # testleri çalıştır
flutter run                   # bağlı cihaz veya emülatörde çalıştır
flutter build apk --release   # Android APK
```
