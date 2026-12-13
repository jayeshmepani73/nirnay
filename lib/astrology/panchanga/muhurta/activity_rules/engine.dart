/// Text-only muhurta activity rule engine (spec RULESPEC-1.0.2).
///
/// Line-for-line port of `astrology/panchanga/muhurta/activity_rules/
/// engine.py`, itself a port of the research `validate.py` evaluator:
///
/// 1. data comes only from the vendored JSON (`spec_data.dart`);
/// 2. the predicate AST is the closed whitelist MEMBER, CONTAINS, GE, GT,
///    EQ_FIELDS, CMP (exact rationals), ALL, ANY, NOT, NOT_STATED (always
///    UNKNOWN) and SWITCH (specialised before evaluation);
/// 3. three-state logic TRUE / FALSE / UNKNOWN (`true` / `false` / `null`);
/// 4. exact arithmetic only: `int` and [PyFraction]; doubles and numeric
///    strings are INVALID_INPUT;
/// 5. facts are validated against `input_fields.json` first;
/// 6. evidence switches select `certificate_by_switch`,
///    `gating_record_ids_by_switch` and `records[].by_switch`;
/// 7. checks run in file order; only executable SAME_SOURCE edges apply;
///    variant groups expand as dimensions and are never resolved silently;
/// 8. every terminal returns `status, valid, computed_value, reason,
///    rejected_candidates`.
///
/// NOT_STATED is kept distinct from UNKNOWN and is never replaced by a
/// default. Result maps keep Python's key order, so `json.dumps` of a Python
/// result and `pyJsonDumps` of the Dart result are byte-identical.
library;

import '../../../core/py_compat.dart' show PyValueError, pyStrCompare;
import '../../../core/py_fraction.dart';
import 'py_values.dart';
import 'spec_data.dart';

/// Named bound of porting checklist item 4 (JSON safe integer).
const int safeInt = 9007199254740991;

/// Named guard against combinatorial explosion (validate.py).
const int maxVariantCombinations = 4096;
const String allUnresolved = 'ALL_UNRESOLVED';
const String allProfiles = 'ALL_PROFILES';

/// Record text types that make a profile modern/documentary (validate.py).
const Set<String> modernTextTypes = {
  'modern_compilation',
  'modern_custom_note',
  'regional_press_custom_documentation',
  'regional_encyclopedic_custom_documentation',
};

/// RULESPEC-1.0.2: day ordinals computed from two civil dates, never caller
/// inputs.
Map<String, Object?> get derived =>
    fieldsDoc['derived_fields']! as Map<String, Object?>;
const List<String> readings = ['A', 'B'];
const String originLabel = 'counting origin not stated in text';
const Map<String, String> statedReading = {
  'STATED_EVENT_DAY_IS_DAY_1': 'A',
  'STATED_NEXT_DAY_IS_DAY_1': 'B',
};

typedef Json = Map<String, Object?>;

/// Every terminal returns status/valid/computed_value/reason/
/// rejected_candidates.
Json result(
  String status,
  String reason, {
  bool valid = true,
  Object? value,
  List<Object?>? rejected,
  Json extra = const {},
}) =>
    {
      'status': status,
      'valid': valid,
      'computed_value': value,
      'reason': reason,
      'rejected_candidates':
          rejected != null && rejected.isNotEmpty ? rejected : <Object?>[],
      ...extra,
    };

/// A deep copy of a JSON value (Python `copy.deepcopy`).
Object? deepCopy(Object? v) => switch (v) {
      Map() => <String, Object?>{
          for (final e in v.entries) e.key as String: deepCopy(e.value),
        },
      List() => [for (final x in v) deepCopy(x)],
      _ => v,
    };

/// A deep copy of the vendored `config.json` (the spec defaults).
Json defaultConfig() => deepCopy(config)! as Json;

// ------------------------------------------------------------ input validation
// Python `re.match` with `$` also matches before one trailing newline.
final RegExp intRe = RegExp(r'^-?[0-9]+\n?$');
final RegExp posRe = RegExp(r'^[1-9][0-9]*\n?$');
final RegExp civilRe = RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}\n?$');

String _stripNl(String s) =>
    s.endsWith('\n') ? s.substring(0, s.length - 1) : s;

final BigInt _safeBig = BigInt.from(safeInt);

/// int or {'numerator','denominator'} strings -> Fraction; anything else ->
/// null (malformed).
PyFraction? toExact(Object? v) {
  if (v is int) {
    return v.abs() <= safeInt ? PyFraction.fromInt(v) : null;
  }
  if (v is Map &&
      v.length == 2 &&
      v.containsKey('numerator') &&
      v.containsKey('denominator')) {
    final n = v['numerator'];
    final d = v['denominator'];
    if (n is String && d is String && intRe.hasMatch(n) && posRe.hasMatch(d)) {
      final ni = BigInt.parse(_stripNl(n));
      final di = BigInt.parse(_stripNl(d));
      if (ni.abs() <= _safeBig && di <= _safeBig) {
        return PyFraction(ni, di);
      }
    }
  }
  return null;
}

