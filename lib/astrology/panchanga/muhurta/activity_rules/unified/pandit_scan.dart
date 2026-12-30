/// Panditji 12-month search: verdict, next three windows, and Why.
///
/// Port of `pandit_scan.py`. Uses the supplement scanner with [panditjiCfg],
/// AUTO sky facts per instant, and the popular almanac layer. Display
/// strings are in the place timezone (IST for Asia/Kolkata).
library;

import '../../../../astronomy/ephemeris.dart' show getTzinfo;
import '../../../../astronomy/jme_compat.dart' as jme;
import '../../../../astronomy/sun_times.dart'
    show jdUtToDatetime, localMidnightJd, pyDateAddDays;
import 'almanac.dart';
import 'auto_sky.dart' show skyAutoFacts;
import 'classifier.dart' show Json;
import 'rule_classifier.dart'
    show RuleCfg, ScanRow, UnifiedRules, unifiedVerdictExplained;
import 'panditji.dart';
import 'sky.dart';
import 'windows.dart' show fmtLocal;
import 'rule_windows.dart'
    show RuleScanner, ruleFacts, ruleGradeRank, ruleStatusRank;
import 'vivah_cancellations.dart'
    show
        applyVivahCancellations,
        cancellationCuts,
        cancellationOptions,
        cancellationsEnabled;

part 'pandit_scan_skip.dart';

const int scanMonths = 12;
const int nextWindows = 3;
const int chunkDays = 40;
const double _min = 1.0 / 1440.0;

const _dimLabelMap = {
  'tithi': 'tithi',
  'tord': 'tithi',
  'tnum': 'tithi',
  'nakshatra': 'nakshatra',
  'nak': 'nakshatra',
  'yoga': 'yoga',
  'karana': 'karana',
  'vara': 'weekday',
  'lagna': 'lagna',
  'masa': 'month',
  'season': 'season',
  'saura': 'solar month',
  'sun': 'solar month',
  'sun_sign': 'sun sign',
  'sun_nak': 'solar nakshatra',
  'adhika': 'adhika month',
  'jupiter': 'Jupiter',
  'jup': 'Jupiter',
  'guru_shuddhi': 'Jupiter purity',
  'venus': 'Venus',
  'shukra': 'Venus',
  'pratishukra': 'Venus',
  'planet_state': 'planet state',
  'panchak': 'panchak',
  'bhadra': 'bhadra',
  'time': 'time of day',
  'age': 'age',
  'event_day': 'day of the event',
  'kshaya_paksha': 'kshaya paksha',
  'condition': 'condition',
  'choghadiya': 'choghadiya',
  'rahu_kaal': 'rahu kaal',
  'yamaganda': 'yamaganda',
  'gulika': 'gulika',
  'dur_muhurta': 'dur muhurta',
  'varjyam': 'varjyam',
  'abhijit': 'abhijit',
};

String dimLabel(String name) {
  if (name.isEmpty) return 'condition';
  if (name.contains('+')) {
    return name.split('+').map(dimLabel).join(' and ');
  }
  return _dimLabelMap[name] ?? name.replaceAll('_', ' ');
}

// Personal / standing families: a disagreement here must not veto every date.
// Some families marked personal in the schema still change with the sky
// (planet state, kshaya paksha); those stay contested so window bounds
// stay exact.
const _timeVaryingPersonal = {'planet_state', 'kshaya_paksha'};
const int _lateRank = 4;
const _monthAbbr = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// 2026-12-04T12:41:21.855350+05:30 → '4 Dec 2026, 12:41'.
String shortIst(String iso) {
  if (iso.isEmpty) return '';
  final core = iso.replaceAll('T', ' ').split('+')[0].split('Z')[0];
  try {
    final parts = core.split(' ');
    final date = parts[0].split('-');
    final hm = parts[1].split(':');
    return '${int.parse(date[2])} ${_monthAbbr[int.parse(date[1]) - 1]} ${date[0]}, ${hm[0]}:${hm[1]}';
  } on Object catch (_) {
    return iso;
  }
}

String _nextTimePhrase(List<Json>? windows) {
  if (windows == null || windows.isEmpty) return '';
  final w = windows.first;
  final a = shortIst('${w['start_ist'] ?? ''}');
  final b = shortIst('${w['end_ist'] ?? ''}');
  if (a.isNotEmpty && b.isNotEmpty) {
    final aDay = a.contains(',') ? a.substring(0, a.lastIndexOf(',')) : a;
    final bDay = b.contains(',') ? b.substring(0, b.lastIndexOf(',')) : b;
    if (aDay == bDay && b.contains(',')) {
      return '$a to ${b.split(', ').last}';
    }
    return '$a to $b';
  }
  return a;
}

String _plainAge(Json? ctx) {
  ctx ??= const {};
  String ye(Object? n, String who) {
    final kind = (n! as num).toInt().isOdd ? 'an odd year' : 'an even year';
    return '$kind of the $who';
  }

  final bits = <String>[];
  final girl = ctx['girl.year_ordinal_from_birth'];
  final groom = ctx['groom.year_ordinal_from_birth'];
  final sub = ctx['subject.year_ordinal_from_birth'];
  if (girl != null) bits.add(ye(girl, 'bride'));
  if (groom != null) bits.add(ye(groom, 'groom'));
  if (bits.isEmpty && sub != null) bits.add(ye(sub, 'person'));
  return bits.join(' and ');
}

String _plainTimeOfDay(Json facts) {
  if (facts['abhijit'] == true) return 'Abhijit';
  if (facts['forenoon'] == true) return 'morning';
  if (facts['afternoon'] == true) return 'afternoon';
  if (facts['night'] == true) return 'night';
  if (facts['day'] == true) return 'daytime';
  return 'this time of day';
}

