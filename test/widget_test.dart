import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polat_rd/app.dart';
import 'package:polat_rd/screens/home_screen.dart';

import 'auto_differential_expected.dart';

/// Ana ekran listesi tembel kurulur: kartı önce kurdurur, sonra ekrana tam getirir
/// (kurulmuş ama ekranın dışında kalan karta dokunmak boşa gider).
Future<void> _scrollToHomeTile(WidgetTester tester, String title) async {
  await tester.scrollUntilVisible(
    find.text(title),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.text(title));
  await tester.pumpAndSettle();
}

/// Ana ekran kartını (tembel listede) görünür alana getirip açar.
Future<void> _openHomeTile(WidgetTester tester, String title) async {
  await _scrollToHomeTile(tester, title);
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Ana ekran başlığı ve ilk ekran görünür', (tester) async {
    await tester.pumpWidget(const PolatApp());

    expect(find.text('POLAT R&D'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget); // P logosu
    expect(find.text('Zeytinyağı Dekantör Çalışma Parametreleri'), findsOneWidget); // 1. ekran
    expect(find.text('Dekantör Model Değerleri'), findsOneWidget); // 2. ekran
  });

  testWidgets('İmza: ana ekran listesinin altında ve Görünüm menüsünde "Designed by Mehmet Bilir" görünür', (tester) async {
    await tester.pumpWidget(const PolatApp());

    String plain(Finder f) => tester.widget<Text>(f).textSpan!.toPlainText();
    final signature = find.byKey(const ValueKey('designer-signature'));

    // Liste tembel kurulur: en alta kaydırınca imza görünür.
    await tester.scrollUntilVisible(signature, 300, scrollable: find.byType(Scrollable).first);
    expect(plain(signature), 'Designed by Mehmet Bilir');

    // Görünüm menüsünde de küçük imza vardır.
    await tester.scrollUntilVisible(find.byTooltip('Görünüm'), -300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byTooltip('Görünüm'));
    await tester.pumpAndSettle();
    final inSheet = find.descendant(of: find.byType(BottomSheet), matching: signature);
    expect(inSheet, findsOneWidget);
    expect(plain(inSheet), 'Designed by Mehmet Bilir');
  });

  test('Ana ekran sırası kullanıcının belirlediği sıradadır (15 ekran)', () {
    // Kasnak boyutu ve kasnak hızı tek ekranda birleşti (9. ekran).
    const expected = [
      'Zeytinyağı Dekantör Çalışma Parametreleri',
      'Dekantör Model Değerleri',
      'Diferansiyel Hız Hesaplayıcı',
      'Dekantör Şanzıman Motor Bilgisi',
      'Şanzıman Tork ve Yağlama Bilgisi',
      'G-Force (RCF) Hesaplayıcı',
      'Tolerans Zinciri',
      'Dekantör Motor Dönüş Yönü',
      'Kayış Uzunluğu Hesaplayıcı',
      'Kasnak Hesaplayıcı',
      'Dekantör 3000G Verileri',
      'Dekantör Yağlama Bilgisi',
      'Dekantör Kütle Denkliği',
      'Kuru Katı Madde Hesaplayıcı',
      'Debi Dönüştürücü',
    ];
    expect([for (final e in buildHomeEntries()) e.title], expected);
  });

  testWidgets('Zeytinyağı dekantör parametreleri: PXZ seç, model ve faza göre süz', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Zeytinyağı Dekantör Çalışma Parametreleri');
    expect(find.text('PX Serisi Dekantörler'), findsOneWidget);
    expect(find.text('PX ÇALIŞMA DEĞERLERİ'), findsOneWidget);
    expect(find.text('PXZ ÇALIŞMA DEĞERLERİ'), findsOneWidget);

    await tester.tap(find.text('PXZ Serisi Dekantörler'));
    await tester.pumpAndSettle();

    // Süzme yokken PXZ sayfasının 16 satırının tamamı listelenir; ipuçları boş gelmez.
    expect(find.text('16 kayıt'), findsOneWidget);
    expect(find.text('DEKANTÖR MODELİ SEÇİNİZ...'), findsOneWidget);
    expect(find.text('FAZ SEÇİNİZ...'), findsOneWidget);

    // Model: PXZ 100 (2 faz kaydı)
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('PXZ 100').last);
    await tester.pumpAndSettle();
    expect(find.text('2 kayıt'), findsOneWidget);

    // Faz: 3 FAZ -> tek kayıt (MZ3007F, helezon devri 2096)
    await tester.tap(find.byType(DropdownButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 FAZ').last);
    await tester.pumpAndSettle();
    expect(find.text('1 kayıt'), findsOneWidget);
    expect(find.text('MZ3007F'), findsOneWidget);
    expect(find.text('2096'), findsOneWidget);
    expect(find.text('ürün giriş boyu sabittir'), findsOneWidget);

    // Çalışma parametrelerinin altında iki ölçü gösterimi bulunur.
    await tester.scrollUntilVisible(
      find.text('Su Ayar Sacı Ölçü Gösterimi'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ürün Giriş Borusu Ölçü Gösterimi'), findsOneWidget);
    expect(find.text('Su Ayar Sacı Ölçü Gösterimi'), findsOneWidget);
  });

  testWidgets('Zeytinyağı dekantör parametreleri: PX seç, hücre değerleri olduğu gibi', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Zeytinyağı Dekantör Çalışma Parametreleri');
    await tester.tap(find.text('PX Serisi Dekantörler'));
    await tester.pumpAndSettle();
    expect(find.text('32 kayıt'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('PX 5').last);
    await tester.pumpAndSettle();
    expect(find.text('2 kayıt'), findsOneWidget);
    expect(find.text('PX 5 dekantör 3 faz çalıştırılamaz.'), findsOneWidget);
    expect(find.text('4165,34'), findsOneWidget); // 2 FAZ satırı helezon devri
  });

  /// Zeytinyağı ekranında seriyi, modeli ve fazı seçip "Su Ayar Sacı ve Bek Ayarı" ekranını açar.
  Future<void> openWeir(WidgetTester tester, String series, String model, String phase) async {
    await tester.pumpWidget(const PolatApp());
    await _openHomeTile(tester, 'Zeytinyağı Dekantör Çalışma Parametreleri');
    await tester.tap(find.text(series));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(model).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(phase).last);
    await tester.pumpAndSettle();
    final button = find.text('Dekantör Su Ayar Sacı ve Bek Ayarı');
    await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('Su Ayar Sacı ve Bek Ayarı: PXZ 100 3 FAZ (bek bölümleri, satır değerleri)', (tester) async {
    await openWeir(tester, 'PXZ Serisi Dekantörler', 'PXZ 100', '3 FAZ');
    // Satırdan gelen varsayılanlar: H ref 71,5, Ø 285, P 7, L 135, Ø kapalı 263.
    expect(find.text('Su ayar sacı (savak) çapı'), findsOneWidget);
    expect(find.text('Bek çapı'), findsWidgets); // panel başlığı + alan etiketi
    expect(find.text('Bekin su ayar sacını geçmesi'), findsOneWidget);
    expect(find.text('BEK ÖLÇÜSÜ (P)'), findsOneWidget);
    expect(find.textContaining('BEK ÇIKINTISI'), findsNothing);
    expect(find.text('Referans konumda: H 71,5 mm → Ø285,0 mm.'), findsOneWidget);
    expect(find.text('Bek tam kapalı: Ø263,0 mm.'), findsOneWidget);
    // (285 - 263) / 2 = 11 mm: tavsiye aralığı (2-8) dışında.
    expect(find.text('(Ø285,0 − Ø263,0) / 2 = +11,0 mm'), findsOneWidget);
    expect(find.text('Tavsiye Edilen Bek Ayar Ölçüsü Dışındadır'), findsWidgets);
    expect(find.text('Metni kopyala'), findsOneWidget);
    expect(find.text('Örnek değerlere dön'), findsOneWidget);
  });

  testWidgets('Su Ayar Sacı ve Bek Ayarı: H girilince çap hesaplanır; sıfırlama', (tester) async {
    await openWeir(tester, 'PXZ Serisi Dekantörler', 'PXZ 100', '3 FAZ');
    await tester.enterText(find.widgetWithText(TextField, 'H: gövde kenarı → sac üst kenarı'), '75');
    await tester.pump();
    // Ø = 285 - 2 * (75 - 71,5) = 278
    expect(find.text('H 75,0 mm → sac çapı Ø278,0 mm.'), findsOneWidget);
    await tester.ensureVisible(find.text('Örnek değerlere dön'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Örnek değerlere dön'));
    await tester.pumpAndSettle();
    expect(find.text('Referans konumda: H 71,5 mm → Ø285,0 mm.'), findsOneWidget);
  });

  testWidgets('Su Ayar Sacı ve Bek Ayarı: PXZ 100 2 FAZ yalnızca su ayar sacı', (tester) async {
    await openWeir(tester, 'PXZ Serisi Dekantörler', 'PXZ 100', '2 FAZ');
    expect(find.text('Su ayar sacı (savak) çapı'), findsOneWidget);
    expect(find.text('Bek çapı'), findsNothing);
    expect(find.text('Bekin su ayar sacını geçmesi'), findsNothing);
    expect(find.text('BEK ÖLÇÜSÜ (P)'), findsNothing);
    expect(find.text('BEK SACI GEÇİYOR (TEK YÖN)'), findsNothing);
    expect(find.text('SU AYAR SACI ÖLÇÜSÜ (H)'), findsOneWidget);
    expect(find.text('Referans konumda: H 96,5 mm → Ø234,0 mm.'), findsOneWidget);
  });

  testWidgets('Su Ayar Sacı ve Bek Ayarı: PX 3 FAZ referans H yok, tamamlanınca hesaplar', (tester) async {
    await openWeir(tester, 'PX Serisi Dekantörler', 'PX 20', '3 FAZ');
    // PX'te Kapak Üstü Arası Mesafe sütunu yoktur: H referansı boş başlar.
    expect(find.text('BEK ÖLÇÜSÜ (P)'), findsOneWidget);
    expect(find.text('H ve sac çapı hesabı için referans değerlerini girin.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Referans H ölçüsü'), '40');
    await tester.pump();
    // PX 20 3 FAZ: Ø ref 226 -> H 40 = referans konum.
    expect(find.text('Referans konumda: H 40,0 mm → Ø226,0 mm.'), findsOneWidget);
  });

  testWidgets('Kasnak hesaplayıcı: boyut modu ve hız modu (ikisi tek ekranda)', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Kasnak Hesaplayıcı');

    // Varsayılan mod: kasnak boyutu. Elle hesap: D2 = D1 · N1 / N2 = 150 · 1750 / 875 = 300 mm.
    expect(find.text('Hesaplanacak kasnak'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Hedef devir (ekipman)'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), '150');
    await tester.enterText(find.byType(TextField).at(1), '1750');
    await tester.enterText(find.byType(TextField).at(2), '875');
    await tester.tap(find.text('Hesapla'));
    await tester.pump();
    expect(find.text('300,0 mm'), findsOneWidget);

    // Hız moduna geçince eski sonuç temizlenir ve alanlar değişir.
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kasnak hızını hesapla').last);
    await tester.pumpAndSettle();
    expect(find.text('300,0 mm'), findsNothing);
    expect(find.text('Hesaplanacak kasnak'), findsNothing);
    expect(find.widgetWithText(TextField, 'Tahrik edilen kasnak çapı'), findsOneWidget);

    // Elle hesap: N2 = N1 · D1 / D2 = 1750 · 150 / 300 = 875 RPM.
    await tester.enterText(find.byType(TextField).at(0), '1750');
    await tester.enterText(find.byType(TextField).at(1), '150');
    await tester.enterText(find.byType(TextField).at(2), '300');
    await tester.tap(find.text('Hesapla'));
    await tester.pump();
    expect(find.text('875,0 RPM'), findsOneWidget);
  });

  testWidgets('Debi dönüştürücü: varsayılan m³/h; yeni birimlerle çeviri', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Debi Dönüştürücü');

    // Çevrilecek birim varsayılan olarak m³/h.
    final fromDropdown = tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>).first);
    expect(fromDropdown.value, 'm3h');

    // 100 m³/h -> L/dk (varsayılan hedef): bağımsız hesap 1666,667.
    await tester.enterText(find.byType(TextField).at(0), '100');
    await tester.tap(find.text('Hesapla'));
    await tester.pump();
    expect(find.text('1.666,667 L/dk (LPM)'), findsOneWidget);
  });

  testWidgets('Kuru Katı Madde Hesaplayıcı ana ekranda bu adla açılır', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Kuru Katı Madde Hesaplayıcı');
    expect(find.text('Kuru Katı Madde Hesaplayıcı'), findsOneWidget); // AppBar başlığı
    expect(find.text('Santrifüj Throughput Hesaplayıcı'), findsNothing);
  });

  testWidgets('G-Force aracı sonucu gösterir', (tester) async {
    await tester.pumpWidget(const PolatApp());

    // Kart listenin altında kalabilir; dokunmadan önce görünür alana kaydır.
    await _openHomeTile(tester, 'G-Force (RCF) Hesaplayıcı');

    await tester.enterText(find.byType(TextField).at(0), '500');
    await tester.enterText(find.byType(TextField).at(1), '3000');
    await tester.tap(find.text('Hesapla'));
    await tester.pump();

    // 500 mm çap, 3000 RPM -> yaklaşık 2.516 g
    expect(find.textContaining('2.516'), findsOneWidget);
  });

  testWidgets('G-Force: ikinci modda santrifüj kuvvetinden devir hesaplanır', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'G-Force (RCF) Hesaplayıcı');

    expect(find.widgetWithText(TextField, 'Devir (RPM)'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Santrifüj Kuvveti'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devri hesapla').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Devir (RPM)'), findsNothing);
    expect(find.widgetWithText(TextField, 'Santrifüj Kuvveti'), findsOneWidget);

    // Bağımsız hesap: 500 mm çap, 3000 g -> 3.275,8 RPM.
    await tester.enterText(find.byType(TextField).at(0), '500');
    await tester.enterText(find.byType(TextField).at(1), '3000');
    await tester.tap(find.text('Hesapla'));
    await tester.pump();
    expect(find.text('3.275,8 RPM'), findsOneWidget);
  });

  testWidgets('Dekantör şanzıman motor bilgisi: seçim yapılınca yapılandırmalar görünür', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Şanzıman Motor Bilgisi');

    // Seçim yapılmadan bilgi yok.
    expect(find.text('Şanzıman Tipi'), findsNothing);

    // S200: Excel'de iki satır (ZS612/87 ve ZSPN612/105).
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S200, Ø200mm').last);
    await tester.pumpAndSettle();

    expect(find.text('S200, Ø200mm — 2 yapılandırma'), findsOneWidget);
    expect(find.text('Yapılandırma 1 / 2'), findsOneWidget);
    expect(find.text('Yapılandırma 2 / 2'), findsOneWidget);
    expect(find.text('ZS612/87'), findsOneWidget);
    expect(find.text('ZSPN612/105'), findsOneWidget);
    expect(find.text('5.482'), findsNWidgets(2)); // 50 Hz tambur devri
    expect(find.text('4.500'), findsNWidgets(2)); // şanzıman giriş devri
    expect(find.text('5,5KW - 3000D/D - B5 - IE3'), findsNWidgets(2));
    expect(find.text('630 Nm'), findsNWidgets(2));
    expect(find.text('⌀136mm'), findsNWidgets(2));
  });

  testWidgets('Dekantör şanzıman motor bilgisi: tek yapılandırma; X tire, YOK olduğu gibi', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Şanzıman Motor Bilgisi');

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    // Açılır menü tembel kurulur; öğe henüz yokken `.last` hata verir, bu yüzden
    // düz bir bulucu ile (henüz seçim yok, tek eşleşme) menüyü kaydır.
    await tester.scrollUntilVisible(
      find.text('S840, Ø835mm'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('S840, Ø835mm'));
    await tester.pumpAndSettle();

    expect(find.text('S840, Ø835mm — 1 yapılandırma'), findsOneWidget);
    expect(find.textContaining('Yapılandırma 1'), findsNothing);
    expect(find.text('ZSPN625/129'), findsOneWidget);
    expect(find.text('30960 Nm'), findsOneWidget);
    expect(find.text('YOK'), findsNWidgets(2)); // helezon motor ve şanzıman kasnağı
    expect(find.text('2.561'), findsOneWidget);
    expect(find.text('—'), findsOneWidget); // şanzıman giriş devri "X"
  });

  testWidgets('Şanzıman tork ve yağlama bilgisi: tip seçince tork, yağ bilgisi ve miktarı görünür', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Şanzıman Tork ve Yağlama Bilgisi');

    // Seçim yapılmadan değer yok.
    expect(find.text('Maks. Tork Dayanımı'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZSPN614/105').last);
    await tester.pumpAndSettle();

    expect(find.text('Maks. Tork Dayanımı'), findsOneWidget);
    expect(find.text('1.370'), findsOneWidget);
    expect(find.text('Nm'), findsOneWidget);
    // Tablo: ZSPN614/105 -> Sıvı, 1 L.
    expect(find.text('Yağ Bilgisi'), findsOneWidget);
    expect(find.text('Sıvı'), findsOneWidget);
    expect(find.text('Yağ Miktarı'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('L'), findsOneWidget);
    // Her seçimin altında sabit yağ kodu bilgisi.
    expect(
      find.text('Gres kodu ve tanımı: 150030090152 SHELL GADUS S2 U460L 2'),
      findsOneWidget,
    );
    expect(
      find.text('Sıvı Yağ Kodu ve Tanımı: 150030090006 MİNERAL DİŞLİ YAĞI VİSKOZİTE 220'),
      findsOneWidget,
    );
  });

  testWidgets('Şanzıman tork ve yağlama bilgisi: gres şanzımanda kg gösterilir (ZS612/87)', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Şanzıman Tork ve Yağlama Bilgisi');
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZS612/87').last);
    await tester.pumpAndSettle();

    // Tablo: ZS612/87 -> 630 Nm, Gres, 0,3 kg.
    expect(find.text('630'), findsOneWidget);
    expect(find.text('Gres'), findsOneWidget);
    expect(find.text('0,3'), findsOneWidget);
    expect(find.text('kg'), findsOneWidget);
  });

  testWidgets('Şanzıman tork ve yağlama bilgisi: listenin sonundaki tip (ZS 622FX/59) seçilebilir', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Şanzıman Tork ve Yağlama Bilgisi');

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    // Açılır menü tembel kurulur; henüz seçim yokken tek eşleşme vardır.
    await tester.scrollUntilVisible(
      find.text('ZS 622FX/59'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZS 622FX/59'));
    await tester.pumpAndSettle();

    expect(find.text('15.880'), findsOneWidget);
    expect(find.text('Sıvı'), findsOneWidget);
    expect(find.text('6'), findsOneWidget); // 6 L
  });

  testWidgets('Şanzıman tork ve yağlama bilgisi: Canlı Tork Değerini Hesapla sekmesi', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Şanzıman Tork ve Yağlama Bilgisi');
    // Seçim yokken sekme düğmesi görünmez.
    expect(find.text('Canlı Tork Değerini Hesapla'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('ZS619LX/59'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZS619LX/59'));
    await tester.pumpAndSettle();
    expect(find.text('10.400'), findsOneWidget); // 10400 Nm

    await tester.tap(find.text('Canlı Tork Değerini Hesapla'));
    await tester.pumpAndSettle();

    // Limit seçilen şanzımandan, oran adından (59) gelir; diğerleri HTML başlangıç değerleridir.
    // 240,4 Nm · %50 · oran 59 · verim %95 -> motor 120,2 Nm, çıkış 6.737 Nm, kullanım %64,8, limit %77,2
    await tester.scrollUntilVisible(
      find.text('Şanzıman çıkış momenti'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('64,8%'), findsOneWidget);
    expect(find.text('77,2%'), findsOneWidget);
    expect(find.text('10.400 Nm sınırının altında'), findsOneWidget);
    expect(find.text('120,2 Nm'), findsNWidgets(2)); // sonuç + hızlı karşılaştırma %50
    expect(find.text('6.737 Nm'), findsNWidgets(2));

    // Tork yüzdesini %100 yap: kullanım %129,6 -> limit aşıldı.
    await tester.enterText(
      find.widgetWithText(TextField, 'İnvertörde görülen tork (%)'),
      '100',
    );
    await tester.pumpAndSettle();
    expect(find.text('129,6%'), findsOneWidget);
    expect(find.text('Şanzıman maksimum momenti aşılmış (10.400 Nm)'), findsOneWidget);
  });

  testWidgets('Şanzıman tork ve yağlama bilgisi: altta yağlama kılavuzu görünür', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Şanzıman Tork ve Yağlama Bilgisi');

    // Kılavuz tip seçilmeden de görünür; metinler HTML kılavuzundan.
    for (final text in [
      'Şanzıman Yağ Banyosu ile Yağlama',
      'Şanzıman Gres Yağlama',
      'Önerilen Yağlayıcılar',
      'CLP 220',
      'Mobilgear 600 XP',
      'Mobil SHC 600',
      'Gadus S3 V220C 2',
      '*Gıda endüstrisi için uygundur.',
      'Tab. 2: Önerilen yağlayıcılar',
    ]) {
      await tester.scrollUntilVisible(
        find.text(text),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('Diferansiyel hız: ikinci modda helezon devri hesaplanır', (tester) async {
    await tester.pumpWidget(const PolatApp());

    // Kart listenin altında; tembel listede önce kaydır.
    await _openHomeTile(tester, 'Diferansiyel Hız Hesaplayıcı');

    // Varsayılan mod Otomatik Mod'dur (elle alanlar yok); elle hesap için ilk elle mod seçilir.
    expect(find.text('Otomatik Mod'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Helezon Devri'), findsNothing);
    expect(find.text('Hesapla'), findsNothing);
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diferansiyel hızı hesapla').last);
    await tester.pumpAndSettle();

    // Elle mod: helezon devri girilir.
    expect(find.widgetWithText(TextField, 'Helezon Devri'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Tambur Devri'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Diferansiyel hız'), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), '3000');
    await tester.enterText(find.byType(TextField).at(1), '2900');
    await tester.enterText(find.byType(TextField).at(2), '30');
    await tester.ensureVisible(find.text('Hesapla'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesapla'));
    await tester.pump();
    expect(find.text('3,33 RPM'), findsOneWidget);

    // İkinci moda geçince eski sonuç temizlenir, alanlar değişir.
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Helezon devrini hesapla').last);
    await tester.pumpAndSettle();
    expect(find.text('3,33 RPM'), findsNothing);
    expect(find.widgetWithText(TextField, 'Helezon Devri'), findsNothing);
    expect(find.widgetWithText(TextField, 'Diferansiyel hız'), findsOneWidget);

    // Elle hesap: 3000 - 3,5 x 30 = 2.895 (İleri (ZS)).
    await tester.enterText(find.byType(TextField).at(0), '3000');
    await tester.enterText(find.byType(TextField).at(1), '3,5');
    await tester.enterText(find.byType(TextField).at(2), '30');
    await tester.ensureVisible(find.text('Hesapla'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesapla'));
    await tester.pump();
    expect(find.text('2.895,00 RPM'), findsOneWidget);

    // Geri (ZSPN) tipinde aynı fark için negatif sonuç: hata görünür.
    await tester.ensureVisible(find.byType(DropdownButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Geri (ZSPN)').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Hesapla'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesapla'));
    await tester.pump();
    expect(find.textContaining('negatif çıkıyor'), findsOneWidget);
  });

  testWidgets('Diferansiyel hız: Otomatik Mod varsayılan; model ve kombinasyon seçimi tabloyu günceller', (tester) async {
    await tester.pumpWidget(const PolatApp());
    await _openHomeTile(tester, 'Diferansiyel Hız Hesaplayıcı');

    ExpectedDiffScenario scenario(String model, int combo) =>
        expectedDiffScenarios.firstWhere((e) => e.model == model && e.combo == combo && e.manual == null && e.hzLast == 80);
    String text(String key) => tester.widget<Text>(find.byKey(ValueKey(key))).data!;
    String combo() => tester.widget<Text>(find.byKey(const ValueKey('param-combo'))).textSpan!.toPlainText();
    Future<void> tapKey(String key) async {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
    }

    // Varsayılan: Otomatik Mod, S530, 1. kombinasyon (HTML başlangıcı).
    expect(find.text('Otomatik Mod'), findsOneWidget);
    var e = scenario('S530', 0);
    expect(text('auto-working-speed'), e.working);
    expect(text('param-motor'), e.pE4);
    expect(text('param-ratio'), e.pE6);
    expect(text('param-pulley'), e.pE8);
    expect(combo(), 'Seçili kombinasyon: ${e.pCombo}');
    // Çalışma devri satırı görünür; ilk hücre HTML'in kendi çıktısıyla aynı.
    final workRow = e.rows.firstWhere((r) => r.startsWith('2800|1|'));
    final firstCell = workRow.split('|')[2].split(';').first.split(':').first;
    expect(tester.widget<Text>(find.descendant(of: find.byKey(const ValueKey('cell-2800-0')), matching: find.byType(Text))).data, firstCell);
    expect(tester.widget<Text>(find.descendant(of: find.byKey(const ValueKey('rpm-8')), matching: find.byType(Text))).data, '${e.rpm[8]}');

    // 3. kombinasyon (ZS619LX/59) seçilince parametreler değişir.
    await tapKey('combo-2');
    e = scenario('S530', 2);
    expect(text('param-ratio'), e.pE6);
    expect(combo(), 'Seçili kombinasyon: ${e.pCombo}');

    // Model değişince çalışma devri, kombinasyonlar ve seçim başa döner.
    await tapKey('model-row-S470');
    e = scenario('S470', 0);
    expect(text('auto-working-speed'), e.working);
    expect(text('param-pulley'), e.pE8);
    expect(find.byKey(const ValueKey('combo-3')), findsOneWidget); // S470'te 4 kombinasyon var
    expect(find.byKey(const ValueKey('combo-4')), findsNothing);

    // DENEME: başlangıç değerleri HTML'dekiyle aynı; elle yazınca parametreler güncellenir.
    await tapKey('combo--1');
    final deneme = expectedDiffScenarios.firstWhere((x) => x.combo == -1 && x.model == 'S530');
    expect(text('param-motor'), deneme.pE4);
    expect(text('param-ratio'), deneme.pE6);
    expect(text('param-pulley'), deneme.pE8);
    expect(combo(), 'Seçili kombinasyon: DENEME');
    await tester.ensureVisible(find.byKey(const ValueKey('manual-ratio')));
    await tester.enterText(find.byKey(const ValueKey('manual-ratio')), '59');
    await tester.pumpAndSettle();
    expect(text('param-ratio'), '59');

    // Son Hertz sütunu düzenlenir: 100 Hz için motor devri 1500/50*100 = 3000.
    await tester.ensureVisible(find.byKey(const ValueKey('hz-last')));
    await tester.enterText(find.byKey(const ValueKey('hz-last')), '100');
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.descendant(of: find.byKey(const ValueKey('rpm-13')), matching: find.byType(Text))).data, '3000');
  });

  testWidgets('Diferansiyel hız: elle modlara geçilir, Sıfırla modu değiştirmez, Otomatik Mod\'a dönülür', (tester) async {
    await tester.pumpWidget(const PolatApp());
    await _openHomeTile(tester, 'Diferansiyel Hız Hesaplayıcı');

    Future<void> pickMode(String label) async {
      await tester.tap(find.byType(DropdownButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    expect(find.byKey(const ValueKey('combo-1')), findsOneWidget); // Otomatik Mod görünür

    await pickMode('Helezon devrini hesapla');
    expect(find.widgetWithText(TextField, 'Diferansiyel hız'), findsOneWidget);
    expect(find.byKey(const ValueKey('combo-1')), findsNothing); // Otomatik Mod gizli

    // Elle modda "Sıfırla" Otomatik Mod'a atlamaz.
    await tester.tap(find.text('Sıfırla'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Diferansiyel hız'), findsOneWidget);

    await pickMode('Otomatik Mod');
    expect(find.widgetWithText(TextField, 'Diferansiyel hız'), findsNothing);
    expect(find.text('Hesapla'), findsNothing);
    final combo = tester.widget<Text>(find.byKey(const ValueKey('param-combo'))).textSpan!.toPlainText();
    expect(combo, 'Seçili kombinasyon: ZSPN619/129'); // S530 1. kombinasyon (varsayılan)
  });

  testWidgets('Kütle denkliği ekranı örnek değerlerle sonuç gösterir', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Kütle Denkliği');

    // Hesap sayfasındaki örnek: 7 m³/h, %1,13 besleme, %18 kek, %0,05 sentrat
    expect(find.text('421,17 kg/h'), findsOneWidget); // kek çıkışı
    expect(find.text('6.578,83 kg/h'), findsOneWidget); // sentrat çıkışı
    expect(find.text('95,58 %'), findsOneWidget); // yakalama verimi
    expect(find.text('10,11 kg/tDS'), findsOneWidget); // polimer tüketimi
    expect(find.text('1.000 mg/L'), findsOneWidget); // %0,10 -> AKM
  });

  testWidgets('Dekantör 3000G Verileri: model seçince hedef devir ve uyarı görünür', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör 3000G Verileri');

    // Model seçilmeden sonuç yok.
    expect(find.text('Hedef 3000G Devri'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S430').last);
    await tester.pumpAndSettle();

    // S430: hedef 3.533 rpm; en büyük şanzıman limiti (3.500) yetersiz.
    expect(find.text('Hedef 3000G Devri'), findsOneWidget);
    expect(find.text('3.533'), findsOneWidget);
    expect(find.textContaining('Yetersiz!'), findsOneWidget);
    expect(find.text("Mevcut Çalışma Devri 3000G'yi Sağlamaktadır."), findsNothing);
  });

  testWidgets('Dekantör 3000G Verileri: S200 zaten 3000G sağlıyor', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör 3000G Verileri');
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S200').last);
    await tester.pumpAndSettle();

    expect(find.text("Mevcut Çalışma Devri 3000G'yi Sağlamaktadır."), findsOneWidget);
    expect(find.text('Mevcut G Kuvveti'), findsOneWidget);
    expect(find.text('3.140'), findsOneWidget);
    expect(find.textContaining('Yetersiz!'), findsNothing);
  });

  testWidgets('Dekantör model değerleri: model seçince değerler görünür', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Model Değerleri');

    // Model seçilmeden değer yok.
    expect(find.text('Hidrolik Kapasite'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SX650').last);
    await tester.pumpAndSettle();

    expect(find.text('2.300'), findsOneWidget); // maks. çalışma devri
    expect(find.text('2.500'), findsOneWidget); // maks. gövde devri
    expect(find.text('70-100'), findsOneWidget); // hidrolik kapasite
  });

  testWidgets('Dekantör model değerleri: S470 için 10° ve 15° çapları birlikte görünür', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Model Değerleri');
    expect(find.text('Katı Çıkış Çapı'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S470').last);
    await tester.pumpAndSettle();

    expect(find.text('Katı Çıkış Çapı'), findsOneWidget);
    expect(find.text('Helezon Boru Çapı'), findsOneWidget);
    expect(find.text('10°'), findsNWidgets(2));
    expect(find.text('15°'), findsNWidgets(2));
    expect(find.text('277,6'), findsOneWidget); // 10° katı çıkış
    expect(find.text('225,6'), findsOneWidget); // 15° katı çıkış
    expect(find.text('238'), findsOneWidget); // 10° helezon boru
    expect(find.text('230'), findsOneWidget); // 15° helezon boru
  });

  testWidgets('Dekantör model değerleri: tek yapılı modelde (S200) açı etiketi yok', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Model Değerleri');
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S200').last);
    await tester.pumpAndSettle();

    expect(find.text('117,8'), findsOneWidget);
    expect(find.text('112'), findsOneWidget);
    expect(find.textContaining('°'), findsNothing);
  });

  testWidgets('Dekantör Yağlama Bilgisi: Main/Helezon seçimi ve endüstriyel model', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Yağlama Bilgisi');
    expect(find.text('Main Bearing'), findsOneWidget);
    expect(find.text('Helezon Rulmanı'), findsOneWidget);

    // Main Bearing verisi henüz eklenmedi.
    await tester.tap(find.text('Main Bearing'));
    await tester.pumpAndSettle();
    expect(find.textContaining('henüz eklenmedi'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Helezon Rulmanı -> Endüstriyel -> S200
    await tester.tap(find.text('Helezon Rulmanı'));
    await tester.pumpAndSettle();
    expect(find.text('Endüstriyel'), findsOneWidget);
    expect(find.text('Zeytinyağı'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S200').last);
    await tester.pumpAndSettle();

    expect(find.text('S200 Yağlama Bilgisi'), findsOneWidget);
    expect(find.text('Arka Rulman: 13,59 g - 9 defa basım'), findsOneWidget);
    expect(find.text('Ön Rulman: 6,82 g - 4 defa basım'), findsOneWidget);
    expect(find.text('Her iki rulman toplam yağ miktarı: 20,41 g'), findsOneWidget);
    expect(find.text('3210-A/C3'), findsOneWidget);
    expect(find.text("SKF'te Ara"), findsNWidgets(2));
  });

  testWidgets('Dekantör Yağlama Bilgisi: Zeytinyağı sekmesi ve model', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Yağlama Bilgisi');
    await tester.tap(find.text('Helezon Rulmanı'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zeytinyağı'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PX20').last);
    await tester.pumpAndSettle();

    expect(find.text('PX20 Yağlama Bilgisi'), findsOneWidget);
    expect(find.text('Re-Greasing Miktarı (g)'), findsOneWidget);
    expect(find.text('41,92'), findsOneWidget);
    expect(find.text('3218 A'), findsOneWidget);
    expect(find.text('52,4'), findsOneWidget);
    expect(find.text("SKF'te Ara"), findsOneWidget);

    // Endüstriyel sekmesine dönünce seçim sıfırlanır.
    await tester.tap(find.text('Endüstriyel'));
    await tester.pumpAndSettle();
    expect(find.text('PX20 Yağlama Bilgisi'), findsNothing);
  });

  testWidgets('Dekantör Motor Dönüş Yönü: model süzgeci ve yön rozetleri', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Motor Dönüş Yönü');
    expect(find.text('40 kayıt'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-model')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S200').last);
    await tester.pumpAndSettle();

    // S200: ana motor saat yönü tersi, helezon motoru saat yönü.
    expect(find.text('2 kayıt'), findsOneWidget);
    // Liste tembel kurulur; ikinci kart ekran dışında olabilir, önce kaydır.
    await _scrollToHomeTile(tester, 'Motor: Helezon Motoru');
    expect(find.text('Motor: Ana Motor', skipOffstage: false), findsOneWidget);
    expect(find.text('Motor: Helezon Motoru'), findsOneWidget);
    expect(find.text('SAAT YÖNÜ TERSİ', skipOffstage: false), findsOneWidget);
    expect(find.text('SAAT YÖNÜ', skipOffstage: false), findsOneWidget);
  });

  testWidgets('Dekantör Motor Dönüş Yönü: kayıt yoksa uyarı, temizleyince tümü', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Motor Dönüş Yönü');

    await tester.tap(find.byKey(const ValueKey('filter-model')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S200').last);
    await tester.pumpAndSettle();

    // S200 için yalnızca CYCLO (ZS) vardır; PLANET (ZSPN) ile kayıt çıkmaz.
    await tester.tap(find.byKey(const ValueKey('filter-gearbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PLANET (ZSPN)').last);
    await tester.pumpAndSettle();
    expect(find.text('0 kayıt'), findsOneWidget);
    expect(find.textContaining('kayıt bulunamadı'), findsOneWidget);

    final reset = find.byKey(const ValueKey('reset-filters'));
    await tester.ensureVisible(reset);
    await tester.pumpAndSettle();
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(find.text('40 kayıt'), findsOneWidget);
    expect(find.textContaining('kayıt bulunamadı'), findsNothing);
  });

  testWidgets('Kütle denkliği: hata bandı açılıp kapanırken yazılan kutu odağını korur', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Kütle Denkliği');

    final cakeField = find.byKey(const ValueKey('field-cakeSolids'));
    final cakeEditable = find.descendant(
      of: cakeField,
      matching: find.byType(EditableText),
    );
    bool hasFocus() => tester.widget<EditableText>(cakeEditable).focusNode.hasFocus;
    String cakeText() => tester.widget<TextField>(cakeField).controller!.text;

    // Kutu sanal ekranın dışında kalabilir; dokunmadan önce görünür alana kaydır.
    await tester.ensureVisible(cakeField);
    await tester.pumpAndSettle();
    await tester.tap(cakeField);
    await tester.pump();
    expect(hasFocus(), isTrue);

    // Kek oranı beslemeden küçük -> hata bandı açılır, bütün sayfa aşağı kayar.
    await tester.enterText(cakeField, '1');
    await tester.pumpAndSettle();
    expect(find.textContaining('Kek kuru katı oranı'), findsOneWidget);
    expect(hasFocus(), isTrue);
    expect(cakeText(), '1');

    // Geçerli değere dönünce hata bandı kapanır; odak ve metin yine yerinde.
    await tester.enterText(cakeField, '18');
    await tester.pumpAndSettle();
    expect(find.textContaining('Kek kuru katı oranı'), findsNothing);
    expect(hasFocus(), isTrue);
    expect(cakeText(), '18');
    expect(find.text('421,17 kg/h'), findsOneWidget);
  });

  testWidgets('Kütle denkliği: yalnızca rakam, virgül ve nokta girilebilir', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Kütle Denkliği');

    final flowField = find.byKey(const ValueKey('field-flow'));
    await tester.enterText(flowField, '1a2,5x');
    await tester.pump();
    expect(tester.widget<TextField>(flowField).controller!.text, '12,5');
  });

  testWidgets('Kütle denkliği debi değişince güncellenir ve hatayı gösterir', (tester) async {
    await tester.pumpWidget(const PolatApp());

    await _openHomeTile(tester, 'Dekantör Kütle Denkliği');

    // Debi iki katına çıkınca kek çıkışı da iki katına çıkar.
    await tester.enterText(find.byType(TextField).at(0), '14');
    await tester.pump();
    expect(find.text('842,34 kg/h'), findsOneWidget);

    // Kek kuruluğu beslemeden küçükse hata mesajı görünür.
    await tester.enterText(find.byType(TextField).at(5), '1');
    await tester.pump();
    expect(find.textContaining('Kek kuru katı oranı'), findsOneWidget);
  });

  testWidgets('Tolerans Zinciri: varsayılan H7/g6, hızlı geçme ve standart geçme uygulama', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PolatApp());
    await _openHomeTile(tester, 'Tolerans Zinciri');

    // Varsayılan Ø25 H7/g6: boşluklu geçme, 7–41 µm (HTML ile aynı).
    expect(find.byKey(const Key('fit-kind')), findsOneWidget);
    expect(find.text('Boşluklu geçme'), findsOneWidget);
    expect(find.text('7–41'), findsOneWidget);
    expect(find.text('Ø25 H7/g6'), findsOneWidget);

    // Hızlı geçme: H7/p6 sıkı geçmedir.
    await tester.ensureVisible(find.byKey(const Key('quick-H7/p6')));
    await tester.tap(find.byKey(const Key('quick-H7/p6')));
    await tester.pumpAndSettle();
    expect(find.text('Sıkı geçme'), findsOneWidget);
    expect(find.text('Ø25 H7/p6'), findsOneWidget);

    // Geçersiz nominal ölçü hata gösterir.
    await tester.enterText(find.byKey(const Key('nominal-field')), '4000');
    await tester.pumpAndSettle();
    expect(find.text('Hesaplanamadı'), findsOneWidget);
    expect(find.textContaining('1–3.150 mm aralığında'), findsWidgets);
  });
}