/// Porting checklist item 5: field types, enums, minimum, maximum,
/// exclusive_maximum.
List<String> validateFacts(Object? facts) {
  if (facts is! Map) {
    return ['FACTS_NOT_OBJECT'];
  }
  final errs = <String>[];
  final keys = facts.keys.map((k) => k as String).toList()..sort(pyStrCompare);
  for (final k in keys) {
    final v = facts[k];
    final sp = fields[k] as Json?;
    if (sp == null || v == null) {
      // unregistered ignored; null = missing
      continue;
    }
    final t = sp['type'];
    var bad = false;
    final isBool = v is bool;
    final isInt = v is int;
    if (t == 'boolean') {
      bad = !isBool;
    } else if (t == 'integer') {
      bad = !isInt ||
          v.abs() > safeInt ||
          (sp.containsKey('minimum') && pyCmp(v, sp['minimum'], '<')) ||
          (sp.containsKey('maximum') && pyCmp(v, sp['maximum'], '>'));
    } else if (t == 'exact') {
      final q = toExact(v);
      bad = q == null ||
          (sp.containsKey('minimum') && pyCmp(q, sp['minimum'], '<')) ||
          (sp.containsKey('exclusive_maximum') &&
              pyCmp(q, sp['exclusive_maximum'], '>='));
    } else if (t == 'string') {
      bad = v is! String ||
          v.isEmpty ||
          (sp.containsKey('enum') && !pyIn(v, sp['enum']));
    } else if (t == 'string_set') {
      bad = v is! List ||
          {for (final x in v) _pyStr(x)}.length != v.length ||
          v.any((x) => x is! String || x.isEmpty) ||
          (sp.containsKey('enum') && v.any((x) => !pyIn(x, sp['enum'])));
    } else if (t == 'civil_date') {
      bad = parseCivilDate(v) == null;
    }
    if (bad) {
      errs.add('MALFORMED_FIELD:$k');
    }
  }
  // RULESPEC-1.0.2: a candidate date before the event date is invalid
  final dk = derived.keys.toList()..sort(pyStrCompare);
  for (final key in dk) {
    final d = derived[key]! as Json;
    final e = parseCivilDate(facts[d['event_date_field']]);
    final c = parseCivilDate(facts[d['candidate_date_field']]);
    if (e != null && c != null && c.compareTo(e) < 0) {
      errs.add('CANDIDATE_BEFORE_EVENT:${d['event_date_field']}');
    }
  }
  return errs;
}

/// Python `str(x)` for the JSON values a string set may hold.
String _pyStr(Object? x) => switch (x) {
      String() => x,
      null => 'None',
      bool() => x ? 'True' : 'False',
      _ => '\u0000${pyTypeName(x)}:$x',
    };

/// 'YYYY-MM-DD' (proleptic Gregorian, a real calendar date) -> date;
/// anything else -> null.
CivilDate? parseCivilDate(Object? v) {
  if (v is! String || !civilRe.hasMatch(v)) {
    return null;
  }
  return CivilDate.tryCreate(
    int.parse(v.substring(0, 4)),
    int.parse(v.substring(5, 7)),
    int.parse(v.substring(8, 10)),
  );
}

int? elapsedDays(Object? facts, Object? d) {
  final e = parseCivilDate(pyGet(facts, pyItem(d, 'event_date_field')));
  final c = parseCivilDate(pyGet(facts, pyItem(d, 'candidate_date_field')));
  // exact integer day count
  return e == null || c == null ? null : c.toordinal() - e.toordinal();
}

/// Strip caller-supplied derived keys; under a reading, add each derived
/// ordinal. A = elapsed + 1 (event day = day 1), B = elapsed (next day =
/// day 1).
Json derive(Object? facts, Object? reading) {
  final dv = derived;
  final out = <String, Object?>{
    for (final e in (facts! as Map).entries)
      if (!dv.containsKey(e.key)) e.key as String: e.value,
  };
  if (reading == null) {
    return out;
  }
  for (final e in dv.entries) {
    final el = elapsedDays(facts, e.value);
    if (el != null) {
      out[e.key] = reading == 'A' ? el + 1 : el;
    }
  }
  return out;
}

bool isDual(Object? rid) {
  final m = pyItem(pyItem(rec, rid), 'model');
  return truthy(m) &&
      truthy(pyGet(m, 'day_count')) &&
      pyItem(pyItem(m, 'day_count'), 'evaluation') == 'DUAL_READING';
}

List<String> validateConfig(Object? cfg) {
  final errs = <String>[];
  if (cfg is! Map) {
    return ['CONFIG_NOT_OBJECT'];
  }
  if (cfg['mode'] != 'EXTRACT') {
    errs.add('CONFIG_MODE');
  }
  if (!pyIn(cfg['evaluation_mode'],
      const ['WITH_CANCELLATIONS', 'WITHOUT_CANCELLATIONS'])) {
    errs.add('CONFIG_EVALUATION_MODE');
  }
  final fl = cfg['optional_flags'];
  if (fl is! Map ||
      !pyEq(sortedStrings(fl.keys), flagNames) ||
      fl.values.any((x) => x is! bool)) {
    errs.add('CONFIG_FLAGS');
  }
  final dis = cfg.containsKey('disabled_rule_ids')
      ? cfg['disabled_rule_ids']
      : <Object?>[];
  if (dis is! List ||
      dis.any((i) => !pyIn(i, rec) || !truthy(pyItem(rec[i], 'active')))) {
    errs.add('CONFIG_DISABLED_IDS');
  }
  final ts = cfg.containsKey('tradition_selection')
      ? cfg['tradition_selection']
      : <String, Object?>{};
  if (ts is! Map) {
    errs.add('CONFIG_TRADITION_SELECTION');
  } else {
    for (final e in ts.entries) {
      final g = e.key;
      final o = e.value;
      if (!pyIn(g, groups) ||
          (!pyEq(o, allUnresolved) &&
              !pyIn(o, {
                for (final x in pyItem(groups[g], 'options')! as List<Object?>)
                  pyItem(x, 'id'),
              }))) {
        errs.add('CONFIG_TRADITION_SELECTION:$g');
      }
    }
  }
  final ps = cfg.containsKey('profile_selection')
      ? cfg['profile_selection']
      : <String, Object?>{};
  if (ps is! Map) {
    errs.add('CONFIG_PROFILE_SELECTION');
  } else {
    for (final e in ps.entries) {
      final a = e.key;
      final p = e.value;
      if (!pyIn(a, activities) ||
          (!pyEq(p, allProfiles) && !pyIn(p, profilesOfActivity(a)))) {
        errs.add('CONFIG_PROFILE_SELECTION:$a');
      }
    }
  }
  return errs;
}

