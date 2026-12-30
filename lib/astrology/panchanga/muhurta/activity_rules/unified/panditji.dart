/// Panditji flow helpers for the supplement unified classifier.
///
/// Port of `astrology/panchanga/muhurta/activity_rules/unified/panditji.py`.
/// Buckets, defaults, the Arsha-first variant selection and auto-filled
/// facts follow `docs/internal/Muhurta_Panditji_Flow.md`. The text
/// classifier is unchanged: callers that want the pinned default must
/// pass [panditjiCfg].
library;

import 'auto_sky.dart' show skyAutoFacts;
import 'direction.dart' show directionFromCity, normalizeDirection;
import 'sky.dart' show Sky;
import '../../../../astronomy/ephemeris.dart' show toJdUtc;
import '../../../../core/config.dart' as config;
import '../../../../core/py_compat.dart' show pyRepr;
import '../../../../astronomy/jme_compat.dart' as jme;
import 'rule_classifier.dart';
import 'vivah_cancellations.dart' show defaultCancellationOptions;
import 'sky.dart' show karanaNum, nakOf, signOf;
import 'windows.dart' show nakNames, signNames;

const double kGodavariLat = 17;
const double kGangaLat = 25.3;
const double kBhagirathiLat = 27.5;

const _regionBoxes = <(String, double, double, double, double)>[
  ('kalinga', 17.5, 22.5, 81.5, 87.5),
  ('gauda', 22.5, 27.2, 86.0, 89.8),
  ('magadha', 23.5, 27.0, 83.5, 86.5),
  ('gujarat', 20.0, 24.8, 68.0, 74.5),
  ('konkana', 14.0, 20.5, 72.5, 74.7),
  ('sindhu', 23.5, 28.5, 66.5, 71.5),
  ('vipasha_iravati_shutudri_tripushkara', 29.0, 33.5, 73.5, 78.5),
];

const _laterSamskara = {
  'vedarambha',
  'vidyarambha',
  'keshanta',
  'samavartana',
};

const _tradeBuy = {
  'gold_jewellery_purchase',
  'property_purchase',
  'vehicle_purchase',
};

const _rank1 = [
  'grhyasutra',
  'grhya sutra',
  'grhyasesasutra',
  'dharmasutra',
  'srauta',
  'brahmana',
  'upanisad',
  'atharvaveda parisista',
  'kausika',
];
const _rank2 = ['smrti', 'smriti', 'mahabharata'];
const _rank3 = [
  'varahamihira',
  'brhat samhita',
  'brhadyatra',
  'yogayatra',
  'tikanikayatra',
  'vivahapatala',
  'purana',
  'agama',
  'narada samhita',
  'vasishtha samhita',
  'naradasamhita',
];
const _rank4 = [
  'muhurta chintamani',
  'nirnayasindhu',
  'dharmasindhu',
  'kaustubha',
  'muhurta ganapati',
  'muhurta martanda',
  'muhurta prakasha',
  'kalaprakasika',
  'jyotirnibandha',
  'vidyamadhaviya',
  'shighrabodha',
  'viramitrodaya',
  'chaturvarga',
  'vishvakarma',
];
const _rank5Early = [
  'brahmakarmasamuccaya',
  'samskara ratnamala',
  'samskararatnamala',
];

const _other = {
  'animal.kind',
  'animal.purpose',
  'boat.action',
  'building.kind',
  'building.type',
  'cloth.colour',
  'cloth.material',
  'deity.name',
  'grain.action',
  'occasion',
  'rite',
  'shaving.occasion',
  'sowing.kind',
  'tree.kind',
  'well.location',
  'yajna.type',
};

const _trueDefaults = {'girl.post_puberty'};

const _entry = {
  'griha_pravesh_new': 'new',
  'griha_pravesh_old': 'old_repaired',
  'griha_pravesh_after_travel': 'after_travel',
};

