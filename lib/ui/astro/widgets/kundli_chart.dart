import 'package:flutter/material.dart';

import 'humanize.dart';

enum ChartStyle { north, south }

const List<String> signNames = [
  'Aries',
  'Taurus',
  'Gemini',
  'Cancer',
  'Leo',
  'Virgo',
  'Libra',
  'Scorpio',
  'Sagittarius',
  'Capricorn',
  'Aquarius',
  'Pisces',
];
const List<String> signShort = [
  'Ar',
  'Ta',
  'Ge',
  'Cn',
  'Le',
  'Vi',
  'Li',
  'Sc',
  'Sg',
  'Cp',
  'Aq',
  'Pi',
];
const Map<String, String> bodyShort = {
  'Asc': 'As',
  'Sun': 'Su',
  'Moon': 'Mo',
  'Mars': 'Ma',
  'Mercury': 'Me',
  'Jupiter': 'Ju',
  'Venus': 'Ve',
  'Saturn': 'Sa',
  'Rahu': 'Ra',
  'Ketu': 'Ke',
  'Uranus': 'Ur',
  'Neptune': 'Ne',
  'Pluto': 'Pl',
};

/// Sign-indexed placements: [ascSign] 0..11 and labels per sign.
class KundliChartData {
  const KundliChartData({required this.ascSign, required this.bodies});

  /// From an exported chart (`Divisional_Charts/*.json`). Only names in
  /// [include] are drawn (all when null).
  factory KundliChartData.fromExport(Map<String, Object?> chart,
      {Set<String>? include}) {
    final houses = (chart['houses']! as List).cast<Map<String, Object?>>();
    final asc = signNames.indexOf(houses.first['rashi']! as String);
    final bodies = <int, List<String>>{};
    for (final h in houses) {
      final s = signNames.indexOf(h['rashi']! as String);
      for (final p
          in (h['planetary_positions']! as List).cast<Map<String, Object?>>()) {
        final name = p['planet']! as String;
        if (include != null && !include.contains(name)) {
          continue;
        }
        var label = bodyShort[name] ?? name;
        if (p['is_retrograde'] == true || p['retrograde'] == true) {
          label = '$label(R)';
        }
        (bodies[s] ??= []).add(label);
      }
    }
    return KundliChartData(ascSign: asc, bodies: bodies);
  }

  final int ascSign;
  final Map<int, List<String>> bodies;
}

/// North or South Indian chart drawn with CustomPainter.
class KundliChart extends StatelessWidget {
  const KundliChart(
      {required this.data,
      super.key,
      this.style = ChartStyle.north,
      this.title});

  final KundliChartData data;
  final ChartStyle style;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: style == ChartStyle.north
            ? _NorthPainter(data, theme, title)
            : _SouthPainter(data, theme, title),
      ),
    );
  }
}

void _text(Canvas c, String s, Offset center, double maxW, TextStyle st,
    {int maxLines = 4}) {
  final tp = TextPainter(
    text: TextSpan(text: displayText(s), style: st),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: maxW);
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

class _NorthPainter extends CustomPainter {
  _NorthPainter(this.data, this.theme, this.title);
  final KundliChartData data;
  final ThemeData theme;
  final String? title;

  static const _centers = <Offset>[
    Offset(.5, .25),
    Offset(.25, .09),
    Offset(.09, .25),
    Offset(.25, .5),
    Offset(.09, .75),
    Offset(.25, .91),
    Offset(.5, .75),
    Offset(.75, .91),
    Offset(.91, .75),
    Offset(.75, .5),
    Offset(.91, .25),
    Offset(.75, .09),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    Offset p(double x, double y) => Offset(x * s, y * s);
    final line = Paint()
      ..color = theme.colorScheme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas
      ..drawRect(
          Offset.zero & Size(s, s), Paint()..color = theme.colorScheme.surface)
      ..drawRect(Offset.zero & Size(s, s), line)
      ..drawLine(p(0, 0), p(1, 1), line)
      ..drawLine(p(1, 0), p(0, 1), line)
      ..drawPath(
        Path()
          ..moveTo(s / 2, 0)
          ..lineTo(s, s / 2)
          ..lineTo(s / 2, s)
          ..lineTo(0, s / 2)
          ..close(),
        line,
      );
    final body = theme.textTheme.bodySmall!
        .copyWith(fontSize: s / 30, fontWeight: FontWeight.w600);
    final num = theme.textTheme.bodySmall!
        .copyWith(fontSize: s / 34, color: theme.colorScheme.outline);
    for (var h = 0; h < 12; h++) {
      final sign = (data.ascSign + h) % 12;
      final c = _centers[h];
      final isKendra = h % 3 == 0;
      final boxW = s * (isKendra ? 0.24 : 0.14);
      final labels = data.bodies[sign] ?? const [];
      _text(
          canvas,
          '${sign + 1}',
          p(c.dx, c.dy) + Offset(0, s * (isKendra ? 0.10 : 0.055)),
          s * 0.1,
          num);
      _text(canvas, labels.join(' '), p(c.dx, c.dy), boxW, body);
    }
    if (title != null) {
      _text(
          canvas,
          title!,
          p(.5, .5),
          s * 0.2,
          theme.textTheme.labelSmall!
              .copyWith(fontSize: s / 32, color: theme.colorScheme.secondary));
    }
  }

  @override
  bool shouldRepaint(covariant _NorthPainter old) => old.data != data;
}

class _SouthPainter extends CustomPainter {
  _SouthPainter(this.data, this.theme, this.title);
  final KundliChartData data;
  final ThemeData theme;
  final String? title;

  /// (row, col) for sign index 0..11.
  static const _cells = <(int, int)>[
    (0, 1),
    (0, 2),
    (0, 3),
    (1, 3),
    (2, 3),
    (3, 3),
    (3, 2),
    (3, 1),
    (3, 0),
    (2, 0),
    (1, 0),
    (0, 0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cell = s / 4;
    final line = Paint()
      ..color = theme.colorScheme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRect(
        Offset.zero & Size(s, s), Paint()..color = theme.colorScheme.surface);
    final body = theme.textTheme.bodySmall!
        .copyWith(fontSize: s / 30, fontWeight: FontWeight.w600);
    final small = theme.textTheme.bodySmall!
        .copyWith(fontSize: s / 36, color: theme.colorScheme.outline);
    for (var sign = 0; sign < 12; sign++) {
      final (r, c) = _cells[sign];
      final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
      if (sign == data.ascSign) {
        canvas
          ..drawRect(
              rect,
              Paint()
                ..color = theme.colorScheme.primary.withValues(alpha: 0.10))
          ..drawLine(rect.topLeft,
              rect.topLeft + Offset(cell * 0.22, cell * 0.22), line);
      }
      canvas.drawRect(rect, line);
      _text(canvas, signShort[sign],
          rect.topRight + Offset(-cell * 0.14, cell * 0.12), cell * 0.3, small);
      _text(canvas, (data.bodies[sign] ?? const []).join(' '),
          rect.center + Offset(0, cell * 0.06), cell * 0.92, body);
    }
    canvas.drawRect(Rect.fromLTWH(cell, cell, cell * 2, cell * 2), line);
    if (title != null) {
      _text(
          canvas,
          title!,
          Offset(s / 2, s / 2),
          cell * 1.8,
          theme.textTheme.titleSmall!
              .copyWith(fontSize: s / 22, color: theme.colorScheme.secondary));
    }
  }

  @override
  bool shouldRepaint(covariant _SouthPainter old) => old.data != data;
}
