// Port of astrology/tajika/yogas.py: the Tajika yoga engine. The check_*
// methods keep their simplified legacy rules; calculateAllYogas and
// analyze use the canonical configurations module.
import '../core/constants_data.dart'
    show tajikaAspects, tajikaDeeptamsha, tajikaSpeedOrder;
import '../core/py_compat.dart';
import 'configurations.dart' as cfg;

typedef TajikaCtx = Map<String, Object?>;

class TajikaYogaEngine {
  TajikaYogaEngine()
      : planetSpeedIndex = {
          for (var i = 0; i < tajikaSpeedOrder.length; i++)
            tajikaSpeedOrder[i]: i,
        };

  /// Speed rank by planet (0 is fastest).
  final Map<String, int> planetSpeedIndex;

  int _getSign(double lon) => pyInt(lon / 30.0);

  double _getSignDeg(double lon) => pyMod(lon, 30);

  Map<String, Object?> _planets(TajikaCtx ctx) =>
      (pyMapGet(ctx, 'planets')! as Map).cast<String, Object?>();

  double _lon(TajikaCtx ctx, String p) =>
      (pyMapGet(_planets(ctx), p)! as num).toDouble();

  Map<String, Object?> _houses(TajikaCtx ctx) => ctx.containsKey('houses')
      ? (ctx['houses']! as Map).cast<String, Object?>()
      : <String, Object?>{};

  /// Smaller for a faster planet; 99 when unranked.
  int getPlanetSpeedRank(String planetName) =>
      planetSpeedIndex[planetName] ?? 99;

  bool isFaster(String p1, String p2) =>
      getPlanetSpeedRank(p1) < getPlanetSpeedRank(p2);

  double getMeanDeeptamsha(String p1, String p2) {
    final orb1 = tajikaDeeptamsha[p1] ?? 0.0;
    final orb2 = tajikaDeeptamsha[p2] ?? 0.0;
    return (orb1 + orb2) / 2.0;
  }

  /// Tajika aspect between two signs, counted inclusively from [sign1].
  String? getTajikaAspect(int sign1, int sign2) {
    if (sign1 == sign2) {
      return 'Conjunction';
    }
    final count = pyIntMod(sign2 - sign1, 12) + 1;
    if (tajikaAspects['Friendly']!.contains(count)) {
      return 'Friendly';
    }
    if (tajikaAspects['Hostile']!.contains(count)) {
      if (count == 1) {
        return 'Conjunction';
      }
      return 'Hostile';
    }
    if (tajikaAspects['Neutral']!.contains(count)) {
      return 'Neutral';
    }
    return null;
  }

  bool checkIthasala(String pFast, String pSlow, TajikaCtx ctx) {
    if (!isFaster(pFast, pSlow)) {
      if (isFaster(pSlow, pFast)) {
        (pFast, pSlow) = (pSlow, pFast);
      } else {
        return false;
      }
    }

    final lonF = _lon(ctx, pFast);
    final lonS = _lon(ctx, pSlow);

    final signF = _getSign(lonF);
    final signS = _getSign(lonS);

    final degF = _getSignDeg(lonF);
    final degS = _getSignDeg(lonS);

    final aspect = getTajikaAspect(signF, signS);
    if (aspect == null || aspect.isEmpty || aspect == 'Neutral') {
      return false;
    }

    if (degF >= degS) {
      return false;
    }

    final diff = degS - degF;
    final meanOrb = getMeanDeeptamsha(pFast, pSlow);

    return diff <= meanOrb;
  }

  bool checkEasarpha(String pFast, String pSlow, TajikaCtx ctx) {
    if (!isFaster(pFast, pSlow)) {
      if (isFaster(pSlow, pFast)) {
        (pFast, pSlow) = (pSlow, pFast);
      } else {
        return false;
      }
    }

    final lonF = _lon(ctx, pFast);
    final lonS = _lon(ctx, pSlow);

    final signF = _getSign(lonF);
    final signS = _getSign(lonS);

    final degF = _getSignDeg(lonF);
    final degS = _getSignDeg(lonS);

    final aspect = getTajikaAspect(signF, signS);
    if (aspect == null || aspect.isEmpty) {
      return false;
    }

    if (degF > degS) {
      final diff = degF - degS;
      final meanOrb = getMeanDeeptamsha(pFast, pSlow);
      if (diff <= meanOrb) {
        return true;
      }
    }

    return false;
  }