int workRank(String? name) {
  final n = (name ?? '').toLowerCase();
  if (_rank5Early.any(n.contains)) return 5;
  if (_rank1.any(n.contains)) return 1;
  if (_rank2.any(n.contains)) return 2;
  if (_rank3.any(n.contains)) return 3;
  if (_rank4.any(n.contains)) return 4;
  if (n.contains('samhita')) return 3;
  return 5;
}

/// Loaded `panditji_field_buckets.json`.
class PanditjiBuckets {
  PanditjiBuckets(this.doc);

  final Json doc;

  Map<String, Object?> get fieldMap => doc['fields']! as Json;

  Map<String, Object?> field(String name) => fieldMap[name]! as Json;

  String bucketOf(String name) => field(name)['bucket']! as String;

  List<Json> get activities => [
        for (final x in doc['activities']! as List<Object?>) x! as Json,
      ];

  List<String> questionsFor(String activity) {
    for (final row in activities) {
      if (row['id'] == activity) {
        return [
          for (final q in row['questions']! as List<Object?>) q! as String,
        ];
      }
    }
    throw ArgumentError.value(activity, 'activity');
  }

  /// Person slots for Whose event? Empty if the activity needs no chart.
  List<Json> peopleFor(String activity) {
    for (final row in activities) {
      if (row['id'] == activity) {
        return [
          for (final p in (row['people'] as List<Object?>?) ?? const [])
            p! as Json,
        ];
      }
    }
    throw ArgumentError.value(activity, 'activity');
  }
}

List<String> activityFields(UnifiedRules data, String activity) {
  final block = (data.doc['activity_fields']! as Json)[activity]! as Json;
  return [
    for (final f in (block['core'] as List<Object?>?) ?? const []) f! as String,
    for (final f in (block['extended'] as List<Object?>?) ?? const [])
      f! as String,
  ];
}

Map<String, Json> _clauseIndex(UnifiedRules data) {
  final idx = <String, Json>{};
  final acts = data.doc['activities']! as Json;
  for (final act in acts.values) {
    for (final raw in (act! as Json)['clauses']! as List<Object?>) {
      final cl = raw! as Json;
      idx[cl['id']! as String] = cl;
      final rec = cl['record'] as String?;
      if (rec != null && !idx.containsKey(rec)) {
        idx[rec] = cl;
      }
      final variant = cl['variant'] as Json?;
      if (variant != null &&
          variant['group'] is String &&
          variant['option'] is String) {
        idx.putIfAbsent('${variant['group']}::${variant['option']}', () => cl);
      }
    }
  }
  return idx;
}

List<String> _optionWorks(Json group, Json option, Map<String, Json> idx) {
  final works = <String>[];
  final members = (option['member_clause_ids'] as List<Object?>?) ?? const [];
  final gid = group['id']! as String;
  final oid = option['id']! as String;
  for (final cid in members) {
    final cl = idx[cid! as String] ?? idx['$gid::$oid'];
    final w = cl?['work'] as String?;
    if (w != null) works.add(w);
  }
  if (works.isEmpty) {
    final cl = idx['$gid::$oid'];
    final w = cl?['work'] as String?;
    if (w != null) works.add(w);
  }
  return works;
}

/// True when the option is only an unconditional all-families exemption
/// ('some say any time'). Available in Advanced; not the default.
bool _unconditionalStarExemption(Json option, Map<String, Json> idx) {
  final members = (option['member_clause_ids'] as List<Object?>?) ?? const [];
  if (members.isEmpty) return false;
  for (final cid in members) {
    final cl = idx[cid! as String];
    if (cl == null) return false;
    final fams = {
      ...(((cl['fams'] as List?) ?? (cl['families'] as List?) ?? const [])
          .map((e) => '$e')),
    };
    if (cl['effect'] != 'E' || !fams.contains('*') || cl['when'] != null) {
      return false;
    }
  }
  return true;
}

