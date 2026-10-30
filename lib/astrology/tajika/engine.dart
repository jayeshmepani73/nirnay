// Port of astrology/tajika/engine.py: Tajika (Varshaphala) helpers:
// relationships, Panchavargiya Bala, Sahams, Ithashala/Easarpha, Tripataki
// Vedha, Muntha, the annual Yogini dasha, the solar return instant, the
// year lord and Harsha Bala.
import '../astronomy/jme_compat.dart' as jme;
import '../astronomy/sun_times.dart' show getSunriseSunset;
import '../core/config.dart' as config;
import '../core/constants_data.dart'
    show
        dayTriRashiLords,
        haddaTerms,
        nightTriRashiLords,
        parasharaRelationships,
        sahams,
        sidmMap,
        signLords,
        tajikaDeeptamsha,
        tajikaSpeedOrder;
import '../core/py_compat.dart';
import '../core/py_tz.dart' show PyTzZone;

// Python `%` on numbers: int when both operands are ints.
num _mod(num a, num m) =>
    (a is int && m is int) ? pyIntMod(a, m) : pyMod(a.toDouble(), m.toDouble());

// `astrology.core.normalize` (x % 360) keeping an int result for an int.
num _normalize(num x) => _mod(x, 360);

num _lon(Object? v) => v! as num;

// ==============================================================================
// HELPERS
// ==============================================================================

String getTemporalRelationship(
    String p1Name, num p1Lon, String p2Name, num p2Lon) {
  final s1 = pyInt(p1Lon / 30);
  final s2 = pyInt(p2Lon / 30);
  final dist = pyIntMod(s2 - s1, 12) + 1;
  return const [2, 3, 4, 10, 11, 12].contains(dist) ? 'Friend' : 'Enemy';
}

/// Python looks up 'Friends', 'Neutrals' and 'Enemies' while the table keys
/// are lower case, so every pair falls through to 'Neutral'.
String getNaturalRelationship(String p1, String? p2) {
  final rel = parasharaRelationships[p1] ?? const <String, List<String>>{};
  if ((rel['Friends'] ?? const []).contains(p2)) {
    return 'Friend';
  }
  if ((rel['Neutrals'] ?? const []).contains(p2)) {
    return 'Neutral';
  }
  if ((rel['Enemies'] ?? const []).contains(p2)) {
    return 'Enemy';
  }
  return 'Neutral';
}

String getCompoundRelationship(
    String p1Name, num p1Lon, String? p2Name, num p2Lon) {
  if (p1Name == p2Name) {
    return 'Own';
  }
  final nat = getNaturalRelationship(p1Name, p2Name);
  final temp = getTemporalRelationship(p1Name, p1Lon, '$p2Name', p2Lon);
  if (nat == 'Friend') {
    return temp == 'Friend' ? 'Friend' : 'Neutral';
  }
  if (nat == 'Neutral') {
    return temp == 'Friend' ? 'Friend' : 'Enemy';
  }
  return temp == 'Friend' ? 'Neutral' : 'Enemy';
}

double _score(int base, String rel) =>
    base *
    (const {'Own': 1.0, 'Friend': 0.75, 'Neutral': 0.5, 'Enemy': 0.25}[rel] ??
        0);

const _tajikaPlanets = [
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
];

// ==============================================================================
// PANCHAVARGIYA BALA
// ==============================================================================

