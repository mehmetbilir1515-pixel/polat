import 'package:flutter_test/flutter_test.dart';
import 'package:polat_rd/calculators/tolerance_data.dart';
import 'package:polat_rd/calculators/tolerance_fit.dart';

import 'tolerance_expected.dart';

// Beklentiler (tolerance_expected.dart) kullanıcının HTML sayfasının KENDİ kodu çalıştırılarak çıkarılmıştır.
// Aşağıdaki küçük sabitler (veri boyutları, bilinen ISO değerleri) HTML ve ISO 286'dan elle yazılmıştır.

String _fmtStat(FitStat s) => '${s.label}|${s.valueUm}|${s.valueMm}|${s.on ? 1 : 0}';
String _fmtRow(FitTableRow r) => [r.name, r.designation, r.lower, r.upper, r.min, r.max, r.tolerance].join('|');

SideInput _side(String desc, String selected) {
  final sel = selected.split('|');
  final selLetter = sel[0];
  final selGrade = int.tryParse(sel[1]);
  if (desc.startsWith('num:')) {
    final p = desc.substring(4).split(';');
    return SideInput(
      iso: false,
      letter: selLetter,
      grade: selGrade,
      lowText: p[0],
      upText: p[1],
      micrometers: p[2] == 'um',
    );
  }
  final d = parseDesignation(desc)!;
  return SideInput(letter: d.letter, grade: d.grade);
}

void main() {
  group('Veri (Tolerans Tablosu.xlsx)', () {
    test('boyutlar: 21 IT satırı (18 kalite), 41 + 41 sapma satırı, 131 standart geçme', () {
      expect(isoItRows.length, 21);
      expect(isoItRows.every((r) => r.v.length == 18), isTrue);
      expect(isoShaftRows.length, 41);
      expect(isoHoleRows.length, 41);
      expect(isoLibrary.length, 131);
      expect(isoLibrary.first.label, 'H6/g5');
    });

    test('bilinen ISO 286 değerleri (Ø25: H7 = 0…+21, g6 = −20…−7, h6 = −13…0, p6 = +35…+22)', () {
      final h7 = holeSpec('H', 7, 25)!;
      expect((h7.lower * 1000).round(), 0);
      expect((h7.upper * 1000).round(), 21);
      final g6 = shaftSpec('g', 6, 25)!;
      expect((g6.lower * 1000).round(), -20);
      expect((g6.upper * 1000).round(), -7);
      final h6 = shaftSpec('h', 6, 25)!;
      expect((h6.lower * 1000).round(), -13);
      expect((h6.upper * 1000).round(), 0);
      final p6 = shaftSpec('p', 6, 25)!;
      expect((p6.lower * 1000).round(), 22);
      expect((p6.upper * 1000).round(), 35);
    });

    test('kalite aralıkları ve tanımsız durumlar', () {
      expect(gradeRange(isHole: true, letter: 'H'), (5, 11));
      expect(gradeRange(isHole: true, letter: 'K'), (6, 8));
      expect(gradeRange(isHole: true, letter: 'P'), (6, 7));
      expect(gradeRange(isHole: false, letter: 'k'), (5, 8));
      expect(gradeRange(isHole: false, letter: 'g'), (5, 11));
      expect(holeSpec('H', 7, 4000), isNull);
      expect(holeSpec('P', 8, 25), isNull);
      expect(parseDesignation('H7')!.grade, 7);
      expect(parseDesignation('js11')!.letter, 'js');
      expect(parseDesignation('7H'), isNull);
    });
  });

  group('Sayı biçimi (Intl tr-TR ile aynı)', () {
    test('binlik nokta, ondalık virgül, gerçek eksi işareti', () {
      expect(trFmt(3150), '3.150');
      expect(trFmt(1234.5), '1.234,5');
      expect(trFmt(-7), '−7');
      expect(mm3(25), '25,000');
      expect(mmSigned(0.021), '+0,021');
      expect(mmSigned(-0.02), '−0,020');
      expect(umNum(0.25 * 5), '1,3'); // 1,25 → yarım yukarı
      expect(umSigned(0), '0');
    });
  });

  group('Tolerans spec ızgarası: HTML ile aynı', () {
    test('tüm harf ve kalite × çap', () {
      var checked = 0;
      var nulls = 0;
      for (final line in expectedSpecs) {
        final p = line.split('|');
        final d = double.parse(p[0]);
        final isHole = p[1] == 'hole';
        final desig = parseDesignation(p[2])!;
        final spec = isHole ? holeSpec(desig.letter, desig.grade, d) : shaftSpec(desig.letter, desig.grade, d);
        if (p[3] == 'null') {
          expect(spec, isNull, reason: line);
          nulls++;
        } else {
          expect(spec, isNotNull, reason: line);
          expect(spec!.upper, closeTo(double.parse(p[3]), 1e-12), reason: line);
          expect(spec.lower, closeTo(double.parse(p[4]), 1e-12), reason: line);
          expect(spec.itUm, closeTo(double.parse(p[5]), 1e-12), reason: line);
          expect(spec.designation, p[2], reason: line);
        }
        checked++;
      }
      expect(checked, expectedSpecs.length);
      expect(nulls, greaterThan(0)); // T, V, Y … bazı çaplarda tanımsız
    });
  });

  group('Geçme sonucu: HTML ile aynı metinler', () {
    for (final e in expectedFits) {
      final title = 'Ø${e.d} ${e.hole} / ${e.shaft}';
      test(title, () {
        final ev = evaluateFit(
          nominalText: e.d,
          hole: _side(e.hole, e.selHole),
          shaft: _side(e.shaft, e.selShaft),
        );
        expect(ev.error, e.error);
        expect(ev.rangeNote, e.rangeNote);
        if (e.error != null) {
          expect(ev.result, isNull);
          return;
        }
        final r = ev.result!;
        expect(r.systemTag, e.systemTag);
        expect(r.designation, e.designation);
        expect(r.kind, e.kind);
        expect(r.heroNumber, e.hero);
        expect(r.heroUnit, e.heroUnit);
        expect(r.heroLabel, e.heroLabel);
        expect(r.summary, e.summary);
        expect([for (final s in r.stats) _fmtStat(s)], e.stats);
        expect([for (final x in r.rows) _fmtRow(x)], e.rows);
        expect(r.formulas, e.formulas);
      });
    }
  });

  group('Standart geçme kitaplığı: HTML ile aynı', () {
    for (final e in expectedLibraries) {
      test('Ø${e.d} ${e.system} ${e.type} "${e.query}"', () {
        final all = libraryFits(e.d);
        final type = e.type == 'all' ? null : FitType.values.firstWhere((t) => t.name == e.type);
        final items = filterLibrary(all, system: e.system, type: type, query: e.query);
        expect('${items.length} geçme', e.count);
        expect(items.isEmpty, e.empty);

        final order = type == null ? FitType.values : [type];
        final lines = <String>[
          for (final t in order)
            for (final x in items.where((x) => x.metrics.type == t))
              '${fitLabel[t]}|${x.designation}|${fitRangeText(x.metrics)}',
        ];
        if (type == null) {
          expect(lines, e.items);
        } else {
          // Tür süzgecinde yalnızca ilk ve son kayıt beklenir.
          expect([lines.isEmpty ? '' : lines.first, lines.isEmpty ? '' : lines.last], e.items);
        }
      });
    }
  });
}
