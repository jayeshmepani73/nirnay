import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cards.dart';
import 'humanize.dart';
import 'match_visuals.dart';

/// One of the nine Vastu zones, as laid out with north at the top.
class VastuZone {
  const VastuZone(this.code, this.name, this.row, this.col);

  /// Key prefix in the report (`NE`, `N`, … `Center`).
  final String code;
  final String name;
  final int row;
  final int col;
}

const vastuZones = [
  VastuZone('NW', 'North-west', 0, 0),
  VastuZone('N', 'North', 0, 1),
  VastuZone('NE', 'North-east', 0, 2),
  VastuZone('W', 'West', 1, 0),
  VastuZone('Center', 'Brahmasthan (centre)', 1, 1),
  VastuZone('E', 'East', 1, 2),
  VastuZone('SW', 'South-west', 2, 0),
  VastuZone('S', 'South', 2, 1),
  VastuZone('SE', 'South-east', 2, 2),
];

/// Element colours used for the zones and their legend.
const vastuElementColors = {
  'Water': Color(0xFF1E88E5),
  'Fire': Color(0xFFE65100),
  'Air': Color(0xFF00897B),
  'Earth': Color(0xFF8D6E63),
  'Akasha': Color(0xFF7E57C2),
};

Color vastuElementColor(String e) =>
    vastuElementColors[e] ?? const Color(0xFF9E9E9E);

/// Sixteen compass points, clockwise from north.
const compass16 = [
  'N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE', //
  'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW',
];

Map<String, Object?> _m(Object? v) =>
    (v as Map?)?.cast<String, Object?>() ?? const {};

/// The report entry whose key starts with the zone code (`NE (Ishanya)`).
MapEntry<String, Object?>? zoneEntry(Map<String, Object?> m, String code) {
  for (final e in m.entries) {
    final k = e.key.split(' ').first;
    if (k == code) {
      return e;
    }
  }
  return null;
}

/// Everything the diagram needs for one zone.
class VastuZoneInfo {
  VastuZoneInfo(this.zone, this.title, this.deity, this.element, this.planet,
      this.recommended, this.avoid, this.reason);
  final VastuZone zone;
  final String title;
  final String deity;
  final String element;
  final String planet;
  final List<String> recommended;
  final List<String> avoid;
  final String reason;
}

List<VastuZoneInfo> vastuZoneInfos(Map<String, Object?> mandala) {
  final deities = _m(mandala['deity_zones']);
  final rooms = _m(mandala['room_placement']);
  return [
    for (final z in vastuZones)
      () {
        final d = zoneEntry(deities, z.code);
        final r = _m(zoneEntry(rooms, z.code)?.value);
        final dv = _m(d?.value);
        return VastuZoneInfo(
          z,
          d?.key ?? z.name,
          '${dv['deity'] ?? ''}',
          '${dv['element'] ?? ''}',
          '${dv['planet'] ?? ''}',
          [for (final x in (r['recommended'] as List?) ?? const []) '$x'],
          [for (final x in (r['avoid'] as List?) ?? const []) '$x'],
          '${r['reason'] ?? ''}',
        );
      }(),
  ];
}

/// Outer ring of the 9×9 mandala: the 32 boundary padas clockwise from the
/// north-east corner, as (row, column).
List<(int, int)> outerPadaCells() => [
      for (var r = 0; r < 8; r++) (r, 8),
      for (var c = 8; c > 0; c--) (8, c),
      for (var r = 8; r > 0; r--) (r, 0),
      for (var c = 0; c < 8; c++) (0, c),
    ];

/// The 3×3 zone holding a mandala cell.
VastuZone zoneOfCell(int row, int col) =>
    vastuZones.firstWhere((z) => z.row == row ~/ 3 && z.col == col ~/ 3);

/// Mandala geometry for a square of side [s]: compass margin and pada size.
class MandalaGeometry {
  MandalaGeometry(this.s) : margin = math.max(20, s * 0.07);
  final double s;
  final double margin;
  double get grid => s - 2 * margin;
  double get pada => grid / 9;

  Rect cell(int row, int col) =>
      Rect.fromLTWH(margin + col * pada, margin + row * pada, pada, pada);

  Rect zoneRect(VastuZone z) => Rect.fromLTWH(
      margin + z.col * 3 * pada, margin + z.row * 3 * pada, 3 * pada, 3 * pada);

