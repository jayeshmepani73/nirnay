part of 'pandit_scan.dart';

// Families that are piecewise constant for days or months, not hours.
const _coarseFactors = {
  'season',
  'jupiter',
  'jup',
  'masa',
  'month',
  'sun',
  'sun_sign',
  'saura',
  'adhika',
  'ayana',
  'hari',
};
const _coarseFields = {
  'masa',
  'adhika',
  'hari',
  'ayana',
  'ritu',
  'sun',
  'jup',
  'jupnav',
  'jupq',
  'jupnavidx',
  'sunn',
  'masa.is_kshaya',
  'sun.has_risen',
};
const _standingPrefixes = [
  'travel.',
  'region.',
  'girl.',
  'groom.',
  'subject.',
  'child.',
  'circumstance.',
  'marriage.',
  'pregnancy.',
  'doer.',
  'mother.',
  'couple.',
  'birth.',
  'janma.',
  'events.',
];

void _astFields(Object? node, Set<String> out) {
  if (node is List) {
    if (node.length >= 2 &&
        node[0] is String &&
        node[1] is String &&
        const {'in', 'flag', 'cmp', 'not_in'}.contains(node[0])) {
      out.add(node[1] as String);
    }
    for (final x in node) {
      _astFields(x, out);
    }
  }
}

bool _usesJupPada(UnifiedRules data, String act, String rite, RuleCfg cfg) {
  final p = data.plan(act, rite,
      ext: cfg.includeExtended, supp: cfg.includeSupplement);
  final fields = <String>{};
  for (final cl in p.allc) {
    _astFields(cl.ast, fields);
    _astFields(cl.when, fields);
  }
  return fields.intersection(const {'jupnav', 'jupq', 'jupnavidx'}).isNotEmpty;
}

bool _fieldIsStandingOrCoarse(String name) {
  if (_coarseFields.contains(name) || _coarseFactors.contains(name)) {
    return true;
  }
  for (final prefix in _standingPrefixes) {
    if (name.startsWith(prefix)) return true;
  }
  return false;
}

bool _isCoarseFactor(String fac) =>
    fac.split('+').where((p) => p.isNotEmpty).every(_coarseFactors.contains);

/// A doable instant cannot appear until a blocking coarse factor changes.
bool _coarseBlocks(Json v) {
  for (final raw in [
    ...(v['fail_factors'] as List? ?? const []),
    ...(v['contested'] as List? ?? const []),
  ]) {
    if (_isCoarseFactor('$raw')) return true;
  }
  return false;
}

bool _exemptionsBlockSkip(
    UnifiedRules data, String act, String rite, RuleCfg cfg) {
  final p = data.plan(act, rite,
      ext: cfg.includeExtended, supp: cfg.includeSupplement);
  final coarseFams = {
    'ritu',
    'sun_sign',
    ..._coarseFactors,
  };
  for (final cl in p.exempt) {
    final fields = <String>{};
    _astFields(cl.when, fields);
    _astFields(cl.applicability, fields);
    if (fields.isEmpty) continue;
    if (cl.famSet.isNotEmpty && cl.famSet.intersection(coarseFams).isEmpty) {
      continue;
    }
    if (fields.any((f) => !_fieldIsStandingOrCoarse(f))) return true;
  }
  return false;
}

double? _nextAfter<T>(List<(double, T)> tl, double jd) {
  for (final e in tl) {
    if (e.$1 > jd + 1e-12) return e.$1;
  }
  return null;
}

double? _nextValueChange<T>(List<(double, T)> tl, double jd) {
  T? cur;
  var seen = false;
  for (final e in tl) {
    if (e.$1 <= jd + 1e-12) {
      cur = e.$2;
      seen = true;
      continue;
    }
    if (!seen) {
      cur = e.$2;
      seen = true;
      continue;
    }
    if (e.$2 != cur) return e.$1;
  }
  return null;
}

bool _hariOf((int, int, bool) month, int tnum) {
  final (am, _, adhika) = month;
  if (adhika) return const {4, 5, 6, 7}.contains(am);
  return (am == 3 && tnum >= 11) ||
      const {4, 5, 6}.contains(am) ||
      (am == 7 && tnum <= 10);
}