// ------------------------------------------------ predicate AST (three-state)
/// Evaluate one predicate node: true / false / null (UNKNOWN).
bool? ev(Object? n, Object? f) {
  final op = pyItem(n, 'op');
  if (op == 'MEMBER') {
    final v = pyGet(f, pyItem(n, 'field'));
    if (v == null) {
      return null;
    }
    return (pyItem(n, 'values')! as List<Object?>)
        .any((x) => pyTypeName(v) == pyTypeName(x) && pyEq(v, x));
  }
  if (op == 'CONTAINS') {
    final v = pyGet(f, pyItem(n, 'field'));
    return v == null ? null : pyIn(pyItem(n, 'value'), v);
  }
  if (op == 'GE') {
    final v = pyGet(f, pyItem(n, 'field'));
    return v == null ? null : pyCmp(v, pyItem(n, 'threshold'), '>=');
  }
  if (op == 'GT') {
    final v = pyGet(f, pyItem(n, 'field'));
    return v == null ? null : pyCmp(toExact(v), pyItem(n, 'threshold'), '>');
  }
  if (op == 'EQ_FIELDS') {
    final a = pyGet(f, pyItem(n, 'left'));
    final b = pyGet(f, pyItem(n, 'right'));
    return a == null || b == null ? null : pyEq(a, b);
  }
  if (op == 'ALL') {
    final vals = [
      for (final a in pyItem(n, 'args')! as List<Object?>) ev(a, f)
    ];
    return vals.contains(false) ? false : (vals.contains(null) ? null : true);
  }
  if (op == 'ANY') {
    final vals = [
      for (final a in pyItem(n, 'args')! as List<Object?>) ev(a, f)
    ];
    return vals.contains(true) ? true : (vals.contains(null) ? null : false);
  }
  if (op == 'NOT') {
    final v = ev(pyItem(n, 'arg'), f);
    return v == null ? null : !v;
  }
  if (op == 'NOT_STATED') {
    // A conjunct whose term the text does not define: always UNKNOWN.
    return null;
  }
  if (op == 'CMP') {
    // Exact rational comparison (Fraction), e.g. lagna.degree_in_sign < 15.
    final v = pyGet(f, pyItem(n, 'field'));
    if (v == null) {
      return null;
    }
    final a = toExact(v);
    final b = toExact(pyItem(n, 'value'));
    final isLt = pyCmp(a, b, '<');
    final isEq = pyEq(a, b);
    return pyItem(
            {'LT': isLt, 'EQ': isEq, 'GT': !isLt && !isEq}, pyItem(n, 'rel'))!
        as bool;
  }
  if (op == 'SWITCH') {
    throw PyValueError(
        'SWITCH node must be specialised with the active flags before '
        'evaluation');
  }
  throw PyValueError('non-whitelisted op $op');
}

/// Replace every SWITCH node by its if_on / if_off branch under the active
/// flags.
Object? specialize(Object? n, Object? flags) {
  if (n == null) {
    return null;
  }
  if (pyItem(n, 'op') == 'SWITCH') {
    return specialize(
      truthy(pyItem(flags, pyItem(n, 'flag')))
          ? pyItem(n, 'if_on')
          : pyItem(n, 'if_off'),
      flags,
    );
  }
  final m = n as Map;
  final out = <String, Object?>{
    for (final e in m.entries) e.key as String: e.value,
  };
  if (m.containsKey('args')) {
    out['args'] = [
      for (final a in m['args']! as List<Object?>) specialize(a, flags),
    ];
  }
  if (m.containsKey('arg')) {
    out['arg'] = specialize(m['arg'], flags);
  }
  return out;
}

String switchKey(Object? flags) =>
    switchFlags.map((f) => truthy(pyItem(flags, f)) ? '1' : '0').join();

PyTuple recRoleState(Object? rid, Object? flags) {
  final r = pyItem(rec, rid);
  if (truthy(pyGet(r, 'by_switch'))) {
    return PyTuple(List<Object?>.of(
        pyItem(pyItem(r, 'by_switch'), switchKey(flags))! as List<Object?>));
  }
  return PyTuple([pyItem(r, 'role'), pyItem(r, 'execution_state')]);
}

List<Object?> gatingIds(Object? prof, Object? flags) {
  final g = pyGet(prof, 'gating_record_ids_by_switch');
  return (truthy(g)
      ? pyItem(g, switchKey(flags))
      : pyItem(prof, 'gating_record_ids'))! as List<Object?>;
}

Object? certificate(Object? prof, Object? flags) =>
    pyItem(pyItem(prof, 'certificate_by_switch'), switchKey(flags));

Set<Object?> fieldsIn(Object? n, [Set<Object?>? acc]) {
  final out = acc ?? <Object?>{};
  if (n == null) {
    return out;
  }
  final m = n as Map;
  for (final k in const ['field', 'left', 'right']) {
    if (m.containsKey(k)) {
      out.add(m[k]);
    }
  }
  for (final k in const ['if_on', 'if_off']) {
    // SWITCH: both branches
    if (m.containsKey(k)) {
      fieldsIn(m[k], out);
    }
  }
  for (final a in (m['args'] ?? const <Object?>[]) as List<Object?>) {
    fieldsIn(a, out);
  }
  if (m.containsKey('arg')) {
    fieldsIn(m['arg'], out);
  }
  return out;
}

