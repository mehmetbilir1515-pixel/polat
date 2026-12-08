import '../format.dart';
import 'tolerance_data.dart';

// Tolerans Zinciri — ISO 286 delik / mil geçme analizi.
//
// Hesap mantığı, sayı biçimleri ve metinler kullanıcının "Tolerans Zinciri" HTML sayfasından alınmıştır
// (holeSpec / shaftSpec / metrics / updateResult / renderLibrary). Veri: tolerance_data.dart (üretilmiş).
// Test beklentileri HTML'in kendi kodu çalıştırılarak çıkarılır (test/tolerance_expected.dart).
//
// Metinlerde işaretleme: **kalın**, __vurgulu__, _{alt simge}.

const double minNominal = 1;
const double maxNominal = 3150;
const double _eps = 1e-9;

const List<String> holeLetters = [
  'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'JS', 'J', 'K', 'M', 'N', 'P', 'R', 'S', 'T', 'U', 'V', 'X', 'Y', 'Z', 'ZA', 'ZB', 'ZC', //
];
const List<String> shaftLetters = [
  'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'js', 'j', 'k', 'm', 'n', 'p', 'r', 's', 't', 'u', 'v', 'x', 'y', 'z', 'za', 'zb', 'zc', //
];

enum FitType { clearance, transition, interference }

const Map<FitType, String> fitTitle = {
  FitType.clearance: 'Boşluklu geçme',
  FitType.transition: 'Geçmeli geçme',
  FitType.interference: 'Sıkı geçme',
};
const Map<FitType, String> fitLabel = {
  FitType.clearance: 'Boşluklu',
  FitType.transition: 'Geçmeli',
  FitType.interference: 'Sıkı',
};

// --------------------------------------------------------------------- sayı biçimi

/// Ondalık dizgeyi (en kısa gösterim) "yarım yukarı" (sıfırdan uzağa) yuvarlar; Intl.NumberFormat ile aynı.
String _roundHalfExpand(double absValue, int decimals) {
  final s = absValue.toString();
  final parts = s.toLowerCase().split('e');
  final exp = parts.length > 1 ? int.parse(parts[1]) : 0;
  final mant = parts[0];
  final dot = mant.indexOf('.');
  final intLen = dot < 0 ? mant.length : dot;
  var digits = mant.replaceAll('.', '');
  var pointPos = intLen + exp; // virgülden önceki basamak sayısı
  // Baştaki sıfırları at.
  while (digits.length > 1 && digits.startsWith('0')) {
    digits = digits.substring(1);
    pointPos -= 1;
  }
  final keep = pointPos + decimals; // korunacak basamak sayısı
  BigInt kept;
  if (keep < 0) {
    kept = BigInt.zero;
  } else {
    final padded = digits.length >= keep ? digits : digits.padRight(keep, '0');
    kept = keep == 0 ? BigInt.zero : BigInt.parse(padded.substring(0, keep));
    final next = padded.length > keep ? int.parse(padded[keep]) : 0;
    if (next >= 5) {
      kept += BigInt.one;
    }
  }
  var out = kept.toString();
  if (decimals > 0) {
    out = out.padLeft(decimals + 1, '0');
    return '${out.substring(0, out.length - decimals)}.${out.substring(out.length - decimals)}';
  }
  return out;
}

/// HTML'deki fmt(): tr-TR, binlik nokta, ondalık virgül, eksi işareti "−" (U+2212).
String trFmt(double value, {int min = 0, int max = 3}) {
  if (!value.isFinite) {
    return '—';
  }
  final v = value.abs() < 5e-12 ? 0.0 : value;
  final rounded = _roundHalfExpand(v.abs(), max);
  final pieces = rounded.split('.');
  var frac = pieces.length > 1 ? pieces[1] : '';
  while (frac.length > min && frac.endsWith('0')) {
    frac = frac.substring(0, frac.length - 1);
  }
  final intPart = pieces[0];
  final grouped = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) {
      grouped.write('.');
    }
    grouped.write(intPart[i]);
  }
  final sign = v < 0 ? '−' : '';
  return '$sign$grouped${frac.isEmpty ? '' : ',$frac'}';
}

String trFmtSigned(double value, {int min = 0, int max = 3}) {
  if (!value.isFinite) {
    return '—';
  }
  final n = value.abs() < 5e-12 ? 0.0 : value;
  return (n > 0 ? '+' : '') + trFmt(n, min: min, max: max);
}

