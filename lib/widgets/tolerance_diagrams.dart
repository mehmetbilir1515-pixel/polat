import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../calculators/tolerance_fit.dart';
import '../theme.dart';

// Tolerans Zinciri şemaları: "Bölgeler" (tolerans bölgeleri, µm) ve "Ölçü zinciri" (mm).
// Geometri kullanıcının HTML sayfasındaki SVG çiziminden alınmıştır (drawZone / drawChain);
// yalnızca renkler uygulama temasına uyarlanmıştır.

/// Şema renkleri (açık ve koyu temaya göre).
class DiagramPalette {
  const DiagramPalette({
    required this.yellow,
    required this.text,
    required this.muted,
    required this.dim,
    required this.grid,
    required this.line,
    required this.zero,
    required this.holeFill,
    required this.fit,
  });

  factory DiagramPalette.of(BuildContext context, Color fitColor) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return DiagramPalette(
      yellow: ral1003,
      text: onSurface,
      muted: mutedColor(context),
      dim: subtleColor(context),
      grid: onSurface.withValues(alpha: 0.08),
      line: onSurface.withValues(alpha: 0.14),
      zero: onSurface.withValues(alpha: 0.42),
      holeFill: ral1003.withValues(alpha: 0.14),
      fit: fitColor,
    );
  }

  final Color yellow;
  final Color text;
  final Color muted;
  final Color dim;
  final Color grid;
  final Color line;
  final Color zero;
  final Color holeFill;

  /// Geçme türünün rengi (özet yazısı).
  final Color fit;
}

const _monoFallback = ['Menlo', 'Consolas', 'Roboto Mono', 'monospace'];

void _drawText(
  Canvas canvas,
  String text,
  double x,
  double y, {
  required Color color,
  double size = 10.5,
  FontWeight weight = FontWeight.w400,
  TextAlign anchor = TextAlign.left,
  bool mono = false,
  double letterSpacing = 0,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        fontFamily: mono ? 'monospace' : null,
        fontFamilyFallback: mono ? _monoFallback : null,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final baseline = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  var dx = x;
  if (anchor == TextAlign.center) {
    dx = x - tp.width / 2;
  } else if (anchor == TextAlign.right) {
    dx = x - tp.width;
  }
  tp.paint(canvas, Offset(dx, y - baseline));
}

void _hatch(Canvas canvas, Rect rect, Color color) {
  canvas.save();
  canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)));
  final paint = Paint()
    ..color = color.withValues(alpha: 0.55)
    ..strokeWidth = 2;
  // 45° taralı çizgiler (SVG deseni: 8 birim aralık).
  final span = rect.width + rect.height;
  for (var k = -rect.height; k < span; k += 8 / math.sqrt2 * 1.0) {
    canvas.drawLine(
      Offset(rect.left + k, rect.bottom),
      Offset(rect.left + k + rect.height, rect.top),
      paint,
    );
  }
  canvas.restore();
}

({List<double> ticks, double step}) _niceScale(double min, double max) {
  final span = max - min;
  if (!(span > 0)) {
    return (ticks: [min], step: 1);
  }
  final raw = span / 5;
  final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final norm = raw / mag;
  final step = (norm <= 1 ? 1 : norm <= 2 ? 2 : norm <= 5 ? 5 : 10) * mag;
  final start = (min / step).ceil() * step;
  final ticks = <double>[];
  for (var v = start; v <= max + 1e-9 && ticks.length < 30; v += step) {
    ticks.add(v.abs() < 1e-9 ? 0 : v);
  }
  return (ticks: ticks, step: step);
}

/// Şema tuvalinin SVG'deki "viewBox" boyutu.
Size zoneViewBox({required bool compact}) => compact ? const Size(390, 470) : const Size(900, 430);
Size chainViewBox() => const Size(900, 260);
Size chainViewBoxCompact() => const Size(390, 260);

class ToleranceZonePainter extends CustomPainter {
  ToleranceZonePainter({
    required this.d,
    required this.hole,
    required this.shaft,
    required this.metrics,
    required this.compact,
    required this.palette,
  });

  final double d;
  final ToleranceSpec hole;
  final ToleranceSpec shaft;
  final FitMetrics metrics;
  final bool compact;
  final DiagramPalette palette;

