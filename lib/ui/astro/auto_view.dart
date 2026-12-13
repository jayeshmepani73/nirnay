import 'package:flutter/material.dart';

import 'widgets/cards.dart';
import 'widgets/json_view.dart';
import 'widgets/kundli_chart.dart';
import 'widgets/plots.dart';
import 'widgets/timeline.dart';

bool _scalar(Object? v) => v == null || v is num || v is String || v is bool;

bool _flatRecord(Object? v) =>
    v is Map &&
    v.isNotEmpty &&
    v.values.every(
        (e) => _scalar(e) || (e is List && e.length <= 8 && e.every(_scalar)));

/// Decimal years since year 0 for an ISO timestamp, the shared timeline scale.
double? decimalYear(Object? iso) {
  if (iso is! String) {
    return null;
  }
  final d = DateTime.tryParse(iso);
  if (d == null) {
    return null;
  }
  return 1970 + d.millisecondsSinceEpoch / (365.2425 * 86400000);
}

double nowDecimalYear() =>
    1970 + DateTime.now().millisecondsSinceEpoch / (365.2425 * 86400000);

const _childKeys = [
  'sub_periods',
  'antardashas',
  'pachaka_dashas',
  'sub_dashas',
  'periods',
  'bhuktis',
];

String _periodLabel(Map<Object?, Object?> m, int i) {
  for (final k in const [
    'lord',
    'dasha_lord',
    'planet',
    'sign_name',
    'rashi',
    'sign',
    'house',
    'name',
    'dasha',
  ]) {
    final v = m[k];
    if (v == null) {
      continue;
    }
    if (k == 'sign' && v is int && v >= 0 && v < 12) {
      return signNames[v];
    }
    if (k == 'house') {
      return 'House $v';
    }
    return '$v';
  }
  return '#${i + 1}';
}

String _dateText(Object? iso) {
  if (iso is! String) {
    return '$iso';
  }
  return iso.length >= 10 ? iso.substring(0, 10) : iso;
}

/// Parses an engine dasha list (ISO start/end or start_age/end_age) into
/// timeline periods with nested sub-periods; null when it is not one.
List<Period>? periodsFromJson(Object? data) {
  if (data is! List || data.isEmpty || data.first is! Map) {
    return null;
  }
  final out = <Period>[];
  for (var i = 0; i < data.length; i++) {
    final m = data[i];
    if (m is! Map) {
      return null;
    }
    double? s;
    double? e;
    String st;
    String et;
    if (m['start'] is String && m['end'] is String) {
      s = decimalYear(m['start']);
      e = decimalYear(m['end']);
      st = _dateText(m['start']);
      et = _dateText(m['end']);
    } else if (m['start_age'] is num && m['end_age'] is num) {
      s = (m['start_age']! as num).toDouble();
      e = (m['end_age']! as num).toDouble();
      st = 'age ${formatValue(m['start_age'])}';
      et = 'age ${formatValue(m['end_age'])}';
    } else {
      return null;
    }
    if (s == null || e == null) {
      return null;
    }
    var children = const <Period>[];
    for (final k in _childKeys) {
      final c = periodsFromJson(m[k]);
      if (c != null) {
        children = c;
        break;
      }
    }
    final extra = [
      for (final MapEntry(:key, :value) in m.entries)
        if (_scalar(value) &&
            !const ['start', 'end', 'start_age', 'end_age'].contains(key) &&
            value != null)
          '${prettyKey(key)}: ${formatValue(value, key: '$key')}',
    ];
    out.add(Period(
      label: _periodLabel(m, i),
      start: s,
      end: e,
      startText: st,
      endText: et,
      children: children,
      detail: extra.isEmpty ? null : extra.join(' · '),
    ));
  }
  return out;
}

/// The timeline scale's "now": decimal year for dated periods, else null.
double? nowFor(List<Period> p) =>
    p.isNotEmpty && p.first.start > 1000 ? nowDecimalYear() : null;

/// Picks the richest visual for any engine output: bar charts for numeric
/// maps, matrix tables for per-planet records, timelines for dashas, chips
/// and bullets for text lists, accordions for nesting. Nothing is dropped:
/// anything unrecognised falls back to [JsonTreeView].
class AutoView extends StatelessWidget {
  const AutoView({required this.data, super.key, this.depth = 0});

