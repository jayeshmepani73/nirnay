// Port of astrology/horoscope/bhava_chalit.py: Sripati Bhava-Chalit cusps
// (sandhi boundaries) from JME house cusps, planet-to-house mapping and
// Bhava Bala (Bhavadhipati + Bhava Digbala + Bhava Drishti Bala, B.V. Raman
// "Bhava and Graha Balas" Ch. IX, Art. 124-132). Angles are degrees in
// [0, 360); outputs are not rounded.
import '../astronomy/jme_compat.dart' as jme;
import '../core/constants_data.dart' show signLords, zodiacSigns;
import '../core/core.dart' show normalize;
import '../core/py_compat.dart';
import '../core/py_fraction.dart';

/// Python `norm360`.
double norm360(double x) => pyMod(x, 360);

/// Forward arc length from [a] to [b] along increasing longitude, in [0, 360).
double forwardArc(double a, double b) => pyMod(norm360(b) - norm360(a), 360);

/// Circular midpoint between [a] and [b], taken along the shorter arc.
double midpointCircular(double a, double b) {
  final na = norm360(a);
  final nb = norm360(b);
  final d = pyMod(nb - na, 360);
  if (d <= 180.0) {
    return norm360(na + d / 2.0);
  }
  return norm360(na - (360.0 - d) / 2.0);
}

/// Whether [x] lies in the circular interval [start, end) moving forward.
bool angleInInterval(double x, double start, double end) {
  final nx = norm360(x);
  final ns = norm360(start);
  final ne = norm360(end);
  if (ns == ne) {
    return true;
  }
  if (ns < ne) {
    return ns <= nx && nx < ne;
  }
  return nx >= ns || nx < ne;
}

/// 0..11 for Aries..Pisces.
int signIndex(double lon) => pyInt(pyFloorDiv(norm360(lon), 30));

/// Python `deg_in_sign`.
double degInSign(double lon) => pyMod(norm360(lon), 30);

/// Sripati (Porphyry, `hsys` 'O') Bhava-Chalit (sandhis, midpoints), 12 each.
(List<double>, List<double>) bhavaChalitCusps(
  double jdUt,
  double lat,
  double lon, [
  Object hsys = 'O',
]) {
  final cuspsTrop = jme.houses(jdUt, lat, lon, hsys).$1;
  final ay = jme.getAyanamsaUt(jdUt, model: jme.sidmTrueCitra);
  final midpoints = [
    for (var i = 0; i < 12; i++) normalize(pyListIndex(cuspsTrop, i) - ay),
  ];
  final sandhis = <double>[
    for (var i = 0; i < 12; i++)
      midpointCircular(midpoints[pyIntMod(i - 1, 12)], midpoints[i]),
  ];
  return (sandhis, midpoints);
}

/// Sripati house number (1..12, -1 if none) for each planet longitude.
Map<String, int> getHousePlanetMapping(
  Map<String, double> planets,
  (List<double>, List<double>) bhavaData,
) {
  final sandhis = bhavaData.$1;
  final out = <String, int>{};
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    final x = norm360(lon);
    var assigned = -1;
    for (var i = 0; i < 12; i++) {
      final start = pyListIndex(sandhis, i);
      final end = pyListIndex(sandhis, (i + 1) % 12);
      if (angleInInterval(x, start, end)) {
        assigned = i + 1;
        break;
      }
    }
    out[p] = assigned;
  }
  return out;
}

/// Geometrical strength (%) of a planet inside its Sripati bhava: 100 at the
/// Bhava Madhya, 0 at the nearer sandhi, linear within each half-bhava.
double calculateBhavaBala(
  double planetLon,
  int houseNum,
  List<double> sandhis,
  List<double> midpoints,
) {
  if (!(1 <= houseNum && houseNum <= 12)) {
    throw PyValueError('house_num must be 1..12');
  }
  final i = houseNum - 1;
  final start = norm360(pyListIndex(sandhis, i));
  final end = norm360(pyListIndex(sandhis, (i + 1) % 12));
  final mid = norm360(pyListIndex(midpoints, i));
  final x = norm360(planetLon);
  if (!angleInInterval(x, start, end)) {
    throw PyValueError('planet_lon is not inside the provided house interval');
  }
  final startToMid = forwardArc(start, mid);
  final midToEnd = forwardArc(mid, end);
  final startToX = forwardArc(start, x);
  if (startToMid == 0.0 && midToEnd == 0.0) {
    return 100;
  }
  final double strength;
  if (startToX <= startToMid) {
    // Python bhava_chalit.py uses 1e-12 as the zero-width divisor.
    final maxd = startToMid != 0.0 ? startToMid : 1e-12;
    final dist = forwardArc(x, mid);
    strength = 100.0 * (1.0 - (dist / maxd));
  } else {
    final maxd = midToEnd != 0.0 ? midToEnd : 1e-12;
    final dist = forwardArc(mid, x);
    strength = 100.0 * (1.0 - (dist / maxd));
  }
  return pyMax(0, pyMin(100, strength));
}

