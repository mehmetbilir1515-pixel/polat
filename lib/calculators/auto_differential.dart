import '../format.dart';

// Diferansiyel Hız Hesaplayıcı — "Otomatik Mod".
//
// Model ve kombinasyon verisi (diffModels) ile hesap mantığı kullanıcının
// "POLAT — Dekantör Diferansiyel Hız Hesaplama" HTML sayfasından alınmıştır:
//   Δn = [ D − (nm × f ÷ 50) × ip ] ÷ is
// Veri bloğu HTML'deki MODELS dizisinden betikle üretilir (elle yazılmaz); HTML değişirse yeniden üret.
// Test beklentileri HTML'in kendi kodu çalıştırılarak çıkarılır (test/auto_differential_expected.dart).

/// Bir model için şanzıman / kasnak / motor kombinasyonu.
class DiffCombo {
  const DiffCombo(this.gearbox, this.pulley, this.motorRpm, this.ratio, this.drive);

  /// Şanzıman adı (ör. ZSPN619/129).
  final String gearbox;

  /// Kasnak oranı (hesapta tam değer kullanılır; ekranda 1 ondalık gösterilir).
  final double pulley;

  /// Helezon motorunun 50 Hz'deki nominal devri (dev/dk).
  final double motorRpm;

  /// Şanzıman çevrim oranı.
  final double ratio;

  /// Tahrik tipi (Akuple / Kayış-Kasnak); HTML verisinde vardır, ekranda gösterilmez.
  final String drive;
}

class DiffModel {
  const DiffModel(this.name, this.workingSpeed, this.bodySpeed, this.combos);

  final String name;

  /// Maks. çalışma devri (tambur hızı, dev/dk): tabloda vurgulanan satır.
  final int workingSpeed;

  /// Maks. gövde devri (dev/dk).
  final int bodySpeed;
  final List<DiffCombo> combos;
}