/// The current facts of a factor, in plain words. No snake_case keys.
String _plainPresent(String factor, Json? facts, Json? ctx) {
  facts ??= const {};
  ctx ??= const {};
  final bits = <String>[];
  final parts = factor.split('+')
    ..sort((a, b) {
      int rank(String p) =>
          (p == 'vara' || p == 'weekday') ? 0 : (p == 'time' ? 1 : 2);
      return rank(a).compareTo(rank(b));
    });
  for (final p in parts) {
    if (p == 'vara' || p == 'weekday') {
      final v = facts['vara'];
      if (v != null && '$v'.isNotEmpty) bits.add('$v');
    } else if (p == 'time') {
      bits.add(_plainTimeOfDay(facts));
    } else if (p == 'age') {
      final a = _plainAge(ctx);
      if (a.isNotEmpty) bits.add(a);
    } else if (p == 'jupiter' || p == 'jup') {
      if (facts['jup'] != null) bits.add('Jupiter in ${facts['jup']}');
    } else if (p == 'season') {
      if (facts['ritu'] != null) bits.add('the ${facts['ritu']} season');
    } else if (p == 'masa' || p == 'month') {
      if (facts['masa'] != null) bits.add('the month of ${facts['masa']}');
    } else if (p == 'sun' || p == 'sun_sign' || p == 'saura') {
      if (facts['sun'] != null) bits.add('the Sun in ${facts['sun']}');
    } else if (p == 'adhika') {
      bits.add(facts['adhika'] == true ? 'an adhika month' : 'this month');
    } else if (p == 'nakshatra' || p == 'nak') {
      if (facts['nak'] != null) bits.add('nakshatra ${facts['nak']}');
    } else if (p == 'tithi' || p == 'tnum' || p == 'tord') {
      if (facts['tnum'] != null) bits.add('tithi ${facts['tnum']}');
    } else if (p == 'karana') {
      if (facts['karana'] != null) bits.add('karana ${facts['karana']}');
    } else if (p == 'lagna') {
      if (facts['lagna'] != null) bits.add('lagna ${facts['lagna']}');
    } else if (p == 'yoga') {
      if (facts['yoga'] != null) bits.add('yoga ${facts['yoga']}');
    }
  }
  return bits.join(' ');
}

int _bestRank(Iterable<String> works) {
  final ranks = [
    for (final w in works)
      if (w.isNotEmpty) workRank(w)
  ];
  return ranks.isEmpty ? 99 : ranks.reduce((a, b) => a < b ? a : b);
}

bool _isPersonalFactor(UnifiedRules data, String fac) =>
    fac.split('+').where((p) => p.isNotEmpty).every((p) =>
        data.personalFamilies.contains(p) && !_timeVaryingPersonal.contains(p));

final _allowWorksCache = <String, Set<String>>{};

/// Works that give an allow/prescribe rule on this factor (even if not live).
Set<String> _allowWorksOnFactor(UnifiedRules data, String act, String rite,
    String factor, bool ext, bool supp) {
  final ck = '$act|$rite|$factor|$ext|$supp';
  final hit = _allowWorksCache[ck];
  if (hit != null) return hit;
  final p = data.plan(act, rite, ext: ext, supp: supp);
  final parts = factor.split('+').toSet();
  final works = <String>{};
  for (final c in p.allc) {
    if (!const {'A', 'R', 'F'}.contains(c.effect)) continue;
    if (c.key.toSet().intersection(parts).isEmpty) continue;
    if (const {'A', 'R', 'S', 'D'}.contains(c.effect)) {
      final w = c.voter.isNotEmpty ? c.voter : c.work;
      if (w.isNotEmpty) works.add(w);
    }
  }
  _allowWorksCache[ck] = works;
  return works;
}

List<String> _unique(List<String> xs) {
  final seen = <String>{};
  final out = <String>[];
  for (final x in xs) {
    if (seen.add(x)) out.add(x);
  }
  return out;
}

List<String> _loseIds(ScanRow? row) {
  if (row == null) return [];
  return [for (final v in row.forbid) ...v.$2];
}

List<String> _voterNames(List<(String, List<String>)> vs) =>
    [for (final v in vs) v.$1];

/// Arsha-first reading of a text verdict for the panditji path.
///
/// A disagreement between texts is not a veto. The earlier / preferred
/// side stands; the losing side is recorded as a caution. A later-only
/// forbid on a standing personal factor (age, and the like) is treated
/// the same way when other texts give a contrary allow rule. Early
/// (rank 1–3) forbids still rule the date out. The RULES classifier
/// output itself is left unchanged; this wraps a copy.
Json resolvePanditjiVerdict(
  UnifiedRules data,
  Json v,
  List<ScanRow> rows, {
  String act = '',
  String rite = '',
  RuleCfg? cfg,
}) {
  final out = Map<String, Object?>.of(v);
  final by = {for (final r in rows) r.keyStr: r};
  cfg ??= RuleCfg();
  final ext = cfg.includeExtended;
  final supp = cfg.includeSupplement;
  final cautions = <Json>[];
  final keptFails = <String>[];
  var keptVetoes = [for (final i in (out['vetoes'] as List? ?? const [])) '$i'];

  void addCaution(String fac, ScanRow? row, String kind) {
    cautions.add({
      'factor': fac,
      'kind': kind,
      'losing_ids': _loseIds(row),
      'losing_works': row == null ? const <String>[] : _voterNames(row.forbid),
    });
  }

  final keptContested = <String>[];
  for (final fac in [
    for (final x in (out['contested'] as List? ?? const [])) '$x'
  ]) {
    final row = by[fac];
    final allowW = row == null ? const <String>[] : _voterNames(row.allow);
    final forbidW = row == null ? const <String>[] : _voterNames(row.forbid);
    final rf = _bestRank(forbidW);
    final ra = _bestRank(allowW);
    if (!_isPersonalFactor(data, fac)) {
      if (forbidW.isNotEmpty && rf <= 3 && rf < ra) {
        keptFails.add(fac);
        keptVetoes = _unique([...keptVetoes, ..._loseIds(row)]);
      } else {
        keptContested.add(fac);
      }
      continue;
    }
    if (forbidW.isNotEmpty && rf <= 3 && rf < ra) {
      keptFails.add(fac);
      keptVetoes = _unique([...keptVetoes, ..._loseIds(row)]);
    } else {
      addCaution(fac, row, 'tie');
      final lose = _loseIds(row).toSet();
      keptVetoes = [
        for (final i in keptVetoes)
          if (!lose.contains(i)) i
      ];
    }
  }

  for (final fac in [
    for (final x in (out['fail_factors'] as List? ?? const [])) '$x'
  ]) {
    if (keptFails.contains(fac)) continue;
    final row = by[fac];
    final forbidW = row == null ? const <String>[] : _voterNames(row.forbid);
    final allowW = row == null ? const <String>[] : _voterNames(row.allow);
    final contrary = {...allowW};
    if (act.isNotEmpty && rite.isNotEmpty) {
      contrary.addAll(_allowWorksOnFactor(data, act, rite, fac, ext, supp));
    }
    final lateOnly = forbidW.isEmpty || _bestRank(forbidW) >= _lateRank;
    final earlyForbid = forbidW.isNotEmpty && _bestRank(forbidW) < _lateRank;
    if (_isPersonalFactor(data, fac) &&
        lateOnly &&
        !earlyForbid &&
        contrary.isNotEmpty) {
      addCaution(fac, row, 'late_personal');
      final lose = _loseIds(row).toSet();
      keptVetoes = [
        for (final i in keptVetoes)
          if (!lose.contains(i)) i
      ];
    } else {
      keptFails.add(fac);
    }
  }

  out['fail_factors'] = keptFails;
  out['contested'] = keptContested;
  out['vetoes'] = keptVetoes;
  out['_cautions'] = cautions;
  if (keptFails.isNotEmpty) {
    out['status'] = 'not_now';
    out['grade'] = null;
  } else if (keptContested.isNotEmpty) {
    out['status'] = 'contested';
    out['grade'] = null;
    if (cautions.isNotEmpty) out['caution'] = true;
  } else {
    out['status'] = 'doable';
    if (out['grade'] == null && cautions.isNotEmpty) out['grade'] = 'C';
    if (cautions.isNotEmpty) out['caution'] = true;
  }
  return out;
}