  /// Zone under a point, or null outside the grid.
  VastuZone? zoneAt(Offset p) {
    final c = ((p.dx - margin) / pada).floor();
    final r = ((p.dy - margin) / pada).floor();
    if (c < 0 || r < 0 || c > 8 || r > 8) {
      return null;
    }
    return zoneOfCell(r, c);
  }
}

/// The Vastu Purusha mandala: nine element-coloured zones on the 81-pada
/// grid, the 32 outer padas numbered, a 16-point compass, the Purusha's
/// head-to-feet axis and the entrance. Tap a zone for its details.
class VastuMandala extends StatelessWidget {
  const VastuMandala({
    required this.zones,
    required this.outerDeities,
    super.key,
    this.entrance,
    this.entrancePadas = const [],
    this.onZoneTap,
  });

  final List<VastuZoneInfo> zones;
  final List<String> outerDeities;
  final String? entrance;
  final List<int> entrancePadas;
  final ValueChanged<VastuZoneInfo>? onZoneTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, box) {
        final g = MandalaGeometry(box.biggest.shortestSide);
        return Semantics(
          label: 'Vastu Purusha mandala',
          hint: 'Tap a zone for its details',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final z = g.zoneAt(d.localPosition);
              if (z != null) {
                onZoneTap?.call(zones.firstWhere((i) => i.zone == z));
              }
            },
            child: CustomPaint(
              size: Size.square(g.s),
              painter: _MandalaPainter(g, zones, outerDeities.length, entrance,
                  entrancePadas, theme),
            ),
          ),
        );
      }),
    );
  }
}

class _MandalaPainter extends CustomPainter {
  _MandalaPainter(this.g, this.zones, this.outerCount, this.entrance,
      this.entrancePadas, this.theme);

  final MandalaGeometry g;
  final List<VastuZoneInfo> zones;
  final int outerCount;
  final String? entrance;
  final List<int> entrancePadas;
  final ThemeData theme;

