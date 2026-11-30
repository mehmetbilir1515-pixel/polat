import 'package:flutter/material.dart';

import '../calculators/gearbox_torque.dart';
import '../format.dart';
import '../widgets/gearbox_lubrication_guide.dart';
import '../widgets/live_torque_panel.dart';
import '../theme.dart';
import '../widgets/model_selector.dart';

/// Şanzıman tork ve yağlama bilgisi: şanzıman tipini seçince maksimum tork dayanımı (Nm),
/// yağ bilgisi (gres / sıvı), yağ miktarı ve yağ kodları gösterilir.
class GearboxTorqueScreen extends StatefulWidget {
  const GearboxTorqueScreen({super.key});

  @override
  State<GearboxTorqueScreen> createState() => _GearboxTorqueScreenState();
}

class _GearboxTorqueScreenState extends State<GearboxTorqueScreen> {
  String? _selectedModel;

  /// "Canlı Tork Değerini Hesapla" sekmesi açık mı.
  bool _liveOpen = false;

  /// Şanzıman adından redüksiyon oranını okur: yalnızca "ZS612/87", "ZS 617/25",
  /// "ZS618FX-59" gibi tek sayılı adlarda (aralıklı/karmaşık adlarda null).
  static double? _ratioFromModel(String model) {
    final m = RegExp(r'^[A-Za-z ]+\d+[A-Za-z]*\s*[/-]\s*(\d+)$').firstMatch(model.trim());
    return m == null ? null : double.parse(m.group(1)!);
  }

  Widget _valueCard(String label, String value, {String? unit, Widget? footer}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: mutedColor(context),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800),
                ),
                if (unit != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    unit,
                    style: TextStyle(fontSize: 16, color: subtleColor(context)),
                  ),
                ],
              ],
            ),
            if (footer != null) ...[
              const SizedBox(height: 14),
              footer,
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = _selectedModel;
    final entry = selected == null ? null : gearboxTorqueFor(selected);
    return Scaffold(
      appBar: AppBar(title: const Text('Şanzıman Tork ve Yağlama Bilgisi')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Şanzıman tipini seçin; maksimum tork dayanımı, yağ bilgisi ve yağ miktarı görünsün.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              ModelSelector(
                title: 'ŞANZIMAN TİPİ SEÇİNİZ',
                models: gearboxTorqueModels,
                value: selected,
                onChanged: (value) => setState(() => _selectedModel = value),
              ),
              if (entry != null) ...[
                const SizedBox(height: 20),
                Text(
                  entry.model,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _valueCard(
                  'Maks. Tork Dayanımı',
                  formatNumber(entry.maxTorqueNm.toDouble(), decimals: 0),
                  unit: 'Nm',
                  footer: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => setState(() => _liveOpen = !_liveOpen),
                        icon: Icon(_liveOpen ? Icons.expand_less : Icons.calculate_outlined),
                        label: const Text('Canlı Tork Değerini Hesapla'),
                      ),
                      if (_liveOpen) ...[
                        const SizedBox(height: 16),
                        LiveTorquePanel(
                          // Şanzıman değişince panel yeni limit ve orana göre yeniden başlar.
                          key: ValueKey(entry.model),
                          limitNm: entry.maxTorqueNm.toDouble(),
                          initialRatio: _ratioFromModel(entry.model),
                        ),
                      ],
                    ],
                  ),
                ),
                _valueCard('Yağ Bilgisi', entry.oil.label),
                _valueCard(
                  'Yağ Miktarı',
                  formatCompact(entry.oilAmount, maxDecimals: 1),
                  unit: entry.oil.unit,
                ),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(greaseCodeNote, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 8),
                        Text(liquidOilCodeNote, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const GearboxLubricationGuide(),
            ],
          ),
        ),
      ),
    );
  }
}