String _disagreementDetail(
  String fac,
  Json caution,
  Json? facts,
  Json? ctx,
  List<Json>? nextWindows,
) {
  final present = _plainPresent(fac, facts, ctx);
  final nxt = _nextTimePhrase(nextWindows);
  final works = [
    for (final w in (caution['losing_works'] as List? ?? const []))
      if ('$w'.isNotEmpty) '$w'
  ];
  final String who;
  if (works.length == 1) {
    who = works[0];
  } else if (works.length == 2) {
    who = '${works[0]} and ${works[1]}';
  } else {
    who = 'Some texts';
  }
  final String reason;
  if (present.isNotEmpty) {
    reason = (who == 'Some texts' || works.length != 1)
        ? '$who do not accept $present'
        : '$who does not accept $present';
  } else {
    reason = who == 'Some texts'
        ? '$who differ on ${dimLabel(fac)}'
        : '$who do not accept this ${dimLabel(fac)}';
  }
  if (nxt.isNotEmpty) {
    return '$reason. The next good time is $nxt.';
  }
  return '$reason. This is a caution; it does not rule the date out.';
}

Ymd addMonths(Ymd d, int n) {
  final y = d.$1 + (d.$2 - 1 + n) ~/ 12;
  final m = (d.$2 - 1 + n) % 12 + 1;
  final dim = DateTime.utc(y, m + 1, 0).day;
  return (y, m, d.$3 < dim ? d.$3 : dim);
}

double jdOfDateTime(DateTime dt) =>
    dt.toUtc().millisecondsSinceEpoch / 86400000.0 + 2440587.5;

Map<String, Json>? _clauseCache;
UnifiedRules? _clauseCacheData;

Map<String, Json> _allClauses(UnifiedRules data) {
  final hit = _clauseCache;
  if (hit != null && identical(_clauseCacheData, data)) return hit;
  final out = <String, Json>{};
  final acts = data.doc['activities'] as Map? ?? const {};
  for (final raw in acts.values) {
    final a = raw as Json;
    for (final c in (a['clauses'] as List? ?? const [])) {
      final cl = c as Json;
      final id = cl['id'] as String?;
      if (id != null && id.isNotEmpty) out[id] = cl;
    }
  }
  for (final c in (data.doc['general'] as List? ?? const [])) {
    final cl = c as Json;
    final id = cl['id'] as String?;
    if (id != null && id.isNotEmpty) out[id] = cl;
  }
  _clauseCache = out;
  _clauseCacheData = data;
  return out;
}

Json _clause(UnifiedRules data, String? cid) {
  if (cid == null || cid.isEmpty) return const {};
  return _allClauses(data)[cid] ?? const {};
}

List<Json> whyFromVerdict(
  UnifiedRules data,
  Json v, {
  List<Json>? nextWindows,
}) {
  final items = <Json>[];
  final seen = <String>{};
  final facts = (v['_facts'] as Json?) ?? const {};
  final ctx = (v['_ctx'] as Json?) ?? const {};

  void add(bool ok, String? cid, String dimension,
      {String? extra, bool caution = false}) {
    final cl = _clause(data, cid);
    final fams = (cl['families'] as List?) ?? const [];
    final dim = dimLabel(dimension.isNotEmpty
        ? dimension
        : '${cl['factor'] ?? (fams.isNotEmpty ? fams.first : '')}');
    final work = '${cl['work_label'] ?? cl['work'] ?? ''}';
    final detail = '${cl['text'] ?? extra ?? cid ?? dim}';
    final key = '$ok|$caution|$dim|$work|$detail';
    if (seen.contains(key)) return;
    seen.add(key);
    items.add({
      'ok': ok,
      'caution': caution,
      'dimension': dim,
      'text': work,
      'detail': detail,
      'id': cid,
    });
  }

  for (final cid in (v['true'] as List? ?? const [])) {
    add(true, cid as String, '');
  }
  for (final cid in (v['supports'] as List? ?? const [])) {
    add(true, cid as String, '');
  }
  for (final cid in (v['default_support'] as List? ?? const [])) {
    add(true, cid as String, '');
  }
  for (final cid in (v['vetoes'] as List? ?? const [])) {
    add(false, cid as String, '');
  }
  for (final raw in (v['cancellations_applied'] as List? ?? const [])) {
    final canc = raw as Json;
    final src = '${canc['source'] ?? ''}';
    final det = '${canc['detail'] ?? ''}';
    final key = 'true|false|cancellation|$src|$det';
    if (!seen.contains(key)) {
      seen.add(key);
      final detail = det.isNotEmpty ? det : '${canc['title'] ?? ''}';
      items.add({
        'ok': true,
        'caution': false,
        'dimension': 'cancellation',
        'text': src,
        'detail': detail,
        'id': null,
      });
    }
  }

  Json bundle(String fac) {
    for (final raw in (v['_cautions'] as List? ?? const [])) {
      final c = raw as Json;
      if (c['factor'] == fac) return c;
    }
    final works = <String>[];
    final ids = <String>[];
    for (final raw in (v['vetoes'] as List? ?? const [])) {
      final cid = raw as String;
      final cl = _clause(data, cid);
      final fams = [
        for (final x in (cl['families'] as List? ?? const [])) '$x'
      ];
      final facParts = fac.split('+');
      final matchesFam = fams.isEmpty ||
          fams.any((p) => facParts.contains(p) || dimLabel(p) == dimLabel(fac));
      final dimMatch = dimLabel(fac) == dimLabel('${cl['factor'] ?? ''}') ||
          dimLabel(fac) == fams.map(dimLabel).join(' and ') ||
          fams.any(facParts.contains);
      if (matchesFam && dimMatch) {
        ids.add(cid);
        final w = '${cl['work_label'] ?? cl['work'] ?? ''}';
        if (w.isNotEmpty && !works.contains(w)) works.add(w);
      }
    }
    return {'factor': fac, 'losing_works': works, 'losing_ids': ids};
  }

  for (final fac in (v['fail_factors'] as List? ?? const [])) {
    final f = fac as String;
    if (!items.any((i) => i['dimension'] == dimLabel(f) && i['ok'] == false)) {
      add(false, null, f,
          extra: _disagreementDetail(f, bundle(f), facts, ctx, nextWindows));
    }
  }
  for (final raw in (v['_cautions'] as List? ?? const [])) {
    final c = raw as Json;
    final fac = '${c['factor'] ?? ''}';
    final detail = _disagreementDetail(fac, c, facts, ctx, nextWindows);
    add(true, null, fac, extra: detail, caution: true);
    for (final cid in (c['losing_ids'] as List? ?? const [])) {
      add(true, cid as String, fac, caution: true);
    }
  }
  for (final fac in (v['contested'] as List? ?? const [])) {
    final f = fac as String;
    if (items.any((i) => i['dimension'] == dimLabel(f) && i['ok'] == false)) {
      continue;
    }
    add(false, null, f,
        extra: _disagreementDetail(f, bundle(f), facts, ctx, nextWindows));
  }
  items.sort((a, b) {
    int rank(Json i) {
      if (i['ok'] != true && i['caution'] != true) return 0;
      if (i['caution'] == true) return 1;
      return 2;
    }

    final r = rank(a).compareTo(rank(b));
    if (r != 0) return r;
    var c = (a['dimension']! as String).compareTo(b['dimension']! as String);
    if (c != 0) return c;
    c = (a['detail']! as String).compareTo(b['detail']! as String);
    if (c != 0) return c;
    c = '${a['id'] ?? ''}'.compareTo('${b['id'] ?? ''}');
    if (c != 0) return c;
    return '${a['text'] ?? ''}'.compareTo('${b['text'] ?? ''}');
  });
  return items;
}

