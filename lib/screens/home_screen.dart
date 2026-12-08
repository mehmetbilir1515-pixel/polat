import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/logout.dart';
import '../calculator_specs.dart';
import '../design/motion.dart';
import '../theme.dart';
import '../theme_controller.dart';
import '../widgets/designer_signature.dart';
import 'bearing_lubrication_screen.dart';
import 'calculator_screen.dart';
import 'decanter_3000g_screen.dart';
import 'decanter_specs_screen.dart';
import 'drive_config_screen.dart';
import 'gearbox_torque_screen.dart';
import 'mass_balance_screen.dart';
import 'olive_decanter_params_screen.dart';
import 'rotation_direction_screen.dart';
import 'tolerance_chain_screen.dart';

/// Ana ekrandaki bir kart: özel ekran ya da tanımdan üretilen hesaplayıcı.
typedef HomeEntry = ({
  IconData icon,
  String title,
  String subtitle,
  Widget Function() screen,
});

HomeEntry _fromSpec(String id) {
  final spec = calculatorSpecs.firstWhere((s) => s.id == id);
  return (
    icon: spec.icon,
    title: spec.title,
    subtitle: spec.description,
    screen: () => CalculatorScreen(spec: spec),
  );
}

/// Ana ekran kartlarının sırası (kullanıcının belirlediği sıra).
List<HomeEntry> buildHomeEntries() => [
      // 0 (en üstte): zeytinyağı dekantörü çalışma parametreleri
      (
        icon: Icons.opacity,
        title: 'Zeytinyağı Dekantör Çalışma Parametreleri',
        subtitle: 'PX / PXZ serisini seçin; model ve faza göre çalışma parametreleri, ürün giriş borusu ve su ayar sacı ölçüleri.',
        screen: () => const OliveDecanterParamsScreen(),
      ),
      // 1
      (
        icon: Icons.table_chart_outlined,
        title: 'Dekantör Model Değerleri',
        subtitle: 'Model seçin; devirler, hidrolik kapasite, katı çıkış çapı ve helezon boru çapını görün.',
        screen: () => const DecanterSpecsScreen(),
      ),
      // 2
      _fromSpec('differential-speed'),
      // 3
      (
        icon: Icons.settings_applications_outlined,
        title: 'Dekantör Şanzıman Motor Bilgisi',
        subtitle: 'Seri kodu ve tambur çapını seçin; motor, şanzıman ve kasnak bilgilerini görün.',
        screen: () => const DriveConfigScreen(),
      ),
      // 4
      (
        icon: Icons.speed_outlined,
        title: 'Şanzıman Tork ve Yağlama Bilgisi',
        subtitle: 'Şanzıman tipini seçin; maks. tork dayanımı, yağ bilgisi, yağ miktarı ve yağ kodlarını görün.',
        screen: () => const GearboxTorqueScreen(),
      ),
      // 5
      _fromSpec('g-force'),
      // 5b: Tolerans Zinciri (G-Force'un hemen altında)
      (
        icon: Icons.straighten,
        title: 'Tolerans Zinciri',
        subtitle: 'ISO 286 delik / mil geçme analizi: boşluk, sıkılık, tolerans bölgeleri ve standart geçmeler.',
        screen: () => const ToleranceChainScreen(),
      ),
      // 6
      (
        icon: Icons.rotate_right,
        title: 'Dekantör Motor Dönüş Yönü',
        subtitle: 'Model, şanzıman ve motor tipine göre ana / helezon motoru dönüş yönü.',
        screen: () => const RotationDirectionScreen(),
      ),
      // 7
      _fromSpec('belt-length'),
      // 8 (kasnak boyutu + kasnak hızı)
      _fromSpec('pulley'),
      // 9
      (
        icon: Icons.verified_outlined,
        title: 'Dekantör 3000G Verileri',
        subtitle: 'Model seçin; rulman, şanzıman ve tambur dayanımını 3000G için kontrol edin.',
        screen: () => const Decanter3000gScreen(),
      ),
      // 10
      (
        icon: Icons.settings_input_component_outlined,
        title: 'Dekantör Yağlama Bilgisi',
        subtitle: 'Main Bearing / Helezon Rulmanı; endüstriyel veya zeytinyağı dekantörü ve modele göre yağlama bilgisi.',
        screen: () => const BearingLubricationScreen(),
      ),
      // 11
      (
        icon: Icons.analytics_outlined,
        title: 'Dekantör Kütle Denkliği',
        subtitle: 'Besleme, kek ve sentrat kütle denkliği; polimer tüketimi ve yakalama verimi.',
        screen: () => const MassBalanceScreen(),
      ),
      // 12
      _fromSpec('throughput'),
      // 13
      _fromSpec('flow-rate'),
    ];

/// Ana ekran: dekantör ekranları ve hesaplama araçlarının sıralı listesi.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// İlk görünümde sıralı belirme uygulanan kart sayısı (sonrakiler tembel kurulur, animasyonsuz).
  static const int _animatedCount = 8;

  /// Belirme yalnızca ilk karede kurulan kartlara uygulanır; kaydırınca yeniden oynamaz.
  bool _firstFrame = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstFrame = false);
  }

  Widget _tile(BuildContext context, HomeEntry entry, int index) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tile = MergeSemantics(
      child: Semantics(
        button: true,
        child: PressableScale(
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => entry.screen()),
            );
          },
          child: Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(entry.icon, size: 26, color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          entry.subtitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: mutedColor(context),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, color: subtleColor(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return _firstFrame && index < _animatedCount ? EntranceFade(index: index, child: tile) : tile;
  }

  void _showThemePicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: themeModeNotifier,
          builder: (context, mode, _) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Görünüm',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Açık'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Koyu'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.phone_iphone_outlined),
                      label: Text('Sistem'),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) {
                    HapticFeedback.selectionClick();
                    setThemeMode(s.first);
                  },
                ),
                const DesignerSignature(topPadding: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = buildHomeEntries();
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/icon/icon.png',
                width: 32,
                height: 32,
                semanticLabel: 'POLAT R&D logosu',
              ),
            ),
            const SizedBox(width: 12),
            const Text('POLAT R&D'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Görünüm',
            icon: const Icon(Icons.brightness_6_outlined),
            onPressed: () => _showThemePicker(context),
          ),
          if (logoutSupported)
            IconButton(
              tooltip: 'Çıkış yap',
              icon: const Icon(Icons.logout),
              onPressed: logout,
            ),
        ],
      ),
      body: ListView.separated(
        padding: EdgeInsets.fromLTRB(
          16,
          20,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        // Son öğe: uygulama imzası (kartlardan ayrı, listenin en altında).
        itemCount: entries.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) => index == entries.length
            ? const Padding(padding: EdgeInsets.only(top: 8), child: DesignerSignature())
            : _tile(context, entries[index], index),
      ),
    );
  }
}