  void _text(Canvas c, String s, Offset center, double size, Color color,
      {FontWeight w = FontWeight.w500, double? maxWidth, int maxLines = 2}) {
    final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontSize: size,
              color: color,
              fontWeight: w,
              height: 1.1,
              fontFamily: theme.textTheme.bodyMedium?.fontFamily)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth ?? double.infinity);
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final on = theme.colorScheme.onSurface;
    final line = theme.colorScheme.outlineVariant;
    final p = g.pada;
    // Zones.
    for (final z in zones) {
      final r = g.zoneRect(z.zone);
      final col = vastuElementColor(z.element);
      canvas.drawRect(r, Paint()..color = col.withValues(alpha: 0.18));
    }
    // 81-pada grid.
    final thin = Paint()
      ..color = line.withValues(alpha: 0.6)
      ..strokeWidth = 0.5;
    for (var i = 0; i <= 9; i++) {
      final o = g.margin + i * p;
      canvas
        ..drawLine(Offset(o, g.margin), Offset(o, g.margin + g.grid), thin)
        ..drawLine(Offset(g.margin, o), Offset(g.margin + g.grid, o), thin);
    }
    // Zone borders.
    final thick = Paint()
      ..color = on.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final z in zones) {
      canvas.drawRect(g.zoneRect(z.zone), thick);
    }
    // Brahmasthan.
    canvas.drawRect(
        g.zoneRect(vastuZones[4]).deflate(2),
        Paint()
          ..color = vastuElementColor('Akasha')
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    // Purusha axis: head in the north-east, feet in the south-west.
    final head = g.cell(0, 8).center;
    final feet = g.cell(8, 0).center;
    final axis = Paint()
      ..color = theme.colorScheme.primary.withValues(alpha: 0.35)
      ..strokeWidth = 2;
    const dash = 6.0;
    final len = (feet - head).distance;
    final dir = (feet - head) / len;
    for (var t = 0.0; t < len; t += dash * 2) {
      canvas.drawLine(
          head + dir * t, head + dir * math.min(t + dash, len), axis);
    }
    // Outer pada numbers.
    final cells = outerPadaCells();
    for (var i = 0; i < math.min(outerCount, cells.length); i++) {
      final (r, c) = cells[i];
      final rect = g.cell(r, c);
      final entranceHere =
          entrance == 'E' && r < 8 && c == 8 && entrancePadas.contains(i + 1);
      if (entranceHere) {
        canvas.drawRect(rect.deflate(1),
            Paint()..color = Colors.green.shade600.withValues(alpha: 0.35));
      }
      // Number on the outer edge of the cell, clear of the zone text.
      final edge = c == 8
          ? rect.centerRight - Offset(p * 0.2, 0)
          : c == 0
              ? rect.centerLeft + Offset(p * 0.2, 0)
              : r == 0
                  ? rect.topCenter + Offset(0, p * 0.17)
                  : rect.bottomCenter - Offset(0, p * 0.17);
      _text(canvas, '${i + 1}', edge, math.max(6.5, p * 0.2),
          on.withValues(alpha: 0.45));
    }
    // Zone labels.
    for (final z in zones) {
      final r = g.zoneRect(z.zone);
      final big = math.max<double>(10, p * 0.5);
      final small = math.max(7.5, p * 0.27);
      final w = r.width * 0.86;
      final code = z.zone.code == 'Center' ? 'Centre' : z.zone.code;
      final col = vastuElementColor(z.element);
      _text(canvas, code, r.center - Offset(0, p * 0.95), big, col,
          w: FontWeight.w800, maxWidth: w, maxLines: 1);
      _text(canvas, z.deity.split('(').first.trim(),
          r.center - Offset(0, p * 0.3), small, on,
          w: FontWeight.w600, maxWidth: w);
      _text(canvas, '${z.element} · ${z.planet}', r.center + Offset(0, p * 0.3),
          small, on.withValues(alpha: 0.8),
          maxWidth: w, maxLines: 1);
      if (z.recommended.isNotEmpty) {
        _text(canvas, z.recommended.first, r.center + Offset(0, p * 0.92),
            small, on.withValues(alpha: 0.75),
            maxWidth: w);
      }
    }
    // Head and feet markers.
    _text(canvas, 'Head', g.cell(0, 8).center + Offset(-p * 0.1, p * 0.55),
        math.max(7, p * 0.24), theme.colorScheme.primary,
        w: FontWeight.w700);
    _text(canvas, 'Feet', g.cell(8, 0).center - Offset(-p * 0.1, p * 0.55),
        math.max(7, p * 0.24), theme.colorScheme.primary,
        w: FontWeight.w700);
    // 16-point compass around the grid.
    final c = Offset(g.s / 2, g.s / 2);
    final rad = g.grid / 2 + g.margin * 0.5;
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      // Positions on the square's edge for a cleaner frame.
      final v = Offset(math.sin(a), -math.cos(a));
      final k = 1 / math.max(v.dx.abs(), v.dy.abs());
      final pt = c + v * rad * (i.isEven ? k : k);
      final main = i % 4 == 0;
      _text(
          canvas,
          compass16[i],
          pt,
          main ? math.max(10, g.margin * 0.5) : math.max(7, g.margin * 0.34),
          main ? theme.colorScheme.primary : on.withValues(alpha: 0.6),
          w: main ? FontWeight.w800 : FontWeight.w500,
          maxLines: 1);
    }
  }

  @override
  bool shouldRepaint(_MandalaPainter old) =>
      old.g.s != g.s || old.zones != zones || old.theme != theme;
}

Future<void> showVastuZone(BuildContext context, VastuZoneInfo z,
    {List<String> outerDeities = const [], String? marma}) {
  final theme = Theme.of(context);
  final cells = outerPadaCells();
  final padas = [
    for (var i = 0; i < math.min(outerDeities.length, cells.length); i++)
      if (zoneOfCell(cells[i].$1, cells[i].$2) == z.zone)
        '${i + 1}. ${outerDeities[i]}',
  ];
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              CircleAvatar(
                  backgroundColor:
                      vastuElementColor(z.element).withValues(alpha: 0.2),
                  child:
                      Icon(Icons.explore, color: vastuElementColor(z.element))),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('${z.zone.name} · ${z.title}',
                      style: theme.textTheme.titleMedium)),
            ]),
            const SizedBox(height: 12),
            KeyValueTable(rows: [
              ('Presiding deity', z.deity),
              ('Element', z.element),
              ('Ruling planet', z.planet),
              if (marma != null) ('Marma point', marma),
              if (z.reason.isNotEmpty) ('Why', z.reason),
            ]),
            const SizedBox(height: 12),
            Text('Good here', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            ChipWrap(labels: z.recommended, color: Colors.green),
            const SizedBox(height: 10),
            Text('Avoid here', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            ChipWrap(labels: z.avoid, color: theme.colorScheme.error),
            if (padas.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Outer padas in this zone',
                  style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              ChipWrap(labels: padas),
            ],
          ],
        ),
      ),
    ),
  );
}

