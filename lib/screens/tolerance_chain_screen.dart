import 'package:flutter/material.dart';

import '../calculators/tolerance_data.dart';
import '../calculators/tolerance_fit.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/tolerance_diagrams.dart';

/// Tolerans Zinciri: ISO 286 delik / mil geçme analizi (nominal ölçü, tolerans bölgeleri,
/// boşluk / sıkılık, standart geçme kitaplığı). Mantık `calculators/tolerance_fit.dart` içindedir.
class ToleranceChainScreen extends StatefulWidget {
  const ToleranceChainScreen({super.key});

  @override
  State<ToleranceChainScreen> createState() => _ToleranceChainScreenState();
}

class _SideState {
  _SideState({required this.letter, required this.grade, required String low, required String up})
      : lowCtl = TextEditingController(text: low),
        upCtl = TextEditingController(text: up);

  bool iso = true;
  bool micrometers = false;
  String letter;
  int grade;
  final TextEditingController lowCtl;
  final TextEditingController upCtl;

  void dispose() {
    lowCtl.dispose();
    upCtl.dispose();
  }

  SideInput toInput() => SideInput(
        iso: iso,
        letter: letter,
        grade: grade,
        lowText: lowCtl.text,
        upText: upCtl.text,
        micrometers: micrometers,
      );
}

Color fitColor(BuildContext context, FitType type) {
  final dark = isDark(context);
  switch (type) {
    case FitType.clearance:
      return dark ? const Color(0xFF6FCF97) : const Color(0xFF1B7F5C);
    case FitType.transition:
      return dark ? ral1003 : const Color(0xFF9A6A00);
    case FitType.interference:
      return dark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E);
  }
}

class _ToleranceChainScreenState extends State<ToleranceChainScreen> {
  final _nominal = TextEditingController(text: '25');
  final _search = TextEditingController();
  late _SideState _hole = _SideState(letter: 'H', grade: 7, low: '0', up: '0,021');
  late _SideState _shaft = _SideState(letter: 'g', grade: 6, low: '-0,020', up: '-0,007');
  bool _zonesTab = true;
  String _system = 'hole';
  FitType? _typeFilter;

  @override
  void dispose() {
    _nominal.dispose();
    _search.dispose();
    _hole.dispose();
    _shaft.dispose();
    super.dispose();
  }

  _SideState _side(bool isHole) => isHole ? _hole : _shaft;

  String _inputValue(double v) => formatCompact(double.parse(v.toStringAsFixed(6)), maxDecimals: 6);

  void _setMode(bool isHole, bool iso) {
    final s = _side(isHole);
    if (s.iso == iso) {
      return;
    }
    setState(() {
      if (!iso) {
        final d = parseNumber(_nominal.text);
        if (d != null && d.isFinite) {
          final r = isoSpec(isHole: isHole, letter: s.letter, grade: s.grade, d: d);
          final spec = r.spec;
          if (spec != null) {
            final f = s.micrometers ? 0.001 : 1.0;
            s.lowCtl.text = _inputValue(spec.lower / f);
            s.upCtl.text = _inputValue(spec.upper / f);
          }
        }
      }
      s.iso = iso;
    });
  }

  void _setUnit(bool isHole, bool micro) {
    final s = _side(isHole);
    if (s.micrometers == micro) {
      return;
    }
    setState(() {
      final factor = micro ? 1000.0 : 0.001;
      for (final c in [s.lowCtl, s.upCtl]) {
        final v = parseNumber(c.text);
        c.text = v == null ? '' : _inputValue(v * factor);
      }
      s.micrometers = micro;
    });
  }

  void _setLetter(bool isHole, String letter) {
    final s = _side(isHole);
    setState(() {
      s.letter = letter;
      final (lo, hi) = gradeRange(isHole: isHole, letter: letter);
      if (s.grade < lo || s.grade > hi) {
        final fallback = isHole ? 7 : 6;
        s.grade = (fallback >= lo && fallback <= hi) ? fallback : lo;
      }
    });
  }