// ------------------------------------------------------------ rule evaluation
Json evaluateRule(
  Object? rid,
  Object? facts, [
  Object? alternative,
  Object? flags,
  Object? reading,
]) {
  final r = pyItem(rec, rid);
  final m = pyItem(r, 'model');
  final fl = flags ?? config['optional_flags'];
  if (isDual(rid)) {
    // RULESPEC-1.0.2: counting origin not stated -> both readings; agree ->
    // that outcome; differ -> VARIANT, no default
    if (reading == null) {
      final ra = evaluateRule(rid, facts, alternative, fl, 'A');
      final rb = evaluateRule(rid, facts, alternative, fl, 'B');
      if (pyEq(ra['outcome'], rb['outcome'])) {
        return {
          ...ra,
          'reading': null,
          'readings_agree': true,
          'reading_outcomes': {'A': ra['outcome'], 'B': rb['outcome']},
        };
      }
      return {
        ...ra,
        'outcome': 'VARIANT',
        'reason': 'COUNTING_ORIGIN_NOT_STATED',
        'variant_label': originLabel,
        'reading': null,
        'readings_agree': false,
        'reading_outcomes': {'A': ra['outcome'], 'B': rb['outcome']},
        'default_reading': null,
        'missing_fields': sortedStrings({
          ...ra['missing_fields']! as List<Object?>,
          ...rb['missing_fields']! as List<Object?>,
        }),
      };
    }
  }
  final dc0 = pyGet(m, 'day_count');
  var rd = reading;
  if (truthy(dc0) && pyItem(dc0, 'evaluation') == 'SINGLE_READING') {
    // origin stated in the record's own text
    rd = pyItem(statedReading, pyItem(dc0, 'origin_convention'));
  }
  final f = derive(facts, truthy(dc0) ? rd : null);
  final pred = specialize(
    truthy(alternative)
        ? pyItem(pyItem(m, 'alternatives'), alternative)
        : pyItem(m, 'predicate'),
    fl,
  );
  final app = pyItem(m, 'applicability');
  final appValue = app == null ? true : ev(app, f);
  final predValue = ev(pred, f);
  final isNotApplicable = appValue == false;
  final isAppUnknown = appValue == null;
  final isTrue = predValue ?? false;
  final isFalse = predValue == false;
  var missing = sortedStrings({
    for (final x in {...fieldsIn(pred), ...fieldsIn(app)})
      if (pyGet(f, x) == null) x,
  });
  final dcm = pyGet(m, 'day_count');
  if (truthy(dcm) && missing.contains(pyItem(dcm, 'ordinal_field'))) {
    // report the caller fields, not the derived ordinal
    missing = sortedStrings({
      ...missing.where((x) => x != pyItem(dcm, 'ordinal_field')),
      pyItem(dcm, 'event_date_field'),
      pyItem(dcm, 'candidate_date_field'),
    });
  }
  final eff = pyItem(m, 'effect');
  String out;
  if (isNotApplicable) {
    out = 'NOT_APPLICABLE';
  } else if (isAppUnknown) {
    out = 'MISSING_FACT';
  } else if (eff == 'CANCEL_GUARD') {
    out = isTrue ? 'GUARD_TRUE' : (isFalse ? 'GUARD_FALSE' : 'GUARD_UNKNOWN');
  } else if (predValue == null) {
    out = 'MISSING_FACT';
  } else if (eff == 'FORBID') {
    out = isTrue ? 'FORBID_MATCHED' : 'FORBID_NOT_TRIGGERED';
  } else if (eff == 'REQUIRE') {
    out = isTrue ? 'REQUIREMENT_MET' : 'REQUIREMENT_UNMET';
  } else if (eff == 'ALLOW' || eff == 'RECOMMEND') {
    out = isTrue ? 'ALLOW_MATCHED' : 'ALLOW_NOT_MATCHED';
  } else if (eff == 'QUALIFIED') {
    out = isTrue ? 'QUALIFIED_MATCHED' : 'QUALIFIED_NOT_MATCHED';
  } else {
    throw PyValueError('$eff');
  }
  return {
    'record_id': rid,
    'effect': eff,
    'outcome': out,
    'alternative': alternative,
    'missing_fields':
        out == 'MISSING_FACT' || out == 'GUARD_UNKNOWN' ? missing : <String>[],
    'citation': pyItem(pyItem(r, 'raw'), 'citation'),
    'grade': pyGet(m, 'grade'),
    'reading': truthy(dc0) ? rd : null,
  };
}

// ------------------------------------------------------------------ selection
/// One variant dimension (group id, kind, members per option, options to
/// evaluate) of [variantDimensions].
PyTuple _dim(Object? gid, String kind, Object? rel, List<Object?> opts) =>
    PyTuple([gid, kind, rel, opts]);

/// Returns (dims, selection_disabled).
///
/// dim = (group_id, kind, {option: in-profile members}, options to
/// evaluate). IN_SOURCE groups expand inside the profile; CROSS_SOURCE groups
/// never resolve inside a profile and only act when the caller selects an
/// option (then the other options' members are disabled).
PyTuple variantDimensions(Object? prof, Object? cfg) {
  final flags = pyItem(cfg, 'optional_flags');
  final gating = {...gatingIds(prof, flags)};
  final dims = <Object?>[];
  final selDisabled = <Object?>{};
  for (final gid in pyItem(prof, 'variant_group_ids')! as List<Object?>) {
    final g = pyItem(groups, gid);
    final sel = pyGet(pyItem(cfg, 'tradition_selection'), gid, allUnresolved);
    final isInSource = pyItem(g, 'scope') == 'IN_SOURCE';
    if (truthy(pyGet(g, 'conditional_scope'))) {
      // REV4C note 7: reading of how far a record's condition extends over
      // another group's options.
      final cs = pyItem(g, 'conditional_scope');
      if (gating.contains(pyItem(cs, 'record')) &&
          recRoleState(pyItem(cs, 'record'), flags)[1] == 'EXECUTABLE') {
        final opts = [
          for (final o in pyItem(g, 'options')! as List<Object?>)
            pyItem(o, 'id'),
        ];
        dims.add(
            _dim(gid, 'COND', cs, pyEq(sel, allUnresolved) ? opts : [sel]));
      }
      continue;
    }
    if (truthy(pyGet(g, 'record_alternatives'))) {
      final ra = pyItem(g, 'record_alternatives');
      if (gating.contains(ra) &&
          recRoleState(ra, flags)[1] == 'EXECUTABLE' &&
          truthy(pyGet(pyItem(pyItem(rec, ra), 'model'), 'alternatives'))) {
        final opts = [
          for (final o in pyItem(g, 'options')! as List<Object?>)
            pyItem(o, 'id'),
        ];
        dims.add(_dim(
          gid,
          'ALT',
          {
            for (final o in opts) o! as String: <Object?>{ra}
          },
          pyEq(sel, allUnresolved) ? opts : [sel],
        ));
      }
      continue;
    }
    var rel = <String, Set<Object?>>{
      for (final o in pyItem(g, 'options')! as List<Object?>)
        pyItem(o, 'id')! as String: {
          for (final x in pyItem(o, 'member_record_ids')! as List<Object?>)
            if (gating.contains(x)) x,
        },
    };
    if (!isInSource) {
      if (!pyEq(sel, allUnresolved)) {
        final all = <Object?>{for (final v in rel.values) ...v};
        final keep = rel[sel] ?? <Object?>{};
        selDisabled.addAll(all.where((x) => !keep.contains(x)));
      }
      continue;
    }
    rel = {
      for (final e in rel.entries)
        if (e.value.isNotEmpty) e.key: e.value,
    };
    if (!pyEq(sel, allUnresolved)) {
      if (rel.containsKey(sel)) {
        dims.add(_dim(gid, 'SEL', rel, [sel]));
      }
    } else if (rel.length >= 2) {
      dims.add(_dim(gid, 'SEL', rel, rel.keys.toList()));
    }
  }
  return PyTuple([dims, selDisabled]);
}