/// The Vastu tab: mandala, zone table, plot and the two Ayadi reports.
List<Widget> vastuVisuals(BuildContext context, Object? data,
    [Object? shadvarga]) {
  final d = _m(data);
  final mandala = _m(d['Vastu_Purusha_Mandala']);
  final ayadi = _m(d['Ayadi_Shadvarga']);
  final theme = Theme.of(context);
  final out = <Widget>[];
  if (mandala.isNotEmpty) {
    final zones = vastuZoneInfos(mandala);
    final outer = [
      for (final x in (mandala['outer_deities_32'] as List?) ?? const []) '$x'
    ];
    final ent = _m(mandala['entrance_analysis']);
    final marmas = _m(mandala['marma_points']);
    String? marmaOf(VastuZone z) {
      final k = z.code == 'Center' ? 'Brahma_Marma' : '${z.code}_Marma';
      final v = _m(marmas[k]);
      return v.isEmpty ? null : '${v['severity']}';
    }

    final orient = _m(mandala['vastu_purusha_orientation']);
    out.add(InfoCard(
      title: 'Vastu Purusha mandala',
      subtitle:
          '${mandala['plot'] is Map ? _m(mandala['plot'])['grid'] : '9 × 9 grid'} · north at the top · tap a zone',
      icon: Icons.grid_on,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: VastuMandala(
              zones: zones,
              outerDeities: outer,
              entrance: ent['direction'] as String?,
              entrancePadas: [
                for (final x in (ent['recommended_padas'] as List?) ?? const [])
                  (x as num).toInt()
              ],
              onZoneTap: (z) => unawaited(showVastuZone(context, z,
                  outerDeities: outer, marma: marmaOf(z.zone))),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 10, runSpacing: 4, children: [
          for (final e in vastuElementColors.entries)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                      color: e.value.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 4),
              Text(e.key, style: theme.textTheme.bodySmall),
            ]),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 12,
                height: 12,
                color: Colors.green.shade600.withValues(alpha: 0.35)),
            const SizedBox(width: 4),
            Text('Entrance padas', style: theme.textTheme.bodySmall),
          ]),
        ]),
        const SizedBox(height: 4),
        Text(
            'Numbers 1–32 are the outer padas, clockwise from the north-east '
            'corner. The dashed line is the Purusha, head to feet.',
            style: theme.textTheme.bodySmall),
      ]),
    ));
    out.add(InfoCard(
      title: 'Zones at a glance',
      icon: Icons.table_chart_outlined,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          showCheckboxColumn: false,
          headingRowHeight: 36,
          dataRowMinHeight: 34,
          dataRowMaxHeight: 64,
          columnSpacing: 14,
          columns: const [
            DataColumn(label: Text('Direction')),
            DataColumn(label: Text('Deity')),
            DataColumn(label: Text('Element')),
            DataColumn(label: Text('Planet')),
            DataColumn(label: Text('Best room')),
          ],
          rows: [
            for (final z in zones)
              DataRow(
                onSelectChanged: (_) => unawaited(showVastuZone(context, z,
                    outerDeities: outer, marma: marmaOf(z.zone))),
                cells: [
                  DataCell(Text(z.title)),
                  DataCell(Text(z.deity)),
                  DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: vastuElementColor(z.element))),
                    const SizedBox(width: 6),
                    Text(z.element),
                  ])),
                  DataCell(Text(z.planet)),
                  DataCell(Text(z.recommended.take(2).join(', '))),
                ],
              ),
          ],
        ),
      ),
    ));
    final plot = _m(mandala['plot']);
    final b = _m(mandala['brahmasthan']);
    String n(Object? v) => v is num
        ? (v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(2))
        : '${v ?? '—'}';
    out.add(StatGrid(tiles: [
      StatTile(
          label: 'Entrance',
          value: '${ent['direction'] ?? '—'} · ${ent['auspiciousness'] ?? ''}',
          caption: 'Deity: ${ent['presiding_deity'] ?? '—'}; '
              'best padas ${(ent['recommended_padas'] as List?)?.join(' and ') ?? '—'}',
          icon: Icons.door_front_door_outlined),
      StatTile(
          label: 'Brahmasthan',
          value: '${n(b['area_percentage'])}% of the plot',
          caption: '${b['rule'] ?? ''}',
          icon: Icons.center_focus_strong),
      StatTile(
          label: 'Deities',
          value: '${mandala['total_deities'] ?? '—'} in all',
          caption: '32 on the outer ring, 13 inside',
          icon: Icons.groups_2_outlined),
    ]));
    if (orient.isNotEmpty) {
      out.add(InfoCard(
        title: 'How the Purusha lies',
        icon: Icons.accessibility_new,
        child: KeyValueTable(rows: [
          for (final e in orient.entries) (humanize(e.key), '${e.value}'),
        ]),
      ));
    }
    out.add(InfoCard(
      title: 'Plot used for the mandala',
      subtitle: 'Fixed sample plot in the engine, in plot units',
      icon: Icons.square_foot,
      child: KeyValueTable(rows: [
        ('Size', '${n(plot['width'])} × ${n(plot['length'])} units'),
        ('Area', '${n(plot['total_area'])} square units'),
        (
          'One pada',
          '${n(plot['pada_width'])} × ${n(plot['pada_length'])} units'
        ),
        ('Padas', '${n(plot['total_padas'])} (9 × 9)'),
        (
          'Brahmasthan',
          'x ${b['x_range'] ?? '—'}, y ${b['y_range'] ?? '—'}; '
              '${n(b['area'])} square units'
        ),
      ]),
    ));
    final inner = [
      for (final x in (mandala['inner_deities_13'] as List?) ?? const []) '$x'
    ];
    if (inner.isNotEmpty) {
      out.add(InfoCard(
          title: 'Inner deities (13)',
          icon: Icons.brightness_7_outlined,
          child: ChipWrap(labels: inner)));
    }
  }
  if (ayadi.isNotEmpty) {
    out.addAll(_ayadiFormula(context, ayadi));
  }
  if (shadvarga != null) {
    out.addAll(_shadvarga(context, _m(shadvarga)));
  }
  return out;
}