  void _applyDesignation(bool isHole, String text) {
    final parsed = parseDesignation(text);
    if (parsed == null) {
      return;
    }
    final letters = isHole ? holeLetters : shaftLetters;
    if (!letters.contains(parsed.letter)) {
      return;
    }
    final s = _side(isHole);
    s.letter = parsed.letter;
    final (lo, hi) = gradeRange(isHole: isHole, letter: parsed.letter);
    if (parsed.grade >= lo && parsed.grade <= hi) {
      s.grade = parsed.grade;
    } else {
      final fallback = isHole ? 7 : 6;
      s.grade = (fallback >= lo && fallback <= hi) ? fallback : lo;
    }
    s.iso = true;
  }

  void _quick(String h, String s) {
    setState(() {
      _applyDesignation(true, h);
      _applyDesignation(false, s);
    });
  }

  void _reset() {
    setState(() {
      _nominal.text = '25';
      _search.clear();
      _system = 'hole';
      _typeFilter = null;
      _hole.dispose();
      _shaft.dispose();
      _hole = _SideState(letter: 'H', grade: 7, low: '0', up: '0,021');
      _shaft = _SideState(letter: 'g', grade: 6, low: '-0,020', up: '-0,007');
    });
  }

  // ------------------------------------------------------------------ yardımcı arayüz

