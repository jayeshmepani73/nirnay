// Port of astrology/strengths/shadbala.py: Shadbala (six-fold strength,
// BPHS Ch. 27) in Virupas, Vimshopaka breakdown, Ishta/Kashta Phala and
// aspect Virupas. Comments and tolerances follow the Python source.
import 'dart:math' as math;

import '../astronomy/jme_compat.dart' as jme;
import '../core/constants_data.dart'
    show
        bimbaMana,
        chaldeanOrder,
        deepExaltationDegrees,
        digBalaAngles,
        exaltationSigns,
        jmePlanetIds,
        minimumShadbalaRequirements,
        moolatrikonaRanges,
        naisargikaBalaValues,
        shadbalaGrahas,
        signLords,
        sthanaBalaPoints,
        vargaViswaPoints,
        vimshopakaWeights;
import '../core/core.dart'
    show getAngularDistance, getSign, getSignLon, normalize;
import '../core/py_compat.dart';
import '../horoscope/bhava_chalit.dart'
    show drishtiValueCurve, viseshaDrishtiBonus;
import '../horoscope/divisional.dart' show divisional;
import '../horoscope/relationships.dart'
    show compoundRelation, ownSignsOf, permanentRelation, temporaryRelation;
import '../utils.dart' show getMoolatrikonaStatus;

// -------------------- Helpers --------------------

/// Python `is_odd_sign`: 0-based index, so Aries (0) is odd.
bool isOddSign(int signIdx) => pyIntMod(signIdx, 2) == 0;

/// Python `weekday_lord_from_python_weekday` (0=Mon ... 6=Sun).
String weekdayLordFromPythonWeekday(int i) => pyMapGet(const {
      0: 'Moon',
      1: 'Mars',
      2: 'Mercury',
      3: 'Jupiter',
      4: 'Venus',
      5: 'Saturn',
      6: 'Sun',
    }, i);

/// Python `hora_lord`.
String horaLord(String weekdayLord, int horasElapsed) {
  if (!chaldeanOrder.contains(weekdayLord)) {
    return weekdayLord;
  }
  final startIdx = chaldeanOrder.indexOf(weekdayLord);
  return chaldeanOrder[pyIntMod(startIdx + horasElapsed, 7)];
}

/// Sunrise/sunset JD from [jd]; throws when the event does not occur.
double _sunEventJd(double jd, int rsmi, List<double> geopos) {
  final (retflag, tret) = jme.riseTrans(jd, jme.sun, rsmi, geopos);
  if (retflag < 0) {
    throw jme.EphemerisError(
      'Sun rise/set (mode $rsmi) does not occur within a day of JD '
      '${pyReprFloat(jd)} UT at longitude ${pyReprFloat(geopos[0])}, '
      'latitude ${pyReprFloat(geopos[1])}',
    );
  }
  return tret[0];
}

double _tzHoursFromBirth(Map<String, Object?> birth) {
  final tzRaw = birth.containsKey('timezone') ? birth['timezone'] : 0.0;
  if (tzRaw is bool || tzRaw is int || tzRaw is double) {
    return pyFloatOf(tzRaw);
  }
  return 0;
}

/// CPython `math.sqrt`, which raises for negative input.
double _sqrt(double x) {
  if (x < 0.0) {
    throw PyValueError('math domain error');
  }
  return math.sqrt(x);
}

// -------------------- Calculator --------------------

/// Python `ShadbalaCalculator`.
class ShadbalaCalculator {
  ShadbalaCalculator(
    Map<String, num> planets,
    num ascendant,
    num jdUt,
    Map<String, Object?>? birthData,
  )   : allBodies = {
          for (final MapEntry(:key, :value) in planets.entries)
            key: value.toDouble(),
        },
        asc = ascendant.toDouble(),
        jd = jdUt.toDouble(),
        birth = birthData == null || birthData.isEmpty ? {} : birthData {
    planets = {
      for (final p in shadbalaGrahas)
        if (allBodies.containsKey(p)) p: allBodies[p]!,
    };
    tz = _tzHoursFromBirth(birth);
    lat = pyFloatOf(_coord('latitude', 'lat'));
    lon = pyFloatOf(_coord('longitude', 'lon'));
  }

  final Map<String, double> allBodies;
  late final Map<String, double> planets;
  final double asc;
  final double jd;
  final Map<String, Object?> birth;
  late final double tz;
  late final double lat;
  late final double lon;