List<Widget> _ayadiFormula(BuildContext context, Map<String, Object?> a) {
  final dims = _m(a['input_dimensions']);
  final f = _m(a['formula_results']);
  final an = _m(a['analysis']);
  final aaya = _m(f['aaya']);
  final vyaya = _m(f['vyaya']);
  final av = (aaya['value'] as num?)?.toDouble() ?? 0;
  final vv = (vyaya['value'] as num?)?.toDouble() ?? 0;
  final theme = Theme.of(context);
  String n(Object? v) =>
      v is num && v == v.roundToDouble() ? '${v.toInt()}' : '$v';
  Widget bar(String label, double v, double max, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(
              width: 72,
              child: Text(label,
                  softWrap: true, style: theme.textTheme.bodySmall)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                  value: max == 0 ? 0 : v / max,
                  minHeight: 10,
                  color: c,
                  backgroundColor: c.withValues(alpha: 0.15)),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text('${n(v)} of ${n(max)}',
                softWrap: true, textAlign: TextAlign.end),
          ),
        ]),
      );
  final suit = '${an['overall_suitability'] ?? ''}';
  return [
    InfoCard(
      title: 'Ayadi: income and outflow',
      subtitle: 'Sample plot ${n(dims['length'])} × ${n(dims['width'])} '
          'units, perimeter ${n(dims['perimeter'])}, area ${n(dims['area'])}',
      icon: Icons.balance,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (suit.isNotEmpty) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: VerdictPill('Suitability: $suit',
                color: suit == 'High'
                    ? Colors.green.shade700
                    : suit == 'Low'
                        ? theme.colorScheme.error
                        : Colors.amber.shade800),
          ),
          const SizedBox(height: 8),
        ],
        bar('Aaya (income)', av, 12, Colors.green.shade700),
        bar('Vyaya (outflow)', vv, 10, theme.colorScheme.error),
        const SizedBox(height: 4),
        Text(
            an['is_benefit_positive'] == true
                ? 'Income outweighs outflow.'
                : 'Outflow is not below income.',
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        KeyValueTable(rows: [
          if (f['yoni'] != null)
            (
              'Yoni (orientation)',
              '${_m(f['yoni'])['name']} · ${_m(f['yoni'])['nature']} (${n(_m(f['yoni'])['index'])} of 8)'
            ),
          if (f['nakshatra'] != null)
            (
              'Nakshatra',
              '${_m(f['nakshatra'])['name']} (${n(_m(f['nakshatra'])['index'])} of 27)'
            ),
          if (f['vara'] != null)
            (
              'Weekday',
              '${_m(f['vara'])['name']} (${n(_m(f['vara'])['index'])} of 7)'
            ),
          if (f['tithi'] != null)
            ('Tithi', '${n(_m(f['tithi'])['index'])} of 30'),
          if (f['amsa'] != null)
            (
              'Amsha',
              '${_m(f['amsa'])['name']} (${n(_m(f['amsa'])['index'])} of 9)'
            ),
        ]),
      ]),
    ),
  ];
}

