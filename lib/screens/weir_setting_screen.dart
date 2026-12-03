import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calculators/weir_setting.dart';
import '../format.dart';
import '../theme.dart';

/// Hesap ekranının başlangıç (satırdan gelen) değerleri; bulunmayan değer null kalır.
class WeirDefaults {
  const WeirDefaults({this.hRef, this.dRef, this.p0, this.bekLength, this.d0});

  /// Referans H ölçüsü (Su Ayar Sacı Kapak Üstü Arası Mesafe).
  final double? hRef;

  /// Bu H'deki sac çapı (Su Ayar Sacı Ölçüsü Ø).
  final double? dRef;

  /// Tam kapalıyken P (Bek Tam Kapalıyken Bek Ölçüsü).
  final double? p0;

  /// Bek tam boyu L (Bek Boyu).
  final double? bekLength;

  /// Tam kapalıyken bek çapı (Bek Tam Kapalı Çap Bilgisi).
  final double? d0;
}

/// "Dekantör Su Ayar Sacı ve Bek Ayarı": kullanıcının HTML hesaplayıcısının uygulaması.
/// [hasBek] false (2 faz) ise bek bölümleri gösterilmez; yalnızca su ayar sacı kalır.
class WeirSettingScreen extends StatefulWidget {
  const WeirSettingScreen({
    super.key,
    required this.modelTitle,
    required this.hasBek,
    required this.defaults,
  });

  final String modelTitle;
  final bool hasBek;
  final WeirDefaults defaults;

  @override
  State<WeirSettingScreen> createState() => _WeirSettingScreenState();
}

class _WeirSettingScreenState extends State<WeirSettingScreen> {
  static const double _targetDefault = 5;

  late final _hRef = TextEditingController();
  late final _dRef = TextEditingController();
  late final _p0 = TextEditingController();
  late final _len = TextEditingController();
  late final _d0 = TextEditingController();
  late final _h = TextEditingController();
  late final _dW = TextEditingController();
  late final _p = TextEditingController();
  late final _dB = TextEditingController();
  late final _target = TextEditingController();

  double? _hVal;
  double? _pVal;
  double _targetVal = _targetDefault;
  String _copyLabel = 'Metni kopyala';

  @override
  void initState() {
    super.initState();
    _applyDefaults();
  }