  Widget _card({required Widget child, EdgeInsets padding = const EdgeInsets.all(16)}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(padding: padding, child: child),
    );
  }

  Widget _kicker(String text) => Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.1,
          color: subtleColor(context),
        ),
      );

  Widget _title(String text) => Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700));

  Widget _tag(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: mutedColor(context)),
        ),
      );

  /// `**kalın**`, `__vurgulu__`, `_{alt simge}` işaretlemesini metne çevirir.
  List<InlineSpan> _markup(String text, TextStyle base) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*|__(.+?)__|_\{(.+?)\}');
    var pos = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > pos) {
        spans.add(TextSpan(text: text.substring(pos, m.start), style: base));
      }
      if (m.group(1) != null) {
        spans.add(TextSpan(text: m.group(1), style: base.copyWith(fontWeight: FontWeight.w700)));
      } else if (m.group(2) != null) {
        spans.add(TextSpan(
          text: m.group(2),
          style: base.copyWith(fontWeight: FontWeight.w600, color: ral1003Text(context)),
        ));
      } else {
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Transform.translate(
            offset: const Offset(0, 3),
            child: Text(m.group(3)!, style: base.copyWith(fontSize: (base.fontSize ?? 14) * 0.72)),
          ),
        ));
      }
      pos = m.end;
    }
    if (pos < text.length) {
      spans.add(TextSpan(text: text.substring(pos), style: base));
    }
    return spans;
  }

  Color ral1003Text(BuildContext context) => isDark(context) ? ral1003 : const Color(0xFF8A5F00);

  Widget _field(TextEditingController c, String label, {String? suffix, bool signed = false, TextStyle? style}) {
    return TextField(
      controller: c,
      onChanged: (_) => setState(() {}),
      keyboardType: TextInputType.numberWithOptions(decimal: true, signed: signed),
      style: style,
      decoration: InputDecoration(labelText: label, suffixText: suffix),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) text,
    required ValueChanged<T> onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label, contentPadding: const EdgeInsets.fromLTRB(12, 8, 8, 4)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          isDense: true,
          value: value,
          items: [for (final i in items) DropdownMenuItem<T>(value: i, child: Text(text(i)))],
          onChanged: (v) {
            if (v != null) {
              onChanged(v);
            }
          },
        ),
      ),
    );
  }

  Widget _sidePanel(bool isHole, double? d) {
    final s = _side(isHole);
    final name = isHole ? 'Delik' : 'Mil';
    final letters = isHole ? holeLetters : shaftLetters;
    final (lo, hi) = gradeRange(isHole: isHole, letter: s.letter);
    final grades = [for (var g = lo; g <= hi; g++) g];
    final grade = grades.contains(s.grade) ? s.grade : grades.first;

    String info = '—';
    if (d != null && d >= minNominal && d <= maxNominal) {
      final spec = isHole ? holeSpec(s.letter, grade, d) : shaftSpec(s.letter, grade, d);
      info = spec == null
          ? 'bu çap aralığında tanımlı değil'
          : 'alt ${umSigned(spec.lower * 1000)} · üst ${umSigned(spec.upper * 1000)} µm';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: isHole ? ral1003 : Colors.transparent,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: ral1003, width: 1.5),
                  ),
                ),
                const SizedBox(width: 8),
                Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ]),
              SegmentedButton<bool>(
                key: Key('${name.toLowerCase()}-mode'),
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: true, label: Text('ISO kodu')),
                  ButtonSegment(value: false, label: Text('Sayısal ±')),
                ],
                selected: {s.iso},
                onSelectionChanged: (v) => _setMode(isHole, v.first),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (s.iso) ...[
            Row(children: [
              Expanded(
                child: _dropdown<String>(
                  label: '$name harfi',
                  value: s.letter,
                  items: letters,
                  text: (v) => v,
                  onChanged: (v) => _setLetter(isHole, v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _dropdown<int>(
                  label: 'Kalite (IT)',
                  value: grade,
                  items: grades,
                  text: (v) => '$v',
                  onChanged: (v) => setState(() => s.grade = v),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ral1003.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${s.letter}$grade',
                  style: TextStyle(fontWeight: FontWeight.w700, color: ral1003Text(context)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(info, style: TextStyle(fontSize: 13, color: mutedColor(context)))),
            ]),
          ] else ...[
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _field(s.lowCtl, isHole ? 'Alt sapma (EI)' : 'Alt sapma (ei)', signed: true)),
              const SizedBox(width: 10),
              Expanded(child: _field(s.upCtl, isHole ? 'Üst sapma (ES)' : 'Üst sapma (es)', signed: true)),
            ]),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: SegmentedButton<bool>(
                key: Key('${name.toLowerCase()}-unit'),
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: false, label: Text('mm')),
                  ButtonSegment(value: true, label: Text('µm')),
                ],
                selected: {s.micrometers},
                onSelectionChanged: (v) => _setUnit(isHole, v.first),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _inputsCard(Evaluation ev) {
    final d = parseNumber(_nominal.text);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _kicker('Girdiler'),
                const SizedBox(height: 3),
                _title('Ölçü ve toleranslar'),
              ]),
              _tag('ISO 286-2'),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('nominal-field'),
            controller: _nominal,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            decoration: const InputDecoration(
              labelText: 'Nominal ölçü (1–3.150 mm)',
              suffixText: 'mm',
            ),
          ),
          _sidePanel(true, d),
          _sidePanel(false, d),
          const SizedBox(height: 18),
          _kicker('Sık kullanılan geçmeler'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in const [
              ('H7', 'g6'),
              ('H7', 'h6'),
              ('H7', 'k6'),
              ('H7', 'n6'),
              ('H7', 'p6'),
              ('H11', 'c11'),
            ])
              ActionChip(
                key: Key('quick-${p.$1}/${p.$2}'),
                label: Text('${p.$1}/${p.$2}'),
                onPressed: () => _quick(p.$1, p.$2),
              ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Text(ev.rangeNote, style: TextStyle(fontSize: 12.5, color: mutedColor(context))),
            ),
            TextButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.restart_alt, size: 18),
              label: const Text('Sıfırla'),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _errorBox(String text) {
    final c = fitColor(context, FitType.interference);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.error_outline, color: c, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hesaplanamadı', style: TextStyle(fontWeight: FontWeight.w700, color: c)),
            const SizedBox(height: 2),
            Text(text, style: const TextStyle(fontSize: 14)),
          ]),
        ),
      ]),
    );
  }

  Widget _resultCard(Evaluation ev) {
    final r = ev.result;
    if (ev.error != null || r == null) {
      return _card(child: _errorBox(ev.error ?? 'Hesaplanamadı.'));
    }
    final c = fitColor(context, r.type);
    const body = TextStyle(fontSize: 14, height: 1.5);
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _tag(r.systemTag),
              Text(r.designation, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              key: const Key('fit-kind'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: c.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(r.kind, style: TextStyle(fontWeight: FontWeight.w700, color: c)),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 8, children: [
            Text(
              r.heroNumber,
              key: const Key('hero-number'),
              style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, letterSpacing: -1),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(r.heroUnit, style: TextStyle(fontSize: 16, color: mutedColor(context))),
            ),
          ]),
          Text(r.heroLabel, style: TextStyle(fontSize: 13, color: mutedColor(context))),
          const SizedBox(height: 14),
          Text.rich(TextSpan(children: _markup(r.summary, body)), style: body),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, box) {
            final cols = box.maxWidth >= 520 ? r.stats.length : 2;
            final w = (box.maxWidth - (cols - 1) * 8) / cols;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in r.stats)
                Container(
                  width: w,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: onSurface.withValues(alpha: s.on ? 0.06 : 0.03),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.label, style: TextStyle(fontSize: 12, color: mutedColor(context))),
                    const SizedBox(height: 4),
                    Text.rich(TextSpan(children: [
                      TextSpan(
                        text: s.valueUm,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: s.on ? null : subtleColor(context),
                        ),
                      ),
                      if (s.on) TextSpan(text: ' µm', style: TextStyle(fontSize: 12, color: mutedColor(context))),
                    ])),
                    const SizedBox(height: 2),
                    Text(s.valueMm, style: TextStyle(fontSize: 12, color: subtleColor(context))),
                  ]),
                ),
            ]);
          }),
          const SizedBox(height: 16),
          for (final row in r.rows) _tolCard(row),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const Key('steps-tile'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 4),
              title: const Text('Hesap adımları', style: TextStyle(fontWeight: FontWeight.w700)),
              children: [
                for (final f in r.formulas)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text.rich(TextSpan(children: _markup(f, body)), style: body),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tolCard(FitTableRow row) {
    Widget kv(String k, String v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: TextStyle(fontSize: 11.5, color: subtleColor(context))),
            const SizedBox(height: 2),
            Text(v, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
          ]),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.10)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(row.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          Text(row.designation, style: TextStyle(color: ral1003Text(context), fontWeight: FontWeight.w700)),
          const Spacer(),
          Text('T = ${row.tolerance}', style: TextStyle(fontSize: 12.5, color: mutedColor(context))),
        ]),
        const SizedBox(height: 8),
        Row(children: [kv('Alt sapma', row.lower), kv('Üst sapma', row.upper)]),
        const SizedBox(height: 8),
        Row(children: [kv('En küçük ölçü', row.min), kv('En büyük ölçü', row.max)]),
      ]),
    );
  }

  Widget _diagramCard(Evaluation ev) {
    final m = ev.metrics;
    final hole = ev.hole;
    final shaft = ev.shaft;
    final d = ev.d;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                _kicker('Görselleştirme'),
                const SizedBox(height: 3),
                _title('Tolerans şeması'),
              ]),
              SegmentedButton<bool>(
                key: const Key('diagram-tabs'),
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: true, label: Text('Bölgeler')),
                  ButtonSegment(value: false, label: Text('Ölçü zinciri')),
                ],
                selected: {_zonesTab},
                onSelectionChanged: (v) => setState(() => _zonesTab = v.first),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (m == null || hole == null || shaft == null || d == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  ev.error == null ? 'Geçerli değerler girin' : 'Şema için geçerli bir ölçü ve tolerans girin',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedColor(context)),
                ),
              ),
            )
          else
            LayoutBuilder(builder: (context, box) {
              final compact = box.maxWidth < 560;
              final palette = DiagramPalette.of(context, fitColor(context, m.type));
              final Size vb;
              final CustomPainter painter;
              if (_zonesTab) {
                vb = zoneViewBox(compact: compact);
                painter = ToleranceZonePainter(
                  d: d,
                  hole: hole,
                  shaft: shaft,
                  metrics: m,
                  compact: compact,
                  palette: palette,
                );
              } else {
                vb = compact ? chainViewBoxCompact() : chainViewBox();
                painter = ToleranceChainPainter(
                  d: d,
                  hole: hole,
                  shaft: shaft,
                  metrics: m,
                  compact: compact,
                  palette: palette,
                );
              }
              return AspectRatio(
                aspectRatio: vb.width / vb.height,
                child: CustomPaint(key: const Key('tolerance-diagram'), painter: painter),
              );
            }),
          const SizedBox(height: 10),
          Text(
            'Sapmalar µm cinsindendir. Şema, okunabilirlik için ölçeklendirilmiştir.',
            style: TextStyle(fontSize: 12, color: subtleColor(context)),
          ),
        ],
      ),
    );
  }

  Widget _libraryCard(Evaluation ev) {
    final d = ev.d;
    final valid = d != null && d >= minNominal && d <= maxNominal;
    final all = valid ? libraryFits(d) : <LibraryFit>[];
    final shown = filterLibrary(all, system: _system, type: _typeFilter, query: _search.text);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _kicker('Standart tablo'),
                  const SizedBox(height: 3),
                  _title('Standart geçmeler'),
                  const SizedBox(height: 4),
                  Text(
                    'Delik ve mil esaslı standart geçmeler. Bir satıra dokunarak uygulayın.',
                    style: TextStyle(fontSize: 13, color: mutedColor(context)),
                  ),
                ]),
              ),
              const SizedBox(width: 8),
              _tag(valid ? '${shown.length} / ${all.where((x) => x.entry.system == _system).length}' : '—'),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<String>(
            key: const Key('library-system'),
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: const [
              ButtonSegment(value: 'hole', label: Text('Delik esaslı')),
              ButtonSegment(value: 'shaft', label: Text('Mil esaslı')),
            ],
            selected: {_system},
            onSelectionChanged: (v) => setState(() => _system = v.first),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            ChoiceChip(
              label: const Text('Tümü'),
              selected: _typeFilter == null,
              onSelected: (_) => setState(() => _typeFilter = null),
            ),
            for (final t in FitType.values)
              ChoiceChip(
                key: Key('type-${t.name}'),
                label: Text(fitLabel[t]!),
                selected: _typeFilter == t,
                onSelected: (_) => setState(() => _typeFilter = t),
              ),
          ]),
          const SizedBox(height: 10),
          TextField(
            key: const Key('library-search'),
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Geçme ara — H7/g6',
              prefixIcon: Icon(Icons.search, size: 20),
            ),
          ),
          const SizedBox(height: 8),
          if (!valid)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text('Geçerli bir nominal ölçü girin', style: TextStyle(color: mutedColor(context))),
              ),
            )
          else if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text('Eşleşen geçme yok', style: TextStyle(color: mutedColor(context))),
              ),
            )
          else
            for (final x in shown) _libraryRow(x),
        ],
      ),
    );
  }

  Widget _libraryRow(LibraryFit x) {
    final c = fitColor(context, x.metrics.type);
    final rangeHint = x.metrics.type == FitType.transition ? 'En büyük boşluk / sıkılık' : null;
    return InkWell(
      key: Key('lib-${x.designation}'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() {
        _applyDesignation(true, x.hole.designation);
        _applyDesignation(false, x.shaft.designation);
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(children: [
          SizedBox(
            width: 92,
            child: Text(x.designation, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(7)),
            child: Text(
              fitLabel[x.metrics.type]!,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Tooltip(
              message: rangeHint ?? '',
              child: Text(
                fitRangeText(x.metrics),
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 12.5, color: mutedColor(context)),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ev = evaluateFit(nominalText: _nominal.text, hole: _hole.toInput(), shaft: _shaft.toInput());
    return Scaffold(
      appBar: AppBar(title: const Text('Tolerans Zinciri')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(16),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                _inputsCard(ev),
                _resultCard(ev),
                _diagramCard(ev),
                _libraryCard(ev),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 20),
                  child: Text(
                    'Veri: ISO 286-1 / 286-2 · IT1–IT18 · 1–3150 mm · ${isoLibrary.length} standart geçme',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, color: subtleColor(context)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