String dNum(double v) => trFmt(v);
String mm3(double v) => trFmt(v, min: 3, max: 3);
String mmSigned(double v) => trFmtSigned(v, min: 3, max: 3);
String umNum(double v) => trFmt(v, max: 1);
String umSigned(double v) => trFmtSigned(v, max: 1);

// ------------------------------------------------------------------- ISO 286 sapmaları

ItRow? _itRow(double d) {
  for (final r in isoItRows) {
    if (d > r.o - 1e-9 && d <= r.u + 1e-9) {
      return r;
    }
  }
  return null;
}

DevRow? _devRow(List<DevRow> rows, double d) {
  for (final r in rows) {
    if (d > r.o - 1e-9 && d <= r.u + 1e-9) {
      return r;
    }
  }
  return null;
}

/// Çap aralığı satırı (IT tablosundaki).
({double o, double u})? diameterRange(double d) {
  final r = _itRow(d);
  return r == null ? null : (o: r.o, u: r.u);
}

String rangeText(({double o, double u})? row) {
  if (row == null) {
    return '—';
  }
  final lo = row.o <= 0 ? 1.0 : row.o;
  return '${dNum(lo)}–${dNum(row.u)} mm';
}

/// IT kalitesinin (1…18) çaptaki toleransı (µm); tanımsızsa null.
double? itAt(int grade, double d) {
  final row = _itRow(d);
  if (row == null || grade < 1 || grade > row.v.length) {
    return null;
  }
  return row.v[grade - 1];
}

/// Harfe göre seçilebilir kalite aralığı.
(int, int) gradeRange({required bool isHole, required String letter}) {
  if (isHole) {
    if (letter == 'J' || letter == 'K' || letter == 'M' || letter == 'N') {
      return (6, 8);
    }
    if (letter == 'P') {
      return (6, 7);
    }
  } else {
    if (letter == 'j' || letter == 'k') {
      return (5, 8);
    }
  }
  return (5, 11);
}

({String letter, int grade})? parseDesignation(String text) {
  final m = RegExp(r'^([A-Za-z]{1,2})(\d{1,2})$').firstMatch(text.trim());
  if (m == null) {
    return null;
  }
  return (letter: m.group(1)!, grade: int.parse(m.group(2)!));
}

/// Delik ya da mil toleransı. Sapmalar mm cinsindendir.
class ToleranceSpec {
  const ToleranceSpec({
    required this.isIso,
    required this.letter,
    required this.grade,
    required this.designation,
    required this.upper,
    required this.lower,
    required this.itUm,
  });

  final bool isIso;
  final String? letter;
  final int? grade;
  final String designation;
  final double upper;
  final double lower;
  final double itUm;
}

ToleranceSpec? shaftSpec(String letter, int grade, double d) {
  final row = _devRow(isoShaftRows, d);
  final it = itAt(grade, d);
  if (row == null || it == null) {
    return null;
  }
  final v = row.v;
  double es;
  double ei;
  if (letter == 'js') {
    es = it / 2;
    ei = -it / 2;
  } else if (letter == 'j') {
    final base = grade <= 6 ? v['j56'] : (grade == 7 ? v['j7'] : v['j8']);
    if (base == null) {
      return null;
    }
    ei = base;
    es = ei + it;
  } else if (letter == 'k') {
    final base = grade <= 7 ? v['k47'] : v['kOther'];
    if (base == null) {
      return null;
    }
    ei = base;
    es = ei + it;
  } else if (letter.length == 1 && 'abcdefgh'.contains(letter)) {
    final base = v[letter];
    if (base == null) {
      return null;
    }
    es = base;
    ei = es - it;
  } else {
    final base = v[letter];
    if (base == null) {
      return null;
    }
    ei = base;
    es = ei + it;
  }
  return ToleranceSpec(
    isIso: true,
    letter: letter,
    grade: grade,
    designation: '$letter$grade',
    upper: es / 1000,
    lower: ei / 1000,
    itUm: it,
  );
}

