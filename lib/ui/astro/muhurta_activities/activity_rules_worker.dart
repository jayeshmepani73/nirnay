/// Engine-isolate tasks of the Activities tab: the muhurta activity-rule
/// engine (spec RULESPEC-1.0.2) on the panchang facts of one instant.
///
/// The spec JSON is decoded once per engine isolate: the UI sends the asset
/// texts with the first task (and again only when the isolate restarted, see
/// [specNotLoaded]). Each text is checked against MANIFEST.json before use.
library;

import 'dart:convert';

import '../../../astrology/astronomy/jme_compat.dart';
import '../../../astrology/core/py_tz.dart';
import '../../../astrology/panchanga/muhurta/activity_rules/activity_rules.dart';
import '../../../astrology/panchanga/muhurta/activity_rules/panchang_facts.dart';

/// Error text of a task sent without the spec to an isolate that has none.
const specNotLoaded = 'MUHURTA_RULE_DATA_NOT_LOADED';

/// The vendored spec texts (file name -> text) and MANIFEST.json.
class SpecBundle {
  const SpecBundle(this.texts, this.manifest);
  final Map<String, String> texts;
  final String manifest;
}

/// The user's rule options: the spec's optional flags, tradition
/// selections and evaluation mode (unset entries keep config.json).
class RuleOptions {
  const RuleOptions({
    this.switches = const {},
    this.tradition = const {},
    this.evaluationMode,
  });

  factory RuleOptions.fromJson(Map<String, Object?> j) => RuleOptions(
        switches: {
          for (final e in ((j['switches'] as Map?) ?? const {}).entries)
            '${e.key}': e.value == true,
        },
        tradition: {
          for (final e in ((j['tradition'] as Map?) ?? const {}).entries)
            '${e.key}': '${e.value}',
        },
        evaluationMode: j['evaluation_mode'] as String?,
      );

  final Map<String, bool> switches;
  final Map<String, String> tradition;
  final String? evaluationMode;

  Map<String, Object?> toJson() => {
        'switches': switches,
        'tradition': tradition,
        'evaluation_mode': evaluationMode,
      };

  Json config() => buildConfig(
        switches: switches,
        traditionSelection: tradition,
        evaluationMode: evaluationMode,
      );
}

/// One instant at one place, all (or some) activities.
class DayJob {
  const DayJob({
    required this.kernel,
    required this.spec,
    required this.utcIso,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.masaSystem,
    required this.inputs,
    required this.options,
    this.activities,
  });

  final String kernel;
  final SpecBundle? spec;

  /// The candidate instant (UTC, whole minute).
  final String utcIso;
  final double latitude;
  final double longitude;
  final String timezone;

  /// The app's month setting (`amanta` / `purnimanta`).
  final String masaSystem;

  /// Caller facts the user entered, per activity.
  final Map<String, Map<String, Object?>> inputs;
  final RuleOptions options;

  /// Activities to evaluate; null for all of them.
  final List<String>? activities;
}

/// Activities at the same wall-clock time on consecutive local dates.
class RangeJob {
  const RangeJob({
    required this.kernel,
    required this.spec,
    required this.dates,
    required this.hour,
    required this.minute,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.masaSystem,
    required this.activities,
    required this.inputs,
    required this.options,
  });

  final String kernel;
  final SpecBundle? spec;

  /// Local civil dates (`YYYY-MM-DD`).
  final List<String> dates;
  final int hour;
  final int minute;
  final double latitude;
  final double longitude;
  final String timezone;
  final String masaSystem;
  final List<String> activities;
  final Map<String, Map<String, Object?>> inputs;
  final RuleOptions options;
}

void _ensureSpec(SpecBundle? spec) {
  if (specLoaded) {
    return;
  }
  if (spec == null) {
    throw StateError(specNotLoaded);
  }
  final manifestJson = jsonDecode(spec.manifest) as Map<String, Object?>;
  final bad = verifyManifest(
    {for (final e in spec.texts.entries) e.key: utf8.encode(e.value)},
    manifestJson,
  );
  if (bad.isNotEmpty) {
    throw StateError(
        'Muhurta rule data does not match its manifest: ${bad.join(', ')}');
  }
  loadSpecData(spec.texts, spec.manifest);
}

final int _epoch0001 = DateTime.utc(1).microsecondsSinceEpoch;

/// The engine's birth map of [utc] at a place (local wall time there).
Map<String, Object> birthAt(
  DateTime utc,
  double latitude,
  double longitude,
  String timezone,
) {
  final local = PyTzZone(timezone)
      .fromUtcMicros(utc.toUtc().microsecondsSinceEpoch - _epoch0001);
  return {
    'year': local.year,
    'month': local.month,
    'day': local.day,
    'hour': local.hour,
    'minute': local.minute,
    'second': local.second,
    'timezone': timezone,
    'latitude': latitude,
    'longitude': longitude,
  };
}

String _two(Object v) => '$v'.padLeft(2, '0');

String civilDateOf(Map<String, Object> birth) =>
    '${'${birth['year']}'.padLeft(4, '0')}-${_two(birth['month']!)}-'
    '${_two(birth['day']!)}';

/// Caller facts of one activity: the user's entries and the candidate's
/// civil date (the selected local date).
Json callerFacts(Map<String, Object?>? inputs, String civilDate) => {
      ...?inputs,
      'candidate.civil_date': civilDate,
    };