Set<String> _almanacCancelledKinds(Json v) {
  final kinds = <String>{};
  for (final raw in (v['cancellations_applied'] as List? ?? const [])) {
    final canc = raw as Json;
    final cf = {
      for (final x in (canc['cancelled_factors'] as List? ?? const [])) '$x'
    };
    if (cf.contains('karana') || cf.contains('karana+tithi')) {
      kinds.add('bhadra');
    }
    if (cf.contains('time') || cf.contains('time+vara')) {
      kinds.add('dur_muhurta');
    }
  }
  return kinds;
}

List<Json> whyFromAlmanac(AlmanacDay day, double jd,
    {Set<String>? cancelledKinds}) {
  final items = <Json>[];
  final skip = cancelledKinds ?? const <String>{};
  for (final raw in (day['intervals'] as List? ?? const [])) {
    final r = raw as Json;
    if ((r['start']! as double) <= jd && jd < (r['end']! as double)) {
      final kind = r['kind']! as String;
      if (skip.contains(kind)) continue;
      final bool ok;
      if (kind == 'panchak' ||
          const {
            'rahu_kaal',
            'yamaganda',
            'gulika',
            'dur_muhurta',
            'varjyam',
            'bhadra',
          }.contains(kind)) {
        ok = false;
      } else if (kind == 'abhijit' || kind == 'choghadiya') {
        ok = r['good'] == true;
      } else {
        continue;
      }
      items.add({
        'ok': ok,
        'dimension': dimLabel(kind),
        'text': 'popular almanac',
        'detail': r['name'],
        'id': kind,
      });
    }
  }
  return items;
}

(Json, Json) _ctxAt(
  Json ctx,
  Sky sky,
  double s,
  String masa,
  Map<Ymd, Json> cache,
) {
  final factsCache = sky.scanFacts;
  final fk = (s, masa);
  var cachedF = factsCache[fk];
  if (cachedF == null) {
    cachedF = ruleFacts(sky, s, masa);
    if (factsCache.length >= 20000) {
      factsCache.clear();
    }
    factsCache[fk] = cachedF;
  }
  final f = Map<String, Object?>.of(cachedF);
  final (rise, sset, nxt, civil) = sky.dayOf(s);
  var auto = cache[civil];
  if (auto == null) {
    final autoCache = sky.scanAuto;
    auto = autoCache[fk];
    if (auto == null) {
      auto = Map<String, Object?>.of(skyAutoFacts(sky, s, f));
      if (autoCache.length >= 5000) {
        autoCache.clear();
      }
      autoCache[fk] = auto;
    }
    cache[civil] = auto;
  }
  final merged = Map<String, Object?>.of(auto);
  if (sset != null) {
    merged['sun.has_risen'] = rise <= s && s < sset;
  } else if (nxt != null) {
    merged['sun.has_risen'] = rise <= s && s < nxt;
  }
  merged.addAll(ctx);
  return (f, merged);
}

