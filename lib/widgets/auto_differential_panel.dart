import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calculators/auto_differential.dart';
import '../format.dart';
import '../theme.dart';
import 'model_selector.dart';

// HTML sayfasındaki tablo renkleri (yalnızca RAL 5004 / RAL 1003 tonları); hücreler kendi
// zeminini ve yazı rengini taşıdığı için açık ve koyu temada aynı kalır.
const Color _mid = Color(0xFF2F3343);
const Color _pale = Color(0xFFFEF4DD);
const Color _paleStrong = Color(0xFFFDE3AD);
const Color _grey = Color(0xFFDCDDE4);
const Color _drumBg = Color(0xFFEEF0F5);

const double _cellW = 56;
const double _cellH = 30;
const double _drumW = 92;

Color _bandColor(DiffBand band) {
  switch (band) {
    case DiffBand.zero:
      return ral1003;
    case DiffBand.low:
      return _pale;
    case DiffBand.mid:
      return _paleStrong;
    case DiffBand.negative:
    case DiffBand.high:
      return _grey;
  }
}

/// Diferansiyel Hız "Otomatik Mod": model ve kombinasyon seçilir, tüm tambur hızı / frekans
/// tablosu hazır hesaplanır (kullanıcının HTML sayfasındaki mantık).
class AutoDifferentialPanel extends StatefulWidget {
  const AutoDifferentialPanel({super.key});

  @override
  State<AutoDifferentialPanel> createState() => _AutoDifferentialPanelState();
}

class _AutoDifferentialPanelState extends State<AutoDifferentialPanel> {
  int _modelIndex = defaultDiffModelIndex;
  int _comboIndex = 0; // -1 = DENEME
  DiffManual _manual = const DiffManual();
  double _hzLast = defaultDiffHzLast;

  final _manualPulley = TextEditingController(text: '1,2');
  final _manualMotor = TextEditingController(text: '1500');
  final _manualRatio = TextEditingController(text: '84');
  final _hzController = TextEditingController(text: '80');

  final _leftScroll = ScrollController();
  final _rightScroll = ScrollController();
  bool _syncing = false;

  DiffModel get _model => diffModels[_modelIndex];

  @override
  void initState() {
    super.initState();
    _leftScroll.addListener(() => _link(_leftScroll, _rightScroll));
    _rightScroll.addListener(() => _link(_rightScroll, _leftScroll));
    _scrollToWork();
  }

  @override
  void dispose() {
    _manualPulley.dispose();
    _manualMotor.dispose();
    _manualRatio.dispose();
    _hzController.dispose();
    _leftScroll.dispose();
    _rightScroll.dispose();
    super.dispose();
  }

  /// Sol (tambur hızı) ve sağ (değerler) sütunlar birlikte kayar.
  void _link(ScrollController from, ScrollController to) {
    if (_syncing || !from.hasClients || !to.hasClients) {
      return;
    }
    _syncing = true;
    final max = to.position.maxScrollExtent;
    to.jumpTo(from.offset.clamp(0.0, max));
    _syncing = false;
  }

