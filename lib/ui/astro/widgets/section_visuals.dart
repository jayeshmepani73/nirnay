import 'package:flutter/material.dart';

import '../auto_view.dart';
import 'cards.dart';
import 'humanize.dart';
import 'plots.dart';
import 'timeline.dart';

/// Visual sections built from a report file's shape: summary stat tiles for
/// top-level values, a table (with a bar chart of its main numeric column)
/// for every group of like records, a timeline for dated periods, bullet
/// lists for text lists and an accordion per nested section.
List<Widget> sectionVisuals(BuildContext context, Object? data) =>
    _Section.build(data, depth: 0);

const _planets = {
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
  'Rahu',
  'Ketu',
  'Ascendant',
  'Lagna',
  'Uranus',
  'Neptune',
  'Pluto',
};

bool _scalar(Object? v) => v == null || v is num || v is String || v is bool;

String _t(Object? v) => switch (v) {
      null => '—',
      final bool b => b ? 'Yes' : 'No',
      final double d => d.toStringAsFixed(d.abs() >= 100 ? 2 : 3),
      final List<Object?> l when l.every(_scalar) => l.map(_t).join(', '),
      _ => displayText('$v'),
    };

/// Records: a map or list whose items are maps with mostly scalar fields.
List<(String, Map<String, Object?>)>? _records(Object? v) {
  final items = <(String, Map<String, Object?>)>[];
  if (v is Map && v.isNotEmpty) {
    for (final e in v.entries) {
      if (e.value is! Map) return null;
      items
          .add(('${e.key}', (e.value as Map).map((k, x) => MapEntry('$k', x))));
    }
  } else if (v is List && v.isNotEmpty) {
    for (var i = 0; i < v.length; i++) {
      final x = v[i];
      if (x is! Map) return null;
      items.add(('${i + 1}', x.map((k, y) => MapEntry('$k', y))));
    }
  } else {
    return null;
  }
  final scalarShare = items
          .map((r) => r.$2.values
              .where((x) => _scalar(x) || (x is List && x.every(_scalar)))
              .length)
          .fold<int>(0, (a, b) => a + b) /
      items
          .map((r) => r.$2.length)
          .fold<int>(0, (a, b) => a + b)
          .clamp(1, 1 << 30);
  return scalarShare >= 0.5 && items.length >= 2 ? items : null;
}

class _Section {
  static List<Widget> build(Object? data, {required int depth}) {
    if (data is List && data.isNotEmpty && data.every(_scalar)) {
      return [
        BulletList(items: [for (final x in data) _t(x)])
      ];
    }
    final periods = periodsFromJson(data);
    if (periods != null && periods.isNotEmpty) {
      return [
        TimelineStrip(periods: periods, now: nowFor(periods)),
        const SizedBox(height: 8),
        TimelineView(periods: periods, now: nowFor(periods)),
      ];
    }
    final recs = _records(data);
    if (recs != null) return _table(recs);
    if (data is List) {
      return [
        for (var i = 0; i < data.length; i++)
          SectionAccordion(
              title: 'Item ${i + 1}',
              children: build(data[i], depth: depth + 1)),
      ];
    }
    if (data is! Map) return [Text(_t(data))];
    final m = data.map((k, v) => MapEntry('$k', v));
    final signs = signKeyed(m.keys);
    final houses = !signs && houseKeyed(m.keys);
    final scalars = [
      for (final e in m.entries)
        if (_scalar(e.value)) e
    ];
    final textLists = [
      for (final e in m.entries)
        if (e.value is List &&
            (e.value as List).isNotEmpty &&
            (e.value as List).every(_scalar))
          e,
    ];
    final nested = [
      for (final e in m.entries)
        if (!_scalar(e.value) && !textLists.contains(e)) e,
    ];
    final short = scalars.where((e) => _t(e.value).length <= 24).toList();
    final long = scalars.where((e) => _t(e.value).length > 24).toList();
    final out = <Widget>[
      if (short.isNotEmpty && depth == 0)
        StatGrid(tiles: [
          for (final e in short.take(8))
            StatTile(
                label: keyLabel(e.key, signs: signs, houses: houses),
                value: _t(e.value)),
        ]),
      if ((depth == 0 ? short.skip(8).toList() : short).isNotEmpty ||
          long.isNotEmpty)
        KeyValueTable(rows: [
          for (final e in [...(depth == 0 ? short.skip(8) : short), ...long])
            (keyLabel(e.key, signs: signs, houses: houses), _t(e.value)),
        ]),
      for (final e in textLists)
        InfoCard(
            title: humanize(e.key),
            icon: Icons.list_alt,
            child:
                BulletList(items: [for (final x in e.value! as List) _t(x)])),
    ];
    for (final e in nested) {
      final body = build(e.value, depth: depth + 1);
      out.add(depth == 0
          ? InfoCard(
              title: humanize(e.key),
              icon: Icons.insights,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: body))
          : SectionAccordion(title: humanize(e.key), children: body));
    }
    return out;
  }

  static List<Widget> _table(List<(String, Map<String, Object?>)> recs) {
    final cols = <String>[];
    for (final r in recs) {
      for (final e in r.$2.entries) {
        if ((_scalar(e.value) ||
                (e.value is List && (e.value! as List).every(_scalar))) &&
            !cols.contains(e.key)) {
          cols.add(e.key);
        }
      }
    }
    final signs = signKeyed(cols);
    final houses = !signs && houseKeyed(cols);
    final shown = cols.take((signs || houses) ? 13 : 6).toList();
    final numCol = cols.firstWhere(
        (c) =>
            recs.every((r) => r.$2[c] is num) &&
            recs.map((r) => r.$2[c]).toSet().length > 1,
        orElse: () => '');
    final named = recs.any((r) => _planets.contains(r.$1)) ||
        int.tryParse(recs.first.$1) == null;
    final nestedKeys = <String>{
      for (final r in recs)
        for (final e in r.$2.entries)
          if (!_scalar(e.value) &&
              !(e.value is List && (e.value! as List).every(_scalar)))
            e.key,
    };
    return [
      if (numCol.isNotEmpty && recs.length <= 30)
        BarChartView(data: [
          for (final r in recs)
            Datum(named ? r.$1 : _t(r.$2[shown.first]),
                (r.$2[numCol]! as num).toDouble()),
        ], referenceLabel: humanize(numCol)),
      DataTableCard(
        columns: [
          if (named) '',
          for (final c in shown) keyLabel(c, signs: signs, houses: houses)
        ],
        rows: [
          for (final r in recs)
            [if (named) r.$1, for (final c in shown) _t(r.$2[c])],
        ],
      ),
      if (cols.length > shown.length || nestedKeys.isNotEmpty)
        SectionAccordion(title: 'Details', children: [
          for (final r in recs)
            SectionAccordion(title: named ? r.$1 : 'Row ${r.$1}', children: [
              KeyValueTable(rows: [
                for (final c in cols.skip(shown.length))
                  (keyLabel(c, signs: signs, houses: houses), _t(r.$2[c])),
              ]),
              for (final k in nestedKeys)
                if (r.$2[k] != null)
                  SectionAccordion(
                      title: humanize(k), children: build(r.$2[k], depth: 2)),
            ]),
        ]),
    ];
  }
}