List<Json> _windowsOf(
  UnifiedRules data,
  Sky sky,
  String act,
  String rite,
  Json ctx,
  RuleCfg cfg,
  String masa,
  Map<Ymd, Json> cache, {
  bool skipCoarse = false,
  double? scanEnd,
  _Coarse? coarse,
  List<double?>? skipTo,
  double? resumeFrom,
}) {
  final sc = RuleScanner(data, sky, masaSystem: masa, ctx: ctx, cfg: cfg);
  final p = sc.plan(act, rite);
  final ps = sc.scanOf(p);
  var cuts = sc.cuts(ps, p);
  final edges = [
    for (final e in sky.events)
      if ((e.$2 == 'rise' || e.$2 == 'set') &&
          cuts.first < e.$1 &&
          e.$1 < cuts.last)
        e.$1,
  ];
  if (act == 'vivah' && cancellationsEnabled(cfg)) {
    edges.addAll(cancellationCuts(sky, cuts.first, cuts.last, cfg));
  }
  cuts = {...cuts, ...edges}.toList()..sort();
  final out = <Json>[];
  final memo = <String, Json>{};

  String keyOf(Json v) => [
        v['status'],
        v['grade'],
        (v['conditions'] as List? ?? const []).join(','),
        (v['variant_statuses'] as List? ?? const []).join(','),
        (v['deciding_dimensions'] as List? ?? const []).join(','),
        (v['fail_factors'] as List? ?? const []).join(','),
        [
          for (final c in (v['_cautions'] as List? ?? const []))
            '${(c as Json)['factor']}|${c['kind']}'
        ].join(','),
        [
          for (final c in (v['cancellations_applied'] as List? ?? const []))
            '${c['title']}|${((c as Json)['cancelled_factors'] as List? ?? const []).join(',')}'
        ].join(';'),
      ].join('|');

  final safeSkip = skipCoarse &&
      coarse != null &&
      !_exemptionsBlockSkip(data, act, rite, cfg);
  final useJupPada = safeSkip && _usesJupPada(data, act, rite, cfg);
  var i = 0;
  if (resumeFrom != null) {
    while (i < cuts.length - 1 && cuts[i] < resumeFrom - 1e-12) {
      i++;
    }
  }
  while (i < cuts.length - 1) {
    final a = cuts[i];
    var b = cuts[i + 1];
    if (b - a < 1e-12) {
      i++;
      continue;
    }
    final (f, ctxS) = _ctxAt(ctx, sky, a, masa, cache);
    final mk = '${ps.memoKey(f)}|${sky.dayOf(a).$4}|${ctxS['sun.has_risen']}';
    var v = memo[mk];
    if (v == null) {
      final (raw, rows) =
          unifiedVerdictExplained(data, act, rite, f, ctxS, cfg);
      v = resolvePanditjiVerdict(data, raw, rows,
          act: act, rite: rite, cfg: cfg);
      memo[mk] = v;
    }
    if (act == 'vivah') {
      v = applyVivahCancellations(v,
          facts: f, ctx: ctxS, sky: sky, jd: a, cfg: cfg);
    }
    if (safeSkip &&
        (v['status'] == 'not_now' || v['status'] == 'contested') &&
        _coarseBlocks(v)) {
      final limit = scanEnd ?? cuts.last;
      var t = _nextCoarseFromSky(sky, a, cuts.last, useJupPada: useJupPada);
      if (t == null || t >= cuts.last - 1e-12) {
        final t2 = coarse.nextChange(a, limit, useJupPada: useJupPada);
        if (t2 != null && (t == null || t2 < t)) t = t2;
      }
      if (t != null && t > b + 1e-12) {
        var j = i + 1;
        while (j < cuts.length - 1 && cuts[j] < t - 1e-12) {
          j++;
        }
        if (t <= cuts.last + 1e-12) {
          b = cuts[j];
        } else {
          b = cuts.last;
          j = cuts.length - 1;
          if (skipTo != null) {
            final prev = skipTo[0];
            skipTo[0] = prev == null ? t : (prev < t ? prev : t);
          }
        }
        i = j - 1;
      }
    }
    final k = keyOf(v);
    final scPair = [v['agree'] ?? 0, v['dissent'] ?? 0];
    if (out.isNotEmpty &&
        out.last['_key'] == k &&
        ((out.last['end']! as double) - a).abs() < 1e-12) {
      out.last['end'] = b;
      final t = {
        ...((out.last['true'] as List?) ?? const []),
        ...((v['true'] as List?) ?? const []),
      }.toList()
        ..sort();
      out.last['true'] = t;
      i++;
      continue;
    }
    out.add({
      'start': a,
      'end': b,
      'status': v['status'],
      'grade': v['grade'],
      'conditions': List.of((v['conditions'] as List?) ?? const []),
      'notes': List.of((v['notes'] as List?) ?? const []),
      'true': List.of((v['true'] as List?) ?? const []),
      'vetoes': List.of((v['vetoes'] as List?) ?? const []),
      'contested': List.of((v['contested'] as List?) ?? const []),
      'fail_factors': List.of((v['fail_factors'] as List?) ?? const []),
      'supports': List.of((v['supports'] as List?) ?? const []),
      'default_support': List.of((v['default_support'] as List?) ?? const []),
      'cancellations_applied':
          List.of((v['cancellations_applied'] as List?) ?? const []),
      'rite': rite,
      'support': scPair,
      '_key': k,
    });
    i++;
  }
  for (final w in out) {
    w.remove('_key');
  }
  return out;
}

Json _at(
  UnifiedRules data,
  Sky sky,
  String act,
  String rite,
  double jd,
  Json ctx,
  RuleCfg cfg,
  String masa,
  Map<Ymd, Json> cache,
) {
  final (f, ctxS) = _ctxAt(ctx, sky, jd, masa, cache);
  final (raw, rows) = unifiedVerdictExplained(data, act, rite, f, ctxS, cfg);
  var v =
      resolvePanditjiVerdict(data, raw, rows, act: act, rite: rite, cfg: cfg);
  if (act == 'vivah') {
    v = applyVivahCancellations(v,
        facts: f, ctx: ctxS, sky: sky, jd: jd, cfg: cfg);
  }
  v['_facts'] = f;
  v['_ctx'] = ctxS;
  return {...v, 'rite': rite};
}

Sky _skyFor(List<Sky> skies, double jd) {
  for (final sk in skies) {
    if (sk.startJd - 0.6 <= jd && jd < sk.endJd + 0.6) return sk;
  }
  return skies.last;
}

List<Json> _mergeCancellations(List<Object?>? a, List<Object?>? b) {
  final byKey = <(Object?, Object?), Json>{};
  final order = <(Object?, Object?)>[];
  for (final lst in [a, b]) {
    for (final raw in lst ?? const []) {
      final c = raw! as Json;
      final k = (c['title'], c['source']);
      if (!byKey.containsKey(k)) {
        final row = Map<String, Object?>.of(c);
        final seenF = <Object?>[];
        for (final f in (c['cancelled_factors'] as List? ?? const [])) {
          if (!seenF.contains(f)) seenF.add(f);
        }
        row['cancelled_factors'] = seenF;
        byKey[k] = row;
        order.add(k);
      } else {
        final cur = byKey[k]!['cancelled_factors']! as List<Object?>;
        for (final f in (c['cancelled_factors'] as List? ?? const [])) {
          if (!cur.contains(f)) cur.add(f);
        }
      }
    }
  }
  return [for (final k in order) byKey[k]!];
}

List<Json> _intersect(List<List<Json>> groups) {
  if (groups.isEmpty) return [];
  var acc = [for (final w in groups.first) Map<String, Object?>.of(w)];
  for (final other in groups.skip(1)) {
    final nxt = <Json>[];
    for (final a in acc) {
      for (final b in other) {
        final s = (a['start']! as double) > (b['start']! as double)
            ? a['start']! as double
            : b['start']! as double;
        final e = (a['end']! as double) < (b['end']! as double)
            ? a['end']! as double
            : b['end']! as double;
        if (e - s < _min) continue;
        var grade = a['grade'];
        if (ruleGradeRank(b['grade']) > ruleGradeRank(grade)) {
          grade = b['grade'];
        }
        var status = a['status']! as String;
        if ((ruleStatusRank[b['status']] ?? 9) >
            (ruleStatusRank[status] ?? 9)) {
          status = b['status']! as String;
        }
        List<Object?> mer(String k) => [
              ...{
                ...(a[k] as List? ?? const []),
                ...(b[k] as List? ?? const [])
              }
            ];
        nxt.add({
          'start': s,
          'end': e,
          'status': status,
          'grade': grade,
          'conditions': mer('conditions'),
          'notes': mer('notes'),
          'true': (mer('true')..sort()),
          'vetoes': mer('vetoes'),
          'contested': mer('contested'),
          'fail_factors': mer('fail_factors'),
          'supports': mer('supports'),
          'default_support': mer('default_support'),
          'cancellations_applied': _mergeCancellations(
            a['cancellations_applied'] as List?,
            b['cancellations_applied'] as List?,
          ),
          'rite': 'whole',
          'support': a['support'] ?? b['support'] ?? const [0, 0],
        });
      }
    }
    acc = nxt;
  }
  return acc;
}

