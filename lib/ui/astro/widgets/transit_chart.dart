import 'dart:async';

import 'package:flutter/material.dart';

import '../transit_positions.dart';
import 'cards.dart';
import 'kundli_chart.dart';
import 'report_scope.dart';

/// Colour of transiting bodies on the natal chart.
const transitColor = Color(0xFF00897B);

String formatDeg(double d) {
  final deg = d.floor();
  final min = ((d - deg) * 60).floor();
  return '$deg° ${min.toString().padLeft(2, '0')}′';
}

/// Natal chart with the current transits drawn over it (D1 or D9), a
/// North/South toggle, tappable houses and a table of the transits.
class TransitOverlay extends StatefulWidget {
  const TransitOverlay({
    required this.natal,
    super.key,
    this.natalD9,
    this.transits,
    this.time,
  });

  /// Exported D1 chart (`Divisional_Charts/D1`).
  final Map<String, Object?> natal;
  final Map<String, Object?>? natalD9;
  final List<TransitBody>? transits;
  final DateTime? time;

  @override
  State<TransitOverlay> createState() => _TransitOverlayState();
}

class _TransitOverlayState extends State<TransitOverlay> {
  ChartStyle _style = ChartStyle.north;
  bool _d9 = false;
  ChartOrigin _origin = ChartOrigin.lagna;

  Map<String, Object?> get _chart =>
      _d9 && widget.natalD9 != null ? widget.natalD9! : widget.natal;

  int _signOf(TransitBody t) => _d9 ? t.navamshaSign : t.sign;

  KundliChartData _data() {
    final base = KundliChartData.fromExport(_chart);
    final bodies = {
      for (final e in base.bodies.entries) e.key: [...e.value],
    };
    for (final t in widget.transits ?? const <TransitBody>[]) {
      (bodies[_signOf(t)] ??= []).add(ChartBody(
        t.name,
        label: '${bodyShort[t.name] ?? t.name}${t.ingress ? '→' : ''}',
        color: transitColor,
        retrograde: t.retrograde && t.name != 'Rahu' && t.name != 'Ketu',
        degree: _d9 ? null : t.degreeInSign,
      ));
    }
    return reorientChart(
      KundliChartData(ascSign: base.ascSign, bodies: bodies),
      _origin,
      moonSign: _natalMoonSign(),
    );
  }

  int? _natalMoonSign() {
    for (final h in (_chart['houses'] as List?) ?? const []) {
      for (final p
          in ((h as Map)['planetary_positions'] as List?) ?? const []) {
        if ((p as Map)['planet'] == 'Moon') {
          return signNames.indexOf('${h['rashi']}');
        }
      }
    }
    return null;
  }

