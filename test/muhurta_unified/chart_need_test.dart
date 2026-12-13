import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_classifier.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/panditji.dart';

/// Whose-event? appears only where a rule reads a natal chart: derived here
/// from the rule data itself, the same way as the astrology repo's test.
const _exact = {
  'subject.sex',
  'child.sex',
  'am',
  'ams',
  'amo',
  'bday',
  'birth.sutaka_ended',
  'child.over_five_years',
  'child.day_of_month_ordinal',
  'child.fortnight_ordinal',
};

bool _isChartField(String n) =>
    n.startsWith('janma.') ||
    n.startsWith('couple.') ||
    n.startsWith('birth.one') ||
    _exact.contains(n) ||
    n.endsWith('year_ordinal_from_birth');

void _atoms(Object? ast, Set<String> out) {
  if (ast is! List) return;
  if (ast.isNotEmpty && ast[0] is String) {
    final op = ast[0] as String;
    if (op == 'janma' || op == 'moonhouse') out.add(op);
    if (op == 'dc' && ast.length > 1 && ast[1] == 'birth') out.add('dc_birth');
    if (op == 'yr' || op == 'joff') out.add(op);
    if (const {'in', '>', '<', '>=', '<=', 'cmp', 'flag'}.contains(op) &&
        ast.length > 1 &&
        ast[1] is String &&
        _isChartField(ast[1] as String)) {
      out.add(ast[1] as String);
    }
  }
  for (final x in ast) {
    _atoms(x, out);
  }
}

Map<String, List<String>> chartNeedByActivity(UnifiedRules data) {
  final sel = defaultVariantSelection(data);
  final member = <String, (String, String)>{};
  for (final g in data.doc['groups']! as List) {
    for (final o in (g as Json)['options']! as List) {
      for (final cid
          in ((o as Json)['member_clause_ids'] as List?) ?? const []) {
        member[cid as String] = (g['id']! as String, o['id']! as String);
      }
    }
  }
  final out = <String, List<String>>{};
  final acts = data.doc['activities']! as Json;
  for (final e in acts.entries) {
    final atoms = <String>{};
    for (final raw in (e.value! as Json)['clauses']! as List) {
      final c = raw as Json;
      final v = c['variant'] as Json?;
      final g = (v != null && v['group'] is String)
          ? (v['group']! as String, v['option'] as String?)
          : member[c['id']];
      if (g != null && sel.containsKey(g.$1) && sel[g.$1] != g.$2) continue;
      _atoms(c['ast'], atoms);
    }
    out[e.key] = atoms.toList()..sort();
  }
  return out;
}

void main() {
  test('Whose event? only where a rule reads a chart', () {
    final data = UnifiedRules(
        File('assets/muhurta_unified/muhurta_activity_rules.json')
            .readAsStringSync());
    final buckets = PanditjiBuckets(jsonDecode(
        File('assets/muhurta_unified/panditji_field_buckets.json')
            .readAsStringSync()) as Json);
    final need = chartNeedByActivity(data);
    expect(need.length, 59);
    expect(need.values.where((v) => v.isNotEmpty).length, 28);
    for (final e in need.entries) {
      expect(buckets.peopleFor(e.key).isNotEmpty, e.value.isNotEmpty,
          reason: e.key);
    }
    expect(buckets.peopleFor('griha_pravesh_new'), isEmpty);
  });
}