(int, int) _almanacQuality(Json sub) {
  if (sub['almanac_good'] == true) {
    final pref = (sub['preferred'] as List?) ?? const [];
    var score = 0;
    if (pref.contains('Abhijit')) score -= 2;
    if (pref.isNotEmpty) score -= 1;
    return (0, score);
  }
  if (sub['almanac_good'] == null) return (1, 0);
  return (2, 0);
}

List<Json> _decorate(List<Sky> skies, List<Json> windows, bool on) {
  if (windows.isEmpty) return [];
  final cache = <Ymd, AlmanacDay>{};
  final out = <Json>[];
  for (final w in windows) {
    final mid = ((w['start']! as double) + (w['end']! as double)) / 2;
    final sky = _skyFor(skies, mid);
    final civil = sky.dayOf(mid).$4;
    final day = cache.putIfAbsent(civil, () => almanacForDay(sky, mid));
    final subs = clipTextWindow(
      w['start']! as double,
      w['end']! as double,
      day,
      on: on,
      cancelledKinds: _almanacCancelledKinds(w),
    );
    out.add({
      ...w,
      'start_ist': fmtLocal(sky, w['start']! as double),
      'end_ist': fmtLocal(sky, w['end']! as double),
      'almanac_on': on,
      'subwindows': [
        for (final s in subs)
          {
            ...s,
            'start_ist': fmtLocal(sky, s['start']! as double),
            'end_ist': fmtLocal(sky, s['end']! as double),
          }
      ],
      'why': whyFromVerdict(_dataOf(sky), w),
    });
  }
  return out;
}

/// Filled by [panditScan] so decorate can resolve clauses.
late UnifiedRules _activeData;
UnifiedRules _dataOf(Sky _) => _activeData;

List<Json> _pickNext(
  List<Sky> skies,
  List<Json> windows,
  double nowJd,
  bool on,
  int limit,
) {
  final cands = <Json>[];
  for (final w in windows) {
    if (w['status'] != 'doable') continue;
    if ((w['end']! as double) <= nowJd + _min) continue;
    if (on) {
      for (final raw in (w['subwindows'] as List? ?? const [])) {
        final s = raw as Json;
        if (s['almanac_good'] != true) continue;
        if ((s['end']! as double) <= nowJd + _min) continue;
        final start =
            (s['start']! as double) > nowJd ? s['start']! as double : nowJd;
        if ((s['end']! as double) - start < _min) continue;
        final skyS = _skyFor(skies, start);
        cands.add({
          ...w,
          'start': start,
          'end': s['end'],
          'start_ist': fmtLocal(skyS, start),
          'end_ist': fmtLocal(
              _skyFor(skies, s['end']! as double), s['end']! as double),
          'almanac_good': true,
          'preferred': s['preferred'] ?? const [],
          'panchak': s['panchak'],
          'almanac_quality': _almanacQuality(s),
        });
      }
    } else {
      final start =
          (w['start']! as double) > nowJd ? w['start']! as double : nowJd;
      if ((w['end']! as double) - start < _min) continue;
      final skyS = _skyFor(skies, start);
      cands.add({
        ...w,
        'start': start,
        'end': w['end'],
        'start_ist': fmtLocal(skyS, start),
        'end_ist':
            fmtLocal(_skyFor(skies, w['end']! as double), w['end']! as double),
        'almanac_good': null,
        'preferred': const [],
        'almanac_quality': (1, 0),
      });
    }
  }
  cands.sort((a, b) {
    final g = ruleGradeRank(a['grade']).compareTo(ruleGradeRank(b['grade']));
    if (g != 0) return g;
    final qa = a['almanac_quality'] as (int, int)? ?? (1, 0);
    final qb = b['almanac_quality'] as (int, int)? ?? (1, 0);
    final q = qa.$1.compareTo(qb.$1);
    if (q != 0) return q;
    final q2 = qa.$2.compareTo(qb.$2);
    if (q2 != 0) return q2;
    return (a['start']! as double).compareTo(b['start']! as double);
  });
  return cands.take(limit).toList();
}

String _verdictLabel(String status, bool caution) {
  if (status == 'doable' && caution) return 'doable_with_caution';
  if (status == 'doable') return 'doable';
  return 'not_doable';
}

(bool, List<Json>) _cautionAndWhy(
  UnifiedRules data,
  List<Sky> skies,
  Json v,
  double jd,
  bool on,
  List<String> missing, [
  List<Json>? nextWindows,
]) {
  final items = whyFromVerdict(data, v, nextWindows: nextWindows);
  var caution = v['caution'] == true ||
      ((v['_cautions'] as List?) ?? const []).isNotEmpty;
  if (on && v['status'] == 'doable') {
    final day = almanacForDay(_skyFor(skies, jd), jd);
    items.addAll(
        whyFromAlmanac(day, jd, cancelledKinds: _almanacCancelledKinds(v)));
    if (items.any((i) =>
        i['ok'] == false &&
        const {
          'rahu_kaal',
          'yamaganda',
          'gulika',
          'dur_muhurta',
          'varjyam',
          'bhadra',
        }.contains(i['id']))) {
      caution = true;
    }
  }
  if (v['status'] == 'doable' && missing.isNotEmpty) caution = true;
  return (caution, items);
}

bool _enough(Map<String, List<Json>> collected, double now, int limit,
    List<String> rites) {
  int nDoable(List<Json> ws) => ws
      .where(
          (w) => w['status'] == 'doable' && (w['end']! as double) > now + _min)
      .length;
  if (rites.any((r) => nDoable(collected[r]!) < limit)) return false;
  if (rites.length > 1) {
    final whole = _intersect([for (final r in rites) collected[r]!]);
    if (nDoable(whole) < limit) return false;
  }
  return true;
}

/// Python list equality of the cancellation records.
bool _sameCancellations(Object? a, Object? b) {
  final la = (a as List?) ?? const [];
  final lb = (b as List?) ?? const [];
  if (la.length != lb.length) return false;
  for (var i = 0; i < la.length; i++) {
    final x = la[i] as Json;
    final y = lb[i] as Json;
    if (x.length != y.length) return false;
    for (final k in x.keys) {
      if (!y.containsKey(k)) return false;
      final xv = x[k];
      final yv = y[k];
      if (xv is List && yv is List) {
        if (xv.length != yv.length) return false;
        for (var j = 0; j < xv.length; j++) {
          if (xv[j] != yv[j]) return false;
        }
      } else if (xv != yv) {
        return false;
      }
    }
  }
  return true;
}

