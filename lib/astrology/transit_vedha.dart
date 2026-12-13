// Port of astrology/transit_vedha.py.

import 'core/constants_data.dart'
    show
        ashtakavargaTransitThresholds,
        kakshyaLordsSequence,
        kakshyaSpanDegrees,
        lagnaVedha,
        moonLagnaVedha,
        parasharaRelationships,
        saturnDestructionRules,
        transitMoorthy,
        vipreetVedhaPairs;
import 'core/py_compat.dart';

int _sign(num lon) => pyInt(lon / 30);

// Python `x % 30` keeps an int an int and a float a float.
num _mod30(num x) => x is int ? pyIntMod(x, 30) : pyMod(x.toDouble(), 30);

Map<String, Object?> _vedhaBase() => {
      'has_vedha': false,
      'vedha_planets': <String>[],
      'vedha_houses': <int>[],
      'is_vipreet': false,
      'result': 'No Vedha - Transit results will manifest fully',
    };

/// Moon transit Vedha (Phaladeepika Ch. 26).
Map<String, Object?> checkMoonLagnaVedha(
  int transitMoonHouse,
  Map<String, num> planetPositions,
  int moonSignIdx,
) {
  final result = _vedhaBase();
  final vp = result['vedha_planets']! as List<String>;
  final vh = result['vedha_houses']! as List<int>;
  final vedhaHouses = moonLagnaVedha[transitMoonHouse] ?? const <int>[];
  if (vedhaHouses.isEmpty) return result;

  for (final vedhaH in vedhaHouses) {
    final vedhaSignIdx = pyIntMod(moonSignIdx + vedhaH - 1, 12);
    for (final e in planetPositions.entries) {
      if (e.key == 'Rahu' || e.key == 'Ketu') continue;
      if (_sign(e.value) == vedhaSignIdx) {
        result['has_vedha'] = true;
        vp.add(e.key);
        vh.add(vedhaH);
      }
    }
  }

  if (result['has_vedha']! as bool) {
    for (final p in vp) {
      final pair = ('Moon', p);
      if (vipreetVedhaPairs.containsKey(pair)) {
        result['is_vipreet'] = true;
        result['result'] = 'Vipreet Vedha - ${vipreetVedhaPairs[pair]}';
        break;
      }
    }
    if (!(result['is_vipreet']! as bool)) {
      result['result'] = 'Vedha present from ${vp.join(', ')} in houses '
          '${pyStr(vh)}. Transit results obstructed.';
    }
  }
  return result;
}

/// Planet transit Vedha from the Lagna (Phaladeepika Ch. 26).
Map<String, Object?> checkLagnaVedha(
  int transitHouse,
  String transitPlanet,
  Map<String, num> planetPositions,
  int ascSignIdx,
) {
  final result = _vedhaBase();
  final vp = result['vedha_planets']! as List<String>;
  final vh = result['vedha_houses']! as List<int>;
  final vedhaHouses = lagnaVedha[transitHouse] ?? const <int>[];
  if (vedhaHouses.isEmpty) return result;

  for (final vedhaH in vedhaHouses) {
    final vedhaSignIdx = pyIntMod(ascSignIdx + vedhaH - 1, 12);
    for (final e in planetPositions.entries) {
      if (e.key == transitPlanet) continue;
      if (_sign(e.value) == vedhaSignIdx) {
        result['has_vedha'] = true;
        vp.add(e.key);
        vh.add(vedhaH);
      }
    }
  }

  if (result['has_vedha']! as bool) {
    for (final p in vp) {
      final pair = (transitPlanet, p);
      if (vipreetVedhaPairs.containsKey(pair)) {
        result['is_vipreet'] = true;
        result['result'] = 'Vipreet Vedha - ${vipreetVedhaPairs[pair]}';
        break;
      }
    }
    if (!(result['is_vipreet']! as bool)) {
      result['result'] = 'Vedha present from ${vp.join(', ')} in houses '
          '${pyStr(vh)}. Transit results obstructed.';
    }
  }
  return result;
}

