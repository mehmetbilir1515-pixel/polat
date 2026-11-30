import 'package:flutter_test/flutter_test.dart';
import 'package:polat_rd/calculators/live_torque.dart';
import 'package:polat_rd/calculators/validation.dart';

// Beklenen değerler HTML hesaplayıcısının formüllerinden bağımsız bir Python referans betiğiyle
// üretilmiştir (koddan türetilmemiştir).
void main() {
  test('HTML başlangıç değerleri: nominal 240,4 Nm, %50, oran 59, verim %95, limit 10400', () {
    final r = liveTorque(
      percent: 50,
      ratedNm: 240.4,
      ratio: 59,
      efficiencyPercent: 95,
      limitNm: 10400,
    );
    expect(r.motorNm, closeTo(120.2, 1e-9));
    expect(r.outputNm, closeTo(6737.21, 1e-6));
    expect(r.usagePercent, closeTo(64.78086538461538, 1e-9));
    expect(r.thresholdPercent, closeTo(77.18328506904193, 1e-9));
    expect(r.exceeded, isFalse);
  });

  test('%100 ve %125 satırları; limit aşımı', () {
    final r100 = liveTorque(
        percent: 100, ratedNm: 240.4, ratio: 59, efficiencyPercent: 95, limitNm: 10400);
    expect(r100.motorNm, closeTo(240.4, 1e-9));
    expect(r100.outputNm, closeTo(13474.42, 1e-6));
    expect(r100.usagePercent, closeTo(129.56173076923076, 1e-9));
    expect(r100.exceeded, isTrue);
    final r125 = liveTorque(
        percent: 125, ratedNm: 240.4, ratio: 59, efficiencyPercent: 95, limitNm: 10400);
    expect(r125.outputNm, closeTo(16843.025, 1e-6));
  });

  test('küçük şanzıman: nominal 100 Nm, %60, oran 87, verim %90, limit 630', () {
    final r = liveTorque(
        percent: 60, ratedNm: 100, ratio: 87, efficiencyPercent: 90, limitNm: 630);
    expect(r.motorNm, closeTo(60, 1e-9));
    expect(r.outputNm, closeTo(4698, 1e-9));
    expect(r.usagePercent, closeTo(745.7142857142858, 1e-9));
    expect(r.thresholdPercent, closeTo(8.045977011494253, 1e-9));
  });

  test('negatif yüzde 0 sayılır', () {
    final r = liveTorque(
        percent: -5, ratedNm: 240.4, ratio: 59, efficiencyPercent: 95, limitNm: 10400);
    expect(r.motorNm, 0);
    expect(r.outputNm, 0);
  });

  test('güç + devir: T = 9550·P/n', () {
    expect(nominalTorqueFromPower(37.7, 1500)!, closeTo(240.02333333333334, 1e-9));
    expect(nominalTorqueFromPower(30, 1500)!, closeTo(191.0, 1e-9));
    expect(nominalTorqueFromPower(0, 1500), isNull);
    expect(nominalTorqueFromPower(30, 0), isNull);
  });

  test('geçersiz girdi CalculationException fırlatır', () {
    for (final args in [
      (240.4, 0.0, 95.0, 10400.0),
      (0.0, 59.0, 95.0, 10400.0),
      (240.4, 59.0, 0.0, 10400.0),
      (240.4, 59.0, 101.0, 10400.0),
      (240.4, 59.0, 95.0, 0.0),
    ]) {
      expect(
        () => liveTorque(
          percent: 50,
          ratedNm: args.$1,
          ratio: args.$2,
          efficiencyPercent: args.$3,
          limitNm: args.$4,
        ),
        throwsA(isA<CalculationException>()),
      );
    }
  });
}
