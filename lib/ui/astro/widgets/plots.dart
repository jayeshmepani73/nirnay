import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'humanize.dart';

/// One labelled value for bar and radar charts.
class Datum {
  const Datum(this.label, this.value, {this.color});
  final String label;
  final double value;
  final Color? color;
}

String _fmt(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

/// A laid-out label of a plot: kind, box and ready painter.
class PlotLabel {
  PlotLabel(this.kind, this.text, this.rect, this.painter);
  final String kind;
  final String text;
  final Rect rect;
  final TextPainter painter;
}

class BarLayout {
  BarLayout(this.bars, this.labels, this.zeroY, this.referenceY);
  final List<Rect> bars;
  final List<PlotLabel> labels;
  final double zeroY;
  final double? referenceY;
}

TextPainter _plotTp(String s, TextStyle st, double maxW) => TextPainter(
      text: TextSpan(text: displayText(s), style: st),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: math.max(maxW, 1));

/// Bars, value labels above each bar, axis labels below, and the reference
/// line explained in a legend row under the axis (never inside the plot),
/// so no two labels can overlap.
BarLayout? layoutBarChart(List<Datum> data, Size size, TextStyle text,
    {double? reference, String? referenceLabel}) {
  if (data.isEmpty) {
    return null;
  }
  final st = text.copyWith(fontSize: 10, height: 1.1);
  const top = 16.0;
  final legendH = reference != null && referenceLabel != null ? 16.0 : 0.0;
  final bottom = 20.0 + legendH;
  final h = size.height - top - bottom;
  final maxV = [
    ...data.map((d) => d.value),
    if (reference != null) reference,
    0.0,
  ].reduce(math.max);
  final minV = [...data.map((d) => d.value), 0.0].reduce(math.min);
  final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
  double y(double v) => top + h * (maxV - v) / span;
  final slot = size.width / data.length;
  final barW = math.min(slot * 0.65, 36).toDouble();
  final bars = <Rect>[];
  final labels = <PlotLabel>[];
  for (var i = 0; i < data.length; i++) {
    final d = data[i];
    final cx = slot * i + slot / 2;
    final r = Rect.fromLTRB(cx - barW / 2, math.min(y(d.value), y(0)),
        cx + barW / 2, math.max(y(d.value), y(0)));
    bars.add(r);
    final vt = _plotTp(_fmt(d.value), st, slot - 2);
    labels.add(PlotLabel('value', _fmt(d.value),
        Offset(cx - vt.width / 2, r.top - vt.height - 1) & vt.size, vt));
    final at = _plotTp(d.label, st, slot - 2);
    labels.add(PlotLabel('axis', d.label,
        Offset(cx - at.width / 2, size.height - bottom + 4) & at.size, at));
  }
  if (legendH > 0) {
    final lt = _plotTp(referenceLabel!, st, size.width - 30);
    labels.add(PlotLabel('legend', referenceLabel,
        Offset(26, size.height - legendH + 2) & lt.size, lt));
  }
  return BarLayout(bars, labels, y(0), reference == null ? null : y(reference));
}

/// Vertical bar chart with value labels and an optional reference line.
class BarChartView extends StatelessWidget {
  const BarChartView({
    required this.data,
    super.key,
    this.height = 200,
    this.reference,
    this.referenceLabel,
    this.color,
  });

  final List<Datum> data;
  final double height;
  final double? reference;
  final String? referenceLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarPainter(
          data: data,
          color: color ?? theme.colorScheme.primary,
          text: theme.textTheme.bodySmall!,
          grid: theme.dividerColor,
          reference: reference,
          referenceLabel: referenceLabel,
          refColor: theme.colorScheme.error,
          background: theme.colorScheme.surface,
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.data,
    required this.color,
    required this.text,
    required this.grid,
    required this.refColor,
    required this.background,
    this.reference,
    this.referenceLabel,
  });

  final Color background;
  final List<Datum> data;
  final Color color;
  final TextStyle text;
  final Color grid;
  final Color refColor;
  final double? reference;
  final String? referenceLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final l = layoutBarChart(data, size, text,
        reference: reference, referenceLabel: referenceLabel);
    if (l == null) {
      return;
    }
    final gridPaint = Paint()
      ..color = grid.withValues(alpha: 0.5)
      ..strokeWidth = 0.5;
    canvas.drawLine(Offset(0, l.zeroY), Offset(size.width, l.zeroY), gridPaint);
    for (var i = 0; i < data.length; i++) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(l.bars[i],
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4)),
        Paint()..color = data[i].color ?? color,
      );
    }
    if (l.referenceY != null) {
      final p = Paint()
        ..color = refColor
        ..strokeWidth = 1;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(
            Offset(x, l.referenceY!), Offset(x + 4, l.referenceY!), p);
      }
    }
    // Labels last, on a backing so lines never strike through them.
    final back = Paint()..color = background.withValues(alpha: 0.85);
    for (final lab in l.labels) {
      if (lab.kind == 'value') {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                lab.rect.inflate(1), const Radius.circular(2)),
            back);
      }
      if (lab.kind == 'legend') {
        final y = lab.rect.center.dy;
        final x0 = lab.rect.left - 22;
        final p = Paint()
          ..color = refColor
          ..strokeWidth = 1.2;
        canvas
          ..drawLine(Offset(x0, y), Offset(x0 + 6, y), p)
          ..drawLine(Offset(x0 + 10, y), Offset(x0 + 16, y), p);
      }
      lab.painter.paint(canvas, lab.rect.topLeft);
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) => old.data != data;
}