ToleranceSpec? holeSpec(String letter, int grade, double d) {
  final row = _devRow(isoHoleRows, d);
  final it = itAt(grade, d);
  if (row == null || it == null) {
    return null;
  }
  final v = row.v;
  double es;
  double ei;
  if (letter == 'JS') {
    es = it / 2;
    ei = -it / 2;
  } else if (letter.length == 1 && 'ABCDEFGH'.contains(letter)) {
    final base = v[letter];
    if (base == null) {
      return null;
    }
    ei = base;
    es = ei + it;
  } else if (letter == 'J') {
    final base = grade == 6 ? v['J6'] : (grade == 7 ? v['J7'] : (grade == 8 ? v['J8'] : null));
    if (base == null) {
      return null;
    }
    es = base;
    ei = es - it;
  } else if (letter == 'K' || letter == 'M' || letter == 'N' || letter == 'P') {
    if (grade < 6 || grade > 8) {
      return null;
    }
    if (letter == 'P' && grade > 7) {
      return null;
    }
    final base = v[letter];
    final prev = itAt(grade - 1, d);
    if (base == null || prev == null) {
      return null;
    }
    es = base + (it - prev);
    ei = es - it;
  } else {
    final base = v[letter];
    if (base == null) {
      return null;
    }
    es = base;
    ei = es - it;
  }
  return ToleranceSpec(
    isIso: true,
    letter: letter,
    grade: grade,
    designation: '$letter$grade',
    upper: es / 1000,
    lower: ei / 1000,
    itUm: it,
  );
}

/// Sayısal (elle yazılan) tolerans; birim çarpanı mm'ye çevirir. Hata varsa [error] dolu gelir.
({ToleranceSpec? spec, String? error}) numericSpec({
  required String name,
  required double? upper,
  required double? lower,
  required bool micrometers,
}) {
  if (upper == null || lower == null) {
    return (spec: null, error: '$name için alt ve üst sapma değerlerini girin.');
  }
  final f = micrometers ? 1 / 1000 : 1.0;
  final up = upper * f;
  final low = lower * f;
  if (up < low) {
    return (spec: null, error: '$name: üst sapma, alt sapmadan küçük olamaz.');
  }
  return (
    spec: ToleranceSpec(
      isIso: false,
      letter: null,
      grade: null,
      designation: 'özel',
      upper: up,
      lower: low,
      itUm: (up - low) * 1000,
    ),
    error: null,
  );
}

/// ISO kodundan tolerans; çap için tanımsızsa hata metni döner.
({ToleranceSpec? spec, String? error}) isoSpec({
  required bool isHole,
  required String? letter,
  required int? grade,
  required double d,
}) {
  final name = isHole ? 'Delik' : 'Mil';
  if (letter == null || letter.isEmpty || grade == null) {
    return (spec: null, error: '$name için harf ve kalite seçin.');
  }
  final spec = isHole ? holeSpec(letter, grade, d) : shaftSpec(letter, grade, d);
  if (spec == null) {
    return (
      spec: null,
      error: '$name $letter$grade, Ø${dNum(d)} mm için tanımlı değil. Farklı bir harf veya kalite seçin.',
    );
  }
  return (spec: spec, error: null);
}

// -------------------------------------------------------------------------- ölçüler

class FitMetrics {
  const FitMetrics({
    required this.holeMin,
    required this.holeMax,
    required this.shaftMin,
    required this.shaftMax,
    required this.maxC,
    required this.minC,
    required this.type,
  });

  final double holeMin;
  final double holeMax;
  final double shaftMin;
  final double shaftMax;

  /// En büyük boşluk (Dmax − dmin), mm.
  final double maxC;

  /// En küçük boşluk (Dmin − dmax), mm; negatifse sıkılık.
  final double minC;
  final FitType type;
}

FitMetrics fitMetrics(double d, ToleranceSpec hole, ToleranceSpec shaft) {
  final holeMin = d + hole.lower;
  final holeMax = d + hole.upper;
  final shaftMin = d + shaft.lower;
  final shaftMax = d + shaft.upper;
  final maxC = holeMax - shaftMin;
  final minC = holeMin - shaftMax;
  var type = FitType.clearance;
  if (minC < -_eps) {
    type = maxC <= _eps ? FitType.interference : FitType.transition;
  }
  return FitMetrics(
    holeMin: holeMin,
    holeMax: holeMax,
    shaftMin: shaftMin,
    shaftMax: shaftMax,
    maxC: maxC,
    minC: minC,
    type: type,
  );
}

String systemLabel(ToleranceSpec hole, ToleranceSpec shaft) {
  if (hole.isIso && shaft.isIso) {
    final holeH = hole.letter == 'H';
    final shaftH = shaft.letter == 'h';
    if (holeH && shaftH) {
      return 'H/h sistemi';
    }
    if (holeH) {
      return 'Delik esaslı sistem';
    }
    if (shaftH) {
      return 'Mil esaslı sistem';
    }
    return 'Karışık sistem';
  }
  if (hole.isIso && hole.letter == 'H') {
    return 'Delik esaslı + sayısal mil';
  }
  if (shaft.isIso && shaft.letter == 'h') {
    return 'Mil esaslı + sayısal delik';
  }
  if (!hole.isIso && !shaft.isIso) {
    return 'Sayısal tolerans';
  }
  return 'Karma gösterim';
}

