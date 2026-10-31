import 'package:flutter/material.dart';

import 'cards.dart';
import 'humanize.dart';

export 'humanize.dart';

/// Human label for an output key: `Sarva_Ashtakavarga` -> `Sarva Ashtakavarga`.
String prettyKey(Object? k) => humanize(k);

bool _isScalar(Object? v) => v == null || v is num || v is String || v is bool;

bool _isDms(Object? v) =>
    v is List &&
    v.length == 3 &&
    v.every((e) => e is num) &&
    (v[0] as num) == (v[0] as num).truncate();

/// Text for a scalar or a short scalar list.
String formatValue(Object? v, {String? key}) {
  if (v == null) {
    return '—';
  }
  if (v is double) {
    if (v.isNaN || v.isInfinite) {
      return '$v';
    }
    return v == v.truncateToDouble()
        ? v.toStringAsFixed(1)
        : v.toStringAsFixed(4);
  }
  if (v is bool) {
    return v ? 'Yes' : 'No';
  }
  if (_isDms(v) && key != null && _dmsKey(key)) {
    final l = v as List;
    return "${(l[0] as num).toInt()}° ${(l[1] as num).toInt()}' ${(l[2] as num).toStringAsFixed(1)}\"";
  }
  if (v is List && v.every(_isScalar)) {
    return v.map(formatValue).join(', ');
  }
  if (v is String) {
    return displayText(v);
  }
  return '$v';
}

bool _dmsKey(String k) {
  final l = k.toLowerCase();
  return l.contains('longitude') ||
      l.contains('degree') ||
      l.contains('dms') ||
      l == 'lon';
}

bool _isFlat(Object? v) =>
    _isScalar(v) || (v is List && v.length <= 12 && v.every(_isScalar));

/// Generic, lossless renderer for one engine output: scalars become a
/// key/value table, lists of flat records become data tables, everything
/// nested becomes an accordion.
class JsonTreeView extends StatelessWidget {
  const JsonTreeView({required this.data, super.key, this.depth = 0});

  final Object? data;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (_isFlat(d)) {
      return SelectableText(formatValue(d));
    }
    if (d is Map) {
      final flat = <(String, String)>[];
      final nested = <MapEntry<Object?, Object?>>[];
      for (final e in d.entries) {
        if (_isFlat(e.value)) {
          flat.add((prettyKey(e.key), formatValue(e.value, key: '${e.key}')));
        } else {
          nested.add(e);
        }
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (flat.isNotEmpty) KeyValueTable(rows: flat),
          for (final e in nested) _nested(context, prettyKey(e.key), e.value),
        ],
      );
    }
    if (d is List) {
      final table = recordTable(d);
      if (table != null) {
        return DataTableCard(columns: table.$1, rows: table.$2);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < d.length; i++)
            _nested(context, _itemTitle(d[i], i), d[i]),
        ],
      );
    }
    return Text(displayText('$d'));
  }

  Widget _nested(BuildContext context, String title, Object? v) {
    final count = v is List ? ' (${v.length})' : '';
    return Padding(
      padding: EdgeInsets.only(left: depth == 0 ? 0 : 4),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.only(left: 8, bottom: 8),
        dense: true,
        title: Text(displayText('$title$count')),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [JsonTreeView(data: v, depth: depth + 1)],
      ),
    );
  }

  static String _itemTitle(Object? v, int i) {
    if (v is Map) {
      for (final k in const [
        'name',
        'planet',
        'lord',
        'sign',
        'house',
        'title',
        'yoga',
        'label',
        'id'
      ]) {
        final x = v[k];
        if (x != null && _isScalar(x)) {
          return '${prettyKey(k)}: ${formatValue(x)}';
        }
      }
    }
    return '#${i + 1}';
  }
}

/// Columns and rows when [list] is a list of maps whose values are flat.
(List<String>, List<List<String>>)? recordTable(List<Object?> list) {
  if (list.isEmpty || !list.every((e) => e is Map && e.values.every(_isFlat))) {
    return null;
  }
  final cols = <String>[];
  for (final e in list) {
    for (final k in (e! as Map).keys) {
      if (!cols.contains('$k')) {
        cols.add('$k');
      }
    }
  }
  return (
    [for (final c in cols) prettyKey(c)],
    [
      for (final e in list)
        [for (final c in cols) formatValue((e! as Map)[c], key: c)],
    ],
  );
}