const List<DiffModel> diffModels = [
  DiffModel('S200', 5300, 5500, [
    DiffCombo('ZS612/87', 1.5, 3000.0, 87.0, 'Kayış-Kasnak'),
  ]),
  DiffModel('S300', 4300, 4500, [
    DiffCombo('ZS614/87', 1.0, 3000.0, 87.0, 'Akuple'),
    DiffCombo('ZSPN614/105', 1.0, 3000.0, 105.0, 'Kayış-Kasnak'),
    DiffCombo('ZS616M/87', 1.0, 3000.0, 87.0, 'Akuple'),
  ]),
  DiffModel('S350', 3850, 4200, [
    DiffCombo('ZS616M/87', 1.0, 3000.0, 87.0, 'Akuple'),
    DiffCombo('ZSPN617/129', 1.0, 3000.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZSPN616/129', 1.0, 3000.0, 129.0, 'Kayış-Kasnak'),
  ]),
  DiffModel('S430', 3100, 3500, [
    DiffCombo('ZSPN619/129', 1.1747, 1500.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZS619LX/59', 1.1747, 1500.0, 59.0, 'Kayış-Kasnak'),
    DiffCombo('ZSPN617/129', 1.1747, 3000.0, 129.0, 'Kayış-Kasnak'),
  ]),
  DiffModel('S470', 3100, 3300, [
    DiffCombo('ZS619LX/59', 1.1747, 1500.0, 59.0, 'Kayış-Kasnak'),
    DiffCombo('ZSPN619/129', 1.3126, 1500.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZSPN618/129', 1.31264, 1500.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZSPN621/129', 1.3126, 1500.0, 129.0, 'Kayış-Kasnak'),
  ]),
  DiffModel('S530', 2800, 3000, [
    DiffCombo('ZSPN619/129', 1.0, 1500.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZSPN621/129', 1.0, 1500.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZS619LX/59', 1.0, 1500.0, 59.0, 'Kayış-Kasnak'),
  ]),
  DiffModel('S570', 2600, 2800, [
    DiffCombo('ZSPN621/129', 1.0, 1500.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZSPN622/129', 1.0, 1500.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZSPN619/129', 1.0, 1500.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZS619LX/59', 1.4109, 1000.0, 59.0, 'Kayış-Kasnak'),
  ]),
  DiffModel('SX650', 2300, 2500, [
    DiffCombo('ZSPN622/129', 1.0, 1500.0, 129.0, 'Akuple'),
    DiffCombo('ZS619LX/59', 1.0, 1000.0, 59.0, 'Akuple'),
    DiffCombo('ZSPN623/129', 1.0, 1500.0, 129.0, 'Akuple'),
  ]),
  DiffModel('S670', 2100, 2300, [
    DiffCombo('ZSPN625/129', 0.7119, 1500.0, 129.0, 'Kayış-Kasnak'),
    DiffCombo('ZSPN622/129', 0.7119, 1500.0, 129.0, 'Kayış-Kasnak'),
  ]),
];

/// Başlangıçta seçili model (HTML: S530).
const int defaultDiffModelIndex = 5;

/// Hertz sütunları: 0 … 70 sabit; sonuna düzenlenebilir bir sütun eklenir.
const List<double> diffHzStandard = [0, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70];

/// Düzenlenebilir son Hertz sütununun başlangıç değeri ve sınırları.
const double defaultDiffHzLast = 80;
const double diffHzMax = 200;

/// Tambur hızı satırları: 0 … 6000 dev/dk, 100'lük adımlarla.
const int diffDrumStep = 100;
const int diffDrumMax = 6000;

/// DENEME satırı: kullanıcının elle yazdığı değerler (HTML başlangıç değerleri).
class DiffManual {
  const DiffManual({this.pulley = 1.2, this.motor = 1500, this.ratio = 84});

  final double pulley;
  final double motor;
  final double ratio;

  DiffManual copyWith({double? pulley, double? motor, double? ratio}) => DiffManual(
        pulley: pulley ?? this.pulley,
        motor: motor ?? this.motor,
        ratio: ratio ?? this.ratio,
      );
}

/// Hesapta kullanılan etkin parametreler (HTML: E4 motor devri, E6 şanzıman oranı, E8 kasnak oranı).
class DiffParams {
  const DiffParams({
    required this.motorRpm,
    required this.ratio,
    required this.pulley,
    required this.label,
  });

  final double motorRpm;
  final double ratio;
  final double pulley;

  /// "Seçili kombinasyon" yazısı: şanzıman adı ya da DENEME.
  final String label;
}

/// Seçili kombinasyonun etkin parametreleri. [comboIndex] -1 ise DENEME satırıdır
/// (HTML'deki gibi: motor 0 → 1500, oran 0 → 1, kasnak 0 → 0).
DiffParams diffParams(DiffModel model, int comboIndex, DiffManual manual) {
  if (comboIndex == -1) {
    return DiffParams(
      motorRpm: manual.motor == 0 ? 1500.0 : manual.motor,
      ratio: manual.ratio == 0 ? 1.0 : manual.ratio,
      pulley: manual.pulley,
      label: 'DENEME',
    );
  }
  final c = model.combos[comboIndex];
  return DiffParams(motorRpm: c.motorRpm, ratio: c.ratio, pulley: c.pulley, label: c.gearbox);
}

/// Helezon motorunun [hz] frekansındaki devri (dev/dk); tablodaki RPM satırı.
double motorRpmAt(DiffParams p, double hz) => p.motorRpm / 50 * hz;

/// Diferansiyel hız (dev/dk): (D − nm·f/50·ip) / is.
double diffAt(DiffParams p, double drumRpm, double hz) {
  final rpmPerHz = p.motorRpm / 50;
  final rpmAtHz = rpmPerHz * hz;
  return (drumRpm - rpmAtHz * p.pulley) / p.ratio;
}

/// Hücre renk sınıfı (HTML: v-zero, v-neg, v-green, v-yellow, v-high).
enum DiffBand { zero, negative, low, mid, high }

DiffBand diffBand(double diff) {
  if (diff.abs() < 0.005) return DiffBand.zero;
  if (diff < 0) return DiffBand.negative;
  if (diff < 3.5) return DiffBand.low;
  if (diff < 10) return DiffBand.mid;
  return DiffBand.high;
}

/// Hücre yazısı: 2 ondalık, ondalık ayırıcı virgül (HTML: toFixed(2)).
/// Yuvarlanınca sıfır olan küçük negatifler "-0,00" yerine "0,00" yazılır.
String diffText(double diff) {
  final text = diff.toStringAsFixed(2).replaceAll('.', ',');
  return text == '-0,00' ? '0,00' : text;
}

/// Kasnak oranı ekranda 1 ondalıkla gösterilir (1 → 1,0 · 1,1747 → 1,2); hesap tam değerle yapılır.
String formatPulley(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

/// Aktif parametre kutularındaki sayı (en çok 4 ondalık, gereksiz sıfır yok).
String formatParam(double value) => formatCompact(value, maxDecimals: 4);

/// Tambur hızı satırları: 0 … [diffDrumMax] (100'lük adım) + modelin çalışma devri (yoksa eklenir), sıralı.
List<int> diffDrumList(int workingSpeed) {
  final list = <int>[for (var d = 0; d <= diffDrumMax; d += diffDrumStep) d];
  if (!list.contains(workingSpeed)) {
    list.add(workingSpeed);
  }
  list.sort();
  return list;
}

class DiffCell {
  const DiffCell(this.text, this.band);

  final String text;
  final DiffBand band;
}

class DiffRow {
  const DiffRow(this.drum, this.isWork, this.cells);

  final int drum;

  /// Seçili modelin çalışma devri satırı mı.
  final bool isWork;
  final List<DiffCell> cells;
}

class DiffTable {
  const DiffTable(this.hzColumns, this.rpmRow, this.rows);

  final List<double> hzColumns;

  /// Her Hertz sütunu için helezon motoru devri (yuvarlanmış).
  final List<int> rpmRow;
  final List<DiffRow> rows;
}

/// Tüm tabloyu kurar (ekran ve test aynı fonksiyonu kullanır).
DiffTable buildDiffTable({
  required DiffModel model,
  required DiffParams params,
  double hzLast = defaultDiffHzLast,
}) {
  final hz = [...diffHzStandard, hzLast];
  final rpmRow = [for (final f in hz) motorRpmAt(params, f).round()];
  final rows = <DiffRow>[
    for (final drum in diffDrumList(model.workingSpeed))
      DiffRow(
        drum,
        drum == model.workingSpeed,
        [
          for (final f in hz)
            () {
              final d = diffAt(params, drum.toDouble(), f);
              return DiffCell(diffText(d), diffBand(d));
            }(),
        ],
      ),
  ];
  return DiffTable(hz, rpmRow, rows);
}