List<Object?> selectProfiles(Object? activity, Object? cfg) {
  final sel = pyGet(pyItem(cfg, 'profile_selection'), activity, allProfiles);
  return pyEq(sel, allProfiles)
      ? (List<String>.of(profilesOfActivity(activity))..sort(pyStrCompare))
      : [sel];
}

// ------------------------------------- one profile under one variant combination
Json evaluateCombination(
  Object? prof,
  Object? facts,
  Object? cfg,
  Set<Object?> disabled,
  Map<Object?, Object?> alts,
  Object? edgeOption, [
  Object? reading,
]) {
  final flags = pyItem(cfg, 'optional_flags');
  final edgesOn = truthy(pyItem(flags, 'apply_in_source_edges')) &&
      pyItem(cfg, 'evaluation_mode') == 'WITH_CANCELLATIONS';
  final permsOn = truthy(pyItem(flags, 'enable_profile_local_permissions'));
  final skip = <Object?>{
    ...pyItem(cfg, 'disabled_rule_ids')! as List<Object?>,
    ...disabled,
  };
  final outs = <Object?, Json>{};
  for (final rid in gatingIds(prof, flags)) {
    final r = pyItem(rec, rid);
    if (recRoleState(rid, flags)[1] != 'EXECUTABLE') {
      continue;
    }
    final effect = pyItem(pyItem(r, 'model'), 'effect');
    if (skip.contains(rid)) {
      outs[rid] = {'record_id': rid, 'outcome': 'DISABLED', 'effect': effect};
      continue;
    }
    if ((effect == 'ALLOW' || effect == 'RECOMMEND') && !permsOn) {
      outs[rid] = {
        'record_id': rid,
        'outcome': 'SKIPPED_BY_FLAG',
        'effect': effect,
      };
      continue;
    }
    outs[rid] = evaluateRule(rid, facts, alts[rid], flags, reading);
  }
  final appliedEdges = <Object?>[];
  for (final e in edges) {
    final rt = pyItem(e, 'runtime');
    final isSameSourceCancel = (truthy(pyItem(e, 'executable')) ||
            (truthy(rt) && truthy(pyGet(rt, 'runtime_applied')))) &&
        truthy(rt) &&
        pyIn(pyItem(rt, 'mode'), const ['CANCEL', 'RESTRICT']) &&
        pyIn(pyItem(prof, 'id'), pyItem(e, 'target_profiles'));
    if (!isSameSourceCancel || !edgesOn) {
      continue;
    }
    if (truthy(pyGet(rt, 'flag')) &&
        !truthy(pyItem(flags, pyItem(rt, 'flag')))) {
      continue;
    }
    bool cancelTrue;
    bool cancelUnknown;
    if (pyItem(rt, 'mode') == 'CANCEL') {
      final g = outs[pyItem(rt, 'guard_record')];
      final guardState = g?['outcome'];
      cancelTrue = guardState == 'GUARD_TRUE';
      cancelUnknown = guardState == 'GUARD_UNKNOWN';
    } else {
      // RESTRICT: targets cancelled only if guard TRUE and exception record
      // matched
      if (skip.contains(pyGet(rt, 'guard_source_record'))) {
        // caller selected an option that disables the record whose
        // conditions form this guard
        continue;
      }
      final gv =
          ev(specialize(pyItem(rt, 'guard'), flags), derive(facts, reading));
      bool excOk;
      bool excUnknown;
      if (truthy(pyGet(rt, 'exception_record'))) {
        final x = outs[pyItem(rt, 'exception_record')];
        excOk = x != null && x['outcome'] == 'ALLOW_MATCHED';
        excUnknown = x != null && x['outcome'] == 'MISSING_FACT';
      } else {
        excOk = true;
        excUnknown = false;
      }
      cancelTrue = (gv ?? false) && excOk;
      cancelUnknown = (gv == null && (excOk || excUnknown)) ||
          ((gv ?? false) && excUnknown);
    }
    for (final t in pyItem(rt, 'targets')! as List<Object?>) {
      final o = outs[t];
      if (o == null ||
          (o['outcome'] != 'FORBID_MATCHED' &&
              o['outcome'] != 'REQUIREMENT_UNMET')) {
        continue;
      }
      if (cancelTrue) {
        o['outcome'] = 'CANCELLED';
        o['cancelled_by'] = pyItem(e, 'id');
        appliedEdges.add(pyItem(e, 'id'));
      } else if (cancelUnknown) {
        o['outcome'] = 'MISSING_FACT';
        o['missing_fields'] = ['cancellation guard of ${pyItem(e, 'id')}'];
      }
    }
  }
  const silent = {
    'DISABLED',
    'SKIPPED_BY_FLAG',
    'GUARD_TRUE',
    'GUARD_FALSE',
    'GUARD_UNKNOWN',
  };
  final vals = [
    for (final o in outs.values)
      if (!silent.contains(o['outcome'])) o['outcome'],
  ];
  final applicable = [
    for (final v in vals)
      if (v != 'NOT_APPLICABLE') v,
  ];
  final rejected = <Object?>[
    for (final o in outs.values)
      if (o['outcome'] == 'FORBID_MATCHED' ||
          o['outcome'] == 'REQUIREMENT_UNMET')
        {
          'record_id': o['record_id'],
          'reason': o['outcome'],
          'citation': o['citation'],
        },
  ];
  // Priorities: no applicable rule > forbidden > unknown > qualified >
  // allowed > cancelled > silent.
  final hasForbid =
      applicable.any((v) => v == 'FORBID_MATCHED' || v == 'REQUIREMENT_UNMET');
  final hasMissing = applicable.contains('MISSING_FACT');
  final hasQualified = applicable.contains('QUALIFIED_MATCHED');
  final hasPositive =
      applicable.any((v) => v == 'ALLOW_MATCHED' || v == 'REQUIREMENT_MET');
  final hasCancelled = applicable.contains('CANCELLED');
  String st;
  String rs;
  if (applicable.isEmpty) {
    (st, rs) = ('NOT_STATED', 'NO_APPLICABLE_RULE');
  } else if (hasForbid) {
    st = 'FORBIDDEN';
    rs = applicable.any((v) => v == 'FORBID_MATCHED')
        ? 'FORBID_MATCHED'
        : 'REQUIREMENT_UNMET';
  } else if (hasMissing) {
    (st, rs) = ('UNKNOWN', 'MISSING_FACT');
  } else if (hasQualified) {
    (st, rs) = ('QUALIFIED', 'QUALIFIED_MATCHED');
  } else if (hasPositive) {
    (st, rs) = ('ALLOWED', 'ALLOW_OR_REQUIREMENT_SATISFIED');
  } else if (hasCancelled) {
    (st, rs) = ('CANCELLED', 'PROHIBITION_CANCELLED_IN_SOURCE');
  } else {
    (st, rs) = ('NOT_STATED', 'ALL_APPLICABLE_RULES_SILENT');
  }
  return {
    'status': st,
    'reason': rs,
    'rule_outcomes': outs.values.toList(),
    'rejected': rejected,
    'applied_edges': sortedStrings({...appliedEdges}),
  };
}