  void _valueLabels(
    Canvas canvas,
    ToleranceSpec spec,
    double x,
    double yUpper,
    double yLower,
  ) {
    final gap = (yLower - yUpper).abs();
    final upper = '${umSigned(spec.upper * 1000)} µm';
    final lower = '${umSigned(spec.lower * 1000)} µm';
    if (gap >= 34) {
      _drawText(canvas, upper, x, yUpper + 4, color: palette.yellow, mono: true);
      _drawText(canvas, lower, x, yLower + 4, color: palette.muted, mono: true);
    } else {
      _drawText(canvas, upper, x, yUpper - 8, color: palette.yellow, mono: true);
      _drawText(canvas, lower, x, yLower + 16, color: palette.muted, mono: true);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final box = zoneViewBox(compact: compact);
    canvas.scale(size.width / box.width);
    final w = box.width;
    final h = box.height;
    final left = compact ? 52.0 : 76.0;
    final right = compact ? 374.0 : 826.0;
    final top = compact ? 96.0 : 98.0;
    final bottom = compact ? 396.0 : 348.0;
    final readings = [0.0, hole.upper * 1000, hole.lower * 1000, shaft.upper * 1000, shaft.lower * 1000];
    var vMin = readings.reduce(math.min);
    var vMax = readings.reduce(math.max);
    var span = vMax - vMin;
    if (span < 0.4) {
      final mid = (vMin + vMax) / 2;
      vMin = mid - 1;
      vMax = mid + 1;
      span = 2;
    }
    final pad = math.max(span * 0.26, 1.5);
    vMin -= pad;
    vMax += pad;
    double y(double um) => top + (vMax - um) / (vMax - vMin) * (bottom - top);
    final scale = _niceScale(vMin, vMax);
    final dec = scale.step < 1 ? 1 : 0;
    final holeX = compact ? 92.0 : 190.0;
    final holeW = compact ? 84.0 : 180.0;
    final shaftX = compact ? 242.0 : 530.0;
    final shaftW = compact ? 84.0 : 180.0;

    final gridPaint = Paint()
      ..color = palette.grid
      ..strokeWidth = 1;
    for (final t in scale.ticks) {
      final yy = y(t);
      canvas.drawLine(Offset(left, yy), Offset(right, yy), gridPaint);
      _drawText(canvas, trFmt(t, max: dec), left - 12, yy + 4,
          color: palette.dim, anchor: TextAlign.right, mono: true);
    }
    canvas.drawLine(
      Offset(left, top - 14),
      Offset(left, bottom + 14),
      Paint()
        ..color = palette.line
        ..strokeWidth = 1,
    );

    // Sıfır çizgisi (nominal), kesikli.
    final zy = y(0);
    final zeroPaint = Paint()
      ..color = palette.zero
      ..strokeWidth = 1.2;
    for (var x = left; x < right; x += 11) {
      canvas.drawLine(Offset(x, zy), Offset(math.min(x + 6, right), zy), zeroPaint);
    }
    _drawText(canvas, '0', right, zy - 7, color: palette.muted, size: 10, anchor: TextAlign.right, mono: true);

    final nameY = compact ? 34.0 : 44.0;
    final tolY = compact ? 50.0 : 62.0;
    _drawText(canvas, 'DELİK · ${hole.designation}', holeX, nameY,
        color: palette.yellow, size: 12, weight: FontWeight.w700, letterSpacing: 1.6);
    _drawText(canvas, 'T = ${umNum(hole.itUm)} µm', holeX, tolY, color: palette.muted, mono: true);
    _drawText(canvas, 'MİL · ${shaft.designation}', shaftX, nameY,
        color: palette.yellow, size: 12, weight: FontWeight.w700, letterSpacing: 1.6);
    _drawText(canvas, 'T = ${umNum(shaft.itUm)} µm', shaftX, tolY, color: palette.muted, mono: true);
    _drawText(canvas, zoneSummary(metrics), right, compact ? 72 : 34,
        color: palette.fit, size: 12, weight: FontWeight.w600, anchor: TextAlign.right);

    // Delik bölgesi: dolu sarı.
    final hy1 = y(hole.upper * 1000);
    final hy2 = y(hole.lower * 1000);
    final hTop = math.min(hy1, hy2);
    final hHeight = math.max((hy2 - hy1).abs(), 4.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(holeX, hTop, holeW, hHeight), const Radius.circular(3)),
      Paint()..color = palette.yellow.withValues(alpha: 0.92),
    );

    // Mil bölgesi: taralı.
    final sy1 = y(shaft.upper * 1000);
    final sy2 = y(shaft.lower * 1000);
    final sTop = math.min(sy1, sy2);
    final sHeight = math.max((sy2 - sy1).abs(), 4.0);
    final sRect = Rect.fromLTWH(shaftX, sTop, shaftW, sHeight);
    final sR = RRect.fromRectAndRadius(sRect, const Radius.circular(3));
    canvas.drawRRect(sR, Paint()..color = palette.holeFill);
    _hatch(canvas, sRect, palette.yellow);
    canvas.drawRRect(
      sR,
      Paint()
        ..color = palette.yellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final labelGap = compact ? 10.0 : 14.0;
    _valueLabels(canvas, hole, holeX + holeW + labelGap, hy1, hy2);
    _valueLabels(canvas, shaft, shaftX + shaftW + labelGap, sy1, sy2);

    final note1 = 'Ø${dNum(d)} mm · ${rangeText(diameterRange(d))}';
    const note2 = 'Sapmalar µm · şema ölçeklendirilmiştir';
    if (compact) {
      _drawText(canvas, note1, left, h - 34, color: palette.dim);
      _drawText(canvas, note2, left, h - 16, color: palette.dim);
    } else {
      _drawText(canvas, note1, left, 414, color: palette.dim);
      _drawText(canvas, note2, right, 414, color: palette.dim, anchor: TextAlign.right);
    }
    // w, şema genişliğini sabitler (kullanılmayan uyarısını önler).
    assert(w > 0);
  }

  @override
  bool shouldRepaint(covariant ToleranceZonePainter old) => true;
}

class ToleranceChainPainter extends CustomPainter {
  ToleranceChainPainter({
    required this.d,
    required this.hole,
    required this.shaft,
    required this.metrics,
    required this.compact,
    required this.palette,
  });

