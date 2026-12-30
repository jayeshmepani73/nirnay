/// Classical vivah dosha cancellations (Arsha-first defaults, variants as options).
///
/// Port of astrology's vivah_cancellations.py: pure data tables and
/// deterministic evaluation over an already-computed instant's facts,
/// context, and planetary positions.
library;

import 'dart:collection';

import '../../../../astronomy/ephemeris.dart' show setAyanamsaForJd;
import '../../../../astronomy/jme_compat.dart' as jme;
import '../../../../astronomy/retro_combust.dart'
    show computeRetrogradeAndCombust;
import 'classifier.dart' show Json;
import 'exact.dart' show cutPart;
import 'rule_classifier.dart' show RuleCfg;
import 'sky.dart' show Sky;

const List<String> cancellationSigns = [
  'Aries',
  'Taurus',
  'Gemini',
  'Cancer',
  'Leo',
  'Virgo',
  'Libra',
  'Scorpio',
  'Sagittarius',
  'Capricorn',
  'Aquarius',
  'Pisces',
];

final Map<String, int> _signIndex = {
  for (var i = 0; i < cancellationSigns.length; i++) cancellationSigns[i]: i,
};

/// Whole-sign planetary lordship (0=Aries .. 11=Pisces).
const List<String> _signLord = [
  'Mars',
  'Venus',
  'Mercury',
  'Moon',
  'Sun',
  'Mercury',
  'Venus',
  'Mars',
  'Jupiter',
  'Saturn',
  'Saturn',
  'Jupiter',
];

const Map<String, Set<int>> _ownSigns = {
  'Sun': {4},
  'Moon': {3},
  'Mars': {0, 7},
  'Mercury': {2, 5},
  'Jupiter': {8, 11},
  'Venus': {1, 6},
  'Saturn': {9, 10},
};

const Map<String, int> _exaltationSign = {
  'Sun': 0, // Aries
  'Moon': 1, // Taurus
  'Mars': 9, // Capricorn
  'Mercury': 5, // Virgo
  'Jupiter': 3, // Cancer
  'Venus': 11, // Pisces
  'Saturn': 6, // Libra
};

const Map<String, int> _debilitationSign = {
  'Sun': 6, // Libra
  'Moon': 7, // Scorpio
  'Mars': 3, // Cancer
  'Mercury': 11, // Pisces
  'Jupiter': 9, // Capricorn
  'Venus': 5, // Virgo
  'Saturn': 0, // Aries
};

/// Natural friendships (Naisargika Maitri).
const Map<String, Set<String>> _friends = {
  'Sun': {'Moon', 'Mars', 'Jupiter'},
  'Moon': {'Sun', 'Mercury'},
  'Mars': {'Sun', 'Moon', 'Jupiter'},
  'Mercury': {'Sun', 'Venus'},
  'Jupiter': {'Sun', 'Moon', 'Mars'},
  'Venus': {'Mercury', 'Saturn'},
  'Saturn': {'Mercury', 'Venus'},
};

const Map<String, Set<String>> _enemies = {
  'Sun': {'Venus', 'Saturn'},
  'Moon': <String>{},
  'Mars': {'Mercury'},
  'Mercury': {'Moon'},
  'Jupiter': {'Mercury', 'Venus'},
  'Venus': {'Sun', 'Moon'},
  'Saturn': {'Sun', 'Moon', 'Mars'},
};

/// Benefic signs (owned by Moon, Mercury, Jupiter, Venus).
const Set<int> _beneficSigns = {1, 2, 3, 5, 6, 8, 11};

/// Garuda Purana 1.59.44-45 Siddhi yogas (weekday, nakshatra).
const Set<(String, String)> _siddhiYogas = {
  ('Sunday', 'Hasta'),
  ('Monday', 'Mrigashira'),
  ('Tuesday', 'Ashvini'),
  ('Wednesday', 'Anuradha'),
  ('Thursday', 'Pushya'),
  ('Friday', 'Revati'),
  ('Saturday', 'Rohini'),
};

/// Vishti karana numbers (1..60): odd = first half of tithi, even = second half.
const Set<int> _vishtiKaranaNums = {8, 15, 22, 29, 36, 43, 50, 57};

/// Eastern regions for Godhuli per Narada Samhita 29.145.
const Set<String> _easternRegions = {'kalinga', 'gauda', 'magadha'};

/// 1 ghati = 24 minutes = 1/60 day; half ghati = 12 minutes = 1/120 day.
const double _halfGhatiDays = 1.0 / 120.0;
const double _threeGhatisDays = 3.0 / 60.0;

const Set<int> _kendraHouses = {1, 4, 7, 10};
const Set<int> _kendraTrikonaHouses = {1, 4, 5, 7, 9, 10};

/// Default cancellation options (Arsha-first).
const Map<String, String> defaultCancellationOptions = {
  'blanket_benefic_houses':
      'kendra', // "kendra" (Arsha) | "kendra_trikona" (MC 6.89-91)
  'mahadosha_guard': 'strict', // "strict" (Arsha) | "permissive"
  'godhuli_mode':
      'eastern_only', // "eastern_only" (Arsha NS 29.145) | "all_regions" | "off"
  'vishti_cancellation_mode': 'mc_1_44', // "mc_1_44" | "tail_only" | "off"
  'siddhi_yoga_mode':
      'on', // "on" (Arsha GP 1.59.44-45) | "exclude_thu_pushya" | "off"
};

/// Factors that represent ordinary panchanga / lagna / muhurta faults (non-mahadosha).
const Set<String> _godhuliTargetFactors = {
  'nakshatra',
  'tithi',
  'karana',
  'karana+tithi',
  'lagna',
  'yoga',
  'vara',
  'time',
  'time+vara',
  'tithi+vara',
  'vara+nakshatra',
  'tithi+nakshatra',
};

const Set<String> _kuyogaFactors = {
  'tithi+vara',
  'vara+nakshatra',
  'tithi+nakshatra',
  'yoga',
};

