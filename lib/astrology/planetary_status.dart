/// Port of `astrology/planetary_status.py`: canonical planetary status helpers
/// for chart export and UI consumers.
library;

import 'core/constants_data.dart' show debilitationSigns, exaltationSigns;
import 'core/core.dart' show getSign;
import 'core/py_compat.dart' show pyTruthy;
import 'horoscope/relationships.dart' show ownSignsOf;
import 'strengths/combustion.dart' show isCombust;
import 'utils.dart'
    show
        getMoolatrikonaStatus,
        getNodeSignQualityBphs,
        getSignRelationshipForPlanet,
        isVargottama;

const Set<String> standardPlanets = {
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
  'Rahu',
  'Ketu',
};

const Set<String> nodes = {'Rahu', 'Ketu'};

Map<String, Object?> _getOr(Map<String, Object?> m, String k, Object? d) =>
    m.containsKey(k)
        ? m[k]! as Map<String, Object?>
        : d! as Map<String, Object?>;

Map<String, Map<String, Object?>> buildChartPlanetaryStates(
  Map<String, num> chartPlanets, [
  Map<String, Object?>? natalStates,
]) {
  final sunLon = chartPlanets['Sun'];
  final states = <String, Map<String, Object?>>{};
  chartPlanets.forEach((planet, lon) {
    final natal = natalStates != null && natalStates.isNotEmpty
        ? _getOr(natalStates, planet, <String, Object?>{})
        : <String, Object?>{};
    final isRetrograde = pyTruthy(
        natal.containsKey('is_retrograde') ? natal['is_retrograde'] : false);
    Object? combust;
    Object? separation;
    Object? orb;
    if (sunLon == null || const {'Sun', 'Rahu', 'Ketu'}.contains(planet)) {
      combust = false;
      separation = planet == 'Sun' ? 0.0 : null;
      orb = null;
    } else {
      final r = isCombust(planet, lon, sunLon, isRetrograde: isRetrograde);
      combust = r[0];
      separation = r[1];
      orb = r[2];
    }
    states[planet] = {
      ...natal,
      'lon': lon,
      'is_retrograde': isRetrograde,
      'is_combust': combust,
      'separation_from_sun': separation,
      'orb_used': orb,
    };
  });
  return states;
}

/// Dignity from the sign placement alone (no retrograde override).
String? getSignDignity(String planet, num lon) {
  if (!standardPlanets.contains(planet)) {
    return null;
  }
  final signIdx = getSign(lon.toDouble());
  if (nodes.contains(planet)) {
    return getNodeSignQualityBphs(planet, signIdx);
  }
  final exalt = exaltationSigns[planet];
  if (exalt != null && signIdx == exalt) {
    return 'Exalted';
  }
  final deb = debilitationSigns[planet];
  if (deb != null && signIdx == deb) {
    return 'Debilitated';
  }
  if (getMoolatrikonaStatus(planet, lon.toDouble())) {
    return 'Moolatrikona';
  }
  if (ownSignsOf(planet).contains(signIdx)) {
    return 'Own';
  }
  final relation = getSignRelationshipForPlanet(planet, signIdx);
  if (relation == 'friend') {
    return 'Friend';
  }
  if (relation == 'enemy') {
    return 'Enemy';
  }
  return 'Neutral';
}

Map<String, Object?> getPlanetStatus(
  String planet,
  num lon, {
  Map<String, Object?>? planetaryStates,
  Map<String, double>? d1Planets,
  Map<String, double>? d9Planets,
}) {
  final signIdx = getSign(lon.toDouble());
  final state = planetaryStates != null && planetaryStates.isNotEmpty
      ? _getOr(planetaryStates, planet, <String, Object?>{})
      : <String, Object?>{};
  final isRetrograde = pyTruthy(
      state.containsKey('is_retrograde') ? state['is_retrograde'] : false);
  final combust =
      pyTruthy(state.containsKey('is_combust') ? state['is_combust'] : false);

  if (!standardPlanets.contains(planet)) {
    return {
      'dignity': null,
      'strength_dignity': null,
      'sign_relationship': null,
      'is_exalted': false,
      'is_debilitated': false,
      'is_moolatrikona': false,
      'is_own_sign': false,
      'is_vargottama': false,
      'is_retrograde': isRetrograde,
      'is_combust': combust,
    };
  }

  final dignity = getSignDignity(planet, lon);
  final isNode = nodes.contains(planet);
  final String? strengthDignity;
  if (isNode) {
    strengthDignity = dignity;
  } else if (isRetrograde &&
      const {'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'}
          .contains(planet)) {
    strengthDignity = 'Exalted';
  } else {
    strengthDignity = dignity;
  }
  final signRelationship =
      isNode ? null : getSignRelationshipForPlanet(planet, signIdx);

  final bool isExalted;
  final bool isDebilitated;
  final bool isMoolatrikona;
  final bool isOwnSign;
  if (isNode) {
    isExalted = dignity == 'Exalted';
    isDebilitated = dignity == 'Debilitated';
    isMoolatrikona = dignity == 'Moolatrikona';
    isOwnSign = dignity != null && dignity.startsWith('Own');
  } else {
    isExalted = exaltationSigns[planet] == signIdx;
    isDebilitated = debilitationSigns[planet] == signIdx;
    isMoolatrikona = getMoolatrikonaStatus(planet, lon.toDouble());
    isOwnSign = ownSignsOf(planet).contains(signIdx);
  }

  final isVarg = d1Planets != null &&
      d1Planets.isNotEmpty &&
      d9Planets != null &&
      d9Planets.isNotEmpty &&
      d1Planets.containsKey(planet) &&
      d9Planets.containsKey(planet) &&
      isVargottama(planet, d1Planets, d9Planets);

  return {
    'dignity': dignity,
    'strength_dignity': strengthDignity,
    'sign_relationship': signRelationship,
    'is_exalted': isExalted,
    'is_debilitated': isDebilitated,
    'is_moolatrikona': isMoolatrikona,
    'is_own_sign': isOwnSign,
    'is_vargottama': isVarg,
    'is_retrograde': isRetrograde,
    'is_combust': combust,
    'separation_from_sun': state['separation_from_sun'],
    'combustion_orb': state['orb_used'],
  };
}