  Object? _coord(String longKey, String shortKey) {
    final fallback = birth.containsKey(shortKey) ? birth[shortKey] : 0.0;
    final v = birth.containsKey(longKey) ? birth[longKey] : fallback;
    return pyTruthy(v) ? v : 0.0;
  }

  double _p(String p) => pyMapGet(planets, p);

  // ========================== STHANA BALA ==========================

  double _deepExaltDegree(String planet) =>
      deepExaltationDegrees[planet] ?? 0.0;

  Map<String, double> uchchaBala() {
    final out = <String, double>{};
    for (final p in shadbalaGrahas) {
      final exSign = pyMapGet(exaltationSigns, p);
      final deepExaltLon = (exSign * 30.0) + _deepExaltDegree(p);
      final deepDebilLon = normalize(deepExaltLon + 180.0);
      final diff = getAngularDistance(_p(p), deepDebilLon);
      out[p] = diff / 3.0;
    }
    return out;
  }

  Map<String, double> saptavargajaBala() {
    const scores = sthanaBalaPoints;
    const vargas = [1, 2, 3, 7, 9, 12, 30];
    final out = {for (final p in shadbalaGrahas) p: 0.0};
    for (final p in shadbalaGrahas) {
      var total = 0.0;
      for (final vNum in vargas) {
        final signIdx = divisional(_p(p), vNum).$1;
        var isMt = false;
        if (vNum == 1) {
          isMt = getMoolatrikonaStatus(p, _p(p));
        } else if (moolatrikonaRanges.containsKey(p)) {
          final mtSign = moolatrikonaRanges[p]!.$1;
          if (signIdx == mtSign) {
            isMt = true;
          }
        }
        if (isMt) {
          total += scores['Moolatrikona']!;
          continue;
        }
        final exSign = exaltationSigns[p];
        if (exSign != null) {
          final neechSign = pyIntMod(exSign + 6, 12);
          if (signIdx == neechSign) {
            total += scores['Debilitated']!;
            continue;
          }
        }
        if (ownSignsOf(p).contains(signIdx)) {
          total += scores['Own']!;
          continue;
        }
        final lord = pyMapGet(signLords, signIdx);
        final rel = compoundRelation(p, lord, allBodies);
        total += scores[rel] ?? scores['Neutral']!;
      }
      out[p] = total;
    }
    return out;
  }

  Map<String, double> ojayugmaBala() {
    const maleGroup = {'Sun', 'Mars', 'Jupiter', 'Mercury', 'Saturn'};
    const femaleGroup = {'Moon', 'Venus'};
    final out = {for (final p in shadbalaGrahas) p: 0.0};
    double check(String pl, int sIdx) {
      if (maleGroup.contains(pl) && isOddSign(sIdx)) {
        return 15;
      }
      if (femaleGroup.contains(pl) && !isOddSign(sIdx)) {
        return 15;
      }
      return 0;
    }

    for (final p in shadbalaGrahas) {
      out[p] = out[p]! + check(p, getSign(_p(p)));
      final ds = divisional(_p(p), 9).$1;
      out[p] = out[p]! + check(p, ds);
    }
    return out;
  }

  Map<String, double> kendradiBala() {
    final out = <String, double>{};
    final ascS = getSign(asc);
    for (final p in shadbalaGrahas) {
      final s = getSign(_p(p));
      final h = pyIntMod(s - ascS, 12) + 1;
      if (const {1, 4, 7, 10}.contains(h)) {
        out[p] = 60.0;
      } else if (const {2, 5, 8, 11}.contains(h)) {
        out[p] = 30.0;
      } else {
        out[p] = 15.0;
      }
    }
    return out;
  }

  Map<String, double> drekkanaBala() {
    const males = {'Sun', 'Mars', 'Jupiter'};
    const females = {'Moon', 'Venus'};
    const neuters = {'Mercury', 'Saturn'};
    final out = <String, double>{};
    for (final p in shadbalaGrahas) {
      final deg = getSignLon(_p(p));
      var val = 0.0;
      if (males.contains(p) && deg < 10.0) {
        val = 15.0;
      } else if (females.contains(p) && 10.0 <= deg && deg < 20.0) {
        val = 15.0;
      } else if (neuters.contains(p) && 20.0 <= deg && deg <= 30.0) {
        val = 15.0;
      }
      out[p] = val;
    }
    return out;
  }