/// Python `_bhava_sign_type`: Nara/Jalachara/Chatushpada/Keeta (Art. 127-130).
String bhavaSignType(double bhavaMadhyaLon) {
  final s = signIndex(bhavaMadhyaLon);
  final d = degInSign(bhavaMadhyaLon);
  if (s == 7) {
    return 'Keeta';
  }
  if (s == 8) {
    return d < 15.0 ? 'Nara' : 'Chatushpada';
  }
  if (s == 9) {
    return d < 15.0 ? 'Chatushpada' : 'Jalachara';
  }
  if (const {2, 5, 6, 10}.contains(s)) {
    return 'Nara';
  }
  if (const {3, 11}.contains(s)) {
    return 'Jalachara';
  }
  if (const {0, 1, 4}.contains(s)) {
    return 'Chatushpada';
  }
  return 'Nara';
}

/// Bhava Digbala (Raman Art. 131), 0..60 per bhava.
Map<int, double> calculateBhavaDigBala(List<double> midpoints) {
  final out = <int, double>{};
  for (var i = 0; i < 12; i++) {
    final bhavaNum = i + 1;
    final t = bhavaSignType(pyListIndex(midpoints, i));
    final int ref;
    if (t == 'Keeta') {
      ref = 1;
    } else if (t == 'Chatushpada') {
      ref = 4;
    } else if (t == 'Nara') {
      ref = 7;
    } else {
      ref = 10;
    }
    var diff = pyIntMod(ref - bhavaNum, 12);
    if (diff > 6) {
      diff = 12 - diff;
    }
    out[bhavaNum] = diff * 10.0;
  }
  return out;
}

/// Python `_is_mercury_benefic`: same-sign association rule.
bool isMercuryBenefic(Map<String, double> planets) {
  if (!planets.containsKey('Mercury')) {
    return true;
  }
  final ms = signIndex(planets['Mercury']!);
  const benefic = {'Moon', 'Venus', 'Jupiter'};
  const malefic = {'Sun', 'Mars', 'Saturn'};
  final hasB = benefic
      .any((p) => planets.containsKey(p) && signIndex(planets[p]!) == ms);
  final hasM = malefic
      .any((p) => planets.containsKey(p) && signIndex(planets[p]!) == ms);
  if (hasB && !hasM) {
    return true;
  }
  if (hasM && !hasB) {
    return false;
  }
  return true;
}

PyFraction _f(int v) => PyFraction.fromInt(v);

/// Python `drishti_kendra`: aspected minus aspecting longitude, mod 360
/// (GBB Art.114), exact.
PyFraction drishtiKendra(double aspectedLon, double aspectingLon) =>
    (PyFraction.fromDouble(aspectedLon) - PyFraction.fromDouble(aspectingLon))
        .modInt(360);

/// Python `drishti_value`: six-piece Drishti curve in Virupas (GBB Art.114).
PyFraction drishtiValue(PyFraction dk) {
  bool inRange(int lo, int hi) =>
      dk.compareToInt(lo) >= 0 && dk.compareToInt(hi) < 0;
  if (inRange(30, 60)) {
    return dk.subInt(30).divInt(2);
  }
  if (inRange(60, 90)) {
    return dk.subInt(60).addInt(15);
  }
  if (inRange(90, 120)) {
    return (_f(120) - dk).divInt(2).addInt(30);
  }
  if (inRange(120, 150)) {
    return _f(150) - dk;
  }
  if (inRange(150, 180)) {
    return dk.subInt(150).mulInt(2);
  }
  if (inRange(180, 300)) {
    return (_f(300) - dk).divInt(2);
  }
  return PyFraction.zero;
}

/// Python `VISESHA_DRISHTI`: flat special-aspect additions (GBB Art.115).
const Map<String, (int, List<(int, int)>)> viseshaDrishti = {
  'Mars': (15, [(90, 120), (210, 240)]),
  'Jupiter': (30, [(120, 150), (240, 270)]),
  'Saturn': (45, [(60, 90), (270, 300)]),
};