/// Transit judged from both the natal Moon and the Lagna.
Map<String, Object?> checkDualReferenceTransit(
  String planet,
  num lon,
  num natalMoonLon,
  num natalAscLon,
) {
  final mSign = _sign(natalMoonLon);
  final aSign = _sign(natalAscLon);
  final tSign = _sign(lon);
  final hM = pyIntMod(tSign - mSign + 12, 12) + 1;
  final hA = pyIntMod(tSign - aSign + 12, 12) + 1;
  final isMGood = const [3, 6, 10, 11].contains(hM);
  final isAGood = const [1, 4, 5, 7, 9, 10].contains(hA);
  final status = (isMGood && isAGood)
      ? 'Strong'
      : (!isMGood && !isAGood)
          ? 'Weak'
          : 'Moderate';
  return {
    'planet': planet,
    'house_from_moon': hM,
    'house_from_lagna': hA,
    'is_moon_auspicious': isMGood,
    'is_lagna_auspicious': isAGood,
    'synthesis': status,
  };
}

/// Saptashalaka Chakra Nakshatra obstruction.
Map<String, Object?> calculateSaptashalakaChakra(
  num natalMoonLon,
  Map<String, num> transitPlanets,
) {
  const pairs = [
    (0, 26),
    (1, 25),
    (2, 24),
    (3, 23),
    (4, 22),
    (5, 21),
    (6, 20),
    (7, 19),
    (8, 18),
    (9, 17),
    (10, 16),
    (11, 15),
    (12, 14),
    (13, 13),
  ];
  final mNk = pyInt(natalMoonLon / 13.3333333333);
  final obstructions = <String, Object?>{};
  for (final e in transitPlanets.entries) {
    final tNk = pyInt(e.value / 13.3333333333);
    for (final (p1, p2) in pairs) {
      if ((tNk == p1 && mNk == p2) || (tNk == p2 && mNk == p1)) {
        obstructions[e.key] = 'Saptashalaka Vedha on Natal Moon from ${e.key}.';
      }
    }
  }
  return {'natal_moon_nak': mNk, 'obstructions': obstructions};
}

/// Transit houses counted from the Prashna Lagna.
Map<String, Object?> checkPrasnaGochara(
  num prasnaLagnaLon,
  Map<String, num> transitPlanets,
) {
  final plSign = _sign(prasnaLagnaLon);
  return {
    for (final e in transitPlanets.entries)
      e.key: () {
        final h = pyIntMod(_sign(e.value) - plSign + 12, 12) + 1;
        return {
          'house_from_prasna_lagna': h,
          'is_benefic': const [1, 4, 5, 7, 9, 10].contains(h),
        };
      }(),
  };
}

/// Moorthy of a transit from its Nakshatra.
Map<String, Object?> getTransitMoorthy(String transitNakshatraName) {
  final result = <String, Object?>{
    'moorthy': 'Nara',
    'nature': 'Moderate - Mixed results',
    'recommendation': 'Normal activities permitted',
  };
  if (transitMoorthy['Divya']!.contains(transitNakshatraName)) {
    result['moorthy'] = 'Divya';
    result['nature'] = 'Divine - Highly auspicious transit';
    result['recommendation'] = 'Excellent for all auspicious activities, '
        'spiritual practices, new beginnings';
  } else if (transitMoorthy['Preta']!.contains(transitNakshatraName)) {
    result['moorthy'] = 'Preta';
    result['nature'] = 'Inauspicious - Challenging transit';
    result['recommendation'] =
        'Avoid new ventures, focus on remedial measures, routine work only';
  }
  return result;
}

/// Kakshya lord for a degree within a sign.
String getKakshyaLord(num degreeInSign) {
  var idx = pyInt(degreeInSign / kakshyaSpanDegrees);
  if (idx > 7) idx = 7;
  // Python quirk: a negative index reads from the end of the sequence.
  return pyListIndex(kakshyaLordsSequence, idx);
}

