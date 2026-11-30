import 'package:flutter/material.dart';

import '../calculators/live_torque.dart';
import '../calculators/validation.dart';
import '../format.dart';
import '../theme.dart';

/// "Canlı Tork Değerini Hesapla": invertörde görülen tork yüzdesinden motor ve şanzıman
/// çıkış momentini hesaplar. Hesaplar kullanıcının HTML hesaplayıcısındaki gibidir.
class LiveTorquePanel extends StatefulWidget {
  const LiveTorquePanel({super.key, required this.limitNm, this.initialRatio});

  /// Seçilen şanzımanın maksimum tork dayanımı (Nm); "maksimum moment" alanına gelir.
  final double limitNm;

  /// Şanzıman adından okunabilen redüksiyon oranı (yoksa null: HTML'deki 59 kullanılır).
  final double? initialRatio;

  @override
  State<LiveTorquePanel> createState() => _LiveTorquePanelState();
}

enum _RatedMode { torque, power }

class _LiveTorquePanelState extends State<LiveTorquePanel> {
  // HTML'deki başlangıç değerleri.
  static const String _defRated = '240,4';
  static const String _defPower = '37,7';
  static const String _defSpeed = '1500';
  static const String _defRatio = '59';
  static const String _defEff = '95';
  static const String _defPct = '50';

  late final TextEditingController _rated = TextEditingController(text: _defRated);
  late final TextEditingController _power = TextEditingController(text: _defPower);
  late final TextEditingController _speed = TextEditingController(text: _defSpeed);
  late final TextEditingController _ratio = TextEditingController(text: _ratioText());
  late final TextEditingController _eff = TextEditingController(text: _defEff);
  late final TextEditingController _limit = TextEditingController(text: _limitText());
  late final TextEditingController _pct = TextEditingController(text: _defPct);

  _RatedMode _mode = _RatedMode.torque;

  String _ratioText() =>
      widget.initialRatio == null ? _defRatio : formatCompact(widget.initialRatio!, maxDecimals: 2);

  String _limitText() => formatCompact(widget.limitNm, maxDecimals: 1);

  @override
  void dispose() {
    for (final c in [_rated, _power, _speed, _ratio, _eff, _limit, _pct]) {
      c.dispose();
    }
    super.dispose();
  }

  double _num(TextEditingController c) => parseNumber(c.text) ?? double.nan;

  double get _ratedNm => _mode == _RatedMode.power
      ? (nominalTorqueFromPower(_num(_power), _num(_speed)) ?? double.nan)
      : _num(_rated);

  void _reset() {
    setState(() {
      _mode = _RatedMode.torque;
      _pct.text = _defPct;
      _rated.text = _defRated;
      _power.text = _defPower;
      _speed.text = _defSpeed;
      _ratio.text = _ratioText();
      _eff.text = _defEff;
      _limit.text = _limitText();
    });
  }

