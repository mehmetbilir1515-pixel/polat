// Canlı tork hesabı: invertörde görülen tork yüzdesinden motor ve şanzıman çıkış momenti.
//
// Formüller kullanıcının "Motor – Şanzıman Tork Hesaplayıcı" HTML'inden alınmıştır:
//   nominal moment  T = 9550 · P / n            (P: kW, n: rpm)
//   motor momenti   = nominal · yüzde / 100
//   şanzıman çıkışı = motor momenti · oran · verim
//   kullanım oranı  = çıkış / maksimum moment · 100
//   limit yüzdesi   = maksimum / (nominal · oran · verim) · 100
// Test beklentileri bu formüllerden bağımsız bir referans betikle üretilmiştir.

import 'validation.dart';

/// Hızlı karşılaştırma tablosundaki invertör tork yüzdeleri.
const List<int> liveTorqueComparisonPercents = [25, 50, 75, 100, 125];

/// Güç (kW) ve devirden (rpm) nominal moment (Nm): T = 9550 · P / n.
/// Geçersizse (sıfır ya da negatif) null döner.
double? nominalTorqueFromPower(double kw, double rpm) {
  if (!(kw > 0 && rpm > 0) || !kw.isFinite || !rpm.isFinite) return null;
  return 9550 * kw / rpm;
}

/// Bir tork yüzdesi için hesap sonucu.
class LiveTorqueResult {
  const LiveTorqueResult({
    required this.motorNm,
    required this.outputNm,
    required this.usagePercent,
    required this.thresholdPercent,
  });

  /// Motor momenti (Nm).
  final double motorNm;

  /// Şanzıman çıkış momenti (Nm).
  final double outputNm;

  /// Şanzıman maksimum moment kullanım oranı (%).
  final double usagePercent;

  /// Şanzıman limitine denk gelen invertör tork yüzdesi (%).
  final double thresholdPercent;

  /// Şanzıman maksimum momenti aşıldı mı (kullanım >= %100).
  bool get exceeded => usagePercent >= 100;
}

/// Girdiler geçersizse [CalculationException] fırlatır (mesaj kullanıcıya gösterilir).
/// [percent] negatifse 0 kabul edilir (HTML'deki gibi).
LiveTorqueResult liveTorque({
  required double percent,
  required double ratedNm,
  required double ratio,
  required double efficiencyPercent,
  required double limitNm,
}) {
  final eff = efficiencyPercent / 100;
  if (!(ratedNm > 0 && ratio > 0 && eff > 0 && eff <= 1 && limitNm > 0) ||
      !ratedNm.isFinite ||
      !ratio.isFinite ||
      !limitNm.isFinite) {
    throw const CalculationException('Değerleri kontrol edin');
  }
  final pct = percent.isFinite && percent > 0 ? percent : 0.0;
  final motor = ratedNm * pct / 100;
  final output = motor * ratio * eff;
  return LiveTorqueResult(
    motorNm: motor,
    outputNm: output,
    usagePercent: output / limitNm * 100,
    thresholdPercent: limitNm / (ratedNm * ratio * eff) * 100,
  );
}