/// Pin one option per variant group: Arsha / sage-attributed first.
///
/// Late-only overlays lose to implicit NOT_ADOPTED. An unconditional
/// all-families exemption ('some say any time') also loses to silence.
Map<String, String> defaultVariantSelection(UnifiedRules data) {
  final idx = _clauseIndex(data);
  final out = <String, String>{};
  for (final raw in data.doc['groups']! as List<Object?>) {
    final g = raw! as Json;
    final scored = <({String id, int rank, bool implicit, int i})>[];
    final options = g['options']! as List<Object?>;
    for (var i = 0; i < options.length; i++) {
      final opt = options[i]! as Json;
      final works = _optionWorks(g, opt, idx);
      final implicit = opt['implicit'] == true ||
          (((opt['member_clause_ids'] as List?) ?? const []).isEmpty &&
              works.isEmpty);
      var rank = works.isEmpty
          ? 6
          : works.map(workRank).reduce((a, b) => a < b ? a : b);
      if (_unconditionalStarExemption(opt, idx)) {
        rank = 7;
      }
      scored.add(
          (id: opt['id']! as String, rank: rank, implicit: implicit, i: i));
    }
    final hasSilence = scored.any((s) => s.rank == 6);
    final early = scored.where((s) => s.rank <= 3).toList();
    final lateOnly = scored.where((s) => s.rank >= 4 && s.rank <= 5).toList();
    var ranked = scored;
    if (hasSilence && lateOnly.isNotEmpty && early.isEmpty) {
      ranked = scored.where((s) => s.rank == 6).toList();
    } else {
      final best = scored.map((s) => s.rank).reduce((a, b) => a < b ? a : b);
      ranked = scored.where((s) => s.rank == best).toList();
    }
    ranked.sort((a, b) {
      final ia = a.implicit ? 1 : 0;
      final ib = b.implicit ? 1 : 0;
      if (ia != ib) return ia - ib;
      return a.i - b.i;
    });
    out[g['id']! as String] = ranked.first.id;
  }
  return out;
}

RuleCfg panditjiCfg(
  UnifiedRules data, {
  Map<String, bool>? switches,
  bool includeExtended = true,
  bool includeSupplement = true,
  Map<String, String>? variantSelection,
  String yearBasis = 'birth',
  String reading = 'A',
  bool cancellationsOn = true,
  Map<String, String>? cancellations,
}) {
  final cancOpts = Map<String, String>.of(defaultCancellationOptions);
  if (cancellations != null) {
    cancOpts.addAll(cancellations);
  }
  return RuleCfg(
    switches: switches,
    includeExtended: includeExtended,
    includeSupplement: includeSupplement,
    variantSelection: variantSelection ?? defaultVariantSelection(data),
    yearBasis: yearBasis,
    reading: reading,
    cancellationsOn: cancellationsOn,
    cancellations: cancOpts,
  );
}

Json defaultCtx(UnifiedRules data, PanditjiBuckets buckets, String activity,
    {Json? genuine}) {
  final ctx = <String, Object?>{};
  for (final f in activityFields(data, activity)) {
    final meta = buckets.field(f);
    final bucket = meta['bucket']! as String;
    final kind = meta['kind'] as String?;
    if (bucket == 'DROP') {
      if (_trueDefaults.contains(f)) {
        ctx[f] = true;
      } else if (_other.contains(f)) {
        ctx[f] = 'other';
      } else if (kind == 'bool') {
        ctx[f] = false;
      }
    } else if (bucket == 'DEFAULT') {
      if (f == 'marriage.form') {
        continue;
      } else if (f == 'trade.side') {
        if (_tradeBuy.contains(activity)) ctx[f] = 'buy';
      } else if (f == 'loan.side' || f == 'loan.of_gold') {
        continue;
      } else if (f == 'journey.led_by_husband') {
        ctx[f] = activity == 'dviragamana';
      } else if (f == 'student.veda_study_finished') {
        ctx[f] = activity == 'keshanta';
      } else if (const {
        'upakarma.is_first',
        'pratishtha.is_reinstallation',
        'rite.with_simanta',
        'rite.with_upanayana',
        'travel.same_day_return',
      }.contains(f)) {
        ctx[f] = false;
      } else if (f == 'travel.is_long_journey' ||
          f == 'travel.over_one_gavyuti') {
        ctx[f] = true;
      } else if (_other.contains(f)) {
        ctx[f] = 'other';
      }
    }
  }
  if (_laterSamskara.contains(activity)) {
    ctx['upanayana.done'] = true;
  }
  if (genuine != null) {
    ctx.addAll(applyGenuine(genuine));
  }
  return ctx;
}