  Map<String, Map<String, double>> sthanaBala() {
    final u = uchchaBala();
    final s = saptavargajaBala();
    final o = ojayugmaBala();
    final k = kendradiBala();
    final d = drekkanaBala();
    return {
      'uchcha': u,
      'saptavargaja': s,
      'ojayugma': o,
      'kendradi': k,
      'drekkana': d,
      'total': {
        for (final p in shadbalaGrahas)
          p: u[p]! + s[p]! + o[p]! + k[p]! + d[p]!,
      },
    };
  }

  // ========================== DIG BALA ==========================

  Map<String, double> digBala() {
    final out = <String, double>{};
    for (final p in shadbalaGrahas) {
      final rel = normalize(_p(p) - asc);
      final powerAngle = pyMapGet(digBalaAngles, p);
      final diff = getAngularDistance(rel, powerAngle);
      out[p] = (180.0 - diff) / 3.0;
    }
    return out;
  }

  // ========================== KALA BALA ==========================

  double _localApparentTimeDeg() {
    final jdCivil = jd + 0.5;
    final utFrac = jdCivil - pyInt(jdCivil.floorToDouble()).toDouble();
    final utHours = utFrac * 24.0;
    final lonHours = lon / 15.0;
    final eqDays = jme.timeEqu(jd);
    final eqHours = eqDays * 24.0;
    final latHours = pyMod(utHours + lonHours + eqHours, 24);
    return normalize(latHours * 15.0);
  }

  Map<String, double> nathonnataBala() {
    final bt = _localApparentTimeDeg();
    final out = <String, double>{};
    for (final p in shadbalaGrahas) {
      if (p == 'Mercury') {
        out[p] = 60.0;
      } else if (const {'Sun', 'Jupiter', 'Venus'}.contains(p)) {
        final distMidnight = bt <= 180.0 ? bt : (360.0 - bt);
        out[p] = distMidnight / 3.0;
      } else {
        final distNoon = (bt - 180.0).abs();
        out[p] = distNoon / 3.0;
      }
    }
    return out;
  }

  Map<String, double> pakshaBala() {
    final diff = getAngularDistance(_p('Moon'), _p('Sun'));
    final base = diff / 3.0;
    const benefics = ['Jupiter', 'Venus', 'Moon'];
    var mercuryBenefic = false;
    final mSign = getSign(_p('Mercury'));
    for (final b in benefics) {
      if (b == 'Moon') {
        continue;
      }
      if (getSign(_p(b)) == mSign) {
        mercuryBenefic = true;
        break;
      }
    }
    return {
      for (final p in shadbalaGrahas)
        p: (benefics.contains(p) || (p == 'Mercury' && mercuryBenefic))
            ? base
            : (60.0 - base),
    };
  }

  Map<String, double> tribhagaBala() {
    final out = {for (final p in shadbalaGrahas) p: 0.0};
    out['Jupiter'] = 60.0;
    final geopos = [lon, lat, 0.0];
    const rsmi = jme.calcRise | jme.bitDiscCenter;
    const ssmi = jme.calcSet | jme.bitDiscCenter;
    final t = jd;
    final sr = _sunEventJd(jd, rsmi, geopos);
    final ss = _sunEventJd(jd, ssmi, geopos);
    var isDay = false;
    final double partLen;
    final double elapsed;
    if (sr <= t && t < ss) {
      isDay = true;
      partLen = (ss - sr) / 3.0;
      elapsed = t - sr;
    } else if (t < sr) {
      final ssPrev = _sunEventJd(t - 1.0, ssmi, geopos);
      partLen = (sr - ssPrev) / 3.0;
      elapsed = t - ssPrev;
    } else {
      final srNext = _sunEventJd(t + 1.0, rsmi, geopos);
      partLen = (srNext - ss) / 3.0;
      elapsed = t - ss;
    }
    final part = math.min(math.max(pyInt(pyFloorDiv(elapsed, partLen)), 0), 2);
    final lord = isDay
        ? const ['Mercury', 'Sun', 'Saturn'][part]
        : const ['Moon', 'Venus', 'Mars'][part];
    out[lord] = 60.0;
    return out;
  }

