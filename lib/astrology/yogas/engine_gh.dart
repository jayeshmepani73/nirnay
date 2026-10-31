// Module-level helpers of astrology/yogas/engine.py (lines 88-246): Garga
// Hora house, arc, drishti, arishta-bhanga and sthana-bala helpers, and the
// pluggable Moon nature used by the later checks.
part of 'engine.dart';

int? ghHouse(Ctx ctx, String? p) {
  final v = _planets(ctx)[p];
  if (v == null) {
    return null;
  }
  return getHouseNumFromLagna(getSign(v), _ascSign(ctx));
}

/// True if every planet in [others] lies on the zodiacal arc running forward
/// from [startP] to [endP] (exclusive), by longitude.
bool ghBetween(Ctx ctx, String startP, String endP, List<String> others) {
  final pl = _planets(ctx);
  final a = pyMod(pl[startP]!, 360);
  final span = pyMod(pl[endP]! - a, 360);
  for (final p in others) {
    if (pl[p] == null) {
      return false;
    }
    final d = pyMod(pl[p]! - a, 360);
    if (!(0 < d && d < span)) {
      return false;
    }
  }
  return true;
}

/// BPHS 26 graha drishti (full aspects); the nodes have none here.
const Map<String, List<int>> ghDrishti = {
  'Sun': [7],
  'Moon': [7],
  'Mercury': [7],
  'Venus': [7],
  'Mars': [4, 7, 8],
  'Jupiter': [5, 7, 9],
  'Saturn': [3, 7, 10],
};

bool ghAspects(Ctx ctx, String srcP, int targetSign) {
  final v = _planets(ctx)[srcP];
  if (v == null || !ghDrishti.containsKey(srcP)) {
    return false;
  }
  return ghDrishti[srcP]!.contains(pyIntMod(targetSign - getSign(v), 12) + 1);
}

/// Garga Hora (Santhanam) arishta cancellers; the sutras met.
List<String> ghArishtaBhanga(Ctx ctx) {
  final pl = _planets(ctx);
  final out = <String>[];
  final hj = ghHouse(ctx, 'Jupiter');
  // GH 20: Jupiter in kendra/kona, or in own/exalt sign that is the lagna.
  if (hj != null &&
      (const [1, 4, 7, 10, 5, 9].contains(hj) ||
          (hj == 1 && const [8, 11, 3].contains(getSign(pl['Jupiter']!))))) {
    out.add('GH 20');
  }
  // GH 21: one of Jupiter/Venus/Mercury in a kendra with sthana bala.
  for (final p in bf(ctx, const ['Jupiter', 'Venus', 'Mercury'])) {
    final h = ghHouse(ctx, p);
    if (const [1, 4, 7, 10].contains(h) && ghIsStrong(ctx, p)) {
      out.add('GH 21');
      break;
    }
  }
  // GH 22: Saturn in 1/3/6 and in Libra/Aquarius/Capricorn.
  final hs = ghHouse(ctx, 'Saturn');
  if (const [1, 3, 6].contains(hs) &&
      const [6, 10, 9].contains(getSign(pl['Saturn']!))) {
    out.add('GH 22');
  }
  // GH 24: Sun in Leo or Aries as the 6th/11th, aspected by a friend.
  final sun = pl['Sun'];
  if (sun != null &&
      const [4, 0].contains(getSign(sun)) &&
      const [6, 11].contains(ghHouse(ctx, 'Sun'))) {
    if (const ['Moon', 'Mars', 'Jupiter']
        .any((f) => ghAspects(ctx, f, getSign(sun)))) {
      out.add('GH 24');
    }
  }
  // GH 25: Rahu in lagna in Aries/Taurus/Cancer aspected by a benefic.
  final r = pl['Rahu'];
  if (r != null &&
      ghHouse(ctx, 'Rahu') == 1 &&
      const [0, 1, 3].contains(getSign(r))) {
    if (bf(ctx, const ['Jupiter', 'Venus', 'Mercury', 'Moon'])
        .any((b) => ghAspects(ctx, b, getSign(r)))) {
      out.add('GH 25');
    }
  }
  return out;
}

/// BPHS 27.34-35 sthana bala minimums (virupas).
const Map<String, int> bphs27SthanaMin = {
  'Sun': 165,
  'Mercury': 165,
  'Jupiter': 165,
  'Moon': 133,
  'Venus': 133,
  'Mars': 96,
  'Saturn': 96,
};

/// Labelled approximation (not textual): dignity proxy.
const List<String> dignityProxy = [
  'Exalted',
  'Own',
  'Own Sign',
  'Moolatrikona',
];

const String strengthMode = 'bphs27_sthana';

Map<String, double> ghSthanaBala(Ctx ctx) {
  var cache = ctx['_sthana_bala'] as Map<String, double>?;
  if (cache == null) {
    final pl = {..._planets(ctx)};
    try {
      cache = ShadbalaCalculator(
        pl,
        ctx['asc_lon']! as num,
        0.0,
        <String, Object?>{},
      ).sthanaBala()['total']!;
    } on Object catch (_) {
      cache = <String, double>{};
    }
    ctx['_sthana_bala'] = cache;
  }
  return cache;
}

/// Strength per BPHS 27.34-35 sthana bala (default) or the dignity proxy.
bool ghIsStrong(Ctx ctx, String? p, [String? mode]) {
  final m = (mode != null && mode.isNotEmpty)
      ? mode
      : _get(ctx, 'strength_mode', strengthMode);
  final v = _planets(ctx)[p];
  if (v == null) {
    return false;
  }
  if (m == 'dignity_proxy') {
    return dignityProxy.contains(getPlanetDignity(p!, v));
  }
  final sb = ghSthanaBala(ctx)[p];
  return sb != null &&
      bphs27SthanaMin.containsKey(p) &&
      sb >= bphs27SthanaMin[p]!;
}

/// Moon benefic test: `ctx["moon_is_benefic"]` (bool or function), else
/// `ctx["moon_nature_mode"]` "paksha" (default), "ashtami" or "cache".
bool moduleMoonBenefic(Ctx ctx) {
  final f = ctx['moon_is_benefic'];
  if (f is Object? Function(Ctx)) {
    return pyTruthy(f(ctx));
  }
  if (f != null) {
    return pyTruthy(f);
  }
  final mode = _get(ctx, 'moon_nature_mode', 'paksha');
  final pl = _planets(ctx);
  if (mode == 'cache' || pl['Sun'] == null || pl['Moon'] == null) {
    return ((ctx['benefics_cache'] ?? const <String>[]) as List)
        .contains('Moon');
  }
  final el = pyMod(pl['Moon']! - pl['Sun']!, 360);
  if (mode == 'ashtami') {
    return 90 <= el && el < 270;
  }
  return el < 180;
}

List<String> moduleBenefics(Ctx ctx) {
  final cache = (ctx['benefics_cache'] ??
      const <String>['Jupiter', 'Venus', 'Mercury']) as List;
  final out = [
    for (final b in const ['Jupiter', 'Venus', 'Mercury'])
      if (cache.contains(b)) b,
  ];
  if (moduleMoonBenefic(ctx)) {
    out.add('Moon');
  }
  return out;
}
