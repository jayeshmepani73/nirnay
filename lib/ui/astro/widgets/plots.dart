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
    this.reference,
    this.referenceLabel,
  });

  final List<Datum> data;
  final Color color;
  final TextStyle text;
  final Color grid;
  final Color refColor;
  final double? reference;
  final String? referenceLabel;

  void _label(Canvas c, String s, Offset at,
      {double maxW = 60, bool center = true, double size = 10}) {
    final tp = TextPainter(
      text:
          TextSpan(text: displayText(s), style: text.copyWith(fontSize: size)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxW);
    tp.paint(c, center ? at - Offset(tp.width / 2, 0) : at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) {
      return;
    }
    const top = 16.0;
    const bottom = 22.0;
    final h = size.height - top - bottom;
    final maxV = [
      ...data.map((d) => d.value),
      if (reference != null) reference!,
      0.0,
    ].reduce(math.max);
    final minV = [...data.map((d) => d.value), 0.0].reduce(math.min);
    final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    double y(double v) => top + h * (maxV - v) / span;
    final gridPaint = Paint()
      ..color = grid.withValues(alpha: 0.5)
      ..strokeWidth = 0.5;
    canvas.drawLine(Offset(0, y(0)), Offset(size.width, y(0)), gridPaint);
    final slot = size.width / data.length;
    final barW = math.min(slot * 0.65, 36);
    for (var i = 0; i < data.length; i++) {
      final d = data[i];
      final cx = slot * i + slot / 2;
      final r = Rect.fromLTRB(cx - barW / 2, math.min(y(d.value), y(0)),
          cx + barW / 2, math.max(y(d.value), y(0)));
      canvas.drawRRect(
        RRect.fromRectAndCorners(r,
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4)),
        Paint()..color = d.color ?? color,
      );
      _label(canvas, _fmt(d.value), Offset(cx, r.top - 13), maxW: slot);
      _label(canvas, d.label, Offset(cx, size.height - bottom + 4), maxW: slot);
    }
    if (reference != null) {
      final ry = y(reference!);
      final p = Paint()
        ..color = refColor
        ..strokeWidth = 1;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, ry), Offset(x + 4, ry), p);
      }
      if (referenceLabel != null) {
        _label(canvas, referenceLabel!, Offset(2, ry - 12),
            center: false, maxW: 160);
      }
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
    final r = size.shortestSide / 2 - 28;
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
      final o = pt(i, 1.16);
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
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