Json applyGenuine(Json genuine) {
  final out = Map<String, Object?>.of(genuine);
  final qs = (out.remove('questions') as Json?) ?? const {};
  if (qs.containsKey('birth')) {
    final b = (qs['birth'] as Json?) ?? const {};
    if (b['date'] != null) {
      final ev = Map<String, Object?>.of((out['events'] as Json?) ?? const {});
      ev['birth'] = b['date'];
      out['events'] = ev;
    }
    const map = {
      'nakshatra': 'janma.nakshatra',
      'moon_sign': 'janma.moon_sign',
      'tithi_number': 'janma.tithi_number',
      'masa': 'janma.masa',
      'sex': 'subject.sex',
    };
    for (final e in map.entries) {
      if (b[e.key] != null) out[e.value] = b[e.key];
    }
  }
  // never apply tradition, ritukala, travel kind, standalone sex,
  // or an upanayana date from a saved answer. The common sutra-agreed
  // (Don't-know) path is always used.
  if (qs.containsKey('pregnancy')) {
    final p = (qs['pregnancy'] as Json?) ?? const {};
    if (p['month'] != null) out['pm'] = p['month']! as int;
    if (p['first'] != null) {
      out['first'] = p['first']! as bool;
      out['pregnancy.is_first'] = p['first']! as bool;
    }
  }
  if (qs['direction'] != null && '${qs['direction']}'.isNotEmpty) {
    final d = normalizeDirection(qs['direction']);
    if (d != null) out['dir'] = d;
  }
  final destCity = qs['destination_city'];
  if (destCity != null && '$destCity'.trim().isNotEmpty) {
    out['_destination_city'] = '$destCity'.trim();
  }
  if (qs.containsKey('depart_return')) {
    final d = (qs['depart_return'] as Json?) ?? const {};
    final ev = Map<String, Object?>.of((out['events'] as Json?) ?? const {});
    if (d['departure'] != null) ev['departure'] = d['departure'];
    if (d['return'] != null) ev['return'] = d['return'];
    if (ev.isNotEmpty) out['events'] = ev;
  }
  if (qs['marriage_date'] != null) {
    final ev = Map<String, Object?>.of((out['events'] as Json?) ?? const {});
    ev['marriage'] = qs['marriage_date'];
    out['events'] = ev;
  }
  if (qs['death'] != null) {
    final d = qs['death'];
    if (d == true) {
      out['pratikula.active'] = true;
    } else if (d is Map) {
      final m = Map<String, Object?>.from(d);
      if (m['active'] == true || m['date'] != null) {
        out['pratikula.active'] = true;
      }
      if (m['relation'] != null) out['pratikula.relation'] = m['relation'];
      if (m['date'] != null) {
        final ev =
            Map<String, Object?>.of((out['events'] as Json?) ?? const {});
        ev['death'] = m['date'];
        out['events'] = ev;
      }
    }
  }
  return out;
}

Json regionFlags(double lat, double lon) {
  final out = <String, Object?>{
    'region.ganga_godavari_band': kGodavariLat < lat && lat < kGangaLat,
    'region.godavari_bhagirathi_band':
        kGodavariLat < lat && lat < kBhagirathiLat,
    'region.north_bhagirathi_or_south_godavari':
        lat > kBhagirathiLat || lat < kGodavariLat,
  };
  for (final b in _regionBoxes) {
    if (lat >= b.$2 && lat <= b.$3 && lon >= b.$4 && lon <= b.$5) {
      out['region.name'] = b.$1;
      break;
    }
  }
  return out;
}