/// A profile is modern/documentary when any record's text type is modern.
bool isModernProfile(Object? pid) =>
    (pyItem(pyItem(profiles, pid), 'record_ids')! as List<Object?>).any(
      (r) => pyIn(
        pyGet(pyItem(pyItem(rec, r), 'raw'), 'text_type'),
        modernTextTypes.toList(),
      ),
    );

/// `itertools.product(*lists)`.
List<List<Object?>> _product(List<List<Object?>> lists) {
  var out = <List<Object?>>[[]];
  for (final l in lists) {
    out = [
      for (final p in out)
        for (final x in l) [...p, x],
    ];
  }
  return out;
}

Json evaluateProfile(Object? pid, Object? facts, Object? cfg) {
  final prof = pyItem(profiles, pid);
  final flags = pyItem(cfg, 'optional_flags');
  final cert = certificate(prof, flags);
  final base = <String, Object?>{
    'profile_id': pid,
    'certificate': cert,
    'switch_key': switchKey(flags),
  };
  if (isModernProfile(pid) &&
      !truthy(pyItem(flags, 'include_modern_and_documentary_profiles'))) {
    return result('NOT_STATED', 'PROFILE_EXCLUDED_BY_FLAG', extra: base);
  }
  if (cert == 'NO_GATING_CONDITION' || cert == 'NO_RESOLVING_EVIDENCE') {
    return result('NOT_STATED', 'PROFILE_HAS_NO_GATING_CONDITION', extra: base);
  }
  if (cert == 'NO_DECIDING_EVIDENCE_PAIR_SUPPORT_UNRESOLVED') {
    // unresolved pair support never decides
    return result('NOT_STATED', 'PROFILE_EVIDENCE_PAIR_SUPPORT_UNRESOLVED',
        extra: base);
  }
  if (cert == 'NO_DECIDING_EVIDENCE_ADJACENT_VERSE_TAGS_OFF') {
    // include_adjacent_verse_tags=false and only adjacent-verse evidence
    // remained
    return result('NOT_STATED', 'PROFILE_EVIDENCE_ADJACENT_VERSE_SWITCHED_OFF',
        extra: base);
  }
  final vd = variantDimensions(prof, cfg);
  var dims = vd[0]! as List<Object?>;
  final selDisabled = vd[1]! as Set<Object?>;
  final dual = [
    for (final r in gatingIds(prof, flags))
      if (recRoleState(r, flags)[1] == 'EXECUTABLE' && isDual(r)) r,
  ];
  if (dual.isNotEmpty) {
    // one reading for every record of the profile (note 21)
    dims = [
      ...dims,
      _dim('DAY_COUNT_ORIGIN', 'ORIGIN', null, List<Object?>.of(readings)),
    ];
  }
  var n = 1;
  for (final d in dims) {
    n *= ((d! as PyTuple)[3]! as List<Object?>).length;
  }
  if (n > maxVariantCombinations) {
    return result('INVALID_INPUT', 'VARIANT_COMBINATION_LIMIT',
        valid: false, extra: base);
  }
  final combos = <(Json, Json)>[];
  final ds = [for (final d in dims) d! as PyTuple];
  for (final choice in _product([for (final d in ds) d[3]! as List<Object?>])) {
    final disabled = <Object?>{...selDisabled};
    final alts = <Object?, Object?>{};
    final label = <String, Object?>{};
    Object? reading;
    for (var i = 0; i < ds.length; i++) {
      final d = ds[i];
      final opt = choice[i];
      final gid = d[0]! as String;
      final kind = d[1];
      final rel = d[2];
      label[gid] = opt;
      if (kind == 'ALT') {
        alts[((rel! as Map)[opt]! as Set<Object?>).first] = opt;
      } else if (kind == 'COND') {
        // resolved below
      } else if (kind == 'ORIGIN') {
        reading = opt;
      } else {
        final relm = rel! as Map<String, Set<Object?>>;
        final keep = relm[opt]!;
        for (final v in relm.values) {
          disabled.addAll(v.where((x) => !keep.contains(x)));
        }
      }
    }
    // conditional-scope readings resolved after every other label is fixed
    for (var i = 0; i < ds.length; i++) {
      final d = ds[i];
      final opt = choice[i];
      if (d[1] == 'COND') {
        final dep = label[pyItem(d[2], 'depends_on_group')];
        if (dep == null ||
            !pyIn(dep, pyItem(pyItem(d[2], 'applies_when'), opt))) {
          disabled.add(pyItem(d[2], 'record'));
        }
      }
    }
    combos.add((
      label,
      evaluateCombination(prof, facts, cfg, disabled, alts, null, reading),
    ));
  }
  final statuses = sortedStrings({for (final c in combos) c.$2['status']});
  final first = combos[0].$2;
  final detail = <String, Object?>{
    ...base,
    'variant_outcomes': combos.length > 1
        ? [
            for (final (lab, c) in combos)
              {
                'selection': lab,
                'status': c['status'],
                'reason': c['reason'],
                'rejected': c['rejected'],
                'applied_edges': c['applied_edges'],
              },
          ]
        : <Object?>[],
    'rule_outcomes': combos.length == 1 ? first['rule_outcomes'] : null,
    'unevaluated_gating_record_ids': [
      for (final r in gatingIds(prof, flags))
        if (recRoleState(r, flags)[1] != 'EXECUTABLE') r,
    ],
    'disabled_by_selection': sortedStrings(selDisabled),
  };
  final certified = cert == 'COMPLETE';
  final allForbidden = statuses.length == 1 && statuses[0] == 'FORBIDDEN';
  if (!certified) {
    if (allForbidden) {
      return result(
        'FORBIDDEN',
        'FORBIDDEN_BY_EXECUTABLE_RULE_IN_UNCERTIFIED_PROFILE',
        rejected: first['rejected']! as List<Object?>,
        extra: detail,
      );
    }
    return result('UNKNOWN', 'PROFILE_NOT_CERTIFIED',
        value: statuses, extra: detail);
  }
  if (dual.isNotEmpty) {
    final byR = {
      for (final r in readings)
        r: sortedStrings({
          for (final (lab, c) in combos)
            if (lab['DAY_COUNT_ORIGIN'] == r) c['status'],
        }),
    };
    if (!pyEq(byR['A'], byR['B'])) {
      // certified profile; the readings disagree -> VARIANT with both
      // outcomes, no default (note 26)
      Json one(String r) {
        final cs = [
          for (final (lab, c) in combos)
            if (lab['DAY_COUNT_ORIGIN'] == r) c,
        ];
        final st = byR[r]!;
        final reasonsR = {for (final c in cs) c['reason']};
        return {
          'status': st.length == 1 ? st[0] : 'VARIANT',
          'reason': st.length == 1
              ? (reasonsR.length == 1
                  ? sortedStrings(reasonsR)[0]
                  : cs[0]['reason'])
              : 'VARIANT_OUTCOMES_DIFFER',
          'statuses': st,
        };
      }

      return result(
        'VARIANT',
        'COUNTING_ORIGIN_NOT_STATED',
        value: statuses,
        extra: {
          'variant_label': originLabel,
          'origin_outcomes': {for (final r in readings) r: one(r)},
          'default_reading': null,
          'dual_reading_record_ids': dual,
          ...detail,
        },
      );
    }
  }
  if (statuses.length > 1) {
    return result('VARIANT', 'VARIANT_OUTCOMES_DIFFER',
        value: statuses, extra: detail);
  }
  final reasons = sortedStrings({for (final c in combos) c.$2['reason']});
  return result(
    first['status']! as String,
    reasons.length == 1 ? reasons[0] : first['reason']! as String,
    rejected: first['rejected']! as List<Object?>,
    extra: detail,
  );
}