  bool _directIthasala(String a, String b, TajikaCtx ctx) =>
      checkIthasala(a, b, ctx) || checkIthasala(b, a, ctx);

  /// The faster helper applying to both significators, when they have no
  /// direct Ithasala.
  String? checkNakta(String pLagna, String pKarya, TajikaCtx ctx) {
    final allPlanets = [
      for (final p in tajikaSpeedOrder)
        if (p != pLagna && p != pKarya) p,
    ];

    if (_directIthasala(pLagna, pKarya, ctx)) {
      return null;
    }

    for (final helper in allPlanets) {
      if (!(isFaster(helper, pLagna) && isFaster(helper, pKarya))) {
        continue;
      }
      final ith1 = checkIthasala(helper, pLagna, ctx);
      final ith2 = checkIthasala(helper, pKarya, ctx);
      if (ith1 && ith2) {
        return helper;
      }
    }
    return null;
  }

  /// The slower helper both significators apply to, when they have no
  /// direct Ithasala.
  String? checkYamaya(String pLagna, String pKarya, TajikaCtx ctx) {
    if (_directIthasala(pLagna, pKarya, ctx)) {
      return null;
    }

    final allPlanets = [
      for (final p in tajikaSpeedOrder)
        if (p != pLagna && p != pKarya) p,
    ];

    for (final helper in allPlanets) {
      if (!(isFaster(pLagna, helper) && isFaster(pKarya, helper))) {
        continue;
      }
      final ith1 = checkIthasala(pLagna, helper, ctx);
      final ith2 = checkIthasala(pKarya, helper, ctx);
      if (ith1 && ith2) {
        return helper;
      }
    }
    return null;
  }

  bool checkManau(String pLagna, String pKarya, TajikaCtx ctx) {
    final (pFast, pSlow) =
        isFaster(pLagna, pKarya) ? (pLagna, pKarya) : (pKarya, pLagna);

    if (!checkIthasala(pFast, pSlow, ctx)) {
      return false;
    }

    for (final mal in ['Mars', 'Saturn']) {
      if (mal == pFast || mal == pSlow) {
        continue;
      }
      final signF = _getSign(_lon(ctx, pFast));
      final signM = _getSign(_lon(ctx, mal));

      final aspect = getTajikaAspect(signM, signF);
      if (aspect != null && aspect.isNotEmpty) {
        final degF = _getSignDeg(_lon(ctx, pFast));
        final degM = _getSignDeg(_lon(ctx, mal));

        final diff = (degF - degM).abs();
        final meanOrb = getMeanDeeptamsha(pFast, mal);

        if (diff <= meanOrb) {
          return true;
        }
      }
    }
    return false;
  }

  bool checkKamboola(String pLagna, String pKarya, TajikaCtx ctx) {
    if (!checkIthasala(pLagna, pKarya, ctx) &&
        !checkIthasala(pKarya, pLagna, ctx)) {
      return false;
    }
    if (pLagna == 'Moon' || pKarya == 'Moon') {
      return true;
    }
    final ith1 = checkIthasala('Moon', pLagna, ctx);
    final ith2 = checkIthasala('Moon', pKarya, ctx);
    return ith1 || ith2;
  }

  bool checkGairiKamboola(String pLagna, String pKarya, TajikaCtx ctx) {
    final moonLon = _planets(ctx)['Moon'];
    if (moonLon == null) {
      return false;
    }
    final deg = _getSignDeg((moonLon as num).toDouble());
    if (deg < 29.0) {
      return false;
    }
    if (pLagna == 'Moon' || pKarya == 'Moon') {
      return true;
    }
    return false;
  }

