// Dekantör su ayar sacı ve bek ayarı hesapları.
//
// Formüller kullanıcının "Dekantör Su Ayar Sacı ve Bek Ayarı" HTML'inden alınmıştır:
//   Ø sac  = Ø ref − 2·(H − H ref)          H = H ref + (Ø ref − Ø sac) / 2
//   Ø bek  = Ø kapalı + 2·(P − P kapalı)    P = P kapalı + (Ø bek − Ø kapalı) / 2
//   geçme  = (Ø sac − Ø bek) / 2            tavsiye aralığı 2–8 mm
// Test beklentileri bu formüllerden bağımsız bir referans betikle üretilmiştir.

import 'dart:math' as math;

/// Bekin sacı geçmesi için tavsiye edilen alt ve üst sınır (mm, tek yön).
const double weirOverlapMin = 2;
const double weirOverlapMax = 8;

/// Tavsiye aralığı dışında gösterilen uyarı.
const String weirOverlapWarning = 'Tavsiye Edilen Bek Ayar Ölçüsü Dışındadır';

/// Su ayar sacı: referans H ve o H'deki sac çapı.
class WeirReference {
  const WeirReference({required this.hRef, required this.dRef});

  final double hRef;
  final double dRef;

  /// H ölçüsünden sac çapı.
  double diameter(double h) => dRef - 2 * (h - hRef);

  /// Sac çapından H ölçüsü.
  double hFor(double diameter) => hRef + (dRef - diameter) / 2;
}

/// Bek: tam kapalıyken P, bek boyu (L) ve bek çapı.
class BekReference {
  const BekReference({required this.p0, required this.d0});

  /// Tam kapalıyken bek ölçüsü P (mm).
  final double p0;

  /// Tam kapalıyken bek çapı (Ø mm).
  final double d0;

  /// P ölçüsünden bek çapı.
  double diameter(double p) => d0 + 2 * (p - p0);

  /// Bek çapından P ölçüsü.
  double pFor(double diameter) => p0 + (diameter - d0) / 2;
}

/// Bekin sacı geçmesi: (Ø sac − Ø bek) / 2 (mm, tek yön).
double weirOverlap(double weirDiameter, double bekDiameter) => (weirDiameter - bekDiameter) / 2;

/// Geçme tavsiye aralığında mı (2–8 mm).
bool overlapOk(double overlap) =>
    overlap >= weirOverlapMin - 1e-9 && overlap <= weirOverlapMax + 1e-9;

/// İstenen geçme için gereken bek çapı (H ve sac çapı sabit): Ø sac − 2·hedef.
double needBekDiameter(double weirDiameter, double targetOverlap) =>
    weirDiameter - 2 * targetOverlap;

double _r1(double v) => (v * 10).round() / 10;

/// Sac tablosundaki çaplar (büyükten küçüğe): Ø ref çevresinde ±20, 2'şer mm; Ø ref yoksa eklenir.
List<double> weirTableDiameters(double dRef) {
  final base = (dRef / 2).round() * 2;
  final result = <double>[for (var x = base + 20; x >= base - 20; x -= 2) x.toDouble()];
  if (!result.any((x) => (x - dRef).abs() < 0.05)) result.add(_r1(dRef));
  result.sort((a, b) => b.compareTo(a));
  return result;
}

/// Bek tablosundaki çaplar (küçükten büyüğe): Ø kapalıdan, P ref+25'teki çapa kadar, en çok 60 satır.
List<double> bekTableDiameters(BekReference ref) {
  final result = <double>[];
  final end = ref.diameter(ref.p0 + 25) + 1e-6;
  for (var x = (ref.d0 / 2).ceil() * 2.0; x <= end && result.length < 60; x += 2) {
    result.add(x);
  }
  if (!result.any((x) => (x - ref.d0).abs() < 0.05)) result.insert(0, _r1(ref.d0));
  return result;
}

/// Kaydırıcı sınırları: referans çevresi, mevcut değer dışarı taşarsa genişler.
({double min, double max}) sliderRange(double lo, double hi, double current) =>
    (min: math.min(lo, current), max: math.max(hi, current));

/// Tablo hücresinden tek bir sayı okur ("113 mm" -> 113, "227" -> 227, "8,8" -> 8.8).
/// Hücrede sayı yoksa ("***"), boşsa ya da birden fazla sayı varsa ("153 mm/ 135 mm") null döner.
double? singleNumber(String? cell) {
  if (cell == null) return null;
  final matches = RegExp(r'\d+(?:[.,]\d+)?').allMatches(cell).toList();
  if (matches.length != 1) return null;
  return double.tryParse(matches.first.group(0)!.replaceAll(',', '.'));
}