Json evaluateActivity(Object? activity, Object? facts, [Object? cfg]) {
  final c = cfg ?? config;
  if (!pyIn(activity, activities)) {
    return result('INVALID_INPUT', 'UNKNOWN_ACTIVITY', valid: false);
  }
  final ce = validateConfig(c);
  if (ce.isNotEmpty) {
    return result('INVALID_INPUT', 'INVALID_CONFIG',
        valid: false, extra: {'errors': ce});
  }
  final fe = validateFacts(facts);
  if (fe.isNotEmpty) {
    return result('INVALID_INPUT', 'INVALID_FACTS',
        valid: false, extra: {'errors': fe});
  }
  final pids = selectProfiles(activity, c);
  final prs = [for (final p in pids) evaluateProfile(p, facts, c)];
  final voters = [
    for (final r in prs)
      if ((r['certificate'] == 'COMPLETE' &&
              r['reason'] != 'PROFILE_EXCLUDED_BY_FLAG') ||
          r['reason'] == 'FORBIDDEN_BY_EXECUTABLE_RULE_IN_UNCERTIFIED_PROFILE')
        r,
  ];
  final hasGatingText = pids.any((p) => gatingIds(
        pyItem(profiles, p),
        pyItem(c, 'optional_flags'),
      ).isNotEmpty);
  final statuses = sortedStrings(
      {for (final r in voters) r['status']}..remove('NOT_STATED'));
  final rejected = <Object?>[
    for (final r in voters)
      for (final x in r['rejected_candidates']! as List<Object?>)
        {...x! as Json, 'profile_id': r['profile_id']},
  ];
  final common = <String, Object?>{
    'profiles': prs,
    'voting_profile_ids': [for (final r in voters) r['profile_id']],
    'activity_id': activity,
    'counting_origin_variant_profile_ids': [
      for (final r in voters)
        if (r['reason'] == 'COUNTING_ORIGIN_NOT_STATED') r['profile_id'],
    ],
  };
  if (!hasGatingText) {
    return result('NOT_STATED', 'ACTIVITY_NO_GATING_TEXT', extra: common);
  }
  if (voters.isEmpty) {
    return result('UNKNOWN', 'ACTIVITY_NO_CERTIFIED_PROFILE', extra: common);
  }
  if (statuses.isEmpty) {
    return result('NOT_STATED', 'ACTIVITY_VOTING_PROFILES_SILENT',
        extra: common);
  }
  if (statuses.contains('UNKNOWN')) {
    return result(
      'UNKNOWN',
      'ACTIVITY_MISSING_FACT_IN_VOTING_PROFILE',
      value: statuses,
      rejected: rejected,
      extra: common,
    );
  }
  if (statuses.length > 1) {
    return result(
      'VARIANT',
      'ACTIVITY_PROFILES_DISAGREE',
      value: statuses,
      rejected: rejected,
      extra: common,
    );
  }
  return result(
    statuses[0],
    'ACTIVITY_VOTING_PROFILES_AGREE',
    value: statuses,
    rejected: rejected,
    extra: common,
  );
}

