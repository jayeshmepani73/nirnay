/// Build matchmaking inputs from chart longitudes (sidereal degrees).
library;

import '../core/py_compat.dart';
import '../core/zodiac_division.dart';
import 'engine.dart' show mmR;

/// Sign index 0..11 computed exactly from the binary value of [lon].
int getSign(double lon) => rashiIndex(lon);

int _houseFrom(int signIdx, int refSignIdx) => (signIdx - refSignIdx) % 12 + 1;

/// Return one person's matchmaking input from sidereal longitudes.
///
/// [planets] maps planet names ("Moon", "Mars", "Venus", "Jupiter") to
/// sidereal longitudes in degrees. The Moon is required; Kuja inputs are
/// built only when Mars is present. Houses are counted sign to sign from the
/// Lagna, the Moon and Venus. Inputs with no computable definition (benefic
/// aspect on Mars, navamsha-lord strength, mutual love) are passed through
/// only when supplied. Key insertion order follows the Python dict.
Map<String, Object?> personFromChart(
  Map<String, double> planets, [
  double? ascLon,
  bool? beneficAspectOnMars,
  bool? navamshaLordStrong,
  bool? mutualLove,
]) {
  if (!planets.containsKey('Moon')) {
    throw PyValueError('Moon longitude is required for matchmaking');
  }
  final moon = planets['Moon']!;
  final person = <String, Object?>{
    'nakshatra': nakshatraIndex(moon) + 1,
    'pada': nakshatraPada(moon),
  };
  if (navamshaLordStrong != null) {
    person['navamsha_lord_strong'] = navamshaLordStrong;
  }
  if (mutualLove != null) {
    person['mutual_love'] = mutualLove;
  }
  if (planets.containsKey('Mars')) {
    final marsSign = getSign(planets['Mars']!);
    final moonSign = getSign(moon);
    final kuja = <String, Object?>{
      'mars_sign': mmR[marsSign],
      'house_from_moon': _houseFrom(marsSign, moonSign),
      'conj_moon': marsSign == moonSign,
    };
    if (ascLon != null) {
      kuja['house_from_lagna'] = _houseFrom(marsSign, getSign(ascLon));
    }
    if (planets.containsKey('Venus')) {
      kuja['house_from_venus'] =
          _houseFrom(marsSign, getSign(planets['Venus']!));
    }
    if (planets.containsKey('Jupiter')) {
      kuja['conj_jupiter'] = marsSign == getSign(planets['Jupiter']!);
    }
    if (beneficAspectOnMars != null) {
      kuja['benefic_aspect'] = beneficAspectOnMars;
    }
    person['kuja'] = kuja;
  }
  return person;
}
