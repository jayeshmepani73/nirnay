import 'dart:async';

import 'package:flutter/material.dart';

import 'cards.dart';
import 'kundli_chart.dart';
import 'report_scope.dart';

/// Arudha (bhava) padas: key, short tag, primary name, other names and
/// what the pada shows.
const arudhaNames = <String, (String, String, String, String)>{
  'AL': (
    'A1',
    'Arudha Lagna (AL)',
    'Pada Lagna · Tanu Bhava Pada',
    'Image and status in the world'
  ),
  'A2': (
    'A2',
    'Dhana Pada',
    'Vitta Pada · Kosha Pada',
    'Visible wealth, family'
  ),
  'A3': ('A3', 'Vikrama Pada', 'Bhatru Pada', 'Courage, younger siblings'),
  'A4': ('A4', 'Matru Pada', 'Sukha Pada', 'Home, mother, vehicles'),
  'A5': ('A5', 'Mantra Pada', 'Putra Pada', 'Children, intellect, devotion'),
  'A6': ('A6', 'Roga Pada', 'Shatru Pada', 'Illness, enemies, disputes'),
  'A7': ('A7', 'Dara Pada', 'Kalatra Pada', 'Spouse and partners'),
  'A8': (
    'A8',
    'Mrityu Pada',
    'Kashta Pada · Maranapada',
    'Hardship, longevity, hidden matters'
  ),
  'A9': ('A9', 'Bhagya Pada', 'Pitru Pada', 'Fortune, father, dharma'),
  'A10': ('A10', 'Rajya Pada', 'Karma Pada · Swarga Pada', 'Career and status'),
  'A11': ('A11', 'Labha Pada', '', 'Gains and networks'),
  'A12': (
    'A12',
    'Vyaya Pada',
    'Moksha Pada · Upapada Lagna (UL)',
    'Losses, expenses, liberation'
  ),
  'UL': (
    'UL',
    'Upapada Lagna (UL)',
    'Pada of the 12th · A12',
    'Marriage and the spouse'
  ),
};

class ArudhaPada {
  ArudhaPada(this.key, this.sign, this.degInSign, this.dms);
  final String key;

  /// 0..11.
  final int sign;
  final double? degInSign;
  final (int, int, double)? dms;
}

/// Reads either form: `[deg, min, sec]` of longitude, or `{sign, sign_id}`.
List<ArudhaPada> parseArudhas(Object? data) {
  final out = <ArudhaPada>[];
  if (data is! Map) {
    return out;
  }
  for (final e in data.entries) {
    final k = '${e.key}';
    final v = e.value;
    if (v is List && v.length == 3) {
      final d = (v[0] as num).toInt();
      final m = (v[1] as num).toInt();
      final s = (v[2] as num).toDouble();
      final lon = d + m / 60 + s / 3600;
      out.add(ArudhaPada(k, (lon ~/ 30) % 12, lon % 30, (d, m, s)));
    } else if (v is Map && v['sign_id'] is num) {
      out.add(ArudhaPada(k, (v['sign_id'] as num).toInt() - 1, null, null));
    }
  }
  return out;
}

String _dmsInSign(ArudhaPada p) {
  final (d, m, s) = p.dms!;
  return '${d % 30}° ${m.toString().padLeft(2, '0')}′ '
      '${s.toStringAsFixed(1)}″';
}

/// Lagna sign (0..11) from an exported D1 chart.
int? lagnaSign(Object? d1) {
  final houses = (d1 as Map?)?['houses'];
  if (houses is! List || houses.isEmpty) {
    return null;
  }
  final i = signNames.indexOf('${(houses.first as Map)['rashi']}');
  return i < 0 ? null : i;
}

List<Widget> arudhaVisuals(BuildContext context, Object? data) {
  final padas = parseArudhas(data);
  if (padas.isEmpty) {
    return const [];
  }
  return [
    CompanionFile(
      rel: 'Divisional_Charts/D1',
      builder: (context, d1) =>
          ArudhaPadasView(padas: padas, lagna: lagnaSign(d1)),
    ),
  ];
}

class ArudhaPadasView extends StatefulWidget {
  const ArudhaPadasView({required this.padas, super.key, this.lagna});

  final List<ArudhaPada> padas;
  final int? lagna;

  @override
  State<ArudhaPadasView> createState() => _ArudhaPadasViewState();
}

class _ArudhaPadasViewState extends State<ArudhaPadasView> {
  ChartStyle _style = ChartStyle.north;

  int? _house(ArudhaPada p) =>
      widget.lagna == null ? null : (p.sign - widget.lagna! + 12) % 12 + 1;

