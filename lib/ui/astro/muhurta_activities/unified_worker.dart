/// Engine-isolate task of the Activities tab: the unified per-activity
/// classifier (one merged rule set per activity, see
/// docs/Muhurta_Activity_Unified_Classifier.md) scanned over the next days
/// for exact windows (start / end found by bisection on the ephemeris).
///
/// The classifier JSON is decoded once per engine isolate: the UI sends the
/// asset text with the first task (and again only after an isolate restart,
/// see [unifiedNotLoaded]).
library;

import 'dart:convert';
import 'dart:math' as math;

import '../../../astrology/astronomy/jme_compat.dart';
import '../../../astrology/astronomy/sun_times.dart'
    show localMidnightJd, pyDateAddDays;
import '../../../astrology/panchanga/muhurta/activity_rules/unified/classifier.dart';
import '../../../astrology/panchanga/muhurta/activity_rules/unified/rule_classifier.dart'
    show RuleCfg, UnifiedRules;
import '../../../astrology/panchanga/muhurta/activity_rules/unified/sky.dart';
import '../../../astrology/panchanga/muhurta/activity_rules/unified/windows.dart';
import '../../../astrology/panchanga/muhurta/activity_rules/unified/pandit_scan.dart'
    show panditScan;
import '../../../astrology/panchanga/muhurta/activity_rules/unified/panditji.dart'
    show PanditjiBuckets, panditjiCfg;
import '../../../astrology/panchanga/muhurta/activity_rules/unified/rule_windows.dart'
    show RuleScanner, RuleWindow, bestUpcomingRule;

/// Error text of a task sent without the classifier to an isolate that has
/// none.
const unifiedNotLoaded = 'MUHURTA_UNIFIED_NOT_LOADED';

/// One scan: every activity over [days] local dates from [startDate].
class UnifiedJob {
  const UnifiedJob({
    required this.kernel,
    required this.classifier,
    required this.startDate,
    required this.days,
    required this.nowJd,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.masaSystem,
    required this.inputs,
    this.details = const {},
    this.includeExtended = true,
    this.variants = const {},
    this.activities,
    this.except,
  });

  final String kernel;

  /// Only these activities (null: all). Slices of one scan reuse the sky and
  /// the scanners already built in the isolate, so the pieces cost no more
  /// than the whole and each piece is as exact as the whole.
  final List<String>? activities;

  /// Every activity but these (the rest of a sliced scan).
  final List<String>? except;

  /// unified_classifier.json text, or null when the isolate has it.
  final String? classifier;

  /// Local civil date at the place (`YYYY-MM-DD`).
  final String startDate;
  final int days;

  /// The instant whose verdict is reported as "now" (Julian day, UT).
  final double nowJd;
  final double latitude;
  final double longitude;
  final String timezone;
  final String masaSystem;

  /// The user's entries per activity (spec field ids), read for the
  /// personal facts: pregnancy month / first, child's birth date, journey
  /// dates and direction.
  final Map<String, Map<String, Object?>> inputs;

  /// "Your details": caller facts of the supplement classifier (field id ->
  /// value; event dates as `events.<name>` -> `YYYY-MM-DD`). Missing facts
  /// leave a clause as a condition ("doable if your details fit").
  final Map<String, Object?> details;

  /// Read the extended-list texts too (on by default since RULES).
  final bool includeExtended;

  /// The reading followed where texts differ (variant group -> option);
  /// a group left out keeps every reading ("depends on the text").
  final Map<String, String> variants;
}

UnifiedData? _data;

/// The last skies (timelines of one place and date range), so a new
/// instant on the same dates only re-runs the classifier.
final Map<String, Sky> _skies = {};
final Map<String, RuleScanner> _scanners = {};

UnifiedData _ensure(String? text) {
  final d = _data;
  if (d != null) {
    return d;
  }
  if (text == null) {
    throw StateError(unifiedNotLoaded);
  }
  return _data = UnifiedData(text);
}

Ymd? _ymd(Object? v) {
  if (v is! String) {
    return null;
  }
  final p = v.split('-');
  if (p.length != 3) {
    return null;
  }
  final y = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  final d = int.tryParse(p[2]);
  return y == null || m == null || d == null ? null : (y, m, d);
}

/// The personal facts of one activity's entries.
Personal personalOf(Map<String, Object?>? i) {
  if (i == null || i.isEmpty) {
    return const Personal();
  }
  final pm = i['pregnancy.month_ordinal'];
  final first = i['pregnancy.is_first'];
  final dir = i['travel.direction'];
  return Personal(
    pregnancyMonth: pm is int ? pm : (pm is num ? pm.toInt() : null),
    pregnancyFirst: first is bool ? first : null,
    direction: dir is String && dir.isNotEmpty ? dir : null,
    birthDate: _ymd(i['birth.civil_date']),
    departureDate: _ymd(i['travel.previous_departure_civil_date']),
    returnDate: _ymd(i['travel.return_entry_civil_date']),
  );
}