/// Factor names that are mahadoshas under strict Arsha guard.
const Set<String> _strictMahadoshaFactors = {
  'hari',
  'adhika',
  'kshaya_paksha',
  'pratikula',
  'event_day',
  'jupiter',
};

const Set<String> _permissiveMahadoshaFactors = {
  'pratikula',
};

/// True when vivah dosha cancellations are enabled (default True).
bool cancellationsEnabled(RuleCfg? cfg) {
  if (cfg == null) return true;
  return cfg.cancellationsOn;
}

/// Resolved cancellation options with Arsha-first defaults.
Map<String, String> cancellationOptions(RuleCfg? cfg) {
  final opts = Map<String, String>.of(defaultCancellationOptions);
  final given = cfg?.cancellations;
  if (given != null) {
    given.forEach((k, v) {
      if (opts.containsKey(k)) opts[k] = v;
    });
  }
  return opts;
}

// ---------------------------------------------------------------------------
// Planetary positions, dignity, strength, and aspects (exact sidereal)
// ---------------------------------------------------------------------------

/// Sidereal navamsha sign index (0..11) from longitude in degrees.
int navamshaSignOf(double lonDeg) =>
    (((lonDeg % 360.0) * 9.0 / 30.0).toInt()) % 12;

/// Whole-sign house (1..12) of planet from lagna.
int houseFrom(int lagnaIdx, int planetSignIdx) =>
    (planetSignIdx - lagnaIdx) % 12 + 1;

bool isInEnemySign(String planet, int signIdx) {
  final lord = _signLord[signIdx];
  return (_enemies[planet] ?? const <String>{}).contains(lord);
}

bool isInFriendSign(String planet, int signIdx) {
  final lord = _signLord[signIdx];
  return (_friends[planet] ?? const <String>{}).contains(lord);
}

bool isOwnExaltOrFriend(String planet, int signIdx) =>
    (_ownSigns[planet] ?? const <int>{}).contains(signIdx) ||
    _exaltationSign[planet] == signIdx ||
    isInFriendSign(planet, signIdx);

/// Python truthiness.
bool _truthy(Object? x) {
  if (x == null || x == false) return false;
  if (x == true) return true;
  if (x is num) return x != 0;
  if (x is String) return x.isNotEmpty;
  if (x is Iterable) return x.isNotEmpty;
  if (x is Map) return x.isNotEmpty;
  return true;
}

/// True when Jupiter, Venus, or Mercury is not combust and not debilitated.
bool isStrongBenefic(String planet, Json? info) {
  if (!const {'Jupiter', 'Venus', 'Mercury'}.contains(planet) ||
      info == null ||
      info.isEmpty) {
    return false;
  }
  if (_truthy(info['is_combust'])) return false;
  final signIdx = info['sign_idx'];
  if (signIdx == null) return false;
  return _debilitationSign[planet] != signIdx;
}

/// Graha drishti: 7th for all planets, plus 5th/9th for Jupiter, 4th/8th for
/// Mars, 3rd/10th for Saturn.
bool planetAspectsSign(String planet, int fromSign, int targetSign) {
  final diff = (targetSign - fromSign) % 12 + 1;
  if (diff == 1 || diff == 7) return true;
  if (planet == 'Jupiter' && (diff == 5 || diff == 9)) return true;
  if (planet == 'Mars' && (diff == 4 || diff == 8)) return true;
  if (planet == 'Saturn' && (diff == 3 || diff == 10)) return true;
  return false;
}

double _mod360(double x) => x % 360.0;

/// Exact planetary states using cached auto_sky longitudes + exact sky
/// timelines. Falls back to [planetSnapshot] only when auto_sky
/// _planet_lons is absent.
Map<String, Json> _planetsFromCtxOrSky(
  Sky sky,
  double jd,
  Json facts,
  Json ctx,
) {
  final raw = ctx['_planet_lons'];
  if (raw is! Map) return planetSnapshot(jd);
  final lons = raw;

  // Exact Moon sign & navamsha from sky.pada (0..107: 9 padas per sign, mod 12 = navamsha).
  final pada = Sky.at(sky.pada, jd);
  final moonSidx = (pada ~/ 9) % 12;
  final moonNidx = pada % 12;

  // Exact Sun & Jupiter signs from sky timelines (or facts).
  final sunSidx = Sky.at(sky.sunSign, jd);
  final jupSidx = Sky.at(sky.jupSign, jd);

  Json row(String name, {int? fallbackSidx, String? combustKey}) {
    final lon = lons[name];
    late final double fl;
    late final int sidx;
    late final int nidx;
    if (lon != null) {
      fl = _mod360((lon as num).toDouble());
      sidx = fallbackSidx ?? (fl ~/ 30.0) % 12;
      nidx = navamshaSignOf(fl);
    } else {
      fl = 0.0;
      sidx = fallbackSidx ?? 0;
      nidx = sidx;
    }
    return {
      'lon': fl,
      'sign_idx': sidx,
      'sign': cancellationSigns[sidx],
      'nav_idx': nidx,
      'is_combust': combustKey != null && _truthy(ctx[combustKey]),
      'is_retrograde': false,
    };
  }

  final moonLon = lons['Moon'];
  final moonLonF = (moonLon == null || (moonLon is num && moonLon == 0))
      ? 0.0
      : (moonLon as num).toDouble();
  return {
    'Sun': {
      'lon': sunSidx * 30.0,
      'sign_idx': sunSidx,
      'sign': cancellationSigns[sunSidx],
      'nav_idx': sunSidx,
      'is_combust': false,
      'is_retrograde': false,
    },
    'Moon': {
      'lon': _mod360(moonLonF),
      'sign_idx': moonSidx,
      'sign': cancellationSigns[moonSidx],
      'nav_idx': moonNidx,
      'is_combust': false,
      'is_retrograde': false,
    },
    'Mars': row('Mars', combustKey: 'planet.mars_asta'),
    'Mercury': row('Mercury', combustKey: 'planet.mercury_asta'),
    'Jupiter': row('Jupiter',
        fallbackSidx: jupSidx, combustKey: 'planet.jupiter_asta'),
    'Venus': row('Venus', combustKey: 'planet.venus_asta'),
    'Saturn': row('Saturn'),
  };
}