List<Json> _mergeAbutting(List<Json> windows) {
  if (windows.isEmpty) return [];
  final sorted = [...windows]..sort((a, b) {
      final s = (a['start']! as double).compareTo(b['start']! as double);
      return s != 0 ? s : (a['end']! as double).compareTo(b['end']! as double);
    });
  final out = [Map<String, Object?>.of(sorted.first)];
  for (final w in sorted.skip(1)) {
    final prev = out.last;
    final same = prev['status'] == w['status'] &&
        prev['grade'] == w['grade'] &&
        '${prev['fail_factors']}' == '${w['fail_factors']}' &&
        _sameCancellations(
            prev['cancellations_applied'], w['cancellations_applied']);
    if (same &&
        ((prev['end']! as double) - (w['start']! as double)).abs() < 1e-9) {
      prev['end'] = (prev['end']! as double) > (w['end']! as double)
          ? prev['end']
          : w['end'];
      continue;
    }
    if ((w['start']! as double) < (prev['end']! as double) && same) {
      prev['end'] = (prev['end']! as double) > (w['end']! as double)
          ? prev['end']
          : w['end'];
      continue;
    }
    out.add(Map<String, Object?>.of(w));
  }
  return out;
}

bool answered(Json genuine, String q) {
  final ev = (genuine['events'] as Json?) ?? const {};
  switch (q) {
    case 'death':
      return genuine['death.in_family_within_a_year'] != null ||
          genuine['death'] != null;
    case 'direction':
      return genuine['dir'] != null ||
          genuine['travel.direction'] != null ||
          genuine['destination_city'] != null ||
          genuine['_destination_city'] != null;
    case 'pregnancy':
      return genuine['pregnancy.month_ordinal'] != null || ev['due'] != null;
    case 'marriage_date':
      return ev['marriage'] != null || genuine['marriage_date'] != null;
    case 'depart_return':
      return ev['departure'] != null || ev['return'] != null;
    default:
      return genuine[q] != null;
  }
}

int _daysBetween(Ymd a, Ymd b) {
  final da = DateTime.utc(a.$1, a.$2, a.$3);
  final db = DateTime.utc(b.$1, b.$2, b.$3);
  return db.difference(da).inDays;
}

String _sortedOptions(Map<String, String> opts) {
  final ks = opts.keys.toList()..sort();
  return '{${[for (final k in ks) '$k: ${opts[k]}'].join(', ')}}';
}

/// Merge cancellation records of several rites, keeping first-seen order.
List<Json> _mergeCancellationsLists(List<List<Object?>> lists) {
  final byKey = <(Object?, Object?), Json>{};
  final order = <(Object?, Object?)>[];
  for (final lst in lists) {
    for (final raw in lst) {
      final c = raw! as Json;
      final k = (c['title'], c['source']);
      if (!byKey.containsKey(k)) {
        final row = Map<String, Object?>.of(c);
        final seenF = <Object?>[];
        for (final f in (c['cancelled_factors'] as List? ?? const [])) {
          if (!seenF.contains(f)) seenF.add(f);
        }
        row['cancelled_factors'] = seenF;
        byKey[k] = row;
        order.add(k);
      } else {
        final cur = byKey[k]!['cancelled_factors']! as List<Object?>;
        for (final f in (c['cancelled_factors'] as List? ?? const [])) {
          if (!cur.contains(f)) cur.add(f);
        }
      }
    }
  }
  return [for (final k in order) byKey[k]!];
}