  (String, String) _getAbdaMasaLordsAccurate() {
    const dayLords = [
      'Sun',
      'Moon',
      'Mars',
      'Mercury',
      'Jupiter',
      'Venus',
      'Saturn',
    ];
    const flags = jme.flgJme | jme.flgSidereal | jme.flgSpeed;
    final sunNow = jme.calcUt(jd, jme.sun, flags).$1[0];
    final currSignStartDeg = (pyInt(sunNow / 30) * 30).toDouble();
    final dt = sunNow - currSignStartDeg;
    var tEst = jd - dt;
    for (var i = 0; i < 3; i++) {
      final pos = jme.calcUt(tEst, jme.sun, flags).$1[0];
      var diff = normalize(pos - currSignStartDeg);
      if (diff > 180) {
        diff -= 360;
      }
      // Convergence threshold as written in Python shadbala.py.
      if (diff.abs() < 0.0001) {
        break;
      }
      tEst -= diff * 1.0;
    }
    final tLocalMasa = tEst + (tz / 24.0);
    final wdMasa = pyIntMod(pyInt(tLocalMasa + 1.5), 7);
    final masaLord = dayLords[wdMasa];

    var tAries = jd - sunNow;
    for (var i = 0; i < 5; i++) {
      final pos = jme.calcUt(tAries, jme.sun, flags).$1[0];
      var diff = normalize(pos - 0.0);
      if (diff > 180) {
        diff -= 360;
      }
      if (diff.abs() < 0.0001) {
        break;
      }
      tAries -= diff * 1.01;
    }
    final tLocalAbda = tAries + (tz / 24.0);
    final wdAbda = pyIntMod(pyInt(tLocalAbda + 1.5), 7);
    return (dayLords[wdAbda], masaLord);
  }

  Map<String, Map<String, double>> lordsStrengthDetailed() {
    final jdLocal = jd + (tz / 24.0);
    final wdLocal = pyIntMod(pyInt(jdLocal + 1.5), 7);
    const dayLords = {
      0: 'Sun',
      1: 'Moon',
      2: 'Mars',
      3: 'Mercury',
      4: 'Jupiter',
      5: 'Venus',
      6: 'Saturn',
    };
    final vara = pyMapGet(dayLords, wdLocal);
    final geopos = [lon, lat, 0.0];
    var sr = _sunEventJd(jd, jme.calcRise | jme.bitDiscCenter, geopos);
    if (jd < sr) {
      sr = _sunEventJd(jd - 1.0, jme.calcRise | jme.bitDiscCenter, geopos);
    }
    final hora = horaLord(vara, pyInt((jd - sr) * 24.0));
    final (abda, masa) = _getAbdaMasaLordsAccurate();
    final abdaScores = {
      for (final p in shadbalaGrahas) p: p == abda ? 15.0 : 0.0,
    };
    final masaScores = {
      for (final p in shadbalaGrahas) p: p == masa ? 30.0 : 0.0,
    };
    final varaScores = {
      for (final p in shadbalaGrahas) p: p == vara ? 45.0 : 0.0,
    };
    final horaScores = {
      for (final p in shadbalaGrahas) p: p == hora ? 60.0 : 0.0,
    };
    return {
      'abda': abdaScores,
      'masa': masaScores,
      'vara': varaScores,
      'hora': horaScores,
      'total': {
        for (final p in shadbalaGrahas)
          p: abdaScores[p]! + masaScores[p]! + varaScores[p]! + horaScores[p]!,
      },
    };
  }

  double _declination(String p) => jme
      .calcUt(jd, pyMapGet(jmePlanetIds, p), jme.flgJme | jme.flgEquatorial)
      .$1[1];

  Map<String, double> ayanaBala() {
    final out = <String, double>{};
    // BPHS Ch 27 V 15-17: 24 degrees for Obliquity (Kranti).
    const eps = 24.0;
    const denom = 48.0;
    for (final p in shadbalaGrahas) {
      final dec = _declination(p);
      final declAbs = dec.abs();
      final isNorth = dec >= 0;
      var pVal = 0.0;
      if (p == 'Mercury') {
        pVal = eps + declAbs;
      } else if (const {'Sun', 'Mars', 'Jupiter', 'Venus'}.contains(p)) {
        pVal = isNorth ? eps + declAbs : eps - declAbs;
      } else if (const {'Moon', 'Saturn'}.contains(p)) {
        pVal = !isNorth ? eps + declAbs : eps - declAbs;
      }
      final score = 60.0 * (pVal / denom);
      out[p] = p == 'Sun' ? score * 2.0 : score;
    }
    return out;
  }

