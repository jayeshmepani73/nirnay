// Port of astrology/mundane/samhita.py: Brihat Samhita mundane engine
// (eclipses, graha yuddha, Kurma Vibhaga, Bhukampa, Megha Garbha, Teji-Mandi,
// Jupiter-Saturn junction and the world-status aggregator).

import '../core/constants_data.dart'
    show
        bhukampaMandalas,
        commodityRules,
        eclipseEffectsBySign,
        kurmaChakraMappings,
        kurmaChakraPlanetaryEffects;
import '../core/py_compat.dart';
import '../core/runtime_clock.dart' show runNowUtc;

/// BS Ch. 5: eclipse analysis with malefic aspects.
Map<String, Object?> calculateAdvancedEclipseSeverity(
  int signIdx,
  Map<String, double> planets, {
  bool isTotal = false,
}) {
  final data = eclipseEffectsBySign[signIdx] ?? eclipseEffectsBySign[0]!;
  var stress = 0;
  final stressors = <String>[];
  final sunLong = planets['Sun'] ?? 0.0;
  for (final m in const ['Saturn', 'Mars', 'Rahu']) {
    if (planets.containsKey(m)) {
      var diff = pyMod((planets[m]! - sunLong).abs(), 360);
      if (diff > 180) {
        diff = 360 - diff;
      }
      if (diff < 10 || (diff - 90).abs() < 10 || (diff - 180).abs() < 10) {
        stress += 1;
        stressors.add('$m in critical aspect (${pyRepr(diff)} deg)');
      }
    }
  }
  var severity = 'Moderate';
  if (isTotal) {
    severity = 'High';
  }
  if (stress >= 1) {
    severity = 'Severe';
  }
  if (stress >= 2 && isTotal) {
    severity = 'Catastrophic';
  }
  return {
    'source': 'Bṛhat Saṃhitā Ch. 5',
    'sign': data['sign'],
    'severity': severity,
    'malefic_stress_level': stress,
    'active_stressors': stressors,
    'affected_regions': data['affected_regions'],
    'affected_peoples': data['peoples'],
    'affected_crops': data['crops'],
    'general_effect': data['general_effect'],
    'remedy_note':
        'Donations of specialized grains recommended for the affected sign.',
  };
}

/// BS Ch. 17: planetary war.
Map<String, Object?> calculatePreciseGrahaYuddha(
  String p1,
  String p2,
  double long1,
  double long2,
  num lat1,
  num lat2,
  num speed1,
  num speed2,
) {
  var diff = (long1 - long2).abs();
  if (diff > 180) {
    diff = (360 - diff).abs();
  }
  if (diff > 5.0) {
    return {'is_yuddha': false};
  }
  final String victor;
  final String reason;
  if (p1 == 'Venus') {
    victor = p1;
    reason = 'Shukra is Nitya-Jayi (Permanent Victor)';
  } else if (p2 == 'Venus') {
    victor = p2;
    reason = 'Shukra is Nitya-Jayi (Permanent Victor)';
  } else {
    victor = lat1 > lat2 ? p1 : p2;
    reason = 'Higher Northern Latitude';
  }
  var yType = diff < 0.5
      ? 'Bheda'
      : diff < 1.0
          ? 'Ullekha'
          : 'Amsumardana';
  if (speed1 < 0 || speed2 < 0) {
    yType = 'Apasavya';
  }
  const effects = {
    'Bheda': 'Famine, drought, betrayal among leaders.',
    'Ullekha': 'Quarrels among kings, internal rebellions.',
    'Amsumardana': 'War, disease outbreaks, general suffering.',
    'Apasavya': 'Regional conflicts and sudden economic shifts.',
  };
  return {
    'is_yuddha': true,
    'type': yType,
    'planets': [p1, p2],
    'victor': victor,
    'victory_reason': reason,
    'mundane_effect': effects[yType] ?? 'General unrest',
    'separation_deg': diff,
  };
}

int _nak(double lon) => pyIntMod(pyInt(lon / (360 / 27)), 27);