int monthsBetween((int, int, int) civil, (int, int, int) start) {
  var months = (civil.$1 - start.$1) * 12 + (civil.$2 - start.$2);
  if (civil.$3 < start.$3) months -= 1;
  return months < 0 ? 0 : months;
}

/// Current year of life (1-based) on [civil] from a kundli-style birth.
int yearOrdinalFromBirth(Json birth, (int, int, int) civil) {
  final start = (
    (birth['year']! as num).toInt(),
    (birth['month']! as num).toInt(),
    (birth['day']! as num).toInt(),
  );
  return monthsBetween(civil, start) ~/ 12 + 1;
}

(int, int, int)? _ymd(Object? v) {
  if (v == null) return null;
  if (v is List && v.length >= 3) {
    return (v[0] as int, v[1] as int, v[2] as int);
  }
  if (v is (int, int, int)) return v;
  return null;
}

Json autoFacts(
  String activity, {
  Json? facts,
  Json? place,
  Json? ctx,
  (int, int, int)? civil,
  Sky? sky,
  double? s,
}) {
  final out = <String, Object?>{};
  if (_entry.containsKey(activity)) {
    out['entry.type'] = _entry[activity];
    out['entry.house_is_new'] =
        activity == 'griha_pravesh_new' || activity == 'bride_entry';
    if (activity == 'vastu_shanti' || activity == 'griha_pravesh_new') {
      out['house.not_yet_occupied'] = true;
    }
  }
  if (activity == 'vastu_shanti') {
    out['house.not_yet_occupied'] = true;
  }
  if (activity == 'bride_entry') {
    out['entry.house_is_new'] = true;
  }
  if (place != null) {
    out.addAll(regionFlags(
      (place['latitude']! as num).toDouble(),
      (place['longitude']! as num).toDouble(),
    ));
  }
  if (facts != null) {
    if (facts['sankranti'] != null) {
      out['day.is_surya_sankranti'] = facts['sankranti'] == true;
    }
    if (facts.containsKey('day')) {
      out['sun.has_risen'] = facts['day'] == true;
    }
    const planets = {
      'jupiter_asta': 'planet.jupiter_asta',
      'venus_asta': 'planet.venus_asta',
      'mars_asta': 'planet.mars_asta',
      'mercury_asta': 'planet.mercury_asta',
    };
    for (final e in planets.entries) {
      if (facts[e.key] != null) out[e.value] = facts[e.key] == true;
    }
    if (facts['jupiter_asta'] != null && facts['venus_asta'] != null) {
      out['planet.jupiter_or_venus_asta'] =
          facts['jupiter_asta'] == true || facts['venus_asta'] == true;
    }
  }
  if (sky != null && s != null) {
    final dir = (ctx?['dir'] as String?) ?? (out['dir'] as String?);
    out.addAll(skyAutoFacts(sky, s, facts, direction: dir));
  }
  if (out['dir'] == null && ctx?['dir'] == null) {
    final city = ctx?['_destination_city'] as String?;
    if (city != null && place != null) {
      final d = directionFromCity(
        (place['latitude']! as num).toDouble(),
        (place['longitude']! as num).toDouble(),
        city,
      );
      if (d != null) out['dir'] = d;
    }
  }
  if (activity == 'bride_entry') {
    final ev = Map<String, Object?>.of(
        (ctx?['events'] as Json?) ?? (out['events'] as Json?) ?? const {});
    if (ev['marriage'] != null && ev['departure'] == null) {
      ev['departure'] = ev['marriage'];
      out['events'] = ev;
    }
  }
  final ev = (ctx?['events'] as Json?) ?? const {};
  final civ = civil ?? _ymd(facts?['civil']);
  final birth = _ymd(ev['birth']);
  if (civ != null && birth != null) {
    final months = monthsBetween(civ, birth);
    final years = months ~/ 12;
    final days = DateTime.utc(civ.$1, civ.$2, civ.$3)
        .difference(DateTime.utc(birth.$1, birth.$2, birth.$3))
        .inDays;
    out['birth.one_month_elapsed'] = months >= 1;
    out['birth.one_year_elapsed'] = years >= 1;
    out['birth.sutaka_ended'] = months >= 1 || days >= 11;
    out['am'] = months;
    out['ams'] = months;
    out['amo'] = months;
    out['child.over_five_years'] = years >= 5;
    out['subject.year_ordinal_from_birth'] = years + 1;
    out['girl.year_ordinal_from_birth'] = years + 1;
    out['groom.year_ordinal_from_birth'] = years + 1;
    out['janma.is_birthday'] =
        civ.$2 == birth.$2 && civ.$3 == birth.$3 && days > 0;
    out['child.day_of_month_ordinal'] = days + 1;
    out['child.fortnight_ordinal'] = days ~/ 15 + 1;
  }
  final marriage = _ymd(ev['marriage']);
  if (civ != null && marriage != null) {
    final months = monthsBetween(civ, marriage);
    final years = months ~/ 12;
    out['marriage.months_elapsed_ordinal'] = months;
    out['marriage.month_ordinal'] = months + 1;
    out['marriage.year_ordinal'] = years + 1;
    out['marriage.month_ordinal_is_odd'] = (months + 1).isOdd;
    out['marriage.year_ordinal_is_odd'] = (years + 1).isOdd;
    out['marriage.more_than_a_month_ago'] = months >= 1;
    out['marriage.within_first_year'] = years < 1;
  }
  final dep = _ymd(ev['departure']);
  if (civ != null && dep != null) {
    out['departure.month_ordinal'] = monthsBetween(civ, dep) + 1;
  }
  final upa = _ymd(ev['upanayana']);
  if (civ != null && upa != null) {
    final months = monthsBetween(civ, upa);
    out['upanayana.six_months_elapsed'] = months >= 6;
    out['upanayana.one_year_elapsed'] = months >= 12;
    out['upanayana.done'] = true;
    out['upanayana.is_overdue'] = months >= 12;
  }
  final death = _ymd(ev['death']);
  if (civ != null && death != null) {
    final months = monthsBetween(civ, death);
    out['pratikula.months_since_death'] = months;
    out['pratikula.years_since_death'] = months ~/ 12;
    out['pratikula.ritus_since_death'] = months ~/ 2;
    out['pratikula.active'] = true;
  }
  final pm = ctx?['pm'];
  if (pm is int) {
    out['pms'] = pm;
    out['pmo'] = pm;
    out['pmc'] = pm;
  }
  final varna = ctx?['performer.varna'];
  if (varna == 'brahmana' || varna == 'kshatriya' || varna == 'vaishya') {
    out['performer.is_dvija'] = true;
  } else if (varna != null) {
    out['performer.is_dvija'] = false;
  }
  return out;
}