  Map<String, double> yuddhaBalaAdj(Map<String, double> preTotal) {
    const fighters = ['Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'];
    final adj = {for (final p in shadbalaGrahas) p: 0.0};
    for (var i = 0; i < fighters.length; i++) {
      for (var j = i + 1; j < fighters.length; j++) {
        final p1 = fighters[i];
        final p2 = fighters[j];
        if (getAngularDistance(_p(p1), _p(p2)) <= 1.0) {
          final diffS = (pyMapGet(preTotal, p1) - pyMapGet(preTotal, p2)).abs();
          final diffD =
              (pyMapGet(bimbaMana, p1) - pyMapGet(bimbaMana, p2)).abs();
          // Threshold as written in Python shadbala.py.
          if (diffD < 1e-9) {
            continue;
          }
          final val = diffS / diffD;
          final dec1 = _declination(p1);
          final dec2 = _declination(p2);
          final winner = dec1 > dec2 ? p1 : p2;
          final loser = winner == p1 ? p2 : p1;
          adj[winner] = adj[winner]! + val;
          adj[loser] = adj[loser]! - val;
        }
      }
    }
    return adj;
  }

  // ========================== CHESTA BALA ==========================

  /// Seeghra Kendra Chesta Bala (BPHS Ch 27 V 24-25).
  Map<String, double> cheshtaBala(
    Map<String, double> ayana,
    Map<String, double> paksha,
  ) {
    final out = <String, double>{
      'Sun': pyMapGet(ayana, 'Sun'),
      'Moon': pyMapGet(paksha, 'Moon'),
    };
    for (final p in const ['Mercury', 'Venus', 'Mars', 'Jupiter', 'Saturn']) {
      double ck;
      if (const ['Mars', 'Jupiter', 'Saturn'].contains(p)) {
        final seeghra = jme.calcUt(jd, jme.sun, jme.flgJme).$1[0];
        ck = normalize(seeghra - _p(p));
      } else {
        final pid = pyMapGet(jmePlanetIds, p);
        final helioLong = jme.calcUt(jd, pid, jme.flgJme | jme.flgHelctr).$1[0];
        final meanSun = jme.calcUt(jd, jme.sun, jme.flgJme).$1[0];
        ck = normalize(helioLong - meanSun);
      }
      if (ck > 180.0) {
        ck = 360.0 - ck;
      }
      out[p] = ck / 3.0;
    }
    return out;
  }

  // ========================== NAISARGIKA BALA ==========================

  Map<String, double> naisargikaBala() => {
        for (final p in shadbalaGrahas) p: pyMapGet(naisargikaBalaValues, p),
      };

  // ========================== DRIK BALA ==========================

  static double _special(String aspector, double dist) {
    var specialVal = 0.0;
    void consider(double centre) {
      if ((dist - centre).abs() < 30) {
        specialVal = pyMax(
          specialVal,
          drishtiValueCurve(180.0 - (dist - centre).abs()),
        );
      }
    }

    if (aspector == 'Mars') {
      consider(90);
      consider(210);
    } else if (aspector == 'Jupiter') {
      consider(120);
      consider(240);
    } else if (aspector == 'Saturn') {
      consider(60);
      consider(270);
    }
    return specialVal;
  }

  Map<String, double> drikBala() {
    final mSign = getSign(_p('Mercury'));
    final mercuryBenefic =
        ['Jupiter', 'Venus'].any((b) => getSign(_p(b)) == mSign);
    final out = {for (final p in shadbalaGrahas) p: 0.0};
    for (final aspected in shadbalaGrahas) {
      var netScore = 0.0;
      for (final aspector in shadbalaGrahas) {
        if (aspector == aspected) {
          continue;
        }
        final dist = normalize(_p(aspected) - _p(aspector));
        var raw = 0.0;
        if (0 < dist && dist <= 180) {
          raw = drishtiValueCurve(dist);
        }
        final specialVal = _special(aspector, dist);
        if (specialVal > raw) {
          raw = specialVal;
        }
        if (raw == 0) {
          continue;
        }
        final isBen = const {'Jupiter', 'Venus', 'Moon'}.contains(aspector) ||
            (aspector == 'Mercury' && mercuryBenefic);
        if (aspector == 'Jupiter' || aspector == 'Mercury') {
          netScore += raw;
        } else if (isBen) {
          netScore += raw / 4.0;
        } else {
          netScore -= raw / 4.0;
        }
      }
      out[aspected] = netScore;
    }
    return out;
  }