// ------------------------------------------------------- candidate comparison
const Map<String, int> rank = {
  'ALLOWED': 0,
  'QUALIFIED': 1,
  'CANCELLED': 2,
  'NOT_STATED': 3,
  'VARIANT': 4,
  'UNKNOWN': 5,
  'FORBIDDEN': 6,
  'INVALID_INPUT': 7,
};
const Set<String> eligible = {'ALLOWED', 'QUALIFIED', 'CANCELLED'};

Json compareCandidates(Object? activity, Object? candidates, [Object? cfg]) {
  if (candidates is! List || candidates.isEmpty) {
    return result('NONE', 'NO_CANDIDATES');
  }
  final evs = [
    for (var i = 0; i < candidates.length; i++)
      (i, evaluateActivity(activity, candidates[i], cfg)),
  ];
  final rejected = <Object?>[
    for (final (i, r) in evs)
      if (!eligible.contains(r['status']))
        {'candidate_index': i, 'status': r['status'], 'reason': r['reason']},
  ];
  final ok = [
    for (final (i, r) in evs)
      if (eligible.contains(r['status'])) (rank[r['status']]!, i),
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
  if (ok.isEmpty) {
    return result('NONE', 'NO_ELIGIBLE_CANDIDATE', rejected: rejected);
  }
  final best = ok[0];
  final ties = [
    for (final (rk, i) in ok)
      if (rk == best.$1) i,
  ];
  return result(
    'SELECTED',
    'BEST_ELIGIBLE_CANDIDATE',
    value: best.$2,
    rejected: rejected,
    extra: {
      'tied_candidate_indices': ties,
      'candidate_status': evs[best.$2].$2['status'],
    },
  );
}

// ------------------------------------------- factor / record / subtype queries
Json factorStatus(Object? activity, Object? factor) {
  if (!pyIn(activity, activities)) {
    return result('INVALID_INPUT', 'UNKNOWN_ACTIVITY', valid: false);
  }
  final row = pyGet(pyItem(pyItem(coverage, 'activities'), activity), factor);
  if (row == null) {
    return result('UNKNOWN', 'UNREGISTERED_FACTOR');
  }
  final st = pyItem(row, 'status');
  final reason = pyItem(const {
    'STATED': 'FACTOR_STATED_IN_SOURCE',
    'NOT_STATED_IN_TEXTS': 'FACTOR_SILENT_IN_TEXTS',
    'modern_factor_out_of_scope': 'MODERN_FACTOR_NOT_TEXT_TIED',
    'TEXT_TIED_RETAINED': 'MODERN_FACTOR_TEXT_TIED_RETAIN',
  }, st);
  return result(st! as String, reason! as String,
      value: pyGet(row, 'record_ids'));
}

Json recordStatus(Object? rid) {
  final r = pyGet(rec, rid);
  if (r == null) {
    return result('INVALID_INPUT', 'UNKNOWN_RECORD', valid: false);
  }
  final ledger = pyItem(r, 'ledger');
  if (ledger == 'PROVENANCE_SPEC_EXCLUDED' ||
      ledger == 'PROVENANCE_SOURCE_BUNDLE_AND_SPEC_EXCLUDED') {
    return result('NOT_ACTIVE', 'EXCLUDED_BY_RULE_SPECIFICATION');
  }
  if (ledger == 'PROVENANCE_SOURCE_BUNDLE') {
    return result('NOT_ACTIVE', 'SOURCE_BUNDLE_PROVENANCE');
  }
  final es = pyItem(r, 'execution_state');
  final bc = pyGet(r, 'blocker_code');
  return result(
    'RECORD_STATUS',
    '${pyItem(r, 'role')}${truthy(es) ? '/$es' : ''}${truthy(bc) ? '/$bc' : ''}',
    value: pyItem(r, 'profile_id'),
  );
}

/// Griha pravesh subtypes -> activity file and naming-variant group
/// (validate.py).
const Map<String, (String, String?)> grihaSubtypes = {
  'apurva': ('griha_pravesh_new', null),
  'sapurva': ('griha_pravesh_after_travel', null),
  'dvandva': ('griha_pravesh_old', 'P7-C01'),
  'jirna': ('griha_pravesh_old', 'P7-C01'),
};

Json resolveGrihaSubtype(Object? term) {
  if (!grihaSubtypes.containsKey(term)) {
    return result('INVALID_INPUT', 'UNKNOWN_SUBTYPE', valid: false);
  }
  final (act, g) = grihaSubtypes[term]!;
  return result(
    'RESOLVED',
    g == null
        ? 'SUBTYPE_ACTIVITY_FILE'
        : 'SUBTYPE_SHARES_ACTIVITY_FILE_NAMING_VARIANT',
    value: act,
    extra: {'naming_variant_group': g},
  );
}