/// Panchang facts and the verdict of every requested activity.
Map<String, Object?> evaluateDay(DayJob job) {
  configureJmeCompat(kernelPath: job.kernel);
  _ensureSpec(job.spec);
  final watch = Stopwatch()..start();
  final birth = birthAt(
      DateTime.parse(job.utcIso), job.latitude, job.longitude, job.timezone);
  final pf = _facts(birth, job.masaSystem);
  final factsMs = watch.elapsedMilliseconds;
  final civil = civilDateOf(birth);
  final cfg = job.options.config();
  final results = <String, Object?>{};
  for (final a in job.activities ?? listActivityIds()) {
    final facts = <String, Object?>{
      ...pf['facts']!,
      ...callerFacts(job.inputs[a], civil),
    };
    results[a] = evaluate(a, facts, config: cfg);
  }
  return {
    'birth': birth,
    'civil_date': civil,
    'masa_system': job.masaSystem,
    'panchang': pf,
    'results': results,
    'spec_version': specVersion,
    'facts_ms': factsMs,
    'rules_ms': watch.elapsedMilliseconds - factsMs,
  };
}

/// Activity ids in spec order (priorities first).
List<String> listActivityIds() => [
      for (final a in listActivities()) a['activity_id']! as String,
    ];

/// The verdict of each activity on each date of [RangeJob.dates]: status,
/// reason and the statuses of the counting-origin readings, with the
/// panchang facts of the date.
List<Map<String, Object?>> evaluateRange(RangeJob job) {
  configureJmeCompat(kernelPath: job.kernel);
  _ensureSpec(job.spec);
  final cfg = job.options.config();
  final out = <Map<String, Object?>>[];
  for (final d in job.dates) {
    final p = d.split('-').map(int.parse).toList();
    final birth = <String, Object>{
      'year': p[0],
      'month': p[1],
      'day': p[2],
      'hour': job.hour,
      'minute': job.minute,
      'second': 0,
      'timezone': job.timezone,
      'latitude': job.latitude,
      'longitude': job.longitude,
    };
    final pf = _facts(birth, job.masaSystem);
    final verdicts = <String, Object?>{};
    for (final a in job.activities) {
      final facts = <String, Object?>{
        ...pf['facts']!,
        ...callerFacts(job.inputs[a], d),
      };
      final res = evaluate(a, facts, config: cfg, includeEvidence: false);
      verdicts[a] = {
        'status': res['status'],
        'reason': res['reason'],
        'computed_value': res['computed_value'],
      };
    }
    out.add({'date': d, 'facts': pf['facts'], 'verdicts': verdicts});
  }
  return out;
}

String? _factsKey;
Map<String, Map<String, Object?>>? _factsValue;

/// Panchang facts of [birth], memoized for the last instant (a change of
/// entries or options re-evaluates the rules only).
Map<String, Map<String, Object?>> _facts(
    Map<String, Object> birth, String masaSystem) {
  final key = jsonEncode([birth, masaSystem]);
  final hit = _factsValue;
  if (hit != null && key == _factsKey) {
    return hit;
  }
  final v = withEngineSession(() => panchangFacts(
        birth,
        masaSystem: masaSystem,
        solarReckoning: 'sidereal',
      ));
  _factsKey = key;
  return _factsValue = v;
}

/// Static, spec-derived data the screens need (labels of variant groups,
/// stages, inputs read, the factor of each record), computed once.
Map<String, Object?> ruleCatalog(SpecBundle? bundle) {
  _ensureSpec(bundle);
  final acts = <Map<String, Object?>>[];
  for (final m in listActivities()) {
    final id = m['activity_id']! as String;
    final stages = <String>{};
    final groups = <String, Object?>{};
    final dayCount = <String>{};
    for (final pid in listProfiles(id)) {
      final p = profiles[pid]! as Map<String, Object?>;
      for (final s in (p['stages'] as List<Object?>?) ?? const []) {
        stages.add(s! as String);
      }
      for (final g in profileVariantGroups(pid)) {
        groups[(g as Map)['id']! as String] = g;
      }
    }
    final records = <String, Object?>{};
    for (final e in rec.entries) {
      final r = e.value! as Map<String, Object?>;
      if (r['activity_id'] != id) {
        continue;
      }
      final model = r['model'];
      final fieldsRead = <String>{};
      if (model is Map) {
        for (final k in const ['predicate', 'applicability']) {
          for (final f in fieldsIn(model[k])) {
            fieldsRead.add('$f');
          }
        }
        final dc = model['day_count'];
        if (dc is Map) {
          dayCount.add(dc['event_date_field']! as String);
        }
      }
      records[e.key] = {
        'factor': r['factor_normalized'],
        'fields': fieldsRead.toList()..sort(),
        'work': r['work_key'],
        'citation': (r['raw'] as Map?)?['citation'],
      };
    }
    acts.add({
      'id': id,
      'priority': m['priority'],
      'required': m['required_inputs_executable'],
      'stages': stages.toList()..sort(),
      'groups': groups,
      'day_count_fields': dayCount.toList()..sort(),
      'records': records,
    });
  }
  return {
    'spec_version': specVersion,
    'activities': acts,
    'fields': fields,
    'flags': config['optional_flags'],
    'evaluation_mode': config['evaluation_mode'],
    'switch_meaning': (spec['switches']! as Map)['meaning'],
    'day_count_origin': spec['day_count_origin'],
  };
}