/// Five-fold strength (Kshetra, Uchcha, Hadda, Drekkana, Navamsa) of the
/// seven planets present in [planets].
Map<String, Object?> calculatePanchavargiyaBala(
    Map<String, Object?> planets, Object? ascLon) {
  final out = <String, Object?>{};
  num getLon(String? p) =>
      planets.containsKey(p) ? _lon(planets[p]) : 0; // planets.get(p, 0)
  String rel(String p, num lon, String? lord) =>
      lord == p ? 'Own' : getCompoundRelationship(p, lon, lord, getLon(lord));
  for (final p in _tajikaPlanets) {
    if (!planets.containsKey(p)) {
      continue;
    }
    final lon = _lon(planets[p]);
    final deg = _mod(lon, 30);
    final sign = pyInt(lon / 30);

    final lrd = pyMapGet(signLords, sign);
    final kshetra = _score(30, rel(p, lon, lrd));

    const eb = {
      'Sun': 190,
      'Moon': 213,
      'Mars': 118,
      'Mercury': 345,
      'Jupiter': 275,
      'Venus': 177,
      'Saturn': 20,
    };
    final dist = (lon - (eb[p] ?? 0)).abs();
    final uchcha = (((dist < 360 - dist) ? dist : 360 - dist) / 180) * 20;

    String? hLrd;
    for (final (lim, lord) in haddaTerms[sign] ?? const <(int, String)>[]) {
      if (deg < lim) {
        hLrd = lord;
        break;
      }
    }
    final hadda =
        (hLrd != null && hLrd.isNotEmpty) ? _score(15, rel(p, lon, hLrd)) : 0;

    final dLrd = const [
      'Mars',
      'Mercury',
      'Jupiter',
      'Venus',
      'Saturn',
      'Sun',
      'Moon',
    ][pyIntMod(sign * 3 + pyInt(deg / 10), 7)];
    final drekkana = _score(10, rel(p, lon, dLrd));

    final navPart = pyInt(deg / 3.333333333);
    final sSign = const [0, 3, 6, 9].contains(sign)
        ? sign
        : (const [1, 4, 7, 10].contains(sign)
            ? pyIntMod(sign + 8, 12)
            : pyIntMod(sign + 4, 12));
    final nLrd = pyMapGet(signLords, pyIntMod(sSign + navPart, 12));
    final navamsa = _score(5, rel(p, lon, nLrd));

    final tot = kshetra + uchcha + hadda + drekkana + navamsa;
    final cls = tot <= 5
        ? 'Weak'
        : (tot <= 10 ? 'Medium' : (tot <= 15 ? 'Full' : 'Extraordinary'));
    out[p] = {
      'Kshetra': kshetra,
      'Uchcha': uchcha,
      'Hadda': hadda,
      'Drekkana': drekkana,
      'Navamsa': navamsa,
      'Total': tot,
      'Class': cls,
    };
  }
  return out;
}

// ==============================================================================
// SAHAMS (20 CORE)
// ==============================================================================

/// Every Saham in the Saham table as name -> degree, Punya first so that
/// the Sahams built on it can use it.
Map<String, num> calculateSahams(
    Map<String, Object?> planets, num ascLon, Object? isDay) {
  final s = <String, num>{};
  final ll = pyMapGet(signLords, pyInt(ascLon / 30));
  final ascLordLon = planets.containsKey(ll) ? _lon(planets[ll]) : 0;

  num parseComponent(String comp) {
    switch (comp) {
      case 'Ascendant':
        return ascLon;
      case 'Asc_Lord':
        return ascLordLon;
      case 'Cusp8':
        return _normalize(ascLon + 210);
      case 'Cusp2':
        return _normalize(ascLon + 30);
      case 'Cusp9':
        return _normalize(ascLon + 240);
      case 'Cusp11':
        return _normalize(ascLon + 300);
      case 'Cusp4':
        return _normalize(ascLon + 90);
    }
    if (planets.containsKey(comp)) {
      return _lon(planets[comp]);
    }
    if (s.containsKey(comp)) {
      return s[comp]!;
    }
    return 0;
  }

  final orderedKeys = [
    'Punya',
    for (final k in sahams.keys)
      if (k != 'Punya') k,
  ];
  for (final name in orderedKeys) {
    final (a, b, c) =
        pyMapGet(pyMapGet(sahams, name), pyTruthy(isDay) ? 'Day' : 'Night');
    final va = parseComponent(a);
    final vb = parseComponent(b);
    final vc = parseComponent(c);
    s[name] = _normalize(va - vb + vc);
  }
  return s;
}

/// One Saham with the plain (ascendant or planet) components; null for a
/// name outside the table.
num? calculateSaham(
    String name, Map<String, Object?> planets, num ascLon, Object? isDay) {
  if (!sahams.containsKey(name)) {
    return null;
  }
  final (a, b, c) = sahams[name]![pyTruthy(isDay) ? 'Day' : 'Night']!;
  num v(String x) => x == 'Ascendant'
      ? ascLon
      : (planets.containsKey(x) ? _lon(planets[x]) : 0);
  final pa = v(a);
  final pb = v(b);
  final pc = v(c);
  return _normalize(pa - pb + pc);
}

// ==============================================================================
// YOGAS
// ==============================================================================