/// Python `visesha_drishti_bonus`.
PyFraction viseshaDrishtiBonus(String planet, PyFraction dk) {
  final spec = viseshaDrishti[planet];
  if (spec == null) {
    return PyFraction.zero;
  }
  final (bonus, ranges) = spec;
  for (final (lo, hi) in ranges) {
    if (dk.compareToInt(lo) >= 0 && dk.compareToInt(hi) < 0) {
      return _f(bonus);
    }
  }
  return PyFraction.zero;
}

/// Python `total_drishti`: Drishti value plus special addition, exact.
PyFraction totalDrishti(
    String planet, double aspectedLon, double aspectingLon) {
  final dk = drishtiKendra(aspectedLon, aspectingLon);
  return drishtiValue(dk) + viseshaDrishtiBonus(planet, dk);
}

/// Bhava Drishti Bala (Raman Art. 132).
Map<int, double> calculateBhavaDrishtiBala(
  List<double> midpoints,
  Map<String, double> planets,
) {
  final mercuryBenefic = isMercuryBenefic(planets);
  const beneficPlanets = {'Jupiter', 'Venus', 'Moon'};
  final maleficPlanets = {'Sun', 'Mars', 'Saturn'};
  if (planets.containsKey('Rahu')) {
    maleficPlanets.add('Rahu');
  }
  if (planets.containsKey('Ketu')) {
    maleficPlanets.add('Ketu');
  }
  final out = <int, double>{};
  for (var i = 0; i < 12; i++) {
    final bhavaNum = i + 1;
    final bhLon = pyListIndex(midpoints, i);
    var total = PyFraction.zero;
    for (final MapEntry(key: p, value: plon) in planets.entries) {
      var v = totalDrishti(p, bhLon, plon);
      if (p != 'Jupiter' && p != 'Mercury') {
        v = v.divInt(4);
      }
      final isBenefic =
          beneficPlanets.contains(p) || (p == 'Mercury' && mercuryBenefic);
      final isMalefic =
          maleficPlanets.contains(p) || (p == 'Mercury' && !mercuryBenefic);
      if (isBenefic && !isMalefic) {
        total += v;
      } else if (isMalefic && !isBenefic) {
        total -= v;
      } else {
        total += v;
      }
    }
    out[bhavaNum] = total.toDouble();
  }
  return out;
}

/// Bhavadhipati Bala (Raman Art. 125): Shadbala Pinda of the Bhava Madhya
/// sign lord.
Map<int, double> calculateBhavadhipatiBala(
  List<double> midpoints,
  Map<String, double> shadbalaTotal,
) {
  final out = <int, double>{};
  for (var i = 0; i < 12; i++) {
    final s = signIndex(pyListIndex(midpoints, i));
    final lord = pyMapGet(signLords, s);
    out[i + 1] = shadbalaTotal[lord] ?? 0.0;
  }
  return out;
}

/// Full Bhava Bala: Bhavadhipati + Bhava Digbala + Bhava Drishti Bala.
Map<String, Object?> calculateBhavaBalaBreakdown(
  List<double> midpoints,
  Map<String, double> planets,
  double asc,
  Map<String, double> shadbalaTotal,
) {
  final bhavadhipati = calculateBhavadhipatiBala(midpoints, shadbalaTotal);
  final dig = calculateBhavaDigBala(midpoints);
  final drishti = calculateBhavaDrishtiBala(midpoints, planets);
  final houses = <int, Map<String, Object?>>{};
  for (var i = 0; i < 12; i++) {
    final bhavaNum = i + 1;
    final s = signIndex(midpoints[i]);
    final lord = pyMapGet(signLords, s);
    final total = bhavadhipati[bhavaNum]! + dig[bhavaNum]! + drishti[bhavaNum]!;
    houses[bhavaNum] = {
      'bhava': bhavaNum,
      'bhava_madhya_deg': midpoints[i],
      'bhava_madhya_sign': pyListIndex(zodiacSigns, s),
      'bhava_lord': lord,
      'bhavadhipati_bala': bhavadhipati[bhavaNum],
      'bhava_dig_bala': dig[bhavaNum],
      'bhava_drishti_bala': drishti[bhavaNum],
      'bhava_bala_total': total,
      'bhava_bala_rupas': total / 60.0,
    };
  }
  return {
    'houses': houses,
    'components': {
      'bhavadhipati_bala': bhavadhipati,
      'bhava_dig_bala': dig,
      'bhava_drishti_bala': drishti,
    },
  };
}

/// Whole-sign bhava midpoints (15 degrees into each sign from the Lagna).
List<double> calculateBhavaMidpoints(double asc) {
  final ascSign = signIndex(asc);
  return [for (var h = 0; h < 12; h++) ((ascSign + h) % 12) * 30.0 + 15.0];
}