List<Widget> _shadvarga(BuildContext context, Map<String, Object?> s) {
  if (s.isEmpty) {
    return const [];
  }
  final dims = _m(s['input_dimensions']);
  final mv = _m(s['master_verdict']);
  String n(Object? v) =>
      v is num && v == v.roundToDouble() ? '${v.toInt()}' : '$v';
  final rows = <(String, String, String)>[];
  void add(String key, String label, int mod,
      String Function(Map<String, Object?>) result) {
    final x = _m(s[key]);
    if (x.isEmpty) {
      return;
    }
    final ok = x['auspicious'];
    rows.add((
      '$label\n${x['formula'] ?? ''}',
      ok == null ? 'Info' : (ok == true ? 'Good' : 'Bad'),
      'Remainder ${n(x['remainder'])} of $mod: ${result(x)}',
    ));
  }

  add('aaya', 'Aaya (income)', 12, (x) => '${x['name']}, ${x['effect']}');
  add('vyaya', 'Vyaya (outflow)', 10, (x) => '${x['prosperity_note']}');
  add('yoni', 'Yoni (orientation)', 8,
      (x) => '${x['name']}, ${x['direction']}');
  add('rksha_nakshatra', 'Nakshatra', 27,
      (x) => '${x['nakshatra']}. ${x['compatibility_note']}');
  add(
      'vara',
      'Weekday',
      7,
      (x) =>
          '${x['weekday']}${x['risk'] != null ? ', risk of ${x['risk']}' : ''}');
  add('amsha', 'Amsha', 9, (x) => '${x['name']}, ${x['quality']}');
  final sample =
      'Sample building ${n(dims['length_hasta'])} × ${n(dims['breadth_hasta'])} × '
      '${n(dims['height_hasta'])} hasta (length × breadth × height); '
      'perimeter ${n(dims['perimeter_hasta'])} hasta, area ${n(dims['area_sq_hasta'])} sq hasta.';
  final verdict = '${mv['verdict'] ?? ''}';
  final good = verdict.toUpperCase() == 'AUSPICIOUS';
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Verdict',
          value: humanize(verdict.toLowerCase()),
          caption: sample,
          icon: Icons.balance,
          color: good ? Colors.green.shade700 : null),
      StatTile(
          label: 'Good measures',
          value:
              '${rows.where((r) => r.$2 == 'Good').length} of ${rows.where((r) => r.$2 != 'Info').length}',
          icon: Icons.verified_outlined),
    ]),
    ScoreHero(
      title: 'Ayadi shadvarga',
      score: '${rows.where((r) => r.$2 == 'Good').length}',
      outOf: '${rows.where((r) => r.$2 != 'Info').length}',
      verdict: humanize(verdict.toLowerCase()),
      pass: good,
      lines: [
        sample,
        'Aaya above vyaya: ${mv['aaya_exceeds_vyaya'] == true ? 'yes' : 'no'}.',
      ],
    ),
    InfoCard(
      title: 'The six measures',
      icon: Icons.straighten,
      child: VerdictTable(
          header: ('Measure and formula', 'Result', 'Meaning'), rows: rows),
    ),
    if (mv['logic_trace'] is List)
      InfoCard(
        title: 'How the verdict was reached',
        icon: Icons.account_tree_outlined,
        child: BulletList(
            items: [for (final l in mv['logic_trace']! as List) '$l']),
      ),
  ];
}
