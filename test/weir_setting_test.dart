import 'package:flutter_test/flutter_test.dart';
import 'package:polat_rd/calculators/weir_setting.dart';

// Beklentiler, HTML'deki formüllerden bağımsız bir Python betiğiyle hesaplanmıştır
// (varsayılanlar: Ø ref 230, H ref 60, P kapalı 3, Ø kapalı 216). Koddan türetilmemiştir.
void main() {
  const weir = WeirReference(hRef: 60, dRef: 230);
  const bek = BekReference(p0: 3, d0: 216);

  test('su ayar sacı: H <-> çap', () {
    expect(weir.diameter(60), 230);
    expect(weir.diameter(65), 220);
    expect(weir.hFor(214), 68);
    // PX örneği: H ref 40, Ø ref 284
    const px = WeirReference(hRef: 40, dRef: 284);
    expect(px.diameter(45), 274);
    expect(px.hFor(270), 47);
  });

  test('bek: P <-> çap', () {
    expect(bek.diameter(7), 224);
    expect(bek.diameter(10), 230);
    expect(bek.pFor(230), 10);
  });

  test('geçme ve tavsiye aralığı (2-8 mm)', () {
    expect(weirOverlap(230, 224), 3);
    expect(overlapOk(3), isTrue);
    expect(overlapOk(2), isTrue);
    expect(overlapOk(8), isTrue);
    expect(overlapOk(1.9), isFalse);
    expect(overlapOk(8.1), isFalse);
    expect(weirOverlapWarning, 'Tavsiye Edilen Bek Ayar Ölçüsü Dışındadır');
  });

  test('istenen geçme için bek: hedef 5 -> Ø220, P 5', () {
    final d = needBekDiameter(230, 5);
    expect(d, 220);
    expect(bek.pFor(d), 5);
  });

  test('tablolar', () {
    final w = weirTableDiameters(230);
    expect(w.length, 21);
    expect(w.first, 250);
    expect(w.last, 210);
    final b = bekTableDiameters(bek);
    expect(b.length, 26);
    expect(b.first, 216);
    expect(b.last, 266);
    // Ø ref çift sayı değilse eklenir.
    expect(weirTableDiameters(229.5).contains(229.5), isTrue);
  });

  test('kaydırıcı aralığı mevcut değeri kapsar', () {
    expect(sliderRange(45, 75, 60).min, 45);
    expect(sliderRange(45, 75, 80).max, 80);
    expect(sliderRange(45, 75, 40).min, 40);
  });

  test('hücreden tek sayı okuma', () {
    expect(singleNumber('113 mm'), 113);
    expect(singleNumber('227'), 227);
    expect(singleNumber('71,5'), 71.5);
    expect(singleNumber('***'), isNull);
    expect(singleNumber(null), isNull);
    expect(singleNumber('153 mm/ 135 mm'), isNull);
    expect(singleNumber('Ø338mm; Ø342mm'), isNull);
  });
}