  Widget _field(String label, TextEditingController c, {String? suffix, String? helper}) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(labelText: label, suffixText: suffix, helperText: helper),
    );
  }

  Widget _resultBox(String label, String value, {Color? valueColor, double size = 26}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: mutedColor(context))),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: valueColor),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pctValue = parseNumber(_pct.text) ?? 0;
    final pct = pctValue < 0 ? 0.0 : pctValue;

    LiveTorqueResult? result;
    String? error;
    try {
      result = liveTorque(
        percent: pct,
        ratedNm: _ratedNm,
        ratio: _num(_ratio),
        efficiencyPercent: _num(_eff),
        limitNm: _num(_limit),
      );
    } on CalculationException catch (e) {
      error = e.message;
    }

    const okColor = Color(0xFF2E7D32);
    final badColor = theme.colorScheme.error;
    final limitStr = '${formatNumber(_num(_limit), decimals: 0)} Nm';
    final rated = _ratedNm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_RatedMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: _RatedMode.torque, label: Text('Nominal moment (Nm)')),
            ButtonSegment(value: _RatedMode.power, label: Text('Güç + Devir')),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        const SizedBox(height: 14),
        if (_mode == _RatedMode.torque)
          _field('Motor nominal momenti (Nm)', _rated)
        else ...[
          Row(
            children: [
              Expanded(child: _field('Motor gücü (kW)', _power)),
              const SizedBox(width: 12),
              Expanded(child: _field('Motor devri (rpm)', _speed)),
            ],
          ),
          const SizedBox(height: 10),
          _resultBox(
            'Hesaplanan nominal moment  ·  T = 9550 · P / n',
            rated.isFinite ? '${formatNumber(rated, decimals: 1)} Nm' : '— Nm',
            size: 18,
          ),
        ],
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _field(
                'Redüksiyon oranı',
                _ratio,
                helper: widget.initialRatio == null ? null : 'Şanzıman adından; kontrol edin',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: _field('Şanzıman verimi (%)', _eff)),
          ],
        ),
        const SizedBox(height: 10),
        _field('Şanzıman maksimum momenti (Nm)', _limit),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: _reset, child: const Text('İlk değerlere dön')),
        const Divider(height: 28),
        _field('İnvertörde görülen tork (%)', _pct),
        Slider(
          value: pct > 150 ? 150 : pct,
          max: 150,
          divisions: 300,
          semanticFormatterCallback: (v) => '%${formatCompact(v, maxDecimals: 1)}',
          onChanged: (v) => setState(() => _pct.text = formatCompact(v, maxDecimals: 1)),
        ),
        if (result == null)
          _resultBox(error ?? 'Değerleri kontrol edin', 'Geçerli giriş gerekli', size: 16)
        else ...[
          Row(
            children: [
              Expanded(
                child: _resultBox('Motor momenti', '${formatNumber(result.motorNm, decimals: 1)} Nm'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _resultBox(
                  'Şanzıman çıkış momenti',
                  '${formatNumber(result.outputNm, decimals: 0)} Nm',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Şanzıman maksimum moment kullanım oranı',
                  style: TextStyle(fontSize: 12, color: mutedColor(context)),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatNumber(result.usagePercent, decimals: 1)}%',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    minHeight: 12,
                    value: (result.usagePercent / 100).clamp(0.0, 1.0),
                    color: result.exceeded ? badColor : ral1003,
                    backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.12),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  result.exceeded
                      ? 'Şanzıman maksimum momenti aşılmış ($limitStr)'
                      : '$limitStr sınırının altında',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: result.exceeded ? badColor : okColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _resultBox(
            'Şanzıman limitine denk gelen invertör tork yüzdesi',
            '${formatNumber(result.thresholdPercent, decimals: 1)}%',
            size: 20,
          ),
          const SizedBox(height: 6),
          Text(
            'Motor nominal momenti ${formatNumber(rated, decimals: 1)} Nm kabul edilerek hesaplanmıştır.',
            style: TextStyle(fontSize: 12, color: mutedColor(context)),
          ),
          const SizedBox(height: 16),
          Text(
            'Hızlı karşılaştırma',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Table(
            columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(3), 2: FlexColumnWidth(3)},
            children: [
              TableRow(
                children: [
                  for (final h in ['İnvertör torku', 'Motor momenti', 'Şanzıman çıkışı'])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(h, style: TextStyle(fontSize: 12, color: mutedColor(context))),
                    ),
                ],
              ),
              for (final p in liveTorqueComparisonPercents)
                () {
                  final r = liveTorque(
                    percent: p.toDouble(),
                    ratedNm: rated,
                    ratio: _num(_ratio),
                    efficiencyPercent: _num(_eff),
                    limitNm: _num(_limit),
                  );
                  return TableRow(
                    children: [
                      for (final t in [
                        '$p%',
                        '${formatNumber(r.motorNm, decimals: 1)} Nm',
                        '${formatNumber(r.outputNm, decimals: 0)} Nm',
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                    ],
                  );
                }(),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'Önemli teknik not',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Bu hesap, invertördeki tork yüzdesinin motorun nominal momentine göre gerçek/hesaplanan motor momentini temsil ettiğini varsayar. Nominal momenti bilmiyorsanız Güç + Devir sekmesinden T = 9550 · P / n formülüyle hesaplayabilirsiniz. Fuji FRENIC-MEGA G2\'de izlenen monitör değerinin tam adı ve kontrol modu doğrulanmadan yüzdeyi doğrudan gerçek mil momenti kabul etmeyin. Özellikle skaler V/f kontrolde düşük frekansta bu gösterge gerçek momentle birebir örtüşmeyebilir.',
          style: TextStyle(fontSize: 12, height: 1.4, color: mutedColor(context)),
        ),
        const SizedBox(height: 8),
        Text(
          'Verim %95 varsayımdır. Gerçek verim, üretici verisi ve şanzımanın maksimum moment değerinin tanımıyla doğrulanmalıdır. Maksimum moment mutlak mekanik üst sınırsa, ayar noktasını tam sınıra koymak yerine üretici onaylı emniyet payı bırakın. Bu araç koruma/ayar onayı yerine geçmez.',
          style: TextStyle(fontSize: 12, height: 1.4, color: mutedColor(context)),
        ),
      ],
    );
  }
}
