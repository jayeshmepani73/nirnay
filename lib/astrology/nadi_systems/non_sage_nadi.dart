// Port of astrology/nadi_systems/non_sage_nadi.py: Chandra Kala Nadi (Deva
// Keralam) and the planet-pivoted Nadis (Budha Nadi, Guru Nadi and others).
import '../core/constants_data.dart' show zodiacSigns;
import '../core/core.dart' show toDms;
import '../core/py_compat.dart';
import 'core.dart';

class NonSageNadi extends NadiSystem {
  NonSageNadi();

  /// Chandra Kala Nadi (Deva Keralam): the Nadi amsa of the ascendant.
  Map<String, Object?> calculateChandraKalaNadi(
      Map<String, Object?> birthData) {
    final ascLon = (pyMapGet(birthData, 'ascendant')! as num).toDouble();
    final sIdx = pyInt(ascLon / 30);
    final sType = const [0, 3, 6, 9].contains(sIdx)
        ? 'Movable'
        : (const [1, 4, 7, 10].contains(sIdx) ? 'Fixed' : 'Dual');
    return {
      'system': 'Chandra Kala Nadi',
      'nadi_amsa': calculateNadiAmsa(ascLon, sType),
      'description': 'Deva Keralam methodology using 150 Nadiamsas.',
    };
  }

  /// A Nadi pivoted on [planetName]: the chart's houses counted from that
  /// planet's sign.
  Map<String, Object?> calculatePlanetaryNadi(
    String planetName,
    Map<String, Object?> birthData,
  ) {
    final planets = pyMapGet(birthData, 'planets')! as Map<String, Object?>;
    if (!planets.containsKey(planetName)) {
      return {'system': '$planetName Nadi', 'error': 'Planet not found'};
    }
    final pivotLon = (planets[planetName]! as num).toDouble();
    final pivotSignIdx = pyInt(pivotLon / 30);

    final rotatedChart = <Map<String, Object?>>[];
    for (var i = 0; i < 12; i++) {
      final currentSignIdx = pyIntMod(pivotSignIdx + i, 12);
      final occupants = <String>[
        for (final MapEntry(:key, :value) in planets.entries)
          if (pyInt((value! as num).toDouble() / 30) == currentSignIdx) key,
      ];
      rotatedChart.add({
        'house': i + 1,
        'sign': zodiacSigns[currentSignIdx],
        'occupants': occupants,
      });
    }

    return {
      'system': '$planetName Nadi',
      'pivot_planet': planetName,
      'pivot_longitude': toDms(pivotLon),
      'rotated_chart': rotatedChart,
      'note': 'Chart re-oriented with $planetName as Lagna.',
    };
  }
}