String fitName(ToleranceSpec hole, ToleranceSpec shaft) {
  if (!hole.isIso && !shaft.isIso) {
    return 'özel tolerans';
  }
  return '${hole.designation}/${shaft.designation}';
}

String fitRangeText(FitMetrics m) {
  switch (m.type) {
    case FitType.clearance:
      return '${umNum(m.minC * 1000)}–${umNum(m.maxC * 1000)} µm';
    case FitType.interference:
      return '${umNum(-m.maxC * 1000)}–${umNum(-m.minC * 1000)} µm';
    case FitType.transition:
      return '${umNum(m.maxC * 1000)} / ${umNum(-m.minC * 1000)} µm';
  }
}

String zoneSummary(FitMetrics m) {
  switch (m.type) {
    case FitType.clearance:
      return 'Boşluk ${umNum(m.minC * 1000)}–${umNum(m.maxC * 1000)} µm';
    case FitType.interference:
      return 'Sıkılık ${umNum(-m.maxC * 1000)}–${umNum(-m.minC * 1000)} µm';
    case FitType.transition:
      return '${umNum(m.maxC * 1000)} µm boşluk / ${umNum(-m.minC * 1000)} µm sıkılık';
  }
}

// ------------------------------------------------------------------------ sonuç metni

class FitStat {
  const FitStat(this.label, this.valueUm, this.valueMm, this.on);

  final String label;

  /// "7" (kapalıysa "—").
  final String valueUm;

  /// "0,007 mm" (kapalıysa "bu geçmede oluşmaz").
  final String valueMm;
  final bool on;
}

class FitTableRow {
  const FitTableRow(this.name, this.designation, this.lower, this.upper, this.min, this.max, this.tolerance);

  final String name;
  final String designation;
  final String lower;
  final String upper;
  final String min;
  final String max;
  final String tolerance;
}

class FitResult {
  const FitResult({
    required this.type,
    required this.systemTag,
    required this.designation,
    required this.kind,
    required this.heroNumber,
    required this.heroUnit,
    required this.heroLabel,
    required this.summary,
    required this.stats,
    required this.rows,
    required this.formulas,
  });

  final FitType type;
  final String systemTag;
  final String designation;
  final String kind;
  final String heroNumber;
  final String heroUnit;
  final String heroLabel;

  /// İşaretlemeli özet (**kalın**).
  final String summary;
  final List<FitStat> stats;
  final List<FitTableRow> rows;

  /// İşaretlemeli hesap adımları (**kalın**, __vurgulu__, _{alt simge}).
  final List<String> formulas;
}

FitStat _stat(String label, double valueUm, double valueMm, bool on) =>
    FitStat(label, on ? umNum(valueUm) : '—', on ? '${mm3(valueMm)} mm' : 'bu geçmede oluşmaz', on);

FitTableRow _row(String name, ToleranceSpec spec, double min, double max) => FitTableRow(
      name,
      spec.designation,
      mmSigned(spec.lower),
      mmSigned(spec.upper),
      mm3(min),
      mm3(max),
      '${umNum(spec.itUm)} µm',
    );