/// BS Ch. 14: Kurma Vibhaga mapping of transiting planets.
List<Map<String, Object?>> calculateKurmaChakraAnalysis(
  Map<String, double> planets,
) {
  final eff = kurmaChakraPlanetaryEffects;
  final malefics = eff['Malefics']!['planets']!;
  final benefics = eff['Benefics']!['planets']!;
  final results = <Map<String, Object?>>[];
  for (final e in planets.entries) {
    final nakIdx = _nak(e.value);
    var div = 'Unknown';
    final regions = <String, Object?>{
      'global_regions': 'Global Analysis',
      'national_regions': 'Undetermined',
      'local_regions': 'Undetermined',
    };
    for (final m in kurmaChakraMappings.entries) {
      if ((m.value['nak_indices']! as List).contains(nakIdx)) {
        div = m.key;
        for (final k in const [
          'global_regions',
          'national_regions',
          'local_regions',
        ]) {
          regions[k] = m.value[k] ?? '';
        }
        break;
      }
    }
    var label = 'Neutral Influence';
    Object detailed = <Object?>[];
    if (malefics.contains(e.key)) {
      label = 'Malefic Pressure (Destructive)';
      detailed = eff['Malefics']!['impact_descriptors']!;
    } else if (benefics.contains(e.key)) {
      label = 'Benefic Influence (Prosperity)';
      detailed = eff['Benefics']!['impact_descriptors']!;
    }
    results.add({
      'planet': e.key,
      'kurma_direction': div,
      'nakshatra_idx': nakIdx,
      'hierarchical_affected_regions': regions,
      'impact_category': label,
      'predicted_consequences': detailed,
    });
  }
  return results;
}

/// BS Ch. 32: earthquake analysis.
Map<String, Object?> calculateBhukampaRefined(
  double moonLong,
  Map<String, double> planets,
) {
  final moonNak = _nak(moonLong);
  var mandalaName = 'None';
  Map<String, Object> mandala = const {};
  for (final e in bhukampaMandalas.entries) {
    if ((e.value['nak_indices']! as List).contains(moonNak)) {
      mandalaName = e.key;
      mandala = e.value;
      break;
    }
  }
  final triggers = <String>[];
  num score = 0;
  for (final p in const ['Saturn', 'Mars', 'Rahu', 'Jupiter']) {
    if (planets.containsKey(p)) {
      final sign = pyIntMod(pyInt(planets[p]! / 30), 12);
      if (const [1, 5, 9].contains(sign)) {
        triggers.add('$p in Earthy Sign');
        score += 1;
      }
      if (const [2, 6, 10].contains(sign)) {
        triggers.add('$p in Airy Sign');
        // int + 0.5 turns the score into a float, as in Python.
        score += 0.5;
      }
    }
  }
  var risk = 'Low';
  if (score >= 2) {
    risk = 'Moderate';
  }
  if (score >= 3) {
    risk = 'High (Critical BS Trigger)';
  }
  return {
    'source': 'Bṛhat Saṃhitā Ch. 32',
    'current_mandala': mandalaName,
    'mandala_omens': mandala['omens'] ?? 'None',
    'mandala_effect': mandala['effect'] ?? 'None',
    'planetary_triggers': triggers,
    'earthquake_risk_level': risk,
    'planetary_pressure_score': score,
  };
}

/// BS Ch. 21: rainfall conception markers.
Map<String, Object?> calculateMeghaGarbhaMarkers(Map<String, double> planets) {
  final ind = <String>[];
  final venus = planets['Venus'];
  if (venus != null && venus >= 160.0 && venus <= 173.5) {
    ind.add('Venus in Hasta: Assured heavy rainfall (Conception).');
  }
  final merc = planets['Mercury'];
  if (merc != null && venus != null && (merc - venus).abs() < 10.0) {
    ind.add('Mercury-Venus Proximity: Sign of abundant cloud pregnancy.');
  }
  final sat = planets['Saturn'];
  if (sat != null && const [2, 6, 10].contains(pyIntMod(pyInt(sat / 30), 12))) {
    ind.add('Saturn in Airy Sign: Dry winds potentially obstructing delivery.');
  }
  return {
    'source': 'Bṛhat Saṃhitā Ch. 21',
    'active_conception_markers':
        ind.isNotEmpty ? ind : ['Normal pregnancy cycle'],
    'note': 'Cloud delivery expected ~195 days from current conception '
        'markers.',
  };
}

/// BS Ch. 42: commodity price trends.
Map<String, Object?> calculateAdvancedTejiMandi(Map<String, double> planets) {
  final trends = <String, Object?>{};
  for (final e in commodityRules.entries) {
    var score = 0;
    for (final r in e.value['rulers']! as List) {
      if (planets.containsKey(r)) {
        if (const ['Saturn', 'Mars', 'Rahu'].contains(r)) {
          score += 1;
        } else if (const ['Jupiter', 'Venus'].contains(r)) {
          score -= 1;
        }
      }
    }
    trends[e.key] = score > 0
        ? 'Teji (Rise)'
        : score < 0
            ? 'Mandi (Fall)'
            : 'Steady';
  }
  final teji =
      trends.values.where((t) => (t! as String).contains('Teji')).length;
  return {
    'source': 'Bṛhat Saṃhitā Ch. 42 (Arghya-Kāṇḍa)',
    'trends': trends,
    'market_sentiment': teji > 10 ? 'Bullish/Speculative' : 'Bearish/Liquid',
  };
}