/// Sun, Jupiter and month timelines over the whole search, cached.
class _Coarse {
  _Coarse(Json _, double startJd, double endJd) {
    final a = startJd - 1.0;
    final b = endJd + 1.0;
    sunSign = timeline((j) => signOf(j, jme.sun), a, b, 1);
    jupSign = timeline((j) => signOf(j, jme.jupiter), a, b, 1);
    jupPada = timeline((j) => padaOf(j, jme.jupiter), a, b, 1);
    final karana = timeline(karanaNum, a, b, hour);
    tithi = [];
    for (final e in karana) {
      final t = (e.$2 + 1) ~/ 2;
      if (tithi.isEmpty || tithi.last.$2 != t) {
        tithi.add((e.$1, t));
      }
    }
    final monthFn = defaultMonthFn();
    months = [];
    for (var i = 0; i < tithi.length; i++) {
      final jd = tithi[i].$1;
      final nxt = i + 1 < tithi.length ? tithi[i + 1].$1 : b;
      months.add((jd, monthFn((jd + nxt) / 2)));
    }
  }

  late final List<(double, int)> sunSign;
  late final List<(double, int)> jupSign;
  late final List<(double, int)> jupPada;
  late final List<(double, int)> tithi;
  late final List<(double, (int, int, bool))> months;

  double? nextChange(double jd, double end, {bool useJupPada = true}) {
    final cands = <double>[];
    final tls = useJupPada ? [sunSign, jupSign, jupPada] : [sunSign, jupSign];
    for (final tl in tls) {
      final t = _nextAfter(tl, jd);
      if (t != null && t <= end + 1e-12) cands.add(t);
    }
    final t = _nextValueChange(months, jd);
    if (t != null && t <= end + 1e-12) cands.add(t);
    if (months.isNotEmpty && tithi.isNotEmpty) {
      final mv = Sky.at(months, jd);
      final tn = Sky.at(tithi, jd);
      final cur = _hariOf(mv, tn);
      for (final e in tithi) {
        if (e.$1 <= jd + 1e-12) continue;
        if (e.$1 > end + 1e-12) break;
        if (_hariOf(Sky.at(months, e.$1), e.$2) != cur) {
          cands.add(e.$1);
          break;
        }
      }
    }
    if (cands.isEmpty) return null;
    return cands.reduce((a, b) => a < b ? a : b);
  }
}

final _coarseCache = <String, _Coarse>{};
final _scanCache = <String, Json>{};

_Coarse _coarseOf(Json place, double startJd, double endJd) {
  final key =
      '${(place['latitude']! as num).toDouble().toStringAsFixed(6)}|${(place['longitude']! as num).toDouble().toStringAsFixed(6)}|${place['timezone'] ?? 'Asia/Kolkata'}|${startJd.toStringAsFixed(5)}|${endJd.toStringAsFixed(5)}';
  return _coarseCache.putIfAbsent(key, () => _Coarse(place, startJd, endJd));
}

double? _nextCoarseFromSky(Sky sky, double jd, double end,
    {bool useJupPada = true}) {
  final cands = <double>[];
  final tls = useJupPada
      ? [sky.sunSign, sky.jupSign, sky.jupPada]
      : [sky.sunSign, sky.jupSign];
  for (final tl in tls) {
    final t = _nextAfter(tl, jd);
    if (t != null && t <= end + 1e-12) cands.add(t);
  }
  final t = _nextValueChange(sky.months, jd);
  if (t != null && t <= end + 1e-12) cands.add(t);
  if (sky.months.isNotEmpty && sky.tithi.isNotEmpty) {
    final mv = Sky.at(sky.months, jd);
    final tn = Sky.at(sky.tithi, jd);
    final cur = _hariOf(mv, tn);
    for (final e in sky.tithi) {
      if (e.$1 <= jd + 1e-12) continue;
      if (e.$1 > end + 1e-12) break;
      if (_hariOf(Sky.at(sky.months, e.$1), e.$2) != cur) {
        cands.add(e.$1);
        break;
      }
    }
  }
  if (cands.isEmpty) return null;
  return cands.reduce((a, b) => a < b ? a : b);
}