FitResult buildFitResult(double d, ToleranceSpec hole, ToleranceSpec shaft, FitMetrics m) {
  String hero;
  String label;
  switch (m.type) {
    case FitType.clearance:
      hero = '${umNum(m.minC * 1000)}–${umNum(m.maxC * 1000)}';
      label = 'Boşluk aralığı';
    case FitType.interference:
      hero = '${umNum(-m.maxC * 1000)}–${umNum(-m.minC * 1000)}';
      label = 'Sıkılık aralığı';
    case FitType.transition:
      hero = '${umNum(m.maxC * 1000)} / ${umNum(-m.minC * 1000)}';
      label = 'En büyük boşluk / sıkılık';
  }

  final holeRange = '${mm3(m.holeMin)}–${mm3(m.holeMax)} mm';
  final shaftRange = '${mm3(m.shaftMin)}–${mm3(m.shaftMax)} mm';
  final lead = 'Delik **$holeRange**, mil **$shaftRange** aralığında.';
  String summary;
  switch (m.type) {
    case FitType.clearance:
      summary = '$lead Montajda **${umNum(m.minC * 1000)}–${umNum(m.maxC * 1000)} µm** boşluk oluşur.';
    case FitType.interference:
      summary =
          '$lead Mil her zaman delikten büyük kalır; **${umNum(-m.maxC * 1000)}–${umNum(-m.minC * 1000)} µm** sıkılık oluşur.';
    case FitType.transition:
      summary =
          '$lead Tolerans bölgeleri kısmen çakışır; **${umNum(m.maxC * 1000)} µm’ye kadar boşluk**, **${umNum(-m.minC * 1000)} µm’ye kadar sıkılık** oluşabilir.';
  }

  final stats = [
    _stat('En büyük boşluk', m.maxC * 1000, m.maxC, m.type != FitType.interference),
    _stat('En küçük boşluk', m.minC * 1000, m.minC, m.type == FitType.clearance),
    _stat('En büyük sıkılık', -m.minC * 1000, -m.minC, m.type != FitType.clearance),
    _stat('En küçük sıkılık', -m.maxC * 1000, -m.maxC, m.type == FitType.interference),
  ];

  final hg = hole.grade != null ? 'IT${hole.grade}' : 'özel';
  final sg = shaft.grade != null ? 'IT${shaft.grade}' : 'özel';
  const nb = ' ';
  final f = <String>[
    'T_{D} = **${umNum(hole.itUm)} µm** $nb·$nb T_{d} = **${umNum(shaft.itUm)} µm** $nb·$nb T_{D} + T_{d} = **${umNum(hole.itUm + shaft.itUm)} µm**',
    'Çap aralığı __${rangeText(diameterRange(d))}__ $nb·$nb $hg = ${umNum(hole.itUm)} µm $nb·$nb $sg = ${umNum(shaft.itUm)} µm',
  ];
  switch (m.type) {
    case FitType.clearance:
      f.add(
          'B_{min} = D_{min} − d_{max} = ${mm3(m.holeMin)} − ${mm3(m.shaftMax)} = **${mm3(m.minC)} mm** (${umNum(m.minC * 1000)} µm)');
      f.add(
          'B_{max} = D_{max} − d_{min} = ${mm3(m.holeMax)} − ${mm3(m.shaftMin)} = **${mm3(m.maxC)} mm** (${umNum(m.maxC * 1000)} µm)');
    case FitType.interference:
      f.add(
          'S_{min} = d_{min} − D_{max} = ${mm3(m.shaftMin)} − ${mm3(m.holeMax)} = **${mm3(-m.maxC)} mm** (${umNum(-m.maxC * 1000)} µm)');
      f.add(
          'S_{max} = d_{max} − D_{min} = ${mm3(m.shaftMax)} − ${mm3(m.holeMin)} = **${mm3(-m.minC)} mm** (${umNum(-m.minC * 1000)} µm)');
    case FitType.transition:
      f.add(
          'B_{max} = D_{max} − d_{min} = ${mm3(m.holeMax)} − ${mm3(m.shaftMin)} = **${mm3(m.maxC)} mm** (${umNum(m.maxC * 1000)} µm)');
      f.add(
          'S_{max} = d_{max} − D_{min} = ${mm3(m.shaftMax)} − ${mm3(m.holeMin)} = **${mm3(-m.minC)} mm** (${umNum(-m.minC * 1000)} µm)');
  }

  return FitResult(
    type: m.type,
    systemTag: systemLabel(hole, shaft),
    designation: 'Ø${dNum(d)} ${fitName(hole, shaft)}',
    kind: fitTitle[m.type]!,
    heroNumber: hero,
    heroUnit: 'µm',
    heroLabel: label,
    summary: summary,
    stats: stats,
    rows: [
      _row('DELİK', hole, m.holeMin, m.holeMax),
      _row('MİL', shaft, m.shaftMin, m.shaftMax),
    ],
    formulas: f,
  );
}

/// Çap aralığı notu: "Çap aralığı 18–30 mm · IT7 21 µm · IT6 13 µm".
String rangeNote(double d, {int? holeGrade, int? shaftGrade}) {
  final row = diameterRange(d);
  if (row == null) {
    return '—';
  }
  final hi = holeGrade != null ? itAt(holeGrade, d) : null;
  final si = shaftGrade != null ? itAt(shaftGrade, d) : null;
  final parts = ['Çap aralığı ${rangeText(row)}'];
  if (hi != null) {
    parts.add('IT$holeGrade ${umNum(hi)} µm');
  }
  if (si != null) {
    parts.add('IT$shaftGrade ${umNum(si)} µm');
  }
  return parts.join(' · ');
}