  /// Python `calculate_all`: (totals, breakdown).
  (Map<String, double>, Map<String, Object?>) calculateAll() {
    final s = sthanaBala();
    final d = digBala();
    final c = cheshtaBala(ayanaBala(), pakshaBala());
    final n = naisargikaBala();
    final dr = drikBala();
    final lordsDet = lordsStrengthDetailed();
    final nath = nathonnataBala();
    final pak = pakshaBala();
    final tri = tribhagaBala();
    final aya = ayanaBala();
    final lt = lordsDet['total']!;
    final kPartial = {
      for (final p in shadbalaGrahas)
        p: lt[p]! + nath[p]! + pak[p]! + tri[p]! + aya[p]!,
    };
    final st = s['total']!;
    final preTotal = {
      for (final p in shadbalaGrahas)
        p: st[p]! + d[p]! + c[p]! + n[p]! + dr[p]! + kPartial[p]!,
    };
    final yAdj = yuddhaBalaAdj(preTotal);
    final kFinal = {
      for (final p in shadbalaGrahas) p: kPartial[p]! + yAdj[p]!,
    };
    final totals = {
      for (final p in shadbalaGrahas) p: preTotal[p]! + yAdj[p]!,
    };
    final breakdown = <String, Object?>{
      'Sthana_Bala': s,
      'Dig_Bala': d,
      'Kala_Bala': {
        'nathonnata': nath,
        'paksha': pak,
        'tribhaga': tri,
        'abda': lordsDet['abda'],
        'masa': lordsDet['masa'],
        'vara': lordsDet['vara'],
        'hora': lordsDet['hora'],
        'ayana': aya,
        'yuddha_adj': yAdj,
        'total': kFinal,
      },
      'Cheshta_Bala': c,
      'Naisargika_Bala': n,
      'Drik_Bala': dr,
      'Shadbala_Total': totals,
    };
    return (totals, breakdown);
  }

  Map<String, Map<String, int>> getShodashvargaTable() {
    const vargas = [1, 2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60];
    return {
      for (final n in vargas)
        'D$n': {
          for (final p in shadbalaGrahas) p: divisional(_p(p), n).$1 + 1,
        },
    };
  }

  Map<String, Object?> getShadbalaAnalysis() {
    final (totals, _) = calculateAll();
    final rows = <String, Object?>{};
    for (final MapEntry(key: p, value: val) in totals.entries) {
      final minReq = minimumShadbalaRequirements[p] ?? 0.0;
      final ratio = minReq > 0 ? (val / minReq) : null;
      rows[p] = {
        'virupas': val,
        'rupas': val / 60.0,
        'minimum_required': minReq > 0 ? minReq : 0.0,
        'ratio_to_minimum': ratio,
      };
    }
    final ranking = pySortedBy<MapEntry<String, double>, double>(
      totals.entries,
      (kv) => kv.value,
      (a, b) => a < b ? -1 : (b < a ? 1 : 0),
      reverse: true,
    );
    return {
      'by_planet': rows,
      'ranking': [
        for (final (i, kv) in ranking.indexed)
          {'planet': kv.key, 'virupas': kv.value, 'rank': i + 1},
      ],
    };
  }

  Map<String, Map<String, int>> getShodashvargaBhavTable() {
    final vargaSigns = getShodashvargaTable();
    final out = <String, Map<String, int>>{};
    for (final MapEntry(:key, value: row) in vargaSigns.entries) {
      final n = int.parse(key.substring(1));
      final lagSign1 = divisional(asc, n).$1 + 1;
      out[key] = {
        for (final MapEntry(key: p, value: sign1) in row.entries)
          p: pyIntMod(sign1 - lagSign1, 12) + 1,
      };
    }
    return out;
  }

  Map<String, Map<String, String>> getPermanentTable() => {
        for (final p1 in shadbalaGrahas)
          p1: {
            for (final p2 in shadbalaGrahas)
              p2: p1 == p2 ? 'self' : permanentRelation(p1, p2),
          },
      };