String _personalKey(Personal p) => [
      p.pregnancyMonth,
      p.pregnancyFirst,
      p.direction,
      p.birthDate,
      p.departureDate,
      p.returnDate,
    ].join('|');

Map<String, Object?> _verdictJson(Json v) => {
      'status': v['status'],
      'grade': v['grade'],
      'conditions': v['conditions'],
      'true': v['true'],
      'vetoes': v['vetoes'],
      'supports': v['supports'],
      'unlisted': v['unlisted'],
      'contested': v['contested'],
      'fail_factors': v['fail_factors'],
      'dissent_ids': v['dissent_ids'],
      'agree': v['agree'],
      'dissent': v['dissent'],
      'rite': v['rite'],
      'reading': v['reading'],
    };

Map<String, Object?> _windowJson(Sky sky, Window w) => {
      'start': w.start,
      'end': w.end,
      'start_local': fmtLocal(sky, w.start),
      'end_local': fmtLocal(sky, w.end),
      'grade': w.grade,
      'conditions': w.conditions,
      'true': w.trueIds,
      'contested': w.contested,
      'rite': w.rite,
      'reading': w.reading,
      'support': [w.score.$1, w.score.$2],
    };

/// Scans every activity: the verdict at [UnifiedJob.nowJd], all doable
/// windows (any rite / day-count reading) and the best five, and for the
/// not-doable time the share of each failing factor (why there is no
/// window).
Map<String, Object?> scanUnified(UnifiedJob job) {
  configureJmeCompat(kernelPath: job.kernel);
  final data = _ensure(job.classifier);
  final watch = Stopwatch()..start();
  return withEngineSession(() {
    final skyKey = [
      job.startDate,
      job.days,
      job.latitude,
      job.longitude,
      job.timezone,
    ].join('|');
    final sky = _skies[skyKey] ??
        Sky(
          latitude: job.latitude,
          longitude: job.longitude,
          timezone: job.timezone,
          startDate: _ymd(job.startDate)!,
          days: job.days,
          month: defaultMonthFn(),
        );
    _skies.remove(skyKey);
    _skies[skyKey] = sky;
    while (_skies.length > 2) {
      _skies.remove(_skies.keys.first);
    }
    final skyMs = watch.elapsedMilliseconds;
    final scanners = <String, Scanner>{};
    final nowJd = math.min(math.max(job.nowJd, sky.startJd), sky.endJd - 1e-9);
    final out = <String, Object?>{};
    for (final act in data.activities) {
      final p = personalOf(job.inputs[act]);
      final sc = scanners.putIfAbsent(
        _personalKey(p),
        () => Scanner(data, sky, masaSystem: job.masaSystem, personal: p),
      );
      final all = sc.activity(act);
      final ok = [
        for (final w in all)
          if (w.status == 'doable') w
      ];
      final best = bestUpcoming(ok);
      final blocked = <String, double>{};
      var blockedTotal = 0.0;
      for (final w in all) {
        if (w.status == 'doable') {
          continue;
        }
        final d = w.end - w.start;
        blockedTotal += d;
        for (final f in [...w.failFactors, ...w.contested]) {
          blocked[f] = (blocked[f] ?? 0) + d;
        }
      }
      out[act] = {
        'now': _verdictJson(sc.at(act, nowJd)),
        'windows': [for (final w in ok) _windowJson(sky, w)],
        'best': [for (final w in best) ok.indexOf(w)],
        'blocked': {
          for (final e in blocked.entries)
            e.key: blockedTotal > 0 ? e.value / blockedTotal : 0.0,
        },
        'rites': data.rites(act).length,
      };
    }
    return {
      'start_date': job.startDate,
      'days': job.days,
      'start_jd': sky.startJd,
      'end_jd': sky.endJd,
      'now_jd': nowJd,
      // Local midnights at the place: day i is [day_jds[i], day_jds[i+1]).
      'day_jds': [
        for (var i = 0; i <= job.days; i++)
          localMidnightJd(pyDateAddDays(sky.startDate, i), sky.tz),
      ],
      'version': data.doc['version'],
      'activities': out,
      'sky_ms': skyMs,
      'ms': watch.elapsedMilliseconds,
    };
  });
}

// ------------------------------------------------------------------ supplement
UnifiedRules? _rulesData;

UnifiedRules _ensureRules(String? text) {
  final d = _rulesData;
  if (d != null) {
    return d;
  }
  if (text == null) {
    throw StateError(unifiedNotLoaded);
  }
  return _rulesData = UnifiedRules(text);
}