/// Horizontal bars, good for long labels.
class HBarChartView extends StatelessWidget {
  const HBarChartView(
      {required this.data, super.key, this.color, this.maxValue});

  final List<Datum> data;
  final Color? color;
  final double? maxValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxV =
        maxValue ?? data.map((d) => d.value.abs()).fold<double>(0, math.max);
    return Column(
      children: [
        for (final d in data)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 110,
                  child: Text(displayText(d.label),
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: maxV == 0 ? 0 : (d.value.abs() / maxV).clamp(0, 1),
                      minHeight: 12,
                      color: d.color ?? color ?? theme.colorScheme.primary,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                SizedBox(
                  width: 56,
                  child: Text(_fmt(d.value),
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Line chart for one or more series over shared x labels.
class LineChartView extends StatelessWidget {
  const LineChartView({
    required this.xLabels,
    required this.series,
    super.key,
    this.height = 200,
  });

  final List<String> xLabels;
  final Map<String, List<double>> series;
  final double height;

  static const _palette = [
    Color(0xFFC96A1B),
    Color(0xFF406B64),
    Color(0xFF7E57C2),
    Color(0xFF1E88E5),
    Color(0xFFD81B60),
    Color(0xFF43A047),
    Color(0xFF8D5B2A),
    Color(0xFF00897B),
    Color(0xFF6D4C41),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = series.keys.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _LinePainter(
              xLabels: xLabels,
              series: series,
              colors: [
                for (var i = 0; i < names.length; i++)
                  _palette[i % _palette.length]
              ],
              text: theme.textTheme.bodySmall!,
              grid: theme.dividerColor,
            ),
          ),
        ),
        if (names.length > 1)
          Wrap(
            spacing: 10,
            children: [
              for (var i = 0; i < names.length; i++)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 10,
                      height: 10,
                      color: _palette[i % _palette.length]),
                  const SizedBox(width: 4),
                  Text(displayText(names[i]), style: theme.textTheme.bodySmall),
                ]),
            ],
          ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.xLabels,
    required this.series,
    required this.colors,
    required this.text,
    required this.grid,
  });

  final List<String> xLabels;
  final Map<String, List<double>> series;
  final List<Color> colors;
  final TextStyle text;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final all = series.values.expand((e) => e).toList();
    if (all.isEmpty || xLabels.isEmpty) {
      return;
    }
    const left = 32.0;
    const bottom = 20.0;
    const top = 8.0;
    final maxV = all.reduce(math.max);
    final minV = all.reduce(math.min);
    final span = maxV == minV ? 1.0 : maxV - minV;
    final w = size.width - left;
    final h = size.height - bottom - top;
    double x(int i) =>
        left + (xLabels.length == 1 ? w / 2 : w * i / (xLabels.length - 1));
    double y(double v) => top + h * (maxV - v) / span;
    final gp = Paint()
      ..color = grid.withValues(alpha: 0.4)
      ..strokeWidth = 0.5;
    for (var k = 0; k <= 4; k++) {
      final v = minV + span * k / 4;
      canvas.drawLine(Offset(left, y(v)), Offset(size.width, y(v)), gp);
      final tp = TextPainter(
        text: TextSpan(
            text: _fmt(double.parse(v.toStringAsFixed(1))),
            style: text.copyWith(fontSize: 9)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y(v) - 6));
    }
    final step = (xLabels.length / 8).ceil().clamp(1, 1000);
    for (var i = 0; i < xLabels.length; i += step) {
      final tp = TextPainter(
        text: TextSpan(
            text: displayText(xLabels[i]), style: text.copyWith(fontSize: 9)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: 60);
      tp.paint(canvas, Offset(x(i) - tp.width / 2, size.height - bottom + 4));
    }
    var si = 0;
    for (final s in series.values) {
      final p = Paint()
        ..color = colors[si++]
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      final path = Path();
      for (var i = 0; i < s.length && i < xLabels.length; i++) {
        final o = Offset(x(i), y(s[i]));
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
        canvas.drawCircle(o, 2.5, Paint()..color = p.color);
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => old.series != series;
}

/// Radar (spider) chart for one or more series over shared axes.
class RadarChartView extends StatelessWidget {
  const RadarChartView({
    required this.axes,
    required this.series,
    super.key,
    this.size = 260,
    this.maxValue,
  });

  final List<String> axes;
  final Map<String, List<double>> series;
  final double size;
  final double? maxValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RadarPainter(
            axes: axes,
            series: series,
            maxValue: maxValue,
            colors: LineChartView._palette,
            text: theme.textTheme.bodySmall!,
            grid: theme.dividerColor,
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.axes,
    required this.series,
    required this.colors,
    required this.text,
    required this.grid,
    this.maxValue,
  });

  final List<String> axes;
  final Map<String, List<double>> series;
  final List<Color> colors;
  final TextStyle text;
  final Color grid;
  final double? maxValue;

  @override
  void paint(Canvas canvas, Size size) {
    final n = axes.length;
    if (n < 3) {
      return;
    }
    final c = size.center(Offset.zero);
    final widest = [
      for (final l in axes)
        (TextPainter(
                text: TextSpan(
                    text: displayText(l), style: text.copyWith(fontSize: 10)),
                textDirection: TextDirection.ltr,
                maxLines: 1)
              ..layout(maxWidth: 70))
            .width
    ].fold<double>(0, math.max);
    final r = radarRadius(size, widest);
    final maxV =
        maxValue ?? series.values.expand((e) => e).fold<double>(0, math.max);
    Offset pt(int i, double frac) {
      final a = -math.pi / 2 + 2 * math.pi * i / n;
      return c + Offset(math.cos(a), math.sin(a)) * r * frac;
    }

    final gp = Paint()
      ..color = grid.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    for (var k = 1; k <= 4; k++) {
      final path = Path();
      for (var i = 0; i < n; i++) {
        final o = pt(i, k / 4);
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path..close(), gp);
    }
    for (var i = 0; i < n; i++) {
      canvas.drawLine(c, pt(i, 1), gp);
      final tp = TextPainter(
        text: TextSpan(
            text: displayText(axes[i]), style: text.copyWith(fontSize: 10)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: 70);
      tp.paint(canvas, radarLabelRect(i, n, size, tp.size, widest).topLeft);
    }
    var si = 0;
    for (final s in series.values) {
      final col = colors[si++ % colors.length];
      final path = Path();
      for (var i = 0; i < n; i++) {
        final v = i < s.length ? s[i] : 0.0;
        final o = pt(i, maxV == 0 ? 0 : (v / maxV).clamp(0.0, 1.0));
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      path.close();
      canvas
        ..drawPath(path, Paint()..color = col.withValues(alpha: 0.18))
        ..drawPath(
          path,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.series != series;
}

/// Radius of the radar web, leaving room for the axis labels.
/// Web radius leaving room for side labels up to [labelWidth] wide.
double radarRadius(Size size, [double labelWidth = 50]) => math.max(
    size.shortestSide * 0.18,
    math.min(size.height / 2 - 24, size.width / 2 - labelWidth - 8));

/// Box of axis label [i] of [n]: anchored just outside the web on the side
/// facing away from the centre, clamped inside the canvas.
Rect radarLabelRect(int i, int n, Size size, Size label,
    [double labelWidth = 50]) {
  final a = -math.pi / 2 + 2 * math.pi * i / n;
  final c = size.center(Offset.zero);
  final o = c +
      Offset(math.cos(a), math.sin(a)) * (radarRadius(size, labelWidth) + 6);
  final cos = math.cos(a);
  final sin = math.sin(a);
  final left = cos.abs() < 0.2
      ? o.dx - label.width / 2
      : cos > 0
          ? o.dx
          : o.dx - label.width;
  final topY = sin.abs() < 0.2
      ? o.dy - label.height / 2
      : sin > 0
          ? o.dy
          : o.dy - label.height;
  return Rect.fromLTWH(
      left.clamp(0, math.max(0, size.width - label.width)).toDouble(),
      topY.clamp(0, math.max(0, size.height - label.height)).toDouble(),
      label.width,
      label.height);
}