final Map<double, Map<String, Json>> _snapshotCache = {};
final List<double> _snapshotOrder = [];
final Map<(double, String), Map<String, Json>> _selectedCache = {};
int _snapshotEngine = -1;

/// Exact sidereal sign, navamsha, combustion, and retrograde state at [jd].
Map<String, Json> planetSnapshot(double jd) {
  _checkSnapshotEngine();
  final hit = _snapshotCache[jd];
  if (hit != null) return hit;
  final out = _planetSnapshot(jd, null);
  if (_snapshotCache.length >= 4096) {
    final old = _snapshotOrder.removeAt(0);
    _snapshotCache.remove(old);
  }
  _snapshotCache[jd] = out;
  _snapshotOrder.add(jd);
  return out;
}

void _checkSnapshotEngine() {
  final engine = jme.engineGeneration;
  if (engine != _snapshotEngine) {
    _snapshotCache.clear();
    _snapshotOrder.clear();
    _selectedCache.clear();
    _snapshotEngine = engine;
  }
}

Map<String, Json> _selectedPlanets(double jd, Set<String> needed) {
  _checkSnapshotEngine();
  final key = (jd, (needed.toList()..sort()).join(','));
  final hit = _selectedCache.remove(key);
  if (hit != null) {
    _selectedCache[key] = hit;
    return hit;
  }
  final out = _planetSnapshot(jd, needed);
  if (_selectedCache.length >= 4096) {
    _selectedCache.remove(_selectedCache.keys.first);
  }
  _selectedCache[key] = out;
  return out;
}

Map<String, Json> _planetSnapshot(double jd, Set<String>? needed) {
  setAyanamsaForJd(jd);
  final Map<String, Map<String, Object?>> rcData;
  if (needed == null) {
    rcData = computeRetrogradeAndCombust(jd);
  } else if (needed.any((n) => n != 'Sun')) {
    rcData = computeRetrogradeAndCombust(jd, only: needed);
  } else {
    rcData = {};
  }
  final out = <String, Json>{};

  if (needed == null || needed.contains('Sun')) {
    final sunLon =
        _mod360(jme.calcUt(jd, jme.sun, jme.flgJme | jme.flgSidereal).$1[0]);
    out['Sun'] = {
      'lon': sunLon,
      'sign_idx': (sunLon ~/ 30.0) % 12,
      'sign': cancellationSigns[(sunLon ~/ 30.0) % 12],
      'nav_idx': navamshaSignOf(sunLon),
      'is_combust': false,
      'is_retrograde': false,
    };
  }

  for (final (name, body) in [
    ('Moon', jme.moon),
    ('Mars', jme.mars),
    ('Mercury', jme.mercury),
    ('Jupiter', jme.jupiter),
    ('Venus', jme.venus),
    ('Saturn', jme.saturn),
  ]) {
    if (needed != null && !needed.contains(name)) {
      continue;
    }
    final row = rcData[name] ?? const <String, Object?>{};
    double lon;
    final rl = row['lon'];
    if (rl == null) {
      lon = _mod360(jme.calcUt(jd, body, jme.flgJme | jme.flgSidereal).$1[0]);
    } else {
      lon = _mod360((rl as num).toDouble());
    }
    final sidx = (lon ~/ 30.0) % 12;
    out[name] = {
      'lon': lon,
      'sign_idx': sidx,
      'sign': cancellationSigns[sidx],
      'nav_idx': navamshaSignOf(lon),
      'is_combust': _truthy(row['is_combust']),
      'is_retrograde': _truthy(row['is_retrograde']),
    };
  }
  return out;
}

const Set<String> _snapshotPlanets = {
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
};

/// Exact planet states, computed on first access and batched when possible.
class _LazyPlanets extends MapBase<String, Json> {
  _LazyPlanets(this.jd, this.expected);

  final double jd;
  final Set<String> expected;
  bool started = false;
  final Map<String, Json> _data = {};

  Json? _resolve(Object? name) {
    if (_data.containsKey(name)) {
      return _data[name];
    }
    if (name is! String || !_snapshotPlanets.contains(name)) {
      return null;
    }
    final Set<String> batch;
    if (!started) {
      started = true;
      batch = {...expected, name};
    } else {
      batch = {name};
    }
    _data.addAll(_selectedPlanets(jd, batch));
    return _data[name];
  }

  @override
  Json? operator [](Object? key) => _resolve(key);

  @override
  void operator []=(String key, Json value) => _data[key] = value;

  @override
  void clear() => _data.clear();

  @override
  Iterable<String> get keys => _data.keys;

  @override
  Json? remove(Object? key) => _data.remove(key);
}

/// One planet's state, read only when a condition needs one of its fields.
class _DeferredPlanet extends MapBase<String, Object?> {
  _DeferredPlanet(this.planets, this.name);

  final _LazyPlanets planets;
  final String name;
  final Json _data = {};

  void _load() {
    if (_data.isEmpty) {
      _data.addAll(planets[name]!);
    }
  }

  @override
  Object? operator [](Object? key) {
    _load();
    return _data[key];
  }

  @override
  bool containsKey(Object? key) {
    _load();
    return _data.containsKey(key);
  }

  @override
  void operator []=(String key, Object? value) {
    _load();
    _data[key] = value;
  }

  @override
  void clear() => _data.clear();

  @override
  Iterable<String> get keys {
    _load();
    return _data.keys;
  }

  @override
  Object? remove(Object? key) {
    _load();
    return _data.remove(key);
  }
}

// ---------------------------------------------------------------------------
// Vishti / Godhuli / Yama helpers
// ---------------------------------------------------------------------------

/// If [jd] lies in a Vishti karana, return (karana_num, start_jd, end_jd).
(int, double, double)? vishtiSpanAt(Sky sky, double jd) {
  final tl = sky.karana;
  var lo = 0;
  var hi = tl.length;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (tl[mid].$1 <= jd) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  final i = lo - 1;
  if (i < 0) return null;
  final knum = tl[i].$2;
  if (!_vishtiKaranaNums.contains(knum)) return null;
  final start = tl[i].$1;
  final end = i + 1 < tl.length ? tl[i + 1].$1 : sky.pad.$2;
  return (knum, start, end);
}