/// The supplement caller facts of one activity: "your details" plus the older
/// per-activity entries (pregnancy month / first, birth date, journey dates
/// and direction) where the details do not give them.
Map<String, Object?> ctxOf(
    Map<String, Object?> details, Map<String, Object?>? entries) {
  final ctx = <String, Object?>{};
  final events = <String, Ymd>{};
  for (final e in details.entries) {
    if (e.value == null) {
      continue;
    }
    if (e.key.startsWith('events.')) {
      final d = _ymd(e.value);
      if (d != null) {
        events[e.key.substring(7)] = d;
      }
    } else {
      ctx[e.key] = e.value;
    }
  }
  final p = personalOf(entries);
  if (p.pregnancyMonth != null) {
    ctx.putIfAbsent('pm', () => p.pregnancyMonth);
  }
  if (p.pregnancyFirst != null) {
    ctx.putIfAbsent('first', () => p.pregnancyFirst);
  }
  if (p.direction != null) {
    ctx.putIfAbsent('dir', () => p.direction);
  }
  for (final (k, v) in [
    ('birth', p.birthDate),
    ('departure', p.departureDate),
    ('return', p.returnDate),
  ]) {
    if (v != null) {
      events.putIfAbsent(k, () => v);
    }
  }
  if (events.isNotEmpty) {
    ctx['events'] = events;
  }
  return ctx;
}

String _ctxKey(Map<String, Object?> ctx) {
  final keys = ctx.keys.toList()..sort();
  return [
    for (final k in keys)
      if (k == 'events')
        'events=${((ctx[k]! as Map<String, Ymd>).entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}:${e.value}').join(',')}'
      else
        '$k=${ctx[k]}',
  ].join('|');
}

Map<String, Object?> _verdict8Json(Map<String, Object?> v) => {
      for (final k in const [
        'status',
        'grade',
        'conditions',
        'notes',
        'variant_statuses',
        'deciding_dimensions',
        'true',
        'vetoes',
        'supports',
        'default_support',
        'unlisted',
        'contested',
        'fail_factors',
        'exempt',
        'suspended',
        'agree',
        'dissent',
        'rite',
      ])
        k: v[k],
    };

Map<String, Object?> _window8Json(Sky sky, RuleWindow w) => {
      'start': w.start,
      'end': w.end,
      'start_local': fmtLocal(sky, w.start),
      'end_local': fmtLocal(sky, w.end),
      'status': w.status,
      'grade': w.grade,
      'conditions': w.conditions,
      'notes': w.notes,
      'variant_statuses': w.variantStatuses,
      'deciding_dimensions': w.decidingDimensions,
      'true': w.trueIds,
      'contested': w.contested,
      'supports': w.supports,
      'exempt': w.exempt,
      'suspended': w.suspended,
      'rite': w.rite,
      'reading': null,
      'support': [w.score.$1, w.score.$2],
    };

/// A window the screens list: doable, or depending on the text followed
/// with "doable" among its outcomes.
bool listedWindow(RuleWindow w) =>
    w.status == 'doable' ||
    (w.status == 'variant' && w.variantStatuses.contains('doable'));