Json buildCtx(
  UnifiedRules data,
  PanditjiBuckets buckets,
  String activity, {
  Json? facts,
  Json? place,
  Json? genuine,
  (int, int, int)? civil,
  Sky? sky,
  double? s,
}) {
  final ctx = defaultCtx(data, buckets, activity, genuine: genuine);
  final auto = autoFacts(
    activity,
    facts: facts,
    place: place,
    ctx: ctx,
    civil: civil,
    sky: sky,
    s: s,
  );
  for (final e in auto.entries) {
    ctx[e.key] = e.value;
  }
  return ctx;
}

double jdOfBirth(Json birth) {
  final map = <String, Object>{
    'year': (birth['year']! as num).toInt(),
    'month': (birth['month']! as num).toInt(),
    'day': (birth['day']! as num).toInt(),
    'hour': (birth['hour'] as num?)?.toInt() ?? 0,
    'minute': (birth['minute'] as num?)?.toInt() ?? 0,
    'second': (birth['second'] as num?)?.toInt() ?? 0,
    'timezone': '${birth['timezone'] ?? 'Asia/Kolkata'}',
    if (birth['latitude'] != null)
      'latitude': (birth['latitude']! as num).toDouble(),
    if (birth['longitude'] != null)
      'longitude': (birth['longitude']! as num).toDouble(),
  };
  return toJdUtc(map).$1;
}