  /// Void-of-course Moon: no Ithasala between the Moon and any planet.
  bool checkKhallasara([TajikaCtx? dx]) {
    final ctx = dx != null && dx.isNotEmpty ? dx : <String, Object?>{};
    const moon = 'Moon';
    final planets = ctx.containsKey('planets')
        ? (ctx['planets']! as Map)
        : const <String, Object?>{};
    if (!planets.containsKey(moon)) {
      return false;
    }
    for (final p in tajikaSpeedOrder) {
      if (p == moon) {
        continue;
      }
      if (checkIthasala(moon, p, ctx) || checkIthasala(p, moon, ctx)) {
        return false;
      }
    }
    return true;
  }

  bool isPlanetRetrograde(String p, TajikaCtx ctx) {
    if (ctx.containsKey('retrograde_list')) {
      final r = ctx['retrograde_list'];
      if (r is String) {
        return r.contains(p);
      }
      if (r is Map) {
        return r.containsKey(p);
      }
      return (r! as Iterable).contains(p);
    }
    return false;
  }

  bool checkRudda(String pLagna, String pKarya, TajikaCtx ctx) {
    if (!_directIthasala(pLagna, pKarya, ctx)) {
      return false;
    }
    if (isPlanetRetrograde(pLagna, ctx) || isPlanetRetrograde(pKarya, ctx)) {
      return true;
    }
    final sunLon = _planets(ctx)['Sun'];
    if (sunLon != null) {
      for (final p in [pLagna, pKarya]) {
        if (p == 'Sun') {
          continue;
        }
        final plon = _lon(ctx, p);
        var diff = (plon - (sunLon as num)).abs();
        if (diff > 180) {
          diff = 360 - diff;
        }
        if (diff < 6.0) {
          return true;
        }
      }
    }
    return false;
  }

  static const Map<String, List<int>> _ownSigns = {
    'Sun': [4],
    'Moon': [3],
    'Mars': [0, 7],
    'Mercury': [2, 5],
    'Jupiter': [8, 11],
    'Venus': [1, 6],
    'Saturn': [9, 10],
  };

  bool checkDuhphaliKutth(String pLagna, String pKarya, TajikaCtx ctx) {
    if (!_directIthasala(pLagna, pKarya, ctx)) {
      return false;
    }
    var countStrong = 0;
    for (final p in [pLagna, pKarya]) {
      final sign = _getSign(_lon(ctx, p));
      if ((_ownSigns[p] ?? const <int>[]).contains(sign)) {
        countStrong += 1;
      }
    }
    return countStrong == 1;
  }

  bool checkDutthotaDavira(String pLagna, String pKarya, TajikaCtx ctx) {
    if (!_directIthasala(pLagna, pKarya, ctx)) {
      return false;
    }
    var weakCount = 0;
    if (isPlanetRetrograde(pLagna, ctx)) {
      weakCount += 1;
    }
    if (isPlanetRetrograde(pKarya, ctx)) {
      weakCount += 1;
    }
    return weakCount == 2;
  }

  bool checkTambira(String pLagna, String pKarya, TajikaCtx ctx) {
    final (pFast, pSlow) =
        isFaster(pLagna, pKarya) ? (pLagna, pKarya) : (pKarya, pLagna);
    final degF = _getSignDeg(_lon(ctx, pFast));
    final degS = _getSignDeg(_lon(ctx, pSlow));
    return degF >= 29.0 && degS <= 1.0;
  }

  static const List<int> _kendraPanapara = [1, 4, 7, 10, 2, 5, 8, 11];
  static const List<int> _apoklimas = [3, 6, 9, 12];

  bool checkKutta(String pLagna, String pKarya, TajikaCtx ctx) {
    final aspect = getTajikaAspect(
      _getSign(_lon(ctx, pLagna)),
      _getSign(_lon(ctx, pKarya)),
    );
    if (aspect != null && aspect.isNotEmpty && aspect != 'Neutral') {
      return false;
    }
    final houses = _houses(ctx);
    final h1 = houses[pLagna];
    final h2 = houses[pKarya];
    return _kendraPanapara.contains(h1) && _kendraPanapara.contains(h2);
  }