/// [scanUnified] with the supplement classifier (RULES-1.0.0): UC-1.0.0 plus
/// the core-29 texts, extended list switchable, caller facts from
/// [UnifiedJob.details].
Map<String, Object?> scanUnifiedRules(UnifiedJob job) {
  configureJmeCompat(kernelPath: job.kernel);
  final data = _ensureRules(job.classifier);
  final watch = Stopwatch()..start();
  return withEngineSession(() {
    final skyKey = [
      job.startDate,
      job.days,
      job.latitude,
      job.longitude,
      job.timezone,
    ].join('|');
    final sky = _skies[skyKey] ??
        Sky(
          latitude: job.latitude,
          longitude: job.longitude,
          timezone: job.timezone,
          startDate: _ymd(job.startDate)!,
          days: job.days,
          month: defaultMonthFn(),
        );
    _skies.remove(skyKey);
    _skies[skyKey] = sky;
    while (_skies.length > 2) {
      _skies.remove(_skies.keys.first);
    }
    final skyMs = watch.elapsedMilliseconds;
    final cfg = RuleCfg(
        includeExtended: job.includeExtended, variantSelection: job.variants);
    final scanners = _scanners;
    final scannerBase = '$skyKey|${job.masaSystem}|${job.includeExtended}|'
        '${jsonEncode(job.variants)}';
    final nowJd = math.min(math.max(job.nowJd, sky.startJd), sky.endJd - 1e-9);
    final out = <String, Object?>{};
    final wanted = job.activities;
    for (final act in data.activities) {
      if (wanted != null && !wanted.contains(act)) {
        continue;
      }
      if (job.except != null && job.except!.contains(act)) {
        continue;
      }
      final ctx = ctxOf(job.details, job.inputs[act]);
      final sKey = '$scannerBase|${_ctxKey(ctx)}';
      final sc = scanners.putIfAbsent(
        sKey,
        () => RuleScanner(data, sky,
            masaSystem: job.masaSystem, ctx: ctx, cfg: cfg),
      );
      while (scanners.length > 12) {
        scanners.remove(scanners.keys.first);
      }
      final all = sc.activity(act);
      final ok = [
        for (final w in all)
          if (listedWindow(w)) w,
      ];
      final best = bestUpcomingRule(ok);
      final blocked = <String, double>{};
      var blockedTotal = 0.0;
      for (final w in all) {
        if (w.status == 'doable') {
          continue;
        }
        final d = w.end - w.start;
        blockedTotal += d;
        for (final f in [...w.failFactors, ...w.contested]) {
          blocked[f] = (blocked[f] ?? 0) + d;
        }
      }
      out[act] = {
        'now': _verdict8Json(sc.at(act, nowJd)),
        'windows': [for (final w in ok) _window8Json(sky, w)],
        'best': [for (final w in best) ok.indexOf(w)],
        'blocked': {
          for (final e in blocked.entries)
            e.key: blockedTotal > 0 ? e.value / blockedTotal : 0.0,
        },
        'rites': data.rites(act).length,
      };
    }
    return {
      'start_date': job.startDate,
      'days': job.days,
      'start_jd': sky.startJd,
      'end_jd': sky.endJd,
      'now_jd': nowJd,
      'day_jds': [
        for (var i = 0; i <= job.days; i++)
          localMidnightJd(pyDateAddDays(sky.startDate, i), sky.tz),
      ],
      'version': data.version,
      'extended': job.includeExtended,
      'activities': out,
      'order': data.activities.toList(),
      'sky_ms': skyMs,
      'ms': watch.elapsedMilliseconds,
    };
  });
}

/// One activity, up to 12 months, with [panditjiCfg] and Whose-event? people.
class PanditJob {
  const PanditJob({
    required this.kernel,
    required this.classifier,
    required this.buckets,
    required this.activity,
    required this.nowJd,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.masaSystem,
    this.people = const {},
    this.genuine = const {},
    this.almanacOn = true,
    this.months = 12,
    this.limit = 3,
    this.includeExtended = true,
    this.variants = const {},
  });

  final String kernel;
  final String? classifier;
  final String? buckets;
  final String activity;
  final double nowJd;
  final double latitude;
  final double longitude;
  final String timezone;
  final String masaSystem;
  final Map<String, Map<String, Object?>> people;
  final Map<String, Object?> genuine;
  final bool almanacOn;
  final int months;
  final int limit;
  final bool includeExtended;
  final Map<String, String> variants;
}

PanditjiBuckets? _buckets;

PanditjiBuckets _ensureBuckets(String? text) {
  final b = _buckets;
  if (b != null) return b;
  if (text == null) {
    throw StateError(unifiedNotLoaded);
  }
  return _buckets = PanditjiBuckets(jsonDecode(text) as Json);
}

/// Isolate entry: panditji verdict, next three IST windows, and Why.
Map<String, Object?> scanPanditji(PanditJob job) {
  configureJmeCompat(kernelPath: job.kernel);
  final data = _ensureRules(job.classifier);
  final buckets = _ensureBuckets(job.buckets);
  return withEngineSession(() {
    final cfg = panditjiCfg(
      data,
      includeExtended: job.includeExtended,
      variantSelection: job.variants.isEmpty ? null : job.variants,
    );
    final r = panditScan(
      data,
      buckets,
      {
        'latitude': job.latitude,
        'longitude': job.longitude,
        'timezone': job.timezone,
      },
      job.activity,
      nowJd: job.nowJd,
      people: {
        for (final e in job.people.entries)
          e.key: Map<String, Object?>.of(e.value),
      },
      genuine: job.genuine,
      almanacOn: job.almanacOn,
      months: job.months,
      limit: job.limit,
      masaSystem: job.masaSystem,
      cfg: cfg,
    );
    // Plain data only (a record becomes a list, as JSON has it), so the
    // answer can be kept on disk and read back unchanged.
    return _plainData(r)! as Map<String, Object?>;
  });
}

Object? _plainData(Object? v) {
  if (v is Map) {
    return {for (final e in v.entries) '${e.key}': _plainData(e.value)};
  }
  if (v is List) {
    return [for (final x in v) _plainData(x)];
  }
  if (v is Set) {
    return [for (final x in v) _plainData(x)];
  }
  if (v is (Object?, Object?)) {
    return [_plainData(v.$1), _plainData(v.$2)];
  }
  if (v is (Object?, Object?, Object?)) {
    return [_plainData(v.$1), _plainData(v.$2), _plainData(v.$3)];
  }
  return v;
}