/// True when [jd] is in the classical Godhuli window around sunset.
///
/// Half a ghati (12 min) before sunset to half a ghati (12 min) after sunset;
/// on Thursday after sunset only, and on Saturday before sunset only
/// (Muhurta Chintamani 6.100-102).
bool isInGodhuli(Sky sky, double jd, String vara) {
  final (_, sset, _, _) = sky.dayOf(jd);
  if (sset == null) return false;
  if (vara == 'Thursday') {
    return sset <= jd && jd < sset + _halfGhatiDays;
  }
  if (vara == 'Saturday') {
    return sset - _halfGhatiDays <= jd && jd < sset;
  }
  return (sset - _halfGhatiDays) <= jd && jd < (sset + _halfGhatiDays);
}

/// True during daytime after the first yama (first quarter of sunrise..sunset).
bool isAfterFirstYama(Sky sky, double jd) {
  final (rise, sset, _, _) = sky.dayOf(jd);
  if (sset == null) return false;
  final yama1End = cutPart(rise, sset, 1, 4);
  return yama1End <= jd && jd < sset;
}

// ---------------------------------------------------------------------------
// Boundary cuts for exact window scanning
// ---------------------------------------------------------------------------

/// Exact transition instants for all vivah cancellation triggers in
/// (startJd, endJd).
List<double> cancellationCuts(
  Sky sky,
  double startJd,
  double endJd,
  RuleCfg? cfg,
) {
  if (!cancellationsEnabled(cfg)) return [];
  final pts = <double>{};

  void add(double t) {
    if (startJd < t && t < endJd) pts.add(t);
  }

  // 1. Every lagna & navamsha transition (benefic in kendra/trikona,
  //    vargottama lagna, lagna aspect, godhuli Moon/Mars houses).
  final asc = sky.asc;
  if (asc != null && asc.isNotEmpty) {
    for (final (jd, _) in asc.skip(1)) {
      add(jd);
    }
  }

  // 2. Every Moon navamsha transition (sky.pada) for Moon navamsha rules.
  for (final (jd, _) in sky.pada.skip(1)) {
    add(jd);
  }

  // 3. Sunrise-day cuts: Abhijit (8th of 15 day muhurtas), 1st yama end,
  //    and Godhuli (sunset +/- 12 min).
  for (final (jd, kind, _) in sky.events) {
    if (kind != 'rise') continue;
    final (r, st, _, _) = sky.dayOf(jd);
    if (st == null) continue;
    add(cutPart(r, st, 7, 15));
    add(cutPart(r, st, 8, 15));
    add(cutPart(r, st, 1, 4));
    add(st - _halfGhatiDays);
    add(st);
    add(st + _halfGhatiDays);
  }

  // 4. Vishti tail start (last 3 ghatis = 72 min before Vishti end).
  final tl = sky.karana;
  for (var idx = 0; idx < tl.length; idx++) {
    final (kStart, kVal) = tl[idx];
    if (!_vishtiKaranaNums.contains(kVal)) continue;
    final kEnd = idx + 1 < tl.length ? tl[idx + 1].$1 : sky.pad.$2;
    final tailStart = kEnd - _threeGhatisDays;
    if (tailStart > kStart) add(tailStart);
    add(kStart);
    add(kEnd);
  }

  return pts.toList()..sort();
}

// ---------------------------------------------------------------------------
// Mahadosha detection
// ---------------------------------------------------------------------------

bool _has(Json m, String k) => _truthy(m[k]);