// ------------------------------------------------------------------------- kitaplık

class LibraryFit {
  const LibraryFit(this.entry, this.hole, this.shaft, this.metrics);

  final LibraryEntry entry;
  final ToleranceSpec hole;
  final ToleranceSpec shaft;
  final FitMetrics metrics;

  String get designation => '${hole.designation}/${shaft.designation}';
}

/// Çapta tanımlı tüm standart geçmeler (Excel sırasıyla).
List<LibraryFit> libraryFits(double d) {
  final all = <LibraryFit>[];
  for (final e in isoLibrary) {
    final h = parseDesignation(e.hole);
    final s = parseDesignation(e.shaft);
    if (h == null || s == null) {
      continue;
    }
    final hs = holeSpec(h.letter, h.grade, d);
    final ss = shaftSpec(s.letter, s.grade, d);
    if (hs == null || ss == null) {
      continue;
    }
    all.add(LibraryFit(e, hs, ss, fitMetrics(d, hs, ss)));
  }
  return all;
}

/// Sistem ('hole' / 'shaft'), tür (null = tümü) ve aramaya göre süzer.
List<LibraryFit> filterLibrary(
  List<LibraryFit> all, {
  required String system,
  FitType? type,
  String query = '',
}) {
  final q = query.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
  return [
    for (final x in all)
      if (x.entry.system == system &&
          (type == null || x.metrics.type == type) &&
          (q.isEmpty || x.designation.toLowerCase().replaceAll(RegExp(r'\s+'), '').contains(q)))
        x,
  ];
}

// ------------------------------------------------------------------ tüm akış (recalc)

/// Delik ya da milin girdileri: ISO kodu (harf + kalite) ya da sayısal sapmalar.
/// Harf ve kalite, sayısal moddayken de saklanır (çap aralığı notu kaliteyi okur).
class SideInput {
  const SideInput({
    this.iso = true,
    this.letter,
    this.grade,
    this.lowText = '',
    this.upText = '',
    this.micrometers = false,
  });

  final bool iso;
  final String? letter;
  final int? grade;
  final String lowText;
  final String upText;
  final bool micrometers;
}

class Evaluation {
  const Evaluation({
    this.d,
    this.error,
    this.rangeNote = '—',
    this.hole,
    this.shaft,
    this.metrics,
    this.result,
  });

  final double? d;

  /// Girdi geçersizse kullanıcıya gösterilecek hata metni.
  final String? error;
  final String rangeNote;
  final ToleranceSpec? hole;
  final ToleranceSpec? shaft;
  final FitMetrics? metrics;
  final FitResult? result;
}

/// HTML'deki recalc(): nominal ölçüyü ve iki tarafın toleransını okuyup sonucu üretir.
Evaluation evaluateFit({
  required String nominalText,
  required SideInput hole,
  required SideInput shaft,
}) {
  final d = parseNumber(nominalText);
  if (d == null || !d.isFinite || d < minNominal || d > maxNominal) {
    return Evaluation(
      d: d,
      error: 'Nominal ölçü ${dNum(minNominal)}–${dNum(maxNominal)} mm aralığında olmalıdır.',
    );
  }
  final note = rangeNote(d, holeGrade: hole.grade, shaftGrade: shaft.grade);

  ({ToleranceSpec? spec, String? error}) read(SideInput side, bool isHole) {
    if (side.iso) {
      return isoSpec(isHole: isHole, letter: side.letter, grade: side.grade, d: d);
    }
    return numericSpec(
      name: isHole ? 'Delik' : 'Mil',
      upper: parseNumber(side.upText),
      lower: parseNumber(side.lowText),
      micrometers: side.micrometers,
    );
  }

  final h = read(hole, true);
  final sh = read(shaft, false);
  final problem = h.error ?? sh.error;
  if (problem != null) {
    return Evaluation(d: d, error: problem, rangeNote: note);
  }
  final m = fitMetrics(d, h.spec!, sh.spec!);
  return Evaluation(
    d: d,
    rangeNote: note,
    hole: h.spec,
    shaft: sh.spec,
    metrics: m,
    result: buildFitResult(d, h.spec!, sh.spec!, m),
  );
}