  final double d;
  final ToleranceSpec hole;
  final ToleranceSpec shaft;
  final FitMetrics metrics;
  final bool compact;
  final DiagramPalette palette;

  void _bar(
    Canvas canvas,
    String name,
    ToleranceSpec spec,
    double min,
    double max,
    double y,
    bool isShaft,
    double Function(double) x,
    double left,
    double right,
  ) {
    final x1 = x(min);
    final x2 = x(max);
    final w = math.max((x2 - x1).abs(), 4.0);
    final bx = math.min(x1, x2);
    _drawText(canvas, name, 20, y + 11,
        color: palette.yellow, weight: FontWeight.w700, letterSpacing: 1.2);
    _drawText(canvas, spec.designation, 20, y + 25, color: palette.dim, mono: true);
    final rect = Rect.fromLTWH(bx, y, w, 26);
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    if (isShaft) {
      canvas.drawRRect(rr, Paint()..color = palette.holeFill);
      canvas.save();
      canvas.clipRRect(rr);
      final p = Paint()
        ..color = palette.yellow.withValues(alpha: 0.55)
        ..strokeWidth = 2;
      for (var k = -26.0; k < w + 26; k += 8 / math.sqrt2) {
        canvas.drawLine(Offset(bx + k, y + 26), Offset(bx + k + 26, y), p);
      }
      canvas.restore();
      canvas.drawRRect(
        rr,
        Paint()
          ..color = palette.yellow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    } else {
      canvas.drawRRect(rr, Paint()..color = palette.yellow.withValues(alpha: 0.92));
    }
    final txt = '${mm3(min)}–${mm3(max)}';
    final tw = txt.length * 6.2;
    var tx = bx + w / 2;
    var anchor = TextAlign.center;
    if (tx - tw / 2 < left) {
      tx = left;
      anchor = TextAlign.left;
    } else if (tx + tw / 2 > right) {
      tx = right;
      anchor = TextAlign.right;
    }
    _drawText(canvas, txt, tx, y - 8, color: palette.text, anchor: anchor, mono: true);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final box = compact ? chainViewBoxCompact() : chainViewBox();
    canvas.scale(size.width / box.width);
    final left = compact ? 64.0 : 150.0;
    final right = compact ? 374.0 : 832.0;
    final lo = math.min(metrics.holeMin, math.min(metrics.shaftMin, d));
    final hi = math.max(metrics.holeMax, math.max(metrics.shaftMax, d));
    var span = hi - lo;
    if (span < 1e-9) {
      span = 1e-9;
    }
    final pad = math.max(span * 0.12, 0.001);
    final x0 = lo - pad;
    final x1 = hi + pad;
    double x(double v) => left + (v - x0) / (x1 - x0) * (right - left);
    const yH = 88.0;
    const yS = 146.0;

    canvas.drawLine(
      Offset(left, 198),
      Offset(right, 198),
      Paint()
        ..color = palette.line
        ..strokeWidth = 1,
    );
    final nx = x(d);
    final dash = Paint()
      ..color = palette.zero.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (var yy = 46.0; yy < 208; yy += 9) {
      canvas.drawLine(Offset(nx, yy), Offset(nx, math.min(yy + 4, 208)), dash);
    }
    _drawText(canvas, 'Ø${dNum(d)}', nx, 34, color: palette.yellow, size: 11, anchor: TextAlign.center, mono: true);

    _bar(canvas, 'DELİK', hole, metrics.holeMin, metrics.holeMax, yH, false, x, left, right);
    _bar(canvas, 'MİL', shaft, metrics.shaftMin, metrics.shaftMax, yS, true, x, left, right);

    final ticks = <double>[];
    for (final v in [lo, d, hi]) {
      if (!ticks.any((w) => (w - v).abs() < 1e-9)) {
        ticks.add(v);
      }
    }
    for (final v in ticks) {
      final xx = x(v);
      final anchor = xx > right - 26 ? TextAlign.right : (xx < left + 26 ? TextAlign.left : TextAlign.center);
      final tx = anchor == TextAlign.right ? right : (anchor == TextAlign.left ? left : xx);
      canvas.drawLine(
        Offset(xx, 192),
        Offset(xx, 204),
        Paint()
          ..color = palette.dim
          ..strokeWidth = 1,
      );
      _drawText(canvas, mm3(v), tx, 220, color: palette.muted, anchor: anchor, mono: true);
    }
    _drawText(canvas, 'mm', right, 240, color: palette.dim, size: 10, anchor: TextAlign.right, mono: true);
    _drawText(canvas, zoneSummary(metrics), right, 32,
        color: palette.fit, size: 12, weight: FontWeight.w600, anchor: TextAlign.right);
  }

  @override
  bool shouldRepaint(covariant ToleranceChainPainter old) => true;
}