  @override
  void dispose() {
    for (final c in [_hRef, _dRef, _p0, _len, _d0, _h, _dW, _p, _dB, _target]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _t(double? v) => v == null ? '' : formatCompact(v, maxDecimals: 3);

  void _applyDefaults() {
    final d = widget.defaults;
    _hRef.text = _t(d.hRef);
    _dRef.text = _t(d.dRef);
    _p0.text = _t(d.p0);
    _len.text = _t(d.bekLength);
    _d0.text = _t(d.d0);
    _hVal = d.hRef;
    _pVal = d.p0;
    _targetVal = _targetDefault;
    _target.text = _t(_targetDefault);
    _syncInputs();
  }

  double? _n(TextEditingController c) => parseNumber(c.text);

  WeirReference? get _weirRef {
    final h = _n(_hRef), d = _n(_dRef);
    return h == null || d == null ? null : WeirReference(hRef: h, dRef: d);
  }

  BekReference? get _bekRef {
    final p0 = _n(_p0), d0 = _n(_d0);
    return p0 == null || d0 == null ? null : BekReference(p0: p0, d0: d0);
  }

  String _f(double v) => formatNumber(v, decimals: 1);
  String _fx(double v) => ((v * 10).round() / 10).toStringAsFixed(1);

  String _sgn(double v) {
    final s = v > 0.049 ? '+' : (v < -0.049 ? '−' : '±');
    return '$s${_f(v.abs())}';
  }

  /// H ve P alanlarının metinlerini (değişen alan hariç) güncelle.
  void _syncInputs({String? skip}) {
    final w = _weirRef, b = _bekRef;
    if (skip != 'h') _h.text = _hVal == null ? '' : _fx(_hVal!);
    if (skip != 'dW') _dW.text = (w == null || _hVal == null) ? '' : _fx(w.diameter(_hVal!));
    if (skip != 'p') _p.text = _pVal == null ? '' : _fx(_pVal!);
    if (skip != 'dB') _dB.text = (b == null || _pVal == null) ? '' : _fx(b.diameter(_pVal!));
  }

  void _refChanged() {
    // Referans değişince, değeri henüz olmayan H/P referanstan başlar.
    _hVal ??= _n(_hRef);
    _pVal ??= _n(_p0);
    setState(_syncInputs);
  }

  Widget _numField(String label, TextEditingController c, ValueChanged<String> onChanged,
      {String suffix = 'mm', bool big = false}) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
      style: big ? const TextStyle(fontSize: 20, fontWeight: FontWeight.w700) : null,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label, suffixText: suffix),
    );
  }

  Widget _card({required String title, String? tag, required List<Widget> children}) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                ),
                if (tag != null)
                  Text(tag, style: theme.textTheme.bodySmall?.copyWith(color: mutedColor(context))),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Text(_upperTr(title),
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: mutedColor(context), fontWeight: FontWeight.w700)),
      );

  Widget _verdict(List<Widget> lines, {bool warn = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warn
            ? scheme.error.withValues(alpha: 0.12)
            : scheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines),
    );
  }

  Widget _vt(String text, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Text(text,
            style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: color)),
      );

  Widget _missing(String what) =>
      _verdict([_vt('$what için referans değerlerini girin.')], warn: true);

  Widget _legend(String a, String b) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(a, style: TextStyle(fontSize: 12, color: mutedColor(context))),
            Text(b, style: TextStyle(fontSize: 12, color: mutedColor(context))),
          ],
        ),
      );

  Widget _table(List<String> head, List<List<String>> rows,
      {int? refRow, int? curRow, Set<int> bad = const {}, required void Function(int) onTap}) {
    final scheme = Theme.of(context).colorScheme;
    Widget cell(String s, {bool bold = false, Color? color}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Text(s, style: TextStyle(fontWeight: bold ? FontWeight.w700 : null, color: color)),
          ),
        );
    return Column(
      children: [
        Row(children: [for (final h in head) cell(h, bold: true, color: mutedColor(context))]),
        const Divider(height: 1),
        for (var i = 0; i < rows.length; i++)
          InkWell(
            onTap: () => onTap(i),
            child: Container(
              color: i == refRow
                  ? ral1003.withValues(alpha: 0.25)
                  : i == curRow
                      ? scheme.primaryContainer.withValues(alpha: 0.5)
                      : null,
              child: Row(children: [
                for (final c in rows[i])
                  cell(c, color: bad.contains(i) ? scheme.error : null, bold: i == curRow),
              ]),
            ),
          ),
      ],
    );
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copyLabel = 'Kopyalandı');
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copyLabel = 'Metni kopyala');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final w = _weirRef, b = _bekRef;
    final hasBek = widget.hasBek;
    final h = _hVal, p = _pVal;
    final dW = (w != null && h != null) ? w.diameter(h) : null;
    final dB = (hasBek && b != null && p != null) ? b.diameter(p) : null;
    final overlap = (dW != null && dB != null) ? weirOverlap(dW, dB) : null;
    final good = overlap != null && overlapOk(overlap);
    final okColor = isDark(context) ? const Color(0xFF66BB6A) : const Color(0xFF2E7D32);

    // ---- sahaya bildirilecek ölçüler + kopyalanacak metin
    final copyLines = <String>[
      if (h != null && dW != null) 'Su ayar sacı H: ${_f(h)} mm (Ø${_f(dW)})',
      if (hasBek && p != null && dB != null) 'Bek ölçüsü P: ${_f(p)} mm (Ø${_f(dB)})',
      if (hasBek && overlap != null) 'Bek sacı geçme (tek yön): ${_sgn(overlap)} mm',
      if (hasBek && overlap != null && !good) weirOverlapWarning,
    ];

    Widget fieldItem(String k, String v, String? sub, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 5,
                child: Text(_upperTr(k),
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: mutedColor(context), fontWeight: FontWeight.w700)),
              ),
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
                    if (sub != null) Text(sub, style: TextStyle(fontSize: 12, color: mutedColor(context))),
                  ],
                ),
              ),
            ],
          ),
        );

    final fieldCard = _card(
      title: 'Sahaya bildirilecek ölçüler',
      children: [
        fieldItem('Su ayar sacı ölçüsü (H)', h == null || dW == null ? '—' : '${_f(h)} mm',
            dW == null ? null : 'Ø${_f(dW)} mm sac çapı',
            color: scheme.error),
        if (hasBek)
          fieldItem('Bek ölçüsü (P)', p == null || dB == null ? '—' : '${_f(p)} mm',
              dB == null ? null : 'Ø${_f(dB)} mm bek çapı',
              color: scheme.error),
        if (hasBek)
          fieldItem('Bek sacı geçiyor (tek yön)', overlap == null ? '—' : '${_sgn(overlap)} mm',
              overlap == null ? null : (good ? 'tavsiye aralığında (2–8 mm)' : weirOverlapWarning),
              color: overlap == null ? null : (good ? okColor : scheme.error)),
        const SizedBox(height: 4),
        OutlinedButton(
          onPressed: copyLines.isEmpty ? null : () => _copy(copyLines.join('\n')),
          child: Text(_copyLabel),
        ),
      ],
    );

    // ---- su ayar sacı paneli
    final wr = (w == null)
        ? null
        : sliderRange(w.hRef - 15, w.hRef + 15, h ?? w.hRef);
    final weirPanel = _card(
      title: 'Su ayar sacı (savak) çapı',
      children: [
        _section('Referans'),
        Row(children: [
          Expanded(child: _numField('Referans H ölçüsü', _hRef, (_) => _refChanged())),
          const SizedBox(width: 12),
          Expanded(child: _numField("Bu H'deki sac çapı", _dRef, (_) => _refChanged(), suffix: 'Ø mm')),
        ]),
        _section('Ayar'),
        Row(children: [
          Expanded(
            child: _numField('H: gövde kenarı → sac üst kenarı', _h, (s) {
              final v = parseNumber(s);
              if (v == null) return;
              setState(() {
                _hVal = v;
                _syncInputs(skip: 'h');
              });
            }, big: true),
          ),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('⇄')),
          Expanded(
            child: _numField('Su ayar sacı çapı', _dW, (s) {
              final v = parseNumber(s);
              if (v == null || w == null) return;
              setState(() {
                _hVal = w.hFor(v);
                _syncInputs(skip: 'dW');
              });
            }, suffix: 'Ø mm', big: true),
          ),
        ]),
        if (w != null && wr != null && h != null) ...[
          Slider(
            value: h.clamp(wr.min, wr.max).toDouble(),
            min: wr.min,
            max: wr.max,
            onChanged: (v) => setState(() {
              _hVal = (v * 10).round() / 10;
              _syncInputs();
            }),
          ),
          _legend('H ${_f(wr.min)} → Ø${_f(w.diameter(wr.min))}', 'H ${_f(wr.max)} → Ø${_f(w.diameter(wr.max))}'),
          Builder(builder: (_) {
            final dh = h - w.hRef;
            if (dh.abs() < 0.05) {
              return _verdict([_vt('Referans konumda: H ${_f(w.hRef)} mm → Ø${_f(w.dRef)} mm.')]);
            }
            return _verdict([
              _vt('H ${_f(h)} mm → sac çapı Ø${_f(w.diameter(h))} mm.', bold: true),
              _vt('Referanstan ${_f(dh.abs())} mm ${dh > 0 ? 'aşağı' : 'yukarı'}, '
                  'çap ${_sgn(w.diameter(h) - w.dRef)} mm.'),
            ]);
          }),
        ] else
          _missing('H ve sac çapı hesabı'),
        const SizedBox(height: 12),
        if (h != null && dW != null)
          AspectRatio(
            aspectRatio: 800 / 600,
            child: CustomPaint(
              painter: _WeirPainter(
                  h: h, href: w!.hRef, dia: dW, ink: theme.colorScheme.onSurface,
                  panel: theme.colorScheme.surface, accent: scheme.error, steel: theme.colorScheme.primary,
                  label: _f(dW), hLabel: _f(h)),
            ),
          ),
        const SizedBox(height: 8),
        Text('• Sac aşağı (merkeze doğru) indikçe H büyür, çap küçülür.\n• 1 mm H değişimi = 2 mm çap değişimi.',
            style: TextStyle(fontSize: 13, color: mutedColor(context))),
        if (w != null) ...[
          _section('Sac tablosu · satıra dokunun'),
          Builder(builder: (_) {
            final ds = weirTableDiameters(w.dRef);
            return _table(
              ['Çap Ø', 'H ölçüsü', 'Referanstan'],
              [
                for (final x in ds)
                  [
                    'Ø${_f(x)}${(x - w.dRef).abs() < 0.05 ? ' (ref)' : ''}',
                    '${_f(w.hFor(x))} mm',
                    '${_sgn(w.hFor(x) - w.hRef)} mm',
                  ],
              ],
              refRow: ds.indexWhere((x) => (x - w.dRef).abs() < 0.05),
              curRow: dW == null ? null : ds.indexWhere((x) => (x - dW).abs() < 0.05),
              onTap: (i) => setState(() {
                _hVal = w.hFor(ds[i]);
                _syncInputs();
              }),
            );
          }),
        ],
      ],
    );

    // ---- bek paneli
    Widget? bekPanel;
    Widget? overlapPanel;
    Widget? targetPanel;
    if (hasBek) {
      final br = b == null ? null : sliderRange(b.p0, b.p0 + 25, p ?? b.p0);
      bekPanel = _card(
        title: 'Bek çapı',
        tag: '3 faz',
        children: [
          _section('Referans (bek tam kapalıyken)'),
          Row(children: [
            Expanded(child: _numField('Tam kapalıyken P', _p0, (_) => _refChanged())),
            const SizedBox(width: 12),
            Expanded(child: _numField('Bek tam boyu (L)', _len, (_) => setState(() {}))),
          ]),
          const SizedBox(height: 12),
          _numField('Tam kapalıyken bek çapı', _d0, (_) => _refChanged(), suffix: 'Ø mm'),
          if (b != null)
            _verdict([
              _vt('Tam kapalı: P ${_f(b.p0)} mm · L ${_f(_n(_len) ?? 0)} mm → Ø${_f(b.d0)} mm'
                  '${dB == null ? '' : ' · Karşılıklı bek başları arası Ø${_f(dB + 2 * (_n(_len) ?? 0))} mm'}'),
            ]),
          _section('Ayar'),
          Row(children: [
            Expanded(
              child: _numField('P: bek başının dışarıda kalan ölçüsü', _p, (s) {
                final v = parseNumber(s);
                if (v == null) return;
                setState(() {
                  _pVal = v;
                  _syncInputs(skip: 'p');
                });
              }, big: true),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('⇄')),
            Expanded(
              child: _numField('Bek çapı', _dB, (s) {
                final v = parseNumber(s);
                if (v == null || b == null) return;
                setState(() {
                  _pVal = b.pFor(v);
                  _syncInputs(skip: 'dB');
                });
              }, suffix: 'Ø mm', big: true),
            ),
          ]),
          if (b != null && br != null && p != null) ...[
            Slider(
              value: p.clamp(br.min, br.max).toDouble(),
              min: br.min,
              max: br.max,
              onChanged: (v) => setState(() {
                _pVal = (v * 10).round() / 10;
                _syncInputs();
              }),
            ),
            _legend('P ${_f(br.min)} → Ø${_f(b.diameter(br.min))}', 'P ${_f(br.max)} → Ø${_f(b.diameter(br.max))}'),
            if (p < b.p0 - 0.049)
              _verdict([_vt('P, tam kapalı ölçünün (${_f(b.p0)} mm) altında olamaz.')], warn: true)
            else if ((p - b.p0).abs() < 0.05)
              _verdict([_vt('Bek tam kapalı: Ø${_f(b.diameter(p))} mm.')])
            else
              _verdict([
                _vt('P ${_f(p)} mm → bek çapı Ø${_f(b.diameter(p))} mm.', bold: true),
                _vt('Tam kapalıdan ${_f(p - b.p0)} mm açık, çap ${_sgn(b.diameter(p) - b.d0)} mm.'),
              ]),
          ] else
            _missing('P ve bek çapı hesabı'),
          const SizedBox(height: 12),
          if (b != null && p != null && dB != null)
            AspectRatio(
              aspectRatio: 260 / 210,
              child: CustomPaint(
                painter: _BekPainter(
                  p: p, lo: b.p0, hi: b.p0 + 25, ink: scheme.onSurface, panel: scheme.surface,
                  muted: mutedColor(context), accent: scheme.error, steel: scheme.primary,
                  pLabel: _f(p), dLabel: _f(dB), lLabel: _f(_n(_len) ?? 0),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text('• Bek açıldıkça P büyür, bek ucu eksenden uzaklaşır, bek çapı büyür.\n'
              '• 1 mm P değişimi = 2 mm çap değişimi. Bek boyu (L) sabittir.',
              style: TextStyle(fontSize: 13, color: mutedColor(context))),
          if (b != null) ...[
            _section('Bek tablosu · satıra dokunun'),
            Builder(builder: (_) {
              final ds = bekTableDiameters(b);
              final ovs = [for (final x in ds) dW == null ? null : weirOverlap(dW, x)];
              return _table(
                ['Çap Ø', 'Ölçü P', 'Geçme'],
                [
                  for (var i = 0; i < ds.length; i++)
                    [
                      'Ø${_f(ds[i])}',
                      '${_f(b.pFor(ds[i]))} mm',
                      ovs[i] == null ? '—' : '${_sgn(ovs[i]!)} mm${overlapOk(ovs[i]!) ? '' : ' ⚠'}',
                    ],
                ],
                curRow: dB == null ? null : ds.indexWhere((x) => (x - dB).abs() < 0.05),
                bad: {
                  for (var i = 0; i < ds.length; i++)
                    if (ovs[i] != null && !overlapOk(ovs[i]!)) i,
                },
                onTap: (i) => setState(() {
                  _pVal = b.pFor(ds[i]);
                  _syncInputs();
                }),
              );
            }),
          ],
        ],
      );

      // ---- geçme paneli
      final needD = dW == null ? null : needBekDiameter(dW, _targetVal);
      final needP = (needD == null || b == null) ? null : b.pFor(needD);
      final tGood = overlapOk(_targetVal);
      final pBad = needP != null && b != null && needP < b.p0 - 0.049;
      targetPanel = _card(
        title: 'İstenen geçmeye göre bek ayarı',
        children: [
          _numField('İstenen geçme (tek yön)', _target, (s) {
            final v = parseNumber(s);
            if (v == null) return;
            setState(() => _targetVal = v);
          }),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: (needP == null)
                ? null
                : () => setState(() {
                      _pVal = needP;
                      _syncInputs();
                    }),
            child: const Text('Beki bu geçmeye ayarla'),
          ),
          if (needD != null && needP != null && h != null)
            _verdict([
              _vt('H ${_f(h)} mm (Ø${_f(dW!)}) sabit kalır. ${_f(_targetVal)} mm geçme için bek '
                  'P ${_f(needP)} mm → Ø${_f(needD)}.'),
              if (!tGood) _vt(weirOverlapWarning, bold: true, color: scheme.error),
              if (pBad)
                _vt('Bu P, tam kapalı ölçünün (${_f(b!.p0)} mm) altında; bek bu kadar kapanamaz.'),
            ], warn: !tGood || pBad),
        ],
      );
      overlapPanel = _card(
        title: 'Bekin su ayar sacını geçmesi',
        tag: 'tavsiye 2–8 mm',
        children: [
          if (overlap == null || dW == null || dB == null)
            _missing('Geçme hesabı')
          else
            _verdict([
              _vt(
                overlap >= 0
                    ? 'Bek ucu, sac kenarını ${_f(overlap)} mm geçiyor (tek yönde).'
                    : 'Bek ucu sac kenarına ulaşmıyor: ${_f(-overlap)} mm geride.',
                bold: true,
              ),
              _vt('(Ø${_f(dW)} − Ø${_f(dB)}) / 2 = ${_sgn(overlap)} mm'),
              if (!good) _vt(weirOverlapWarning, bold: true, color: scheme.error),
            ], warn: !good),
          const SizedBox(height: 12),
          if (overlap != null && dW != null && dB != null)
            AspectRatio(
              aspectRatio: 420 / 190,
              child: CustomPaint(
                painter: _OverlapPainter(
                  overlap: overlap, good: good, ink: scheme.onSurface, panel: scheme.surface,
                  muted: mutedColor(context), steel: scheme.primary,
                  okColor: okColor, warnColor: scheme.error,
                  sgnLabel: _sgn(overlap), weirLabel: 'sac kenarı Ø${_f(dW)}', bekLabel: 'bek ucu Ø${_f(dB)}',
                ),
              ),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Dekantör Su Ayar Sacı ve Bek Ayarı')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.modelTitle,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                hasBek
                    ? 'Referans ölçüleri bir kez girin. Sahada H ölçüsü ve bek ölçüsü (P) değiştikçe '
                        'çaplar ve bekin sacı ne kadar geçtiği hesaplanır.'
                    : 'Referans ölçüleri bir kez girin. Sahada H ölçüsü değiştikçe su ayar sacı çapı hesaplanır.',
                style: TextStyle(color: mutedColor(context)),
              ),
              const SizedBox(height: 8),
              Text(
                hasBek
                    ? 'Øsac = Øref − 2·(H − Href)\nØbek = Økapalı + 2·(P − Pkapalı)\ngeçme = (Øsac − Øbek) / 2'
                    : 'Øsac = Øref − 2·(H − Href)',
                style: TextStyle(fontFamily: 'monospace', fontSize: 13, color: noteBlueColor(context)),
              ),
              const SizedBox(height: 12),
              fieldCard,
              weirPanel,
              if (targetPanel != null) targetPanel,
              if (overlapPanel != null) overlapPanel,
              if (bekPanel != null) bekPanel,
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Başlangıç değerleri seçilen modelin parametrelerinden gelir; ölçüleri değiştirebilirsiniz.',
                      style: TextStyle(fontSize: 12, color: mutedColor(context)),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(_applyDefaults),
                    child: const Text('Örnek değerlere dön'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Türkçe büyük harf (i -> İ, ı -> I).
String _upperTr(String s) => s.replaceAll('i', 'İ').toUpperCase();

double _clamp(double v, double a, double b) => v < a ? a : (v > b ? b : v);

void _text(Canvas c, String s, Offset at, double size, Color color,
    {bool bold = false, TextAlign align = TextAlign.left}) {
  final tp = TextPainter(
    text: TextSpan(
        text: s,
        style: TextStyle(
            fontSize: size, color: color, fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
    textDirection: TextDirection.ltr,
  )..layout();
  final dx = align == TextAlign.center ? -tp.width / 2 : (align == TextAlign.right ? -tp.width : 0.0);
  tp.paint(c, at + Offset(dx, -tp.height / 2));
}

Paint _stroke(Color color, double w) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = color;

Paint _fill(Color color) => Paint()..color = color;

void _arrowHead(Canvas c, Offset tip, bool pointsDown, double w, double len, Color color) {
  final d = pointsDown ? -len : len;
  c.drawPath(
    Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - w, tip.dy + d)
      ..lineTo(tip.dx + w, tip.dy + d)
      ..close(),
    _fill(color),
  );
}

void _axis(Canvas c, double width, double y, Color color, double size) {
  const dash = [12.0, 3.0, 2.0, 3.0];
  var x = 0.0, i = 0;
  while (x < width) {
    final len = dash[i % 4];
    if (i % 2 == 0) c.drawLine(Offset(x, y), Offset(x + len, y), _stroke(color, 1));
    x += len;
    i++;
  }
  _text(c, 'dönme ekseni', Offset(4, y - 8), size, color);
}

/// Su ayar sacı çizimi (HTML'deki drawWeir; viewBox 800×600).
class _WeirPainter extends CustomPainter {
  _WeirPainter({
    required this.h, required this.href, required this.dia, required this.ink,
    required this.panel, required this.accent, required this.steel,
    required this.label, required this.hLabel,
  });

  final double h, href, dia;
  final Color ink, panel, accent, steel;
  final String label, hLabel;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 800, size.height / 600);
    final dy = _clamp((h - href) * 3, -40, 40);
    final top = 160 + dy;
    final s = _stroke(ink, 2.5);
    canvas.drawPath(
        Path()
          ..moveTo(-20, 80)
          ..quadraticBezierTo(400, -20, 820, 80),
        s);
    RRect rr(double x, double y, double w, double hh, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, hh), Radius.circular(r));
    canvas.save();
    canvas.translate(0, dy);
    canvas.drawRRect(rr(220, 160, 360, 240, 15), _fill(panel));
    canvas.drawRRect(rr(220, 160, 360, 240, 15), s);
    final cup = Path()
      ..moveTo(300, 400)
      ..lineTo(300, 490)
      ..quadraticBezierTo(300, 510, 320, 510)
      ..lineTo(480, 510)
      ..quadraticBezierTo(500, 510, 500, 490)
      ..lineTo(500, 400);
    canvas.drawPath(cup, _fill(panel));
    canvas.drawPath(cup, s);
    canvas.drawRRect(rr(250, 195, 45, 130, 22.5), s);
    canvas.drawRRect(rr(505, 195, 45, 130, 22.5), s);
    canvas.restore();
    for (final cx in [272.5, 527.5]) {
      for (final r in [16.0, 11.0, 6.0]) {
        canvas.drawCircle(Offset(cx, 260), r, s);
      }
      canvas.drawPath(
          Path()
            ..moveTo(cx - 4.5, 260)
            ..quadraticBezierTo(cx, 265, cx + 4.5, 260),
          _stroke(ink, 1.5));
    }
    _text(canvas, 'Ø$label', Offset(400, top + 150), 40, steel, bold: true, align: TextAlign.center);
    canvas.drawLine(Offset(400, 30), Offset(400, top), _stroke(accent, 2.5));
    _arrowHead(canvas, const Offset(400, 30), false, 6, 15, accent);
    _arrowHead(canvas, Offset(400, top), true, 6, 15, accent);
    _text(canvas, 'H $hLabel', Offset(415, (30 + top) / 2 + 14), 38, accent, bold: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WeirPainter o) =>
      o.h != h || o.href != href || o.dia != dia || o.ink != ink || o.panel != panel ||
      o.accent != accent || o.steel != steel || o.label != label || o.hLabel != hLabel;
}

/// Bek ölçü şeması (HTML'deki drawBek; viewBox 260×210).
class _BekPainter extends CustomPainter {
  _BekPainter({
    required this.p, required this.lo, required this.hi, required this.ink,
    required this.panel, required this.muted, required this.accent, required this.steel,
    required this.pLabel, required this.dLabel, required this.lLabel,
  });

  final double p, lo, hi;
  final Color ink, panel, muted, accent, steel;
  final String pLabel, dLabel, lLabel;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 260, size.height / 210);
    const surf = 58.0;
    final t = hi > lo ? (p - lo) / (hi - lo) : 0.0;
    final top = surf - _clamp(4 + 26 * t, 0, 34);
    final tip = top + 120;
    canvas.drawRect(const Rect.fromLTWH(0, surf, 260, 20), _fill(muted.withValues(alpha: 0.25)));
    canvas.drawLine(const Offset(0, surf), const Offset(260, surf), _stroke(muted, 1.2));
    _axis(canvas, 260, 200, muted, 9);
    final body = Path()
      ..moveTo(88, top)
      ..relativeLineTo(28, 0)
      ..relativeLineTo(-4, 6)
      ..relativeLineTo(0, tip - top - 6)
      ..relativeLineTo(-20, 0)
      ..relativeLineTo(0, -(tip - top - 6))
      ..close();
    canvas.drawPath(body, _fill(panel));
    canvas.drawPath(body, _stroke(ink, 1.4));
    canvas.drawLine(Offset(98, top + 8), Offset(98, tip - 2), _stroke(muted, .8));
    canvas.drawLine(Offset(106, top + 8), Offset(106, tip - 2), _stroke(muted, .8));
    canvas.drawLine(Offset(116, top), Offset(190, top), _stroke(accent, 1));
    canvas.drawLine(const Offset(150, surf), const Offset(190, surf), _stroke(accent, 1.2));
    // P ölçüsü: aralık dar olabildiğinden oklar dışarıdan iç yöne bakar, yazı üstte durur (iç içe girmez).
    canvas.drawLine(Offset(170, top - 10), Offset(170, surf + 10), _stroke(accent, 1.6));
    _arrowHead(canvas, Offset(170, top), true, 3, 8, accent);
    _arrowHead(canvas, Offset(170, surf), false, 3, 8, accent);
    _text(canvas, 'P $pLabel', Offset(178, top - 9), 11, accent, bold: true);
    canvas.drawLine(Offset(62, top), Offset(62, tip), _stroke(muted, 1));
    _arrowHead(canvas, Offset(62, top), false, 3, 6, muted);
    _arrowHead(canvas, Offset(62, tip), true, 3, 6, muted);
    _text(canvas, 'L $lLabel', Offset(6, (top + tip) / 2), 10, muted);
    canvas.drawLine(Offset(112, tip), Offset(220, tip), _stroke(steel, 1));
    canvas.drawLine(Offset(210, tip + 2), const Offset(210, 198), _stroke(steel, 1.6));
    _arrowHead(canvas, Offset(210, tip + 2), false, 3, 6, steel);
    _arrowHead(canvas, const Offset(210, 198), true, 3, 6, steel);
    _text(canvas, 'Ø$dLabel/2', Offset(140, tip + 14), 11, steel, bold: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BekPainter o) =>
      o.p != p || o.lo != lo || o.hi != hi || o.ink != ink || o.panel != panel || o.muted != muted ||
      o.accent != accent || o.steel != steel || o.pLabel != pLabel || o.dLabel != dLabel ||
      o.lLabel != lLabel;
}

/// Bekin sacı geçmesi çizimi (HTML'deki drawOverlap; viewBox 420×190).
class _OverlapPainter extends CustomPainter {
  _OverlapPainter({
    required this.overlap, required this.good, required this.ink, required this.panel,
    required this.muted, required this.steel, required this.okColor, required this.warnColor,
    required this.sgnLabel, required this.weirLabel, required this.bekLabel,
  });

  final double overlap;
  final bool good;
  final Color ink, panel, muted, steel, okColor, warnColor;
  final String sgnLabel, weirLabel, bekLabel;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 420, size.height / 190);
    const lvl = 70.0;
    final tip = lvl + _clamp(overlap * 6, -50, 90);
    final col = good ? okColor : warnColor;
    final bandA = lvl + weirOverlapMin * 6, bandB = lvl + weirOverlapMax * 6;
    canvas.drawRect(Rect.fromLTWH(0, lvl, 420, 180 - lvl), _fill(steel.withValues(alpha: 0.12)));
    canvas.drawRect(Rect.fromLTWH(100, bandA, 40, bandB - bandA), _fill(okColor.withValues(alpha: 0.15)));
    _text(canvas, 'tavsiye 2–8', Offset(96, bandB - 2), 9, okColor, align: TextAlign.right);
    _axis(canvas, 420, 180, muted, 9);
    canvas.drawRect(const Rect.fromLTWH(250, 12, 26, lvl - 12), _fill(panel));
    canvas.drawRect(const Rect.fromLTWH(250, 12, 26, lvl - 12), _stroke(ink, 1.4));
    _text(canvas, 'su ayar sacı', const Offset(282, 30), 10, muted);
    final wave = Path()..moveTo(0, lvl);
    wave.relativeQuadraticBezierTo(10, 4, 20, 0);
    for (var i = 0; i < 11; i++) {
      wave.relativeQuadraticBezierTo(10, i.isEven ? -4 : 4, 20, 0);
    }
    canvas.drawPath(wave, _stroke(steel, 1.2));
    _text(canvas, weirLabel, const Offset(290, lvl + 16), 10, steel);
    canvas.drawRect(Rect.fromLTWH(110, 0, 20, tip), _fill(panel));
    canvas.drawRect(Rect.fromLTWH(110, 0, 20, tip), _stroke(ink, 1.4));
    _text(canvas, 'bek', const Offset(136, 14), 10, muted);
    canvas.drawLine(const Offset(60, lvl), const Offset(250, lvl), _stroke(steel, 1));
    canvas.drawLine(Offset(60, tip), Offset(130, tip), _stroke(col, 1));
    if ((tip - lvl).abs() > 8) {
      canvas.drawLine(Offset(70, (tip < lvl ? tip : lvl) + 1), Offset(70, (tip < lvl ? lvl : tip) - 1), _stroke(col, 1.8));
    }
    _text(canvas, sgnLabel, Offset(8, (lvl + tip) / 2 + 4), 12, col, bold: true);
    _text(canvas, bekLabel, Offset(136, tip + 4), 10, muted);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OverlapPainter o) =>
      o.overlap != overlap || o.good != good || o.ink != ink || o.panel != panel || o.muted != muted ||
      o.steel != steel || o.okColor != okColor || o.warnColor != warnColor ||
      o.sgnLabel != sgnLabel || o.weirLabel != weirLabel || o.bekLabel != bekLabel;
}