/// Verdict at [when] / [nowJd], the next [limit] IST windows, and Why.
Json panditScan(
  UnifiedRules data,
  PanditjiBuckets buckets,
  Json place,
  String activity, {
  DateTime? when,
  double? nowJd,
  Map<String, Json>? people,
  Json? genuine,
  bool almanacOn = true,
  int months = scanMonths,
  int limit = nextWindows,
  String masaSystem = 'amanta',
  RuleCfg? cfg,
  Sky? sky,
  bool skipCoarse = true,
  bool? cancellationsOn,
}) {
  final sw = Stopwatch()..start();
  cfg ??= panditjiCfg(data);
  if (cancellationsOn != null && cfg.cancellationsOn != cancellationsOn) {
    cfg = cfg.withCancellations(cancellationsOn: cancellationsOn);
  }
  _activeData = data;
  final tz = '${place['timezone'] ?? 'Asia/Kolkata'}';
  var now = nowJd;
  if (now == null && when != null) {
    now = jdOfDateTime(when);
  }
  now ??= jdOfDateTime(DateTime.now().toUtc());
  // Civil date at the place.
  final local = jdUtToDatetime(now, getTzinfo({'timezone': tz}));
  final startDate = (local.year, local.month, local.day);
  final endDate = addMonths(startDate, months);
  final totalDays = _daysBetween(startDate, endDate) + 1;
  final cacheKey = [
    activity,
    months,
    limit,
    almanacOn,
    skipCoarse,
    masaSystem,
    now.toStringAsFixed(8),
    (place['latitude'] as num?)?.toDouble().toStringAsFixed(6),
    (place['longitude'] as num?)?.toDouble().toStringAsFixed(6),
    tz,
    '$people',
    '$genuine',
    cancellationsEnabled(cfg).toString(),
    _sortedOptions(cancellationOptions(cfg)),
  ].join('|');
  // A caller-supplied sky may cover only a few days; do not cache it
  // under the default 12-month key.
  if (sky == null) {
    final cached = _scanCache[cacheKey];
    if (cached != null) {
      return Map<String, Object?>.of(cached);
    }
  }

  final civilTup = startDate;
  late Json ctx;
  final hasPerson = people != null && people.values.any((p) => p.isNotEmpty);
  if (hasPerson) {
    ctx = ctxFromPeople(data, buckets, activity, people,
        genuine: genuine, place: place, civil: civilTup);
  } else {
    ctx = buildCtx(data, buckets, activity,
        place: place, genuine: genuine, civil: civilTup);
  }
  final missing = [
    for (final q in buckets.questionsFor(activity))
      if (!answered(genuine ?? const {}, q)) q
  ];
  final rites = data.rites(activity);
  final labels = ((data.doc['rite_labels'] as Map?)?[activity] as Map?)
          ?.cast<String, Object?>() ??
      const {};

  var skyMs = 0.0;
  var scanMs = 0.0;
  final collected = <String, List<Json>>{for (final r in rites) r: []};
  var daysDone = 0;
  var chunks = 0;
  var verdicts = <String, Json>{};
  var usedSky = sky;
  final skies = <Sky>[];
  final autoCache = <Ymd, Json>{};
  final endJdScan = localMidnightJd(endDate, getTzinfo({'timezone': tz}));
  final coarse =
      skipCoarse && sky == null ? _LazyCoarse(place, now, endJdScan) : null;
  final skipTo = <double?>[null];
  double? resumeFrom;

  while (daysDone < totalDays) {
    if (skipTo[0] != null && skipCoarse) {
      resumeFrom = skipTo[0];
      skipTo[0] = null;
      while (daysDone < totalDays) {
        final nPeek = (totalDays - daysDone) < chunkDays
            ? totalDays - daysDone
            : chunkDays;
        final chunkEnd = pyDateAddDays(startDate, daysDone + nPeek);
        final chunkEndJd =
            localMidnightJd(chunkEnd, getTzinfo({'timezone': tz}));
        if (resumeFrom! >= chunkEndJd - 1e-12) {
          daysDone += nPeek;
          continue;
        }
        break;
      }
      if (daysDone >= totalDays) break;
    }
    final remaining = totalDays - daysDone;
    late final int n;
    late final Sky chunk;
    final tSky = Stopwatch()..start();
    if (usedSky != null && daysDone == 0 && sky != null) {
      chunk = usedSky;
      final chunkDaysN = (usedSky.endJd - usedSky.startJd).round();
      var n0 = chunkDaysN > 0 ? chunkDaysN : remaining;
      if (n0 < 1) n0 = 1;
      if (n0 > remaining) n0 = remaining;
      n = n0;
    } else {
      n = remaining < chunkDays ? remaining : chunkDays;
      final chunkStart = pyDateAddDays(startDate, daysDone);
      chunk = _skyOf(place, chunkStart, n);
    }
    skyMs += tSky.elapsedMicroseconds / 1000;
    skies.add(chunk);
    if (daysDone == 0) {
      usedSky = chunk;
      verdicts = {
        for (final r in rites)
          r: _at(data, chunk, activity, r, now, ctx, cfg, masaSystem, autoCache)
      };
    }
    final tSc = Stopwatch()..start();
    for (final r in rites) {
      collected[r]!.addAll(_windowsOf(
        data,
        chunk,
        activity,
        r,
        ctx,
        cfg,
        masaSystem,
        autoCache,
        skipCoarse: skipCoarse && coarse != null,
        scanEnd: endJdScan,
        coarse: coarse,
        skipTo: skipTo,
        resumeFrom: resumeFrom,
      ));
    }
    resumeFrom = null;
    scanMs += tSc.elapsedMicroseconds / 1000;
    chunks += 1;
    daysDone += n;
    if (daysDone >= totalDays) break;
    if (sky != null && identical(usedSky, sky)) break;
    if (_enough(collected, now, limit, rites)) break;
  }

  for (final r in rites) {
    collected[r] = _mergeAbutting(collected[r]!);
  }
  final decorated = {
    for (final r in rites) r: _decorate(skies, collected[r]!, almanacOn)
  };
  final wholeText = rites.length > 1
      ? _intersect([for (final r in rites) collected[r]!])
      : [for (final w in collected[rites.first]!) Map<String, Object?>.of(w)];
  if (rites.length > 1) {
    for (final w in wholeText) {
      w['rite'] = 'whole';
    }
  }
  final wholeDec = _decorate(skies, wholeText, almanacOn);
  final nextWhole = _pickNext(skies, wholeDec, now, almanacOn, limit);

  final ritesOut = <String, Json>{};
  for (final r in rites) {
    final v = verdicts[r]!;
    final riteWindows = _pickNext(skies, decorated[r]!, now, almanacOn, limit);
    final (caution, vwhy) =
        _cautionAndWhy(data, skies, v, now, almanacOn, missing, riteWindows);
    ritesOut[r] = {
      'id': r,
      'label': labels[r] ?? r.replaceAll('_', ' '),
      'verdict': {
        'status': _verdictLabel(v['status']! as String, caution),
        'text_status': v['status'],
        'grade': v['grade'],
        'caution': caution,
        'why': vwhy,
        'cancellations_applied':
            List.of((v['cancellations_applied'] as List?) ?? const []),
        'ist': fmtLocal(skies.first, now),
      },
      'windows': riteWindows,
    };
  }

  late String wholeStatus;
  late Object? wholeGrade;
  late bool wholeCaution;
  late List<Json> wholeWhy;
  var wholeCancs = <Json>[];
  if (rites.length == 1) {
    final wholeV = verdicts[rites.first]!;
    final r =
        _cautionAndWhy(data, skies, wholeV, now, almanacOn, missing, nextWhole);
    wholeCaution = r.$1;
    wholeWhy = r.$2;
    wholeStatus = wholeV['status']! as String;
    wholeGrade = wholeV['grade'];
    wholeCancs = [
      for (final c in (wholeV['cancellations_applied'] as List? ?? const []))
        c as Json
    ];
  } else {
    final vs = verdicts.values.toList();
    vs.sort((a, b) {
      final s = (ruleStatusRank[a['status']] ?? 9)
          .compareTo(ruleStatusRank[b['status']] ?? 9);
      if (s != 0) return s;
      return ruleGradeRank(a['grade']).compareTo(ruleGradeRank(b['grade']));
    });
    final worst = vs.last;
    wholeStatus = worst['status']! as String;
    wholeGrade = worst['grade'];
    var cautionAny = false;
    final whyAll = <Json>[];
    final seen = <String>{};
    for (final v in verdicts.values) {
      final (c, items) =
          _cautionAndWhy(data, skies, v, now, almanacOn, missing, nextWhole);
      cautionAny = cautionAny || c;
      for (final it in items) {
        final k =
            '${it['ok']}|${it['dimension']}|${it['text']}|${it['detail']}';
        if (seen.add(k)) whyAll.add(it);
      }
    }
    wholeCaution = cautionAny;
    wholeWhy = whyAll;
    wholeCancs = _mergeCancellationsLists([
      for (final v in verdicts.values)
        (v['cancellations_applied'] as List?) ?? const [],
    ]);
    if (verdicts.values.any((v) => v['status'] != 'doable')) {
      wholeStatus = verdicts.values
          .firstWhere((v) => v['status'] != 'doable')['status']! as String;
    }
  }

  final result = <String, Object?>{
    'activity': activity,
    'civil': startDate,
    'now_jd': now,
    'now_ist': fmtLocal(skies.first, now),
    'almanac_on': almanacOn,
    'has_person': hasPerson,
    'add_birth_details': !hasPerson,
    'missing_questions': missing,
    'months_searched': months,
    'days_scanned': daysDone,
    'verdict': {
      'status': _verdictLabel(wholeStatus, wholeCaution),
      'text_status': wholeStatus,
      'grade': wholeGrade,
      'caution': wholeCaution,
      'why': wholeWhy,
      'cancellations_applied': wholeCancs,
      'ist': fmtLocal(skies.first, now),
    },
    'windows': nextWhole,
    'rites': ritesOut,
    'timings': {
      'sky_ms': skyMs,
      'scan_ms': scanMs,
      'total_ms': sw.elapsedMicroseconds / 1000.0,
      'chunks': chunks,
    },
  };
  if (sky == null) {
    _scanCache[cacheKey] = result;
  }
  return Map<String, Object?>.of(result);
}
