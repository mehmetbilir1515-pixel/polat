import 'package:flutter_test/flutter_test.dart';
import 'package:polat_rd/calculators/auto_differential.dart';

import 'auto_differential_expected.dart';

// Beklentiler (auto_differential_expected.dart) kullanıcının HTML sayfasının KENDİ kodu çalıştırılarak
// çıkarılmıştır; bu testler Dart tarafındaki veri ve hesabı onunla karşılaştırır. Koddan türetilmemiştir.
// Aşağıdaki küçük sabitler (model adları, devirler, sınır değerler) ise HTML'den elle okunup yazılmıştır.

String _serialize(DiffRow row) =>
    '${row.drum}|${row.isWork ? 1 : 0}|${[for (final c in row.cells) '${c.text}:${c.band.name}'].join(';')}';

void main() {
  group('Otomatik Mod verisi (HTML MODELS dizisi)', () {
    test('9 model, HTML sırasıyla; çalışma ve gövde devirleri', () {
      expect([for (final m in diffModels) m.name], ['S200', 'S300', 'S350', 'S430', 'S470', 'S530', 'S570', 'SX650', 'S670']);
      expect([for (final m in diffModels) m.workingSpeed], [5300, 4300, 3850, 3100, 3100, 2800, 2600, 2300, 2100]);
      expect([for (final m in diffModels) m.bodySpeed], [5500, 4500, 4200, 3500, 3300, 3000, 2800, 2500, 2300]);
    });

    test('kombinasyon sayıları ve ilk/son şanzıman adları', () {
      expect([for (final m in diffModels) m.combos.length], [1, 3, 3, 3, 4, 3, 4, 3, 2]);
      expect(diffModels[0].combos.first.gearbox, 'ZS612/87');
      expect(diffModels[4].combos.last.gearbox, 'ZSPN621/129');
      expect(diffModels[6].combos.last.gearbox, 'ZS619LX/59');
      expect(diffModels[8].combos.last.gearbox, 'ZSPN622/129');
    });

    test('başlangıç modeli S530, düzenlenebilir Hertz 80', () {
      expect(diffModels[defaultDiffModelIndex].name, 'S530');
      expect(defaultDiffHzLast, 80);
      expect(diffHzStandard, [0, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70]);
    });
  });

  group('Küçük kurallar', () {
    test('renk sınırları: |x|<0,005 sıfır; <0 negatif; <3,5; <10; üstü yüksek', () {
      expect(diffBand(0), DiffBand.zero);
      expect(diffBand(0.004), DiffBand.zero);
      expect(diffBand(-0.004), DiffBand.zero);
      expect(diffBand(0.005), DiffBand.low);
      expect(diffBand(-0.005), DiffBand.negative);
      expect(diffBand(3.49), DiffBand.low);
      expect(diffBand(3.5), DiffBand.mid);
      expect(diffBand(9.99), DiffBand.mid);
      expect(diffBand(10), DiffBand.high);
    });

    test('hücre yazısı 2 ondalık, virgüllü; -0,00 yazılmaz', () {
      expect(diffText(21.7054), '21,71');
      expect(diffText(-15.5172), '-15,52');
      expect(diffText(0), '0,00');
      expect(diffText(-0.001), '0,00');
    });

    test('kasnak oranı 1 ondalık gösterilir', () {
      expect(formatPulley(1), '1,0');
      expect(formatPulley(1.1747), '1,2');
      expect(formatPulley(0.7119), '0,7');
    });

    test('tambur satırları 0-6000 (100\'lük) + çalışma devri, sıralı', () {
      final drums = diffDrumList(3850);
      expect(drums.length, 62);
      expect(drums.first, 0);
      expect(drums.last, 6000);
      expect(drums.indexOf(3850), drums.indexOf(3800) + 1);
      expect(diffDrumList(2800).length, 61);
    });
  });

  group('Tablo: HTML ile aynı sonuç', () {
    for (final e in expectedDiffScenarios) {
      final title = '${e.model} / ${e.combo == -1 ? 'DENEME ${e.manual}' : 'kombinasyon ${e.combo + 1}'} / ${e.hzLast} Hz';
      test(title, () {
        final model = diffModels.firstWhere((m) => m.name == e.model);
        final manual = e.manual == null
            ? const DiffManual()
            : DiffManual(pulley: e.manual![0], motor: e.manual![1], ratio: e.manual![2]);
        final p = diffParams(model, e.combo, manual);

        expect('${model.workingSpeed} RPM', e.working);
        expect(formatParam(p.motorRpm), e.pE4);
        expect(formatParam(p.ratio), e.pE6);
        expect(formatPulley(p.pulley), e.pE8);
        expect(p.label, e.pCombo);

        final table = buildDiffTable(model: model, params: p, hzLast: e.hzLast);
        expect(table.rpmRow, e.rpm);
        final byDrum = {for (final r in table.rows) r.drum: _serialize(r)};
        for (final expected in e.rows) {
          final drum = int.parse(expected.split('|').first);
          expect(byDrum[drum], expected, reason: 'tambur $drum');
        }
        // Tam tablo beklenen senaryolarda satır sayısı da aynı olmalı.
        if (e.rows.length > 10) {
          expect(table.rows.length, e.rows.length);
        }
      });
    }
  });
}