final Map<(String, String, double, int), Json> _birthCharts = {};

/// Janma rashi, nakshatra, tithi and birth date from a kundli-style birth map.
Json chartFromBirth(Json birth) {
  final String repr;
  try {
    repr = pyRepr(birth);
  } on UnsupportedError {
    return _chartFromBirth(birth);
  }
  final key = (
    repr,
    config.ayanamsa,
    config.ayanamsaDeg,
    jme.engineGeneration,
  );
  var hit = _birthCharts[key];
  if (hit == null) {
    hit = _chartFromBirth(birth);
    if (_birthCharts.length >= 128) {
      _birthCharts.clear();
    }
    _birthCharts[key] = hit;
  }
  return Map<String, Object?>.of(hit);
}

Json _chartFromBirth(Json birth) {
  final y = (birth['year']! as num).toInt();
  final mo = (birth['month']! as num).toInt();
  final d = (birth['day']! as num).toInt();
  final jd = jdOfBirth(birth);
  final tnum = (karanaNum(jd) + 1) ~/ 2;
  return {
    'janma.nakshatra': nakNames[nakOf(jd, jme.moon)],
    'janma.moon_sign': signNames[signOf(jd, jme.moon)],
    'janma.tithi_number': tnum,
    'events.birth': [y, mo, d],
  };
}

/// Defaults, AUTO facts and janma fields from Whose-event? charts.
Json ctxFromPeople(
  UnifiedRules data,
  PanditjiBuckets buckets,
  String activity,
  Map<String, Json> people, {
  Json? genuine,
  Json? place,
  Json? facts,
  (int, int, int)? civil,
}) {
  final g = Map<String, Object?>.of(genuine ?? const {});
  final events = Map<String, Object?>.of((g['events'] as Json?) ?? const {});
  Json? primary;
  for (final slot in const ['doer', 'child', 'mother', 'bride', 'groom']) {
    if (people[slot] != null) {
      primary = people[slot];
      break;
    }
  }
  if (primary != null) {
    final ch = chartFromBirth(primary);
    for (final e in ch.entries) {
      if (e.key != 'events.birth') g[e.key] = e.value;
    }
    events['birth'] = ch['events.birth'];
    final sex = '${primary['gender'] ?? primary['sex'] ?? ''}';
    final s = sex.toLowerCase();
    if (s == 'male' || s == 'boy' || s == 'm') {
      g['subject.sex'] = 'male';
      g['child.sex'] = 'male';
    } else if (s == 'female' || s == 'girl' || s == 'f') {
      g['subject.sex'] = 'female';
      g['child.sex'] = 'female';
    }
  }
  final bride = people['bride'];
  final groom = people['groom'];
  if (bride != null && groom != null) {
    final b = chartFromBirth(bride);
    final gr = chartFromBirth(groom);
    final bs = b['janma.moon_sign'] as String?;
    final gs = gr['janma.moon_sign'] as String?;
    if (bs != null && gs != null) {
      g['couple.moon_sign_distance'] =
          (signNames.indexOf(gs) - signNames.indexOf(bs)) % 12;
    }
  }
  if (events.isNotEmpty) g['events'] = events;
  final ctx = buildCtx(data, buckets, activity,
      facts: facts, place: place, genuine: g, civil: civil);
  // Year-of-life fields must come from the person they name, not only
  // from the primary chart copied into events.birth.
  if (civil != null) {
    final girl = people['bride'] ?? people['child'] ?? people['girl'];
    if (girl != null) {
      ctx['girl.year_ordinal_from_birth'] = yearOrdinalFromBirth(girl, civil);
    }
    final groomPerson = people['groom'];
    if (groomPerson != null) {
      ctx['groom.year_ordinal_from_birth'] =
          yearOrdinalFromBirth(groomPerson, civil);
    }
    if (primary != null) {
      ctx['subject.year_ordinal_from_birth'] =
          yearOrdinalFromBirth(primary, civil);
    }
  }
  return ctx;
}