/// Person-independent world status from current transits.
Map<String, Object?> calculateGlobalWorldStatus(
  Map<String, double> planets, [
  Map<String, num>? planetLatitudes,
  Map<String, num>? planetSpeeds,
]) {
  final pLat = planetLatitudes != null && planetLatitudes.isNotEmpty
      ? planetLatitudes
      : <String, num>{for (final p in planets.keys) p: 0.0};
  final pSpeed = planetSpeeds != null && planetSpeeds.isNotEmpty
      ? planetSpeeds
      : <String, num>{for (final p in planets.keys) p: 1.0};

  final wars = <Object?>[];
  const tara = ['Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'];
  for (var i = 0; i < tara.length; i++) {
    for (final p2 in tara.sublist(i + 1)) {
      final p1 = tara[i];
      if (planets.containsKey(p1) && planets.containsKey(p2)) {
        final w = calculatePreciseGrahaYuddha(
          p1,
          p2,
          planets[p1]!,
          planets[p2]!,
          pLat[p1] ?? 0,
          pLat[p2] ?? 0,
          pSpeed[p1] ?? 0,
          pSpeed[p2] ?? 0,
        );
        if (pyTruthy(w['is_yuddha'])) {
          wars.add(w);
        }
      }
    }
  }

  Map<String, Object?> eclipse = {
    'status': 'No active solar eclipse configuration',
  };
  if (planets.containsKey('Sun') && planets.containsKey('Rahu')) {
    var diff = pyMod((planets['Sun']! - planets['Rahu']!).abs(), 360);
    if (diff > 180) {
      diff = 360 - diff;
    }
    if (diff < 18.0) {
      eclipse = calculateAdvancedEclipseSeverity(
        pyInt(planets['Sun']! / 30),
        planets,
        isTotal: diff < 5.0,
      );
    }
  }

  // planets.get("Jupiter", 0) is the int 0 when absent.
  final num jup = planets['Jupiter'] ?? 0;
  final num sat = planets['Saturn'] ?? 0;
  return {
    'report_type': 'World Status (Dynamic Samhita Snapshot)',
    'timestamp': runNowUtc().isoformat(),
    'ephemeris_context': 'Reflects current transit-time coordinates',
    'astrological_meta': <String, Object?>{
      'is_solar_point_active': eclipse['severity'] != null,
      'total_active_planetary_wars': wars.length,
    },
    'geopolitical_kurma_vibhaga': calculateKurmaChakraAnalysis(planets),
    'earthquake_prediction':
        calculateBhukampaRefined(planets['Moon'] ?? 0.0, planets),
    'rainfall_megha_garbha': calculateMeghaGarbhaMarkers(planets),
    'commodity_teji_mandi': calculateAdvancedTejiMandi(planets),
    'active_planetary_wars': wars,
    'eclipse_potential_analysis': eclipse,
    'jupiter_saturn_junction': (jup - sat).abs() < 15
        ? calculateJupiterSaturnConjunction(
            jup is int ? jup ~/ 30 : pyInt(jup / 30),
            jup,
            sat,
          )
        : 'Inactive',
  };
}

/// BS Ch. 18 relative: Jupiter-Saturn cycle.
Map<String, Object?> calculateJupiterSaturnConjunction(
  int signIdx,
  num jlong,
  num slong,
) {
  const elements = ['Fire', 'Earth', 'Air', 'Water'];
  final element = elements[pyIntMod(signIdx, 4)];
  const effects = {
    'Fire': 'Global tensions, major leadership changes, high-temperature '
        'events.',
    'Earth': 'Consolidation of borders, agricultural shifts, resource '
        'restructuring.',
    'Air': 'Technological leaps, ideological wars, communication '
        'breakthroughs.',
    'Water': 'Spiritual/Cultural shifts, maritime expansion or crisis.',
  };
  return {
    'source': 'Bṛhat Saṃhitā Ch. 18',
    'conjunction_sign_index': signIdx,
    'elemental_trigon': element,
    'predicted_global_vibration': effects[element],
    'note': 'This cycle defines ~20 year eras of human history.',
  };
}

/// Generic analysis kept for the old entry point.
Map<String, Object?> calculateSamhitaAnalysis(Map<String, double> planets) =>
    calculateGlobalWorldStatus(planets);