/// True when [fac] represents an uncancellable mahadosha under [guardMode].
bool _factorIsMahadosha(
  String fac,
  Json facts,
  Json ctx,
  List<String> vetoes,
  String guardMode,
) {
  final parts = fac.split('+').toSet();
  if (guardMode == 'permissive') {
    if (parts.intersection(_permissiveMahadoshaFactors).isNotEmpty) {
      return true;
    }
    if (_has(ctx, 'day.has_eclipse') || _has(ctx, 'day.has_solar_eclipse')) {
      if (parts.intersection(const {'condition', 'time', 'day'}).isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  // Strict Arsha guard (Narada Samhita 29.148; Narada Purana 1.56.445, 452-453, 460-462, 471).
  if (parts.intersection(_strictMahadoshaFactors).isNotEmpty) return true;
  if (parts.contains('season')) {
    if (_has(facts, 'hari') ||
        _has(facts, 'adhika') ||
        _has(ctx, 'masa.is_kshaya')) {
      return true;
    }
  }
  if (parts.contains('planet_state')) {
    if (_has(ctx, 'planet.jupiter_asta') ||
        _has(ctx, 'planet.venus_asta') ||
        _has(ctx, 'planet.jupiter_or_venus_asta') ||
        _has(ctx, 'planet.jupiter_or_venus_asta_bala_vrddha')) {
      return true;
    }
  }
  if (parts.contains('condition')) {
    if (_has(ctx, 'day.has_eclipse') ||
        _has(ctx, 'day.has_solar_eclipse') ||
        _has(ctx, 'pratikula.active')) {
      return true;
    }
  }
  if (parts.contains('nakshatra') || parts.contains('tithi')) {
    if (vetoes.any((cid) => cid.toLowerCase().contains('gandanta'))) {
      return true;
    }
  }
  return false;
}

// ---------------------------------------------------------------------------
// Samskara Ganapati combined-prohibition guard
// ---------------------------------------------------------------------------

const String _sgCombinedId = 'VIVAH-SUP-099a';
const String _sgCombinedIdBundled = 'VIVAH-P8-099a';

/// Ensure lifting jupiter_leo never suppresses the Pausha/Chaitra/adhika/Varsha
/// parts of Samskara Ganapati's combined prohibition (VIVAH-SUP-099a).
void _applySamskaraGanapatiGuard(Json v, Json facts, Json ctx) {
  final jupLeoExempt = facts['sun'] == 'Aries' ||
      _has(ctx, 'region.north_bhagirathi_or_south_godavari');
  if (!jupLeoExempt) return;
  final vetoes = [for (final x in (v['vetoes'] as List? ?? const [])) '$x'];
  if (vetoes.contains(_sgCombinedId) || vetoes.contains(_sgCombinedIdBundled)) {
    return;
  }
  final masa = facts['masa'];
  final adhika = _has(facts, 'adhika');
  final ritu = facts['ritu'];
  if (masa == 'Pausha' || masa == 'Chaitra' || adhika || ritu == 'Varsha') {
    // The bundled rules data names this clause with its own supplement
    // prefix; use whichever form the verdict's clauses already use.
    vetoes.add(vetoes.any((x) => x.contains('-P8-'))
        ? _sgCombinedIdBundled
        : _sgCombinedId);
    v['vetoes'] = vetoes;
    final fails = [
      for (final x in (v['fail_factors'] as List? ?? const [])) '$x'
    ];
    if (!fails.contains('season')) fails.add('season');
    v['fail_factors'] = fails;
    v['status'] = 'not_now';
    v['grade'] = null;
  }
}

// ---------------------------------------------------------------------------
// Main cancellation evaluator
// ---------------------------------------------------------------------------

Json _makeRecord({
  required String kind,
  required String title,
  required String detail,
  required String source,
  required bool arsha,
  required List<String> cancelledFactors,
}) =>
    {
      'kind': kind,
      'title': title,
      'detail': detail,
      'source': source,
      'arsha': arsha,
      'cancelled_factors': List<String>.of(cancelledFactors),
    };

int _pyInt(Object? x, int fallback) {
  if (x == null) return fallback;
  if (x is bool) return x ? 1 : 0;
  if (x is int) return x;
  if (x is double) return x.truncate();
  if (x is String) return int.tryParse(x.trim()) ?? fallback;
  return fallback;
}

List<String> _strs(Object? x) =>
    [for (final e in (x as List? ?? const [])) '$e'];

/// Apply verified classical vivah dosha cancellations to a resolved verdict.
///
/// Always enforces the Samskara Ganapati combined-prohibition guard so that
/// lifting Jupiter-in-Leo never silently drops Pausha/Chaitra/adhika/Varsha.
/// When cancellations are off, no new cancellations are applied beyond the
/// base engine's existing exemptions.
Json applyVivahCancellations(
  Json v, {
  required Json facts,
  required Json ctx,
  required Sky sky,
  required double jd,
  RuleCfg? cfg,
  Map<String, Json>? planets,
}) {
  final out = Map<String, Object?>.of(v);
  out['fail_factors'] = _strs(out['fail_factors']);
  out['contested'] = _strs(out['contested']);
  out['vetoes'] = _strs(out['vetoes']);

  // Always prevent jupiter_leo lift from dropping non-Jupiter parts of VIVAH-SUP-099a.
  _applySamskaraGanapatiGuard(out, facts, ctx);

  if (!cancellationsEnabled(cfg)) {
    out['cancellations_applied'] = <Json>[];
    return out;
  }

  final opts = cancellationOptions(cfg);
  final activeFails = _strs(out['fail_factors']);
  final activeContested = _strs(out['contested']);
  if (activeFails.isEmpty && activeContested.isEmpty) {
    out['cancellations_applied'] = <Json>[];
    return out;
  }

  final lagnaName = facts['lagna'] as String?;
  final lagnaIdx = lagnaName != null ? _signIndex[lagnaName] : null;
  final navName = facts['nav'];
  final vara = '${facts['vara'] ?? ''}';
  final nak = '${facts['nak'] ?? ''}';
  final masa = '${facts['masa'] ?? ''}';
  final sunSign = '${facts['sun'] ?? ''}';
  final jupSign = '${facts['jup'] ?? ''}';
  final karana = '${facts['karana'] ?? ''}';
  final tnum = _truthy(facts['tnum']) ? _pyInt(facts['tnum'], 0) : 0;
  final tord = _truthy(facts['tord'])
      ? _pyInt(facts['tord'], 0)
      : (tnum != 0 ? (tnum - 1) % 15 + 1 : 0);
  final isDay = _truthy(facts['day']);
  final isNight = _truthy(facts['night']) || !isDay;

  final Map<String, Json> pl;
  if (planets != null) {
    pl = planets;
  } else if (ctx['_planet_lons'] is Map) {
    pl = _planetsFromCtxOrSky(sky, jd, facts, ctx);
  } else {
    // Compute only the planets that can affect one of the active factors.
    final activeFactors = {...activeFails, ...activeContested};
    final needed = <String>{};
    if (activeFactors.contains('planet_state') ||
        activeFactors.contains('jupiter')) {
      needed.add('Jupiter');
    }
    if (activeFactors.any((f) =>
        _kuyogaFactors.contains(f) || f == 'moon_sign' || f == 'moon_6_8_12')) {
      needed.add('Moon');
    }
    if (activeFactors.contains('mars_8th')) {
      needed.add('Mars');
    }
    if (activeFactors.contains('venus_6th')) {
      needed.add('Venus');
    }
    if (activeFactors.contains('lagna') && lagnaIdx != null) {
      needed.addAll([_signLord[lagnaIdx], 'Jupiter']);
    }
    if (activeFactors.any(_godhuliTargetFactors.contains) &&
        opts['godhuli_mode'] != 'off' &&
        isInGodhuli(sky, jd, vara)) {
      needed.addAll(['Moon', 'Mars']);
    }
    if (activeFactors.any((f) => !_factorIsMahadosha(
        f, facts, ctx, _strs(out['vetoes']), opts['mahadosha_guard']!))) {
      needed.addAll(['Jupiter', 'Venus', 'Mercury']);
    }
    if (activeFactors.contains('moon_sign')) {
      needed.add('Jupiter');
    }
    pl = _LazyPlanets(jd, needed);
  }

  final applied = <Json>[];
  final cancelledSet = <String>{};

  void cancelFactors(
    List<String> factors, {
    required String kind,
    required String title,
    required String detail,
    required String source,
    required bool arsha,
  }) {
    final hit = [
      for (final f in factors)
        if ((activeFails.contains(f) || activeContested.contains(f)) &&
            !cancelledSet.contains(f))
          f,
    ];
    if (hit.isEmpty) return;
    cancelledSet.addAll(hit);
    applied.add(_makeRecord(
      kind: kind,
      title: title,
      detail: detail,
      source: source,
      arsha: arsha,
      cancelledFactors: hit,
    ));
  }

  bool active(String f) =>
      activeFails.contains(f) || activeContested.contains(f);

  int signOfInfo(Json info) => (info['sign_idx']! as num).toInt();

  List<String> allActive() => [...activeFails, ...activeContested];

  // ------------------------------------------------------------------
  // 1. TARGETED CANCELLATIONS
  // ------------------------------------------------------------------

  // 1a. Sun-sign month allowances (MC 6.13; SRM p.459; Nirnayasindhu p.230).
  if (!_has(facts, 'adhika') &&
      !_has(facts, 'hari') &&
      facts['ritu'] != 'Varsha') {
    String? monthOk;
    if (masa == 'Pausha' && sunSign == 'Capricorn') {
      monthOk = 'Pausha with the Sun in Capricorn';
    } else if (masa == 'Chaitra' && sunSign == 'Aries') {
      monthOk = 'Chaitra with the Sun in Aries';
    } else if (masa == 'Ashadha' &&
        sunSign == 'Gemini' &&
        1 <= tnum &&
        tnum <= 10) {
      monthOk = 'the first third of Ashadha with the Sun in Gemini';
    } else if (masa == 'Kartika' && sunSign == 'Scorpio') {
      monthOk = 'Kartika with the Sun in Scorpio';
    }
    if (monthOk != null) {
      cancelFactors(
        ['masa', 'season'],
        kind: 'targeted',
        title: 'Sun-sign month allowance',
        detail: '$monthOk lifts the forbidden-month fault',
        source:
            'Muhurta Chintamani 6.13; Samskara Ratnamala p.459; Nirnayasindhu p.230',
        arsha: false,
      );
    }
  }

  // 1b. Jupiter in own or exalted sign lifts Jupiter retrograde/fast-motion fault
  //     (Samskara Ratnamala p.465; Nirnayasindhu p.228).
  final jupInfo = pl is _LazyPlanets
      ? _DeferredPlanet(pl, 'Jupiter')
      : pl['Jupiter'] ?? <String, Object?>{};
  if (const {'Sagittarius', 'Pisces', 'Cancer'}.contains(jupSign) &&
      !_truthy(jupInfo['is_combust']) &&
      !_has(ctx, 'planet.jupiter_asta') &&
      !_has(ctx, 'planet.venus_asta') &&
      !_has(ctx, 'planet.moon_or_venus_asta') &&
      !_has(ctx, 'planet.jupiter_or_venus_bala_vrddha') &&
      _has(ctx, 'planet.jupiter_vakra_or_aticara')) {
    cancelFactors(
      ['planet_state', 'jupiter'],
      kind: 'targeted',
      title: 'Jupiter in own or exalted sign',
      detail: 'Jupiter in $jupSign lifts Jupiter motion and transit faults',
      source: 'Samskara Ratnamala p.465; Nirnayasindhu p.228',
      arsha: false,
    );
  }

  // 1c. Vishti (Bhadra) night / first-half & tail cancellation (MC 1.44).
  final vmode = opts['vishti_cancellation_mode'];
  if (vmode != 'off' && karana == 'Vishti') {
    final vspan = vishtiSpanAt(sky, jd);
    if (vspan != null) {
      final (knum, _, ke) = vspan;
      final isFirstHalf = (knum % 2) == 1;
      final inTail = jd >= (ke - _threeGhatisDays - 1e-12);
      final vishtiTargets = ['karana'];
      // karana+tithi (VIVAH-SUP-109) also fails on Amavasya or Rikta (4, 9, 14).
      if (!_has(facts, 'ama') && !const {4, 9, 14}.contains(tord)) {
        vishtiTargets.add('karana+tithi');
      }

      if (vmode == 'mc_1_44' && isFirstHalf && isNight) {
        cancelFactors(
          vishtiTargets,
          kind: 'targeted',
          title: 'Vishti first-half at night',
          detail: 'Vishti in the first half of a tithi is auspicious at night',
          source: 'Muhurta Chintamani 1.44',
          arsha: false,
        );
      } else if (vmode == 'mc_1_44' && !isFirstHalf && isDay) {
        cancelFactors(
          vishtiTargets,
          kind: 'targeted',
          title: 'Vishti second-half by day',
          detail: 'Vishti in the second half of a tithi is auspicious by day',
          source: 'Muhurta Chintamani 1.44',
          arsha: false,
        );
      } else if (inTail) {
        cancelFactors(
          vishtiTargets,
          kind: 'targeted',
          title: 'Vishti tail (last 3 ghatis)',
          detail: 'The last 3 ghatis (tail) of Vishti are auspicious',
          source: 'Muhurta Chintamani 1.44',
          arsha: false,
        );
      }
    }
  }

  // 1d. Godhuli suspension (BS 102.13; VP 83; MC 6.100-102; NS 29.145).
  final gmode = opts['godhuli_mode'];
  if (gmode != 'off' && isInGodhuli(sky, jd, vara)) {
    final regOk = gmode == 'all_regions' ||
        (_easternRegions.contains(ctx['region.name']) || sky.longitude >= 81.5);
    // Pitambara / MC 6.102 guard: Moon not in 1/6/8, Mars not in 1/7/8 from lagna.
    var pitambaraOk = true;
    if (lagnaIdx != null) {
      final moonH = houseFrom(lagnaIdx, signOfInfo(pl['Moon']!));
      final marsH = houseFrom(lagnaIdx, signOfInfo(pl['Mars']!));
      if (const {1, 6, 8}.contains(moonH) || const {1, 7, 8}.contains(marsH)) {
        pitambaraOk = false;
      }
    }
    if (regOk && pitambaraOk) {
      final gTargets = [
        for (final f in allActive())
          if (_godhuliTargetFactors.contains(f) &&
              !_factorIsMahadosha(f, facts, ctx, _strs(out['vetoes']),
                  opts['mahadosha_guard']!))
            f,
      ];
      cancelFactors(
        gTargets,
        kind: 'targeted',
        title: 'Godhuli dusk suspension',
        detail: 'Godhuli around sunset suspends panchanga and lagna faults',
        source:
            'Brhat Samhita 102.13; Vivahapatala 83; Muhurta Chintamani 6.100-102; Narada Samhita 29.145',
        arsha: gmode == 'eastern_only',
      );
    }
  }

  // 1e. Siddhi yogas (Garuda Purana 1.59.44-45 — Arsha).
  final smode = opts['siddhi_yoga_mode'];
  if (smode != 'off' && _siddhiYogas.contains((vara, nak))) {
    if (!(smode == 'exclude_thu_pushya' &&
        vara == 'Thursday' &&
        nak == 'Pushya')) {
      final sTargets = [
        for (final f in allActive())
          if ((_kuyogaFactors.contains(f) ||
                  const {'vara', 'tithi', 'nakshatra'}.contains(f)) &&
              !_factorIsMahadosha(f, facts, ctx, _strs(out['vetoes']),
                  opts['mahadosha_guard']!))
            f,
      ];
      cancelFactors(
        sTargets,
        kind: 'targeted',
        title: 'Siddhi yoga',
        detail: '$vara with $nak forms a Siddhi yoga that cancels doshas',
        source: 'Garuda Purana 1.59.44-45',
        arsha: true,
      );
    }
  }

  // 1f. Kuyoga cancellation after first yama with favourable Moon (MC 1.41-42).
  final moonInfo = pl is _LazyPlanets
      ? _DeferredPlanet(pl, 'Moon')
      : pl['Moon'] ?? <String, Object?>{};
  final moonFavourable = !_truthy(moonInfo['is_combust']) &&
      moonInfo['sign_idx'] != _debilitationSign['Moon'] &&
      !_has(ctx, 'janma.chandrashtama') &&
      !_has(ctx, 'janma.moon_gocara_weak');
  if (moonFavourable && isAfterFirstYama(sky, jd)) {
    final kTargets = [
      for (final f in allActive())
        if (_kuyogaFactors.contains(f)) f,
    ];
    cancelFactors(
      kTargets,
      kind: 'targeted',
      title: 'Kuyoga cancelled after first yama',
      detail:
          'Favourable Moon after the first yama cancels tithi-weekday kuyogas',
      source: 'Muhurta Chintamani 1.41-42',
      arsha: false,
    );
  }

  // 1g. Lagna aspected by its own lord or strong Jupiter (MC 6.83).
  if (lagnaIdx != null && active('lagna')) {
    final lagnaLord = _signLord[lagnaIdx];
    final lordInfo = pl[lagnaLord] ?? <String, Object?>{};
    final lordOk = !_truthy(lordInfo['is_combust']) &&
        lordInfo['sign_idx'] != null &&
        planetAspectsSign(
            lagnaLord, (lordInfo['sign_idx']! as num).toInt(), lagnaIdx);
    final jupAspectsLagna = isStrongBenefic('Jupiter', jupInfo) &&
        planetAspectsSign(
            'Jupiter', (jupInfo['sign_idx']! as num).toInt(), lagnaIdx);
    if (lordOk || jupAspectsLagna) {
      final who = lordOk && !jupAspectsLagna
          ? 'its lord $lagnaLord'
          : (jupAspectsLagna && !lordOk
              ? 'strong Jupiter'
              : 'its lord $lagnaLord and strong Jupiter');
      cancelFactors(
        ['lagna'],
        kind: 'targeted',
        title: 'Lagna aspected by lord or Jupiter',
        detail:
            '$lagnaName lagna joined or aspected by $who cancels lagna defects',
        source: 'Muhurta Chintamani 6.83',
        arsha: false,
      );
    }
  }

  // 1h. Moon in own, exalted, or friend's sign (NS 29.51-52; NP 1.56.458-459 — Arsha).
  if (moonInfo['sign_idx'] != null &&
      !_truthy(moonInfo['is_combust']) &&
      isOwnExaltOrFriend('Moon', signOfInfo(moonInfo))) {
    cancelFactors(
      ['moon_sign'],
      kind: 'targeted',
      title: "Moon in own, exalted, or friend's sign",
      detail: "Moon in ${moonInfo['sign']} cancels Moon-sign defects",
      source: 'Narada Samhita 29.51-52; Narada Purana 1.56.458-459',
      arsha: true,
    );
  }

  // 1i. Weak Moon in benefic navamsha aspected by Jupiter (MC 4.7; Vivahapatala 41).
  if (_beneficSigns.contains(moonInfo['nav_idx']) &&
      isStrongBenefic('Jupiter', jupInfo) &&
      moonInfo['sign_idx'] != null &&
      planetAspectsSign('Jupiter', signOfInfo(jupInfo), signOfInfo(moonInfo))) {
    if (active('moon_sign')) {
      cancelFactors(
        ['moon_sign'],
        kind: 'targeted',
        title: 'Moon in benefic navamsha aspected by Jupiter',
        detail:
            'Moon in a benefic navamsha aspected by strong Jupiter cancels weak-Moon faults',
        source: 'Muhurta Chintamani 4.7; Vivahapatala 41',
        arsha: false,
      );
    }
  }

  // 1j. Weak afflicting planet cancels placement fault (MC 6.88a-c).
  if (lagnaIdx != null) {
    final marsInfo = active('mars_8th') ? pl['Mars']! : <String, Object?>{};
    final venusInfo = active('venus_6th') ? pl['Venus']! : <String, Object?>{};
    final marsH =
        active('mars_8th') ? houseFrom(lagnaIdx, signOfInfo(marsInfo)) : 0;
    final venusH =
        active('venus_6th') ? houseFrom(lagnaIdx, signOfInfo(venusInfo)) : 0;
    final moonH =
        active('moon_6_8_12') ? houseFrom(lagnaIdx, signOfInfo(moonInfo)) : 0;
    if (marsH == 8 &&
        (_truthy(marsInfo['is_combust']) ||
            marsInfo['sign_idx'] == _debilitationSign['Mars'] ||
            isInEnemySign('Mars', signOfInfo(marsInfo)))) {
      cancelFactors(
        ['mars_8th'],
        kind: 'targeted',
        title: 'Weak Mars in 8th cancelled',
        detail: 'Mars in the 8th is combust, debilitated, or in an enemy sign',
        source: 'Muhurta Chintamani 6.88',
        arsha: false,
      );
    }
    if (venusH == 6 &&
        (venusInfo['sign_idx'] == _debilitationSign['Venus'] ||
            isInEnemySign('Venus', signOfInfo(venusInfo)))) {
      cancelFactors(
        ['venus_6th'],
        kind: 'targeted',
        title: 'Weak Venus in 6th cancelled',
        detail: 'Venus in the 6th is debilitated or in an enemy sign',
        source: 'Muhurta Chintamani 6.88',
        arsha: false,
      );
    }
    if (const {6, 8, 12}.contains(moonH) &&
        (moonInfo['sign_idx'] == _debilitationSign['Moon'] ||
            moonInfo['nav_idx'] == _debilitationSign['Moon'])) {
      cancelFactors(
        ['moon_6_8_12'],
        kind: 'targeted',
        title: 'Debilitated Moon in 6th/8th/12th cancelled',
        detail:
            'Moon in the 6th, 8th, or 12th is debilitated in rashi or navamsha',
        source: 'Muhurta Chintamani 6.88',
        arsha: false,
      );
    }
  }

  // ------------------------------------------------------------------
  // 2. BLANKET CANCELLATIONS (ARSHA TEXTS FIRST, WITH MAHADOSHA GUARD)
  // ------------------------------------------------------------------
  final remaining = [
    for (final f in allActive())
      if (!cancelledSet.contains(f)) f,
  ];
  if (remaining.isNotEmpty) {
    final guard = opts['mahadosha_guard']!;
    final cancellable = [
      for (final f in remaining)
        if (!_factorIsMahadosha(f, facts, ctx, _strs(out['vetoes']), guard)) f,
    ];

    if (cancellable.isNotEmpty) {
      // 2a. Abhijit muhurta at midday (not Wednesday) — Arsha.
      if (_has(facts, 'abhijit') && vara != 'Wednesday') {
        cancelFactors(
          cancellable,
          kind: 'blanket',
          title: 'Abhijit muhurta',
          detail: 'Abhijit muhurta at midday cancels non-mahadosha faults',
          source:
              'Narada Purana 1.56.512-514; Narada Samhita 29.145-147; Vriddha Vasishtha Samhita 43.154',
          arsha: true,
        );
      }

      // Recompute still-uncancelled cancellable factors.
      var still = [
        for (final f in cancellable)
          if (!cancelledSet.contains(f)) f,
      ];

      // 2b. Strong benefic (Jupiter, Venus, Mercury) in kendra (Arsha)
      //     or kendra/trikona (option: MC 6.89-91).
      if (still.isNotEmpty && lagnaIdx != null) {
        final allowedHouses = opts['blanket_benefic_houses'] == 'kendra_trikona'
            ? _kendraTrikonaHouses
            : _kendraHouses;
        // Prefer Jupiter, then Venus, then Mercury (MC 6.91 grading).
        for (final pname in ['Jupiter', 'Venus', 'Mercury']) {
          final pinfo = pl[pname];
          if (!isStrongBenefic(pname, pinfo)) continue;
          final h = houseFrom(lagnaIdx, signOfInfo(pinfo!));
          if (allowedHouses.contains(h)) {
            final inKendra = _kendraHouses.contains(h);
            final houseType = inKendra ? 'kendra' : 'trikona';
            final ordH = const {
              1: '1st',
              4: '4th',
              5: '5th',
              7: '7th',
              9: '9th',
              10: '10th',
            }[h]!;
            final src = inKendra
                ? 'Narada Purana 1.56.482; Narada Samhita 29.119-122'
                : 'Muhurta Chintamani 6.89-91; Vivahapatala 40';
            cancelFactors(
              still,
              kind: 'blanket',
              title: 'Strong $pname in $houseType',
              detail:
                  'Strong $pname in ${pinfo['sign']} ($ordH house, $houseType) cancels non-mahadosha faults',
              source: src,
              arsha: inKendra,
            );
            break;
          }
        }
      }

      // 2c. Vargottama lagna — Arsha.
      still = [
        for (final f in cancellable)
          if (!cancelledSet.contains(f)) f,
      ];
      if (still.isNotEmpty &&
          lagnaName != null &&
          _truthy(navName) &&
          lagnaName == navName) {
        cancelFactors(
          still,
          kind: 'blanket',
          title: 'Vargottama lagna',
          detail: 'Vargottama $lagnaName lagna cancels non-mahadosha faults',
          source: 'Narada Samhita 29.120; Muhurta Chintamani 6.85, 6.90',
          arsha: true,
        );
      }
    }
  }

  // ------------------------------------------------------------------
  // 3. UPDATE VERDICT
  // ------------------------------------------------------------------
  out['cancellations_applied'] = applied;
  if (cancelledSet.isEmpty) return out;

  final newFails = [
    for (final f in activeFails)
      if (!cancelledSet.contains(f)) f,
  ];
  final newContested = [
    for (final f in activeContested)
      if (!cancelledSet.contains(f)) f,
  ];
  out['fail_factors'] = newFails;
  out['contested'] = newContested;

  if (newFails.isEmpty && newContested.isEmpty) {
    out['vetoes'] = <String>[];
    out['status'] = 'doable';
    out['grade'] ??= 'B';
  } else if (newFails.isEmpty && newContested.isNotEmpty) {
    out['status'] = 'contested';
    out['grade'] = null;
  } else {
    out['status'] = 'not_now';
    out['grade'] = null;
  }

  return out;
}