  void _showSign(BuildContext context, int sign) {
    final here = widget.padas.where((p) => p.sign == sign).toList();
    final theme = Theme.of(context);
    unawaited(showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${signNames[sign]}'
                  '${widget.lagna == null ? '' : ' · house ${(sign - widget.lagna! + 12) % 12 + 1} from lagna'}',
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (here.isEmpty)
                const Text('No arudha pada falls in this sign.'),
              for (final p in here)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                      child: Text(arudhaNames[p.key]?.$1 ?? p.key,
                          style: const TextStyle(fontSize: 12))),
                  title: Text(arudhaNames[p.key]?.$2 ?? p.key),
                  subtitle: Text([
                    if ((arudhaNames[p.key]?.$3 ?? '').isNotEmpty)
                      'Also: ${arudhaNames[p.key]!.$3}',
                    arudhaNames[p.key]?.$4 ?? '',
                  ].join('\n')),
                ),
            ],
          ),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final asc = widget.lagna;
    final bodies = <int, List<ChartBody>>{};
    for (final p in widget.padas) {
      (bodies[p.sign] ??= []).add(ChartBody(p.key,
          label: p.key == 'AL' ? 'AL' : (p.key == 'UL' ? 'UL' : p.key),
          color: p.key == 'AL' || p.key == 'UL'
              ? theme.colorScheme.primary
              : null));
    }
    final rows = <TableRow>[
      _head(theme, ['Pada', 'Sign', 'Degree in sign', 'House']),
      for (final p in widget.padas) _row(theme, p),
    ];
    final key = [
      for (final k in ['AL', 'UL'])
        ...widget.padas.where((p) => p.key == k).take(1),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (key.isNotEmpty)
          StatGrid(tiles: [
            for (final p in key)
              StatTile(
                label: arudhaNames[p.key]?.$2 ?? p.key,
                value: signNames[p.sign],
                caption: [
                  if (asc != null) '${(p.sign - asc) % 12 + 1} from lagna',
                  arudhaNames[p.key]?.$4 ?? '',
                ].where((e) => e.isNotEmpty).join(' · '),
                icon: p.key == 'AL'
                    ? Icons.person_pin_circle_outlined
                    : Icons.favorite_border,
              ),
          ]),
        InfoCard(
          title: 'Arudha padas in the birth chart',
          subtitle: 'Tap a house to see which padas fall there',
          icon: Icons.account_tree_outlined,
          child: Column(children: [
            SegmentedButton<ChartStyle>(
              segments: const [
                ButtonSegment(value: ChartStyle.north, label: Text('North')),
                ButtonSegment(value: ChartStyle.south, label: Text('South')),
              ],
              selected: {_style},
              onSelectionChanged: (v) => setState(() => _style = v.first),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: KundliChart(
                data: KundliChartData(ascSign: asc ?? 0, bodies: bodies),
                style: _style,
                onHouseTap: (h) =>
                    _showSign(context, ((asc ?? 0) + h - 1) % 12),
              ),
            ),
            if (asc == null)
              Text('Lagna unknown: houses are counted from Aries.',
                  style: theme.textTheme.bodySmall),
          ]),
        ),
        InfoCard(
          title: 'Bhava padas',
          subtitle: 'Each house projected by its lord (Jaimini arudha)',
          icon: Icons.table_rows_outlined,
          child: Table(
            columnWidths: const {
              0: FlexColumnWidth(2.3),
              1: FlexColumnWidth(1.6),
              2: FlexColumnWidth(1.3),
              3: FlexColumnWidth(0.9),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: rows,
          ),
        ),
      ],
    );
  }

  TableRow _head(ThemeData theme, List<String> cols) => TableRow(children: [
        for (final c in cols)
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 4, 6, 6),
            child: Text(c,
                style: theme.textTheme.labelMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ),
      ]);

  TableRow _row(ThemeData theme, ArudhaPada p) {
    final n = arudhaNames[p.key];
    final h = _house(p);
    Widget cell(Widget w) =>
        Padding(padding: const EdgeInsets.fromLTRB(2, 6, 6, 6), child: w);
    return TableRow(
      decoration: BoxDecoration(
          border: Border(
              top: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.4)))),
      children: [
        cell(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${n?.$1 ?? p.key} · ${n?.$2 ?? p.key}',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          if ((n?.$3 ?? '').isNotEmpty)
            Text(n!.$3, style: theme.textTheme.bodySmall),
          if (n != null) Text(n.$4, style: theme.textTheme.bodySmall),
        ])),
        cell(Text(signNames[p.sign])),
        cell(Text(p.dms == null ? '—' : _dmsInSign(p))),
        cell(Text(h == null ? '—' : '$h from lagna')),
      ],
    );
  }
}