  bool checkDurapha(String pLagna, String pKarya, TajikaCtx ctx) {
    if (!_directIthasala(pLagna, pKarya, ctx)) {
      return false;
    }
    for (final m in ['Mars', 'Saturn']) {
      if (m == pLagna || m == pKarya) {
        continue;
      }
      final signM = _getSign(_lon(ctx, m));
      for (final p in [pLagna, pKarya]) {
        final signP = _getSign(_lon(ctx, p));
        final a = getTajikaAspect(signM, signP);
        if (a != null && a.isNotEmpty) {
          return true;
        }
      }
    }
    return false;
  }

  bool checkIkkavala(TajikaCtx ctx) {
    for (final MapEntry(key: p, value: h) in _houses(ctx).entries) {
      if (!tajikaSpeedOrder.contains(p)) {
        continue;
      }
      if (_apoklimas.contains(h)) {
        return false;
      }
    }
    return true;
  }

  bool checkInduvara(TajikaCtx ctx) {
    var planetCount = 0;
    for (final MapEntry(key: p, value: h) in _houses(ctx).entries) {
      if (!tajikaSpeedOrder.contains(p)) {
        continue;
      }
      planetCount += 1;
      if (!_apoklimas.contains(h)) {
        return false;
      }
    }
    return planetCount > 0;
  }

  /// Names of the configurations formed, from the canonical
  /// configurations module (Hayanaratna ch. 3).
  List<String> calculateAllYogas(String pLagna, String pKarya, TajikaCtx ctx) {
    final r = analyze(pLagna, pKarya, ctx);
    final names = <String>[];
    final ii = r['ikkavala_induvara']! as Map;
    if (pyTruthy(ii['ikkavala'])) {
      names.add('Ikkavala');
    }
    if (pyTruthy(ii['induvara'])) {
      names.add('Induvara');
    }
    if (pyTruthy(r['itthasala'])) {
      names.add('Ithasala');
    }
    if (pyTruthy(r['isarapha'])) {
      names.add('Easarpha');
    }
    for (final (key, label) in [('nakta', 'Nakta'), ('yamaya', 'Yamaya')]) {
      final v = r[key]! as Map;
      if (pyTruthy(v['formed'])) {
        final first = (v['matches']! as List)[0]! as Map;
        names.add('$label (via ${pyStrOf(first['mediator']! as Object)})');
      }
    }
    for (final (key, label) in [
      ('manau', 'Manau'),
      ('kamboola', 'Kamboola'),
      ('gairi_kamboola', 'Gairi-Kamboola'),
      ('khallasara', 'Khallasara'),
      ('radda', 'Rudda'),
      ('duhphali_kuttha', 'Duhphali Kutth'),
      ('dutthottha_davira', 'Dutthota Davira'),
      ('tambira', 'Tambira'),
    ]) {
      if (pyTruthy((r[key]! as Map)['formed'])) {
        names.add(label);
      }
    }
    for (final (key, label) in [('kuttha', 'Kutta'), ('duruhpha', 'Durapha')]) {
      for (final MapEntry(key: p, value: v) in (r[key]! as Map).entries) {
        if (pyTruthy((v as Map)['formed'])) {
          names.add('$label ($p)');
        }
      }
    }
    return names;
  }

  Map<String, Object?> analyze(String pLagna, String pKarya, TajikaCtx ctx) {
    final ch = cfg.TajikaChart(
      (pyMapGet(ctx, 'planets')! as Map).cast<String, num>(),
      ascLon: ctx['asc_lon'] as num?,
      states: (ctx['planetary_states'] as Map?)?.cast<String, Object?>(),
      houses: (ctx['houses'] as Map?)?.cast<String, Object?>(),
      retrogradeList: (ctx['retrograde_list'] as Iterable?)?.cast<String>(),
    );
    return cfg.analyze(ch, pLagna, pKarya);
  }
}
