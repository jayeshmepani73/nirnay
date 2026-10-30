// Port of astrology/nadi/engine.py: Nadi progressions, the D150 Nadiamsa
// and the 600-amsha progression.
import '../core/constants_data.dart' show fixedSigns, movableSigns, zodiacSigns;
import '../core/py_compat.dart';
import 'transits.dart' show analyzeBnnTransits;

/// Jupiter progresses 30 degrees a year, Saturn 12; other planets stay.
double calculateNadiProgression(String name, double natalLon, double age) {
  final movement = (name == 'Jupiter' || name == 'Saturn')
      ? age * (name == 'Jupiter' ? 30.0 : 12.0)
      : 0.0;
  return pyMod(natalLon + movement, 360);
}

int _clamp(int lo, int hi, int v) => v < lo ? lo : (v > hi ? hi : v);

/// Nadi amsa number (1-150) of a longitude.
Map<String, Object> calculateD150Nadiamsa(double lon) {
  const ps = 0.2;
  final sid = pyInt(lon / 30);
  final deg = pyMod(lon, 30);
  int num;
  if (movableSigns.contains(sid)) {
    num = pyInt(deg / ps) + 1;
  } else if (fixedSigns.contains(sid)) {
    final i = pyInt(deg / ps);
    num = 150 - (i < 149 ? i : 149);
  } else {
    num = deg >= 15.0 ? pyInt((deg - 15.0) / ps) + 1 : 76 + pyInt(deg / ps);
  }
  num = _clamp(1, 150, num);
  return {
    'sign_index': sid,
    'd150_number': num,
    'note': 'Nadi Amsa Number (1-150)',
  };
}

/// 600-amsha (0.05 degree) progression at 30 degrees a year.
Map<String, Object?> calculateNadiamsa600Progression(
  Map<String, Object?> birthData,
  double ageYears,
) {
  final planets = pyMapGet(birthData, 'planets')! as Map<String, Object?>;
  const rate = 30.0;
  final res = <String, Object?>{};
  for (final MapEntry(key: p, value: v) in planets.entries) {
    final lon = (v! as num).toDouble();
    final progLon = pyMod(lon + ageYears * rate, 360);
    final degInSign = pyMod(progLon, 30);
    res[p] = {
      'longitude': progLon,
      'sign': pyListIndex(zodiacSigns, pyInt(progLon / 30)),
      'nadiamsa_600_index': pyInt(degInSign / 0.05) + 1,
      'degree_in_sign': degInSign,
    };
  }
  return res;
}

Map<String, Object?> calculateBnnTransits(
  Map<String, double> nChart,
  Map<String, double> tChart,
) =>
    analyzeBnnTransits(nChart, tChart);