/// Ithashala (applying) and Easarpha (separating) aspects between pairs in
/// Tajika speed order, within the mean of the two deeptamsha orbs.
List<Map<String, Object?>> calculateTajikaYogas(Map<String, Object?> planets) {
  final y = <Map<String, Object?>>[];
  final pNames = [
    for (final p in tajikaSpeedOrder)
      if (planets.containsKey(p)) p,
  ];
  for (var i = 0; i < pNames.length; i++) {
    for (var j = i + 1; j < pNames.length; j++) {
      final f = pNames[i];
      final sl = pNames[j];
      final lf = _lon(planets[f]);
      final lsl = _lon(planets[sl]);
      final orb =
          (pyMapGet(tajikaDeeptamsha, f) + pyMapGet(tajikaDeeptamsha, sl)) /
              2.0;
      final df = _mod(lf, 30);
      final dsl = _mod(lsl, 30);
      final asp = pyIntMod(pyInt(lsl / 30) - pyInt(lf / 30), 12) + 1;
      if (const [1, 3, 4, 5, 7, 9, 10, 11].contains(asp)) {
        if (df < dsl && (dsl - df) <= orb) {
          y.add({
            'type': 'Ithashala',
            'subtype': (dsl - df) < 1 ? 'Purna' : 'Ithashala',
            'planets': [f, sl],
            'desc': '$f applying to $sl',
          });
        } else if (df > dsl && (df - dsl) <= orb) {
          y.add({
            'type': 'Easarpha',
            'planets': [f, sl],
            'desc': '$f separating from $sl',
          });
        }
      }
    }
  }
  return y;
}

// ==============================================================================
// TRIPATAKI & MUNTHA
// ==============================================================================

int _orN(int v, int n) => v != 0 ? v : n;

/// Tripataki Chakra: the progressed sign of each planet for the year of age
/// and the planets in vedha with the annual lagna and the progressed Moon.
Map<String, Object?> calculateTripatakiVedha(
    int by, int cy, Map<String, Object?> natal, num annualLagna) {
  final age = cy - by + 1;
  num get(String p) => natal.containsKey(p) ? _lon(natal[p]) : 0;
  final prog = <String, num>{
    'Moon': _mod(get('Moon') + _orN(pyIntMod(age, 9), 9) - 1, 12),
  };
  for (final p in const ['Sun', 'Mercury', 'Jupiter', 'Venus', 'Saturn']) {
    prog[p] = _mod(get(p) + _orN(pyIntMod(age, 4), 4) - 1, 12);
  }
  prog['Mars'] = _mod(get('Mars') + _orN(pyIntMod(age, 6), 6) - 1, 12);
  if (natal.containsKey('Rahu')) {
    prog['Rahu'] =
        _mod(_lon(natal['Rahu']) - _orN(pyIntMod(age, 6), 6) + 1 + 12, 12);
    prog['Ketu'] = _mod(prog['Rahu']! + 6, 12);
  }
  const vPts = [0, 3, 7, 8, 11];
  final vl = [
    for (final MapEntry(key: p, value: s) in prog.entries)
      if (vPts.contains(_mod(s - annualLagna + 12, 12))) p,
  ];
  final vm = [
    for (final MapEntry(key: p, value: s) in prog.entries)
      if (p != 'Moon' && vPts.contains(_mod(s - prog['Moon']! + 12, 12))) p,
  ];
  return {'Points': prog, 'Vedha_on_Lagna': vl, 'Vedha_on_Moon': vm};
}

/// Muntha: the birth lagna progressed one sign per completed year.
num calculateMuntha(num birthAscSignIdx, num ageCompleted) =>
    _mod(birthAscSignIdx + ageCompleted, 12);

/// Annual Yogini dasha: the 36-year Yogini cycle compressed to 360 days,
/// starting from the Moon's nakshatra Yogini.
List<Map<String, Object?>> calculateYoginiAnnualDasha(num moonLon) {
  const span = 13.3333333333;
  final nkIdx = pyInt(moonLon / span) + 1;
  var yIdx = pyIntMod(nkIdx + 3, 8);
  if (yIdx == 0) {
    yIdx = 8;
  }
  const order = [
    'Mangala',
    'Pingala',
    'Dhanya',
    'Bhramari',
    'Bhadrika',
    'Ulka',
    'Siddha',
    'Sankata',
  ];
  const years = [1, 2, 3, 4, 5, 6, 7, 8];
  const totalDays = 360.0;
  const scale = totalDays / 36.0;
  final res = <Map<String, Object?>>[];
  final startLordIdx = yIdx - 1;
  var currDay = 0.0;
  for (var i = 0; i < 8; i++) {
    final idx = pyIntMod(startLordIdx + i, 8);
    final durDays = years[idx] * scale;
    res.add({
      'yogini': order[idx],
      'duration_days': durDays,
      'start_day': currDay,
      'end_day': currDay + durDays,
    });
    currDay += durDays;
  }
  return res;
}