  final Object? data;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (_scalar(d)) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: SelectableText(formatValue(d)),
      );
    }
    if (depth > 4) {
      return JsonTreeView(data: d);
    }
    if (d is List) {
      return _list(context, d);
    }
    if (d is Map) {
      return _map(context, d);
    }
    return JsonTreeView(data: d);
  }

  Widget _list(BuildContext context, List<Object?> d) {
    if (d.isEmpty) {
      return const EmptyState(message: 'No entries');
    }
    final periods = periodsFromJson(d);
    if (periods != null) {
      final now = nowFor(periods);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TimelineStrip(periods: periods, now: now),
          const SizedBox(height: 8),
          TimelineView(periods: periods, now: now),
        ],
      );
    }
    if (d.every((e) => e is String)) {
      final strings = d.cast<String>();
      if (strings.every((s) => s.length <= 24)) {
        return ChipWrap(labels: strings);
      }
      return BulletList(items: strings);
    }
    if (d.every(_flatRecord)) {
      final t = recordTable(d);
      if (t != null) {
        return DataTableCard(columns: t.$1, rows: t.$2);
      }
    }
    return JsonTreeView(data: d, depth: depth);
  }

  Widget _map(BuildContext context, Map<Object?, Object?> d) {
    if (d.isEmpty) {
      return const EmptyState(message: 'No entries');
    }
    final children = <Widget>[];
    // Numeric map -> bar chart.
    if (d.length >= 2 && d.values.every((v) => v is num)) {
      final signs = signKeyed(d.keys);
      final houses = !signs && houseKeyed(d.keys);
      final data = [
        for (final MapEntry(:key, :value) in d.entries)
          Datum(
              signs
                  ? keyLabel(key, signs: true).substring(0, 3)
                  : houses
                      ? keyLabel(key, houses: true)
                      : _shortLabel(key),
              (value! as num).toDouble()),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (d.length <= 14)
            BarChartView(data: data)
          else
            HBarChartView(data: data),
          KeyValueTable(rows: [
            for (final MapEntry(:key, :value) in d.entries)
              (
                keyLabel(key, signs: signs, houses: houses),
                formatValue(value, key: '$key')
              ),
          ]),
        ],
      );
    }
    // Map of flat records (per planet / per house) -> matrix table.
    if (d.length >= 2 && d.values.every(_flatRecord)) {
      return _matrix(context, d);
    }
    final signs = signKeyed(d.keys);
    final houses = !signs && houseKeyed(d.keys);
    final scalars = [
      for (final MapEntry(:key, :value) in d.entries)
        if (_scalar(value) ||
            (value is List &&
                value.length <= 3 &&
                value.every((e) => e is num)))
          (
            keyLabel(key, signs: signs, houses: houses),
            formatValue(value, key: '$key')
          ),
    ];
    if (scalars.isNotEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: KeyValueTable(rows: scalars),
      ));
    }
    final nested = [
      for (final e in d.entries)
        if (!(_scalar(e.value) ||
            (e.value is List &&
                (e.value! as List).length <= 3 &&
                (e.value! as List).every((x) => x is num))))
          e,
    ];
    for (final e in nested) {
      children.add(SectionAccordion(
        title: prettyKey(e.key),
        subtitle: _summary(e.value),
        initiallyExpanded: depth == 0 && nested.length <= 2,
        children: [AutoView(data: e.value, depth: depth + 1)],
      ));
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  Widget _matrix(BuildContext context, Map<Object?, Object?> d) {
    final cols = <String>[];
    for (final r in d.values) {
      for (final k in (r! as Map).keys) {
        if (!cols.contains('$k')) {
          cols.add('$k');
        }
      }
    }
    final rowSigns = signKeyed(d.keys);
    final rowHouses = !rowSigns && houseKeyed(d.keys);
    final rows = [
      for (final MapEntry(:key, :value) in d.entries)
        [
          keyLabel(key, signs: rowSigns, houses: rowHouses),
          for (final c in cols) formatValue((value! as Map)[c], key: c),
        ],
    ];
    final scheme = Theme.of(context).colorScheme;
    // First column that is numeric for every row gets a bar chart.
    String? numCol;
    for (final c in cols) {
      if (d.values.every((r) => (r! as Map)[c] is num)) {
        numCol = c;
        break;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (numCol != null && d.length <= 30)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(prettyKey(numCol),
                    style: Theme.of(context).textTheme.labelLarge),
                BarChartView(
                  height: 160,
                  data: [
                    for (final MapEntry(:key, :value) in d.entries)
                      Datum(_shortLabel(key),
                          ((value! as Map)[numCol]! as num).toDouble()),
                  ],
                ),
              ],
            ),
          ),
        DataTableCard(
          columns: [
            '',
            for (final c in cols)
              keyLabel(c, signs: signKeyed(cols), houses: houseKeyed(cols)),
          ],
          rows: rows,
          cellColor: (r, c, v) => switch (v) {
            'Yes' => scheme.primaryContainer,
            'No' => null,
            _ => null,
          },
        ),
      ],
    );
  }
}

String _shortLabel(Object? k) {
  final s = '$k';
  return bodyShort[s] ?? (s.length > 10 ? s.substring(0, 10) : s);
}

String _summary(Object? v) => switch (v) {
      final List<Object?> l => '${l.length} items',
      final Map<Object?, Object?> m => '${m.length} fields',
      _ => '',
    };