  /// Seçili modelin çalışma devri satırını görünür alana getirir.
  void _scrollToWork() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_leftScroll.hasClients) {
        return;
      }
      final drums = diffDrumList(_model.workingSpeed);
      final index = drums.indexOf(_model.workingSpeed);
      final target = (index * _cellH - 2 * _cellH).clamp(0.0, _leftScroll.position.maxScrollExtent);
      _leftScroll.jumpTo(target);
    });
  }

  void _setModel(int index) {
    setState(() {
      _modelIndex = index;
      _comboIndex = 0;
    });
    _scrollToWork();
  }

  void _setCombo(int index) => setState(() => _comboIndex = index);

  DiffParams get _params => diffParams(_model, _comboIndex, _manual);

  void _onManual() {
    setState(() {
      _manual = DiffManual(
        pulley: parseNumber(_manualPulley.text) ?? 0,
        motor: parseNumber(_manualMotor.text) ?? 0,
        ratio: parseNumber(_manualRatio.text) ?? 0,
      );
    });
  }

  void _onHz(String text) {
    final v = parseNumber(text);
    if (v != null && v >= 0 && v <= diffHzMax) {
      setState(() => _hzLast = v);
    }
  }

  // ---------------------------------------------------------------- bölümler

  Widget _section(BuildContext context, String title, Widget child) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.7),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  /// Model seçici ve seçili modelin çalışma devri kutusu (Aktif parametreler kartının başında).
  Widget _modelPicker(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
          KeyedSubtree(
            key: const ValueKey('auto-model-selector'),
            child: ModelSelector(
              title: 'MODEL SEÇİNİZ',
              models: [for (final m in diffModels) m.name],
              value: _model.name,
              onChanged: (name) {
                final i = diffModels.indexWhere((m) => m.name == name);
                if (i >= 0) {
                  _setModel(i);
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: ral1003,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ral5004, width: 2),
            ),
            child: Column(
              children: [
                const Text(
                  'SEÇİLİ MODELİN ÇALIŞMA DEVRİ',
                  style: TextStyle(color: ral5004, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_model.workingSpeed} RPM',
                  key: const ValueKey('auto-working-speed'),
                  style: const TextStyle(color: ral5004, fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Model / maks. çalışma devri / maks. gövde devri tablosu (diferansiyel hız tablosunun altında).
  Widget _modelTableSection(BuildContext context) {
    final theme = Theme.of(context);
    return _section(
      context,
      'Maks. çalışma ve gövde devirleri',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Table(
            border: TableBorder.all(color: const Color(0xFFC9CED8)),
            columnWidths: const {0: FlexColumnWidth(1.1), 1: FlexColumnWidth(2), 2: FlexColumnWidth(2)},
            children: [
              TableRow(
                decoration: const BoxDecoration(color: ral5004),
                children: [
                  for (final h in const ['Model', 'Maks. Çalışma Devri (rpm)', 'Maks. Gövde Devri (rpm)'])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                      child: Text(
                        h,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                ],
              ),
              for (var i = 0; i < diffModels.length; i++)
                TableRow(
                  decoration: BoxDecoration(color: i == _modelIndex ? ral1003 : Colors.transparent),
                  children: [
                    for (final text in [diffModels[i].name, '${diffModels[i].workingSpeed}', '${diffModels[i].bodySpeed}'])
                      InkWell(
                        key: text == diffModels[i].name ? ValueKey('model-row-${diffModels[i].name}') : null,
                        onTap: () => _setModel(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                          child: Text(
                            text,
                            textAlign: text == diffModels[i].name ? TextAlign.left : TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: i == _modelIndex ? FontWeight.w800 : FontWeight.w500,
                              color: i == _modelIndex ? ral5004 : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Tablodaki bir modele dokunarak da seçim yapabilirsiniz. Çalışma devri, seçilen modelin Maks. Çalışma Devri sütunundan gelir.',
            style: theme.textTheme.bodySmall?.copyWith(color: mutedColor(context), height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _paramRow(String label, String value, Key key) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ral5004, width: 2),
        color: Colors.white,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    style: const TextStyle(color: ral5004, fontSize: 12, fontWeight: FontWeight.w700, height: 1.25),
                  ),
                ),
              ),
            ),
            Container(
              width: 120,
              color: ral1003,
              alignment: Alignment.center,
              child: Text(
                value,
                key: key,
                style: const TextStyle(color: ral5004, fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sub(String base, String sub, TextStyle style) {
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: base),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Transform.translate(
              offset: const Offset(0, 3),
              child: Text(sub, style: style.copyWith(fontSize: (style.fontSize ?? 14) * 0.65)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paramsSection(BuildContext context) {
    final theme = Theme.of(context);
    final p = _params;
    return _section(
      context,
      'Aktif parametreler',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _modelPicker(context),
          const SizedBox(height: 16),
          _paramRow('Nominal Helezon Motoru Hızı (@50 hz)', formatParam(p.motorRpm), const ValueKey('param-motor')),
          const SizedBox(height: 8),
          _paramRow('Şanzuman Çevrim Oranı', formatParam(p.ratio), const ValueKey('param-ratio')),
          const SizedBox(height: 8),
          _paramRow('Kasnak Oranı Factor', formatPulley(p.pulley), const ValueKey('param-pulley')),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: mutedColor(context).withValues(alpha: 0.5)),
            ),
            child: Text.rich(
              TextSpan(
                style: theme.textTheme.bodySmall?.copyWith(color: mutedColor(context)),
                children: [
                  const TextSpan(text: 'Seçili kombinasyon: '),
                  TextSpan(
                    text: p.label,
                    style: TextStyle(fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface),
                  ),
                ],
              ),
              key: const ValueKey('param-combo'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formulaSection(BuildContext context) {
    const formulaStyle = TextStyle(color: ral5004, fontSize: 17, fontWeight: FontWeight.w800);
    const defStyle = TextStyle(color: Color(0xFF3A4050), fontSize: 12, height: 1.4);
    Widget def(Widget symbol, String text) => Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 34, child: Align(alignment: Alignment.centerRight, child: symbol)),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: defStyle)),
            ],
          ),
        );
    const symStyle = TextStyle(color: ral5004, fontSize: 14, fontWeight: FontWeight.w800);
    return _section(
      context,
      'Diferansiyel hız formülü',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            // Tek kenar çizgili çerçeve yuvarlak köşeyle birlikte kullanılamaz; köşe düz bırakıldı.
            decoration: const BoxDecoration(
              color: _pale,
              border: Border(left: BorderSide(color: ral1003, width: 6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text('Δn = [ D − (', style: formulaStyle),
                      _sub('n', 'm', formulaStyle),
                      const Text(' × f ÷ 50) × ', style: formulaStyle),
                      _sub('i', 'p', formulaStyle),
                      const Text(' ] ÷ ', style: formulaStyle),
                      _sub('i', 's', formulaStyle),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                def(const Text('Δn', style: symStyle), 'diferansiyel hız (dev/dk)'),
                def(const Text('D', style: symStyle), 'tambur hızı (dev/dk)'),
                def(_sub('n', 'm', symStyle), 'motor nominal hızı, 50 Hz (dev/dk)'),
                def(const Text('f', style: symStyle), 'helezon motoru frekansı (Hz)'),
                def(_sub('i', 'p', symStyle), 'kasnak oranı'),
                def(_sub('i', 's', symStyle), 'şanzıman oranı'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _comboTile(BuildContext context, {required int index, required bool selected, required Widget body}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? ral1003.withValues(alpha: isDark(context) ? 0.22 : 0.25) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? ral1003 : theme.dividerTheme.color ?? Colors.grey, width: selected ? 2 : 1),
        ),
        child: InkWell(
          key: ValueKey('combo-$index'),
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticFeedback.selectionClick();
            _setCombo(index);
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 10, top: 2),
                  child: Icon(
                    selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: selected ? theme.colorScheme.onSurface : mutedColor(context),
                    size: 22,
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kv(BuildContext context, String k, String v) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 16, top: 2),
      child: Text.rich(
        TextSpan(
          style: theme.textTheme.bodySmall?.copyWith(color: mutedColor(context)),
          children: [
            TextSpan(text: '$k: '),
            TextSpan(text: v, style: TextStyle(fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface)),
          ],
        ),
      ),
    );
  }

  Widget _manualField(String label, TextEditingController c, Key key) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: TextField(
          key: key,
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          ),
          onTap: () => _setCombo(-1),
          onChanged: (_) => _onManual(),
        ),
      ),
    );
  }

  Widget _comboSection(BuildContext context) {
    final theme = Theme.of(context);
    final model = _model;
    return _section(
      context,
      'Motor – şanzıman – kasnak kombinasyonları (${model.name})',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < model.combos.length; i++)
            _comboTile(
              context,
              index: i,
              selected: _comboIndex == i,
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1} · ${model.combos[i].gearbox}',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    children: [
                      _kv(context, 'Kasnak oranı', formatPulley(model.combos[i].pulley)),
                      _kv(context, 'Hel. motor devri', formatParam(model.combos[i].motorRpm)),
                      _kv(context, 'Şanz. oranı', formatParam(model.combos[i].ratio)),
                    ],
                  ),
                ],
              ),
            ),
          _comboTile(
            context,
            index: -1,
            selected: _comboIndex == -1,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DENEME', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _manualField('Kasnak oranı', _manualPulley, const ValueKey('manual-pulley')),
                    _manualField('Hel. motor devri', _manualMotor, const ValueKey('manual-motor')),
                    _manualField('Şanz. oranı', _manualRatio, const ValueKey('manual-ratio')),
                  ],
                ),
              ],
            ),
          ),
          Text(
            'Kombinasyonlardan birine dokunarak seçin. DENEME satırına kendi kasnak oranı / motor devri / şanzıman oranı '
            'değerlerinizi yazabilirsiniz. Seçim, aktif parametreleri ve diferansiyel tablosunu anında günceller. '
            'Kasnak oranı ekranda 1 ondalık gösterilir; hesaplama her zaman tam değerle yapılır.',
            style: theme.textTheme.bodySmall?.copyWith(color: mutedColor(context), height: 1.4),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------- tablo

  Widget _cell(String text, Color bg, Color fg, {double width = _cellW, FontWeight? weight, Key? key}) {
    return Container(
      key: key,
      width: width,
      height: _cellH,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        border: const Border(
          right: BorderSide(color: Color(0xFFD6D9E2)),
          bottom: BorderSide(color: Color(0xFFD6D9E2)),
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: weight ?? FontWeight.w500),
      ),
    );
  }

  Widget _legend(BuildContext context) {
    Widget item(Color color, String text, {Color? border}) => Padding(
          padding: const EdgeInsets.only(right: 14, bottom: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(color: border ?? const Color(0xFF8B90A0)),
                ),
              ),
              const SizedBox(width: 5),
              Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: mutedColor(context))),
            ],
          ),
        );
    return Wrap(
      children: [
        item(_grey, 'Negatif / yüksek'),
        item(_pale, '0 – 3,5'),
        item(_paleStrong, '3,5 – 10'),
        item(ral1003, 'Seçili modelin çalışma devri'),
        item(ral1003, '${formatCompact(_hzLast)} Hz (değiştirilebilir)', border: ral5004),
      ],
    );
  }

  Widget _tableSection(BuildContext context) {
    final theme = Theme.of(context);
    final table = buildDiffTable(model: _model, params: _params, hzLast: _hzLast);
    final cols = table.hzColumns.length;
    final rightWidth = cols * _cellW;

    // Sol sabit sütun: başlık hücreleri + tambur hızları.
    final left = Column(
      children: [
        _cell('', ral1003, ral5004, width: _drumW),
        _cell('Tambur Hızı (RPM)', _mid, ral1003, width: _drumW, weight: FontWeight.w800),
        _cell('RPM', _paleStrong, ral5004, width: _drumW, weight: FontWeight.w800),
        SizedBox(
          height: 360,
          child: ListView.builder(
            controller: _leftScroll,
            itemExtent: _cellH,
            itemCount: table.rows.length,
            itemBuilder: (context, i) {
              final row = table.rows[i];
              return row.isWork
                  ? _cell('${row.drum} ◀', ral5004, ral1003, width: _drumW, weight: FontWeight.w800, key: ValueKey('drum-${row.drum}'))
                  : _cell('${row.drum}', _drumBg, ral5004, width: _drumW, weight: FontWeight.w700, key: ValueKey('drum-${row.drum}'));
            },
          ),
        ),
      ],
    );

    // Sağ sütunlar: yatay kayar; başlık satırları sabit, gövde dikey kayar.
    final right = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: rightWidth,
        child: Column(
          children: [
            Container(
              width: rightWidth,
              height: _cellH,
              alignment: Alignment.center,
              color: ral1003,
              child: const Text(
                'Helezon Motoru Dönüş Hızı / Hertz',
                style: TextStyle(color: ral5004, fontSize: 13, fontWeight: FontWeight.w800),
              ),
            ),
            Row(
              children: [
                for (var c = 0; c < cols; c++)
                  c == cols - 1
                      ? Container(
                          width: _cellW,
                          height: _cellH,
                          color: ral1003,
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  key: const ValueKey('hz-last'),
                                  controller: _hzController,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: ral5004, fontSize: 12, fontWeight: FontWeight.w800),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.zero),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.zero,
                                      borderSide: BorderSide(color: ral5004),
                                    ),
                                  ),
                                  onChanged: _onHz,
                                ),
                              ),
                              const Text('Hz', style: TextStyle(color: ral5004, fontSize: 9, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        )
                      : _cell(formatCompact(table.hzColumns[c]), _mid, Colors.white, weight: FontWeight.w800),
              ],
            ),
            Row(
              children: [
                for (var c = 0; c < cols; c++)
                  _cell('${table.rpmRow[c]}', _pale, ral5004, weight: FontWeight.w800, key: ValueKey('rpm-$c')),
              ],
            ),
            SizedBox(
              height: 360,
              child: ListView.builder(
                controller: _rightScroll,
                itemExtent: _cellH,
                itemCount: table.rows.length,
                itemBuilder: (context, i) {
                  final row = table.rows[i];
                  return Row(
                    children: [
                      for (var c = 0; c < cols; c++)
                        _cell(
                          row.cells[c].text,
                          row.isWork ? ral1003 : _bandColor(row.cells[c].band),
                          ral5004,
                          weight: row.isWork || row.cells[c].band == DiffBand.zero ? FontWeight.w800 : FontWeight.w500,
                          key: ValueKey('cell-${row.drum}-$c'),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    return _section(
      context,
      'Diferansiyel hız tablosu (RPM)',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _legend(context),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(border: Border.all(color: const Color(0xFF8B90A0)), borderRadius: BorderRadius.circular(6)),
            clipBehavior: Clip.antiAlias,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: _drumW, child: left),
                Expanded(child: right),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Satırlar tambur hızı, sütunlar helezon motoru frekansı (Hz). Sarı satır seçili modelin çalışma devridir. '
            'Son sütun varsayılan 80 Hz olup, dekantörün çalışacağı frekansa göre başlıktaki kutudan değiştirilebilir.',
            style: theme.textTheme.bodySmall?.copyWith(color: mutedColor(context), height: 1.4),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _paramsSection(context),
        const SizedBox(height: 14),
        _comboSection(context),
        const SizedBox(height: 14),
        _tableSection(context),
        const SizedBox(height: 14),
        _modelTableSection(context),
        const SizedBox(height: 14),
        _formulaSection(context),
      ],
    );
  }
}