  void _house(BuildContext context, KundliChartData data, int house) {
    final sign = (data.ascSign + house - 1) % 12;
    final natal = (data.bodies[sign] ?? const <ChartBody>[])
        .where((b) => b.color != transitColor)
        .map((b) => b.name)
        .toList();
    final tr = (widget.transits ?? const <TransitBody>[])
        .where((t) => _signOf(t) == sign)
        .toList();
    final theme = Theme.of(context);
    unawaited(showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('House $house · ${signNames[sign]}',
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              KeyValueTable(rows: [
                ('Natal planets', natal.isEmpty ? 'None' : natal.join(', ')),
                (
                  'Transiting now',
                  tr.isEmpty
                      ? 'None'
                      : tr
                          .map((t) => '${t.name} ${formatDeg(t.degreeInSign)}'
                              '${t.retrograde ? ' (retrograde)' : ''}'
                              '${t.ingress ? ' (just entered)' : ''}')
                          .join(', ')
                ),
              ]),
            ],
          ),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = _data();
    final moon = _natalMoonSign();
    final tr = widget.transits;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoCard(
          title: 'Transits over the birth chart',
          subtitle: widget.time == null
              ? 'Tap a house for natal and transiting planets'
              : 'At ${_when(widget.time!)} · tap a house',
          icon: Icons.explore_outlined,
          child: Column(children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                SegmentedButton<ChartStyle>(
                  segments: const [
                    ButtonSegment(
                        value: ChartStyle.north, label: Text('North')),
                    ButtonSegment(
                        value: ChartStyle.south, label: Text('South')),
                  ],
                  selected: {_style},
                  onSelectionChanged: (v) => setState(() => _style = v.first),
                ),
                ChartOriginToggle(
                  value: _origin,
                  moonOk: moon != null,
                  onChanged: (o) => setState(() => _origin = o),
                ),
                if (widget.natalD9 != null)
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('D1 Rasi')),
                      ButtonSegment(value: true, label: Text('D9 Navamsha')),
                    ],
                    selected: {_d9},
                    onSelectionChanged: (v) => setState(() => _d9 = v.first),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: KundliChart(
                data: data,
                style: _style,
                onHouseTap: (h) => _house(context, data, h),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 14, runSpacing: 4, children: [
              _key(theme, theme.colorScheme.onSurface, 'Natal'),
              _key(theme, transitColor, 'Transit'),
              Text('$retroGlyph retrograde', style: theme.textTheme.bodySmall),
              Text('$combustGlyph combust', style: theme.textTheme.bodySmall),
              Text('$vargottamaGlyph vargottama',
                  style: theme.textTheme.bodySmall),
              Text('$exaltedGlyph exalted · $debilitatedGlyph debilitated',
                  style: theme.textTheme.bodySmall),
              Text('→ entered the sign in the last day',
                  style: theme.textTheme.bodySmall),
            ]),
            const SizedBox(height: 8),
            ChartDmsList(chart: _chart),
            if (tr == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Transit positions are not available yet.',
                    style: theme.textTheme.bodySmall),
              ),
          ]),
        ),
        if (tr != null && tr.isNotEmpty)
          InfoCard(
            title: 'Where the planets are',
            icon: Icons.table_rows_outlined,
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(1.2),
                1: FlexColumnWidth(1.6),
                2: FlexColumnWidth(1),
                3: FlexColumnWidth(1),
                4: FlexColumnWidth(1.3),
              },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                _row(
                    theme,
                    const [
                      'Planet',
                      'Sign, degree',
                      'House from lagna',
                      'House from Moon',
                      'Motion (per day)'
                    ],
                    head: true),
                for (final t in tr)
                  _row(
                      theme,
                      _cells(
                          t, KundliChartData.fromExport(_chart).ascSign, moon)),
              ],
            ),
          ),
      ],
    );
  }

  List<String> _cells(TransitBody t, int asc, int? moon) {
    final sign = signNames[_signOf(t)];
    final where = _d9 ? sign : '$sign ${formatDeg(t.degreeInSign)}';
    final fromMoon =
        moon == null ? '—' : '${(_signOf(t) - moon + 12) % 12 + 1}';
    final motion = '${t.retrograde ? 'Retro' : 'Direct'} '
        '${t.speed.abs().toStringAsFixed(2)}°${t.ingress ? ', new sign' : ''}';
    return [
      t.name,
      where,
      '${(_signOf(t) - asc + 12) % 12 + 1}',
      fromMoon,
      motion,
    ];
  }

  static String _when(DateTime t) {
    final l = t.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  }

  Widget _key(ThemeData theme, Color c, String s) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(s, style: theme.textTheme.bodySmall),
      ]);

  TableRow _row(ThemeData theme, List<String> cells, {bool head = false}) =>
      TableRow(
        decoration: head
            ? null
            : BoxDecoration(
                border: Border(
                    top: BorderSide(
                        color: theme.dividerColor.withValues(alpha: 0.4)))),
        children: [
          for (final c in cells)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 3),
              child: Text(c,
                  style: head
                      ? theme.textTheme.labelSmall
                          ?.copyWith(fontWeight: FontWeight.w700)
                      : theme.textTheme.bodySmall),
            ),
        ],
      );
}

/// Loads the natal charts and the transits for the scope's snapshot time.
class LiveTransitOverlay extends StatefulWidget {
  const LiveTransitOverlay({super.key});

  @override
  State<LiveTransitOverlay> createState() => _LiveTransitOverlayState();
}

class _LiveTransitOverlayState extends State<LiveTransitOverlay> {
  Future<List<TransitBody>>? _future;
  DateTime? _for;

  @override
  Widget build(BuildContext context) {
    final c = ReportScope.of(context);
    if (c == null) {
      return const SizedBox.shrink();
    }
    final t = c.snapshot ?? DateTime.now();
    final kernel = c.kernelPath;
    if (kernel != null &&
        (_for == null ||
            _for!.difference(t).abs() > const Duration(minutes: 1))) {
      _for = t;
      _future = transitPositions(kernel, t);
    }
    final d1 = c.read('Divisional_Charts/D1');
    if (d1 is! Map) {
      return const SizedBox.shrink();
    }
    final d9 = c.read('Divisional_Charts/D9');
    return FutureBuilder<List<TransitBody>>(
      future: _future,
      builder: (context, snap) => TransitOverlay(
        natal: d1.cast<String, Object?>(),
        natalD9: d9 is Map ? d9.cast<String, Object?>() : null,
        transits: snap.data,
        time: t,
      ),
    );
  }
}