/// Transit through the Kakshya of a natal planet.
Map<String, Object?> checkKakshyaTransit(
  String transitPlanet,
  num transitLon,
  Map<String, num> natalPlanets,
) {
  final transitSign = _sign(transitLon);
  final kakshyaLord = getKakshyaLord(_mod30(transitLon));
  final result = <String, Object?>{
    'kakshya_lord': kakshyaLord,
    'natal_planet_in_kakshya': null,
    'is_favorable': false,
    'result': 'Transit in $kakshyaLord Kakshya',
  };
  for (final e in natalPlanets.entries) {
    if (_sign(e.value) != transitSign) continue;
    if (getKakshyaLord(_mod30(e.value)) == kakshyaLord) {
      final natalPlanet = e.key;
      result['natal_planet_in_kakshya'] = natalPlanet;
      final rel = parasharaRelationships[transitPlanet] ?? const {};
      if ((rel['friends'] ?? const []).contains(natalPlanet)) {
        result['is_favorable'] = true;
        result['result'] = 'Highly favorable: $transitPlanet transiting '
            "$natalPlanet's Kakshya";
      } else if ((rel['neutrals'] ?? const []).contains(natalPlanet)) {
        result['is_favorable'] = true;
        result['result'] = 'Moderately favorable: $transitPlanet transiting '
            "$natalPlanet's Kakshya";
      } else {
        result['result'] =
            "Challenging: $transitPlanet transiting $natalPlanet's Kakshya";
      }
      break;
    }
  }
  return result;
}

/// Transit strength from an Ashtakavarga bindu count.
Map<String, Object?> checkAshtakavargaTransitStrength(num binduCount) {
  const t = ashtakavargaTransitThresholds;
  if (binduCount >= t['excellent']!) {
    return {
      'strength': 'Excellent',
      'threshold': binduCount,
      'result': 'Maximum benefic results - highly auspicious transit',
    };
  } else if (binduCount >= t['good']!) {
    return {
      'strength': 'Good',
      'threshold': binduCount,
      'result': 'Strong benefic results - favorable transit',
    };
  } else if (binduCount >= t['average']!) {
    return {
      'strength': 'Average',
      'threshold': binduCount,
      'result': 'Mixed results - moderate transit',
    };
  } else if (binduCount >= t['poor']!) {
    return {
      'strength': 'Poor',
      'threshold': binduCount,
      'result': 'Weak results - challenging transit',
    };
  }
  return {
    'strength': 'Bad',
    'threshold': binduCount,
    'result': 'Malefic results - highly inauspicious transit',
  };
}

/// Saturn in a destructive transit position (Phaladeepika Ch. 29).
Map<String, Object?> checkSaturnDestructionTransit(
  num saturnLon,
  num sixthLordLon,
  num eighthLordLon,
) {
  final affected = <int>[];
  final result = <String, Object?>{
    'is_destructive': false,
    'destruction_type': null,
    'affected_houses': affected,
    'result': 'Saturn transit is not in destructive position',
  };
  final s = _sign(saturnLon);
  final six = _sign(sixthLordLon);
  final eight = _sign(eighthLordLon);

  void mark(String type) {
    result['is_destructive'] = true;
    result['destruction_type'] = type;
    result['result'] = saturnDestructionRules[type];
  }

  if (s == six) {
    mark('6th_lord_house');
    affected.add(6);
  }
  if (s == eight) {
    mark('8th_lord_house');
    affected.add(8);
  }
  // Later matches overwrite the type and text without adding houses.
  if (s == pyIntMod(six + 4, 12) || s == pyIntMod(six + 8, 12)) {
    mark('trine_from_6l');
  }
  if (s == pyIntMod(eight + 4, 12) || s == pyIntMod(eight + 8, 12)) {
    mark('trine_from_8l');
  }
  return result;
}