// `timedelta / 2` rounds microseconds half to even.
int _halfMicros(int us) {
  final q = pyIntFloorDiv(us, 2);
  final r = us - 2 * q;
  return (r == 1 && q.isOdd) ? q + 1 : q;
}

double _jdFromDatetime(PyDateTime dt) {
  final u = dt.isAware ? dt.toUtc() : dt;
  return jme.jdFromUtcFields(
      u.year, u.month, u.day, u.hour, u.minute, u.second, u.microsecond);
}

// `aware.astimezone(dt.tzinfo)`: by pytz zone or by fixed offset.
PyDateTime _toZoneOf(PyDateTime aware, PyDateTime zoneOf) {
  final zone = zoneOf.pytzZone;
  if (zone != null) {
    return PyTzZone(zone).fromUtcMicros(aware.utcMicros);
  }
  return aware.withOffset(zoneOf.utcOffsetMicros!, zoneOf.tzName);
}

/// Varsha Pravesh: the instant in [targetYear] when the sidereal Sun
/// returns to its natal longitude (60 bisections of a five-day window
/// starting two days before the birthday), in the birth's zone.
Map<String, Object?> calculateVarshpravesh(
    Map<String, Object?> birthData, int targetYear) {
  final natalSunLon =
      pyMapGet(pyMapGet(birthData, 'planets')! as Map<String, Object?>, 'Sun')!
          as num;
  final birthDate = pyMapGet(birthData, 'date')! as PyDateTime;
  if (!birthDate.isAware) {
    throw PyValueError('Varsha Pravesh needs a timezone-aware birth instant');
  }
  final birthUtc = birthDate.toUtc();
  final approxReturn = birthUtc.replace(year: targetYear);
  final startWindow = approxReturn.addMicros(-2 * 86400000000);
  final mode = sidmMap[pyUpper(config.ayanamsa)];
  if (mode == null) {
    throw PyValueError('Unknown ayanamsa: ${config.ayanamsa}');
  }

  double getSunLon(PyDateTime dt) {
    final jd = _jdFromDatetime(dt);
    return jme.withSiderealMode(mode,
        () => jme.calcUt(jd, jme.sun, jme.flgJme | jme.flgSidereal).$1[0]);
  }

  var low = startWindow;
  var high = startWindow.addMicros(5 * 86400000000);
  for (var i = 0; i < 60; i++) {
    final mid = low.addMicros(_halfMicros(high.differenceMicros(low)));
    final diff = pyMod(getSunLon(mid) - natalSunLon + 180, 360) - 180;
    if (diff < 0) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return {
    'datetime': _toZoneOf(low, birthDate),
    'sun_longitude': natalSunLon,
    'age_completed': targetYear - birthDate.year,
  };
}

/// Year lord: the strongest candidate (Munthesh, natal and annual lagna
/// lords, the day or night Pati and the Tri-Rashi lord) aspecting the annual
/// lagna; Munthesh when none does.
Map<String, Object?> determineYearLord(
    Map<String, Object?> varshaData, Object? natalAscLord, int munthaSign) {
  final ascendant = pyMapGet(varshaData, 'ascendant')! as num;
  final vAscSign = pyInt(ascendant / 30);
  final vDt = pyMapGet(varshaData, 'date')! as PyDateTime;
  final vDict = <String, Object>{
    'year': vDt.year,
    'month': vDt.month,
    'day': vDt.day,
    'latitude': pyMapGet(varshaData, 'latitude')!,
    'longitude': pyMapGet(varshaData, 'longitude')!,
    'timezone': 'UTC',
  };
  final (sr, ss) = getSunriseSunset(vDict);
  final isDay = sr.compareTo(vDt) <= 0 && vDt.compareTo(ss) <= 0;
  final planets = pyMapGet(varshaData, 'planets')! as Map<String, Object?>;
  final cands = <String, Object?>{
    'Munthesh': pyMapGet(signLords, pyIntMod(munthaSign, 12)),
    'Janma_Lagnesh': natalAscLord,
    'Varsha_Lagnesh': pyMapGet(signLords, vAscSign),
    'Pati': pyMapGet(
        signLords, pyInt(_lon(pyMapGet(planets, isDay ? 'Sun' : 'Moon')) / 30)),
    'TriRashi': (isDay ? dayTriRashiLords : nightTriRashiLords)[vAscSign],
  };
  final valid = <Map<String, Object?>>[];
  final pv = calculatePanchavargiyaBala(planets, ascendant);
  for (final MapEntry(key: role, value: p) in cands.entries) {
    if (pyTruthy(p) && planets.containsKey(p)) {
      final dist = pyIntMod(pyInt(_lon(planets[p]) / 30) - vAscSign, 12) + 1;
      if (const [1, 3, 4, 5, 7, 9, 10, 11].contains(dist)) {
        // Python reads the lower-case key "total", which the bala table
        // never has, so every strength is 0.
        final row = (pv[p] ?? const <String, Object?>{}) as Map;
        valid.add({
          'planet': p,
          'strength': row.containsKey('total') ? row['total'] : 0,
          'role': role,
        });
      }
    }
  }
  if (valid.isEmpty) {
    return {
      'year_lord': cands['Munthesh'],
      'candidates': cands,
      'note': 'Munthesh by default',
    };
  }
  // sorted(reverse=True) is stable for equal strengths.
  final ranked = [...valid];
  pyListSortLt<Map<String, Object?>>(
      ranked, (x, y) => (x['strength']! as num) > (y['strength']! as num));
  return {
    'year_lord': ranked.first['planet'],
    'candidates': cands,
    'valid': valid,
  };
}

// ==============================================================================
// HARSHA BALA (4-FOLD STRENGTH)
// ==============================================================================

/// Harsha Bala (0 to 4): house, own sign, day or night and sign gender.
Map<String, Object?> calculateHarshaBala(
    Map<String, Object?> planets, num ascLon, Object? isDay) {
  final out = <String, Object?>{};
  final ascSign = pyInt(ascLon / 30);
  const houseRules = {
    'Sun': 9,
    'Moon': 4,
    'Mars': 6,
    'Mercury': 4,
    'Jupiter': 11,
    'Venus': 5,
    'Saturn': 12,
  };
  final day = pyTruthy(isDay);
  for (final p in _tajikaPlanets) {
    if (!planets.containsKey(p)) {
      continue;
    }
    final lon = _lon(planets[p]);
    final sign = pyInt(lon / 30);
    final house = pyIntMod(sign - ascSign + 12, 12) + 1;
    var score = 0;
    final breakdown = <String, Object?>{};
    if (house == houseRules[p]) {
      score += 1;
      breakdown['Sthana_Bala'] = true;
    }
    if (pyMapGet(signLords, sign) == p) {
      score += 1;
      breakdown['Swavarga_Bala'] = true;
    }
    const dayPlanets = ['Sun', 'Mars', 'Jupiter', 'Saturn'];
    const nightPlanets = ['Moon', 'Mercury', 'Venus'];
    if ((day && dayPlanets.contains(p)) || (!day && nightPlanets.contains(p))) {
      score += 1;
      breakdown['Dina_Ratri_Bala'] = true;
    }
    final isMasculineSign = pyIntMod(sign, 2) == 0;
    if (const ['Sun', 'Mars', 'Jupiter'].contains(p) && isMasculineSign) {
      score += 1;
      breakdown['Sex_Sign_Bala'] = true;
    } else if (const ['Moon', 'Venus'].contains(p) && !isMasculineSign) {
      score += 1;
      breakdown['Sex_Sign_Bala'] = true;
    } else if (const ['Mercury', 'Saturn'].contains(p)) {
      if (p == 'Saturn' && isMasculineSign) {
        score += 1;
        breakdown['Sex_Sign_Bala'] = true;
      } else if (p == 'Mercury' && !isMasculineSign) {
        score += 1;
        breakdown['Sex_Sign_Bala'] = true;
      }
    }
    out[p] = {'score': score, 'details': breakdown};
  }
  return out;
}