  Map<String, Map<String, String>> getTemporalTable() => {
        for (final p1 in shadbalaGrahas)
          p1: {
            for (final p2 in shadbalaGrahas)
              p2: p1 == p2 ? 'self' : temporaryRelation(p1, p2, allBodies),
          },
      };

  Map<String, Map<String, String>> getFriendshipTable() => {
        for (final p1 in shadbalaGrahas)
          p1: {
            for (final p2 in shadbalaGrahas)
              p2: p1 == p2 ? 'self' : compoundRelation(p1, p2, allBodies),
          },
      };

  /// Full 7x7 matrix of aspect values (Virupas) between planets.
  Map<String, Map<String, double>> getDrigBalaMatrix() {
    final matrix = <String, Map<String, double>>{};
    for (final aspected in shadbalaGrahas) {
      final row = <String, double>{};
      final lon2 = _p(aspected);
      for (final aspector in shadbalaGrahas) {
        if (aspector == aspected) {
          row[aspector] = 0.0;
          continue;
        }
        final lon1 = _p(aspector);
        final ang = normalize(lon2 - lon1);
        var raw = drishtiValueCurve(ang) + viseshaDrishtiBonus(aspector, ang);
        final specialVal = _special(aspector, ang);
        if (specialVal > raw) {
          raw = specialVal;
        }
        row[aspector] = raw;
      }
      matrix[aspected] = row;
    }
    return matrix;
  }
}

/// Python `VimshopakaCalculator`.
class VimshopakaCalculator {
  VimshopakaCalculator(this.planets);

  final Map<String, double> planets;

  /// Detailed points per varga for Vimsopaka Bala.
  Map<String, Map<String, Object?>> getVimsopakaBreakdown([
    String vargaScheme = 'Shodashavarga',
  ]) {
    final weights =
        (vimshopakaWeights[vargaScheme] ?? const <int, num>{}) as Map<int, num>;
    if (weights.isEmpty) {
      return {};
    }
    final report = <String, Map<String, Object?>>{};
    for (final p in shadbalaGrahas) {
      final vargas = <String, Object?>{};
      num totalWeighted = 0.0;
      for (final MapEntry(key: vNum, value: weight) in weights.entries) {
        final sIdx = divisional(pyMapGet(planets, p), vNum).$1;
        final lord = pyMapGet(signLords, sIdx);
        final rel = lord == p ? 'Own' : 'Neutral';
        final pts = vargaViswaPoints[rel] ?? 10.0;
        final weighted = pts * weight;
        totalWeighted += weighted;
        vargas['D$vNum'] = {
          'sign_lord': lord,
          'relationship': rel,
          'dignity_points': pts,
          'weight': weight,
          'weighted_contribution': weighted / 20.0,
        };
      }
      report[p] = {'vargas': vargas, 'total_vimsopaka': totalWeighted / 20.0};
    }
    return report;
  }
}

/// Python `calculate_ishta_kashta_phala`.
Map<String, Map<String, double>> calculateIshtaKashtaPhala(
  Map<String, num> planets,
  num jdUt,
) {
  final output = <String, Map<String, double>>{};
  final sc = ShadbalaCalculator(planets, 0.0, jdUt, {});
  final (_, breakdown) = sc.calculateAll();
  final sthana = breakdown['Sthana_Bala']! as Map<String, Map<String, double>>;
  final cheshta = breakdown['Cheshta_Bala']! as Map<String, double>;
  for (final p in shadbalaGrahas) {
    final uBala = pyMin(sthana['uchcha']![p]!, 60);
    final cBala = pyMin(cheshta[p]!, 60);
    var ishta = _sqrt(uBala * cBala);
    if (ishta > 60.0) {
      ishta = 60.0;
    }
    final kU = pyMax(0, 60.0 - uBala);
    final kC = pyMax(0, 60.0 - cBala);
    final kashta = _sqrt(kU * kC);
    output[p] = {'Ishta_Phala': ishta, 'Kashta_Phala': kashta};
  }
  return output;
}

/// Python `calculate_aspect_virupas`.
double calculateAspectVirupas(
  double aspectorLon,
  double aspectedLon, [
  String? aspectorName,
]) {
  final diff = normalize(aspectedLon - aspectorLon);
  var val = drishtiValueCurve(diff);
  if (aspectorName != null && aspectorName.isNotEmpty) {
    val += viseshaDrishtiBonus(aspectorName, diff);
  }
  if (val > 60.0) {
    val = 60.0;
  }
  return val;
}
