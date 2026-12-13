// Port of astrology/nadi_systems/sage_nadi.py: the sage-attributed Nadis
// (Agastya, Bhrigu, Saptarishi, Dhruva, Kaushika, Shuka and the generic
// Nadi amsa plus navamsa handler).
import '../astronomy/ephemeris.dart' show getAyanamsa, toJdUtc;
import '../core/config.dart' as config;
import '../core/constants_data.dart'
    show dashaYears, vimshottariOrder, zodiacSigns;
import '../core/core.dart' show toDmsNum;
import '../core/py_compat.dart';
import '../dasha/mudda.dart' show getNakshatraInfo;
import '../horoscope/divisional.dart' show d9Navamsa;
import '../utils.dart' show checkNadiOpposition, checkNadiTrineConnection;
import 'core.dart';

// Longitudes keep their Python type: an int longitude gives int degrees
// in `to_dms` and in the navamsa degree.
Map<String, num> _planets(Map<String, Object?> birthData) => {
      for (final MapEntry(:key, :value)
          in (pyMapGet(birthData, 'planets')! as Map<String, Object?>).entries)
        key: value! as num,
    };

Map<String, double> _asDouble(Map<String, num> m) =>
    {for (final MapEntry(:key, :value) in m.entries) key: value.toDouble()};

(int, num) _d9(num lon) {
  final (sIdx, deg) = d9Navamsa(lon.toDouble());
  return (sIdx, lon is int ? pyIntMod(pyIntMod(lon, 30) * 9, 30) : deg);
}

String _signType(int sIdx) => const [0, 3, 6, 9].contains(sIdx)
    ? 'Movable'
    : (const [1, 4, 7, 10].contains(sIdx) ? 'Fixed' : 'Dual');

class SageNadi extends NadiSystem {
  SageNadi();

  /// Generic sage Nadi (Atri, Garga, Vasistha and others): the ascendant's
  /// Nadi amsa and each planet's navamsa sign.
  Map<String, Object?> calculateGenericSageNadi(
      String sageName, Map<String, Object?> birthData) {
    final ascLon = pyMapGet(birthData, 'ascendant')! as num;
    final nadiAmsa = calculateNadiAmsa(ascLon, _signType(pyInt(ascLon / 30)));
    final planets = _planets(birthData);
    final d9Positions = <String, Object?>{
      for (final MapEntry(key: p, value: lon) in planets.entries)
        p: zodiacSigns[_d9(lon).$1],
    };
    return {
      'system': '$sageName Nadi',
      'methodology': 'Nadi Amsa (D150) + Navamsa (D9)',
      'nadi_amsa': nadiAmsa,
      'navamsa_positions': d9Positions,
    };
  }

  Map<String, String> _getSubLordMath(double longitude) {
    final (_, _, nakLord) = getNakshatraInfo(longitude);
    const nakSpanDeg = 13.3333333333;
    final degInNak = pyMod(longitude, nakSpanDeg);
    final minInNak = degInNak * 60.0;
    var currentMin = 0.0;
    var subLord = nakLord;
    final startVIdx = vimshottariOrder.indexOf(nakLord);
    if (startVIdx < 0) {
      return {'nakshatra_lord': nakLord, 'sub_lord': 'Unknown'};
    }
    for (var i = 0; i < 9; i++) {
      final pName = vimshottariOrder[(startVIdx + i) % 9];
      final years = pyMapGet(dashaYears, pName);
      final spanMin = (years / 120.0) * 800.0;
      if (currentMin <= minInNak && minInNak < (currentMin + spanMin + 1e-9)) {
        subLord = pName;
        break;
      }
      currentMin += spanMin;
    }
    return {'nakshatra_lord': nakLord, 'sub_lord': subLord};
  }

  /// Agastya Nadi: each planet's nakshatra lord and sub lord.
  Map<String, Object?> calculateAgastyaNadi(Map<String, Object?> birthData) {
    final results = <String, Object?>{};
    for (final MapEntry(key: p, value: lon) in _planets(birthData).entries) {
      final sl = _getSubLordMath(lon.toDouble());
      results[p] = {
        'longitude': toDmsNum(lon),
        'nakshatra_lord': sl['nakshatra_lord'],
        'sub_lord': sl['sub_lord'],
        'strength_hierarchy':
            '${sl['sub_lord']} (Sub) > ${sl['nakshatra_lord']} (Nak) > $p',
      };
    }
    return {
      'system': 'Agastya Nadi',
      'planetary_details': results,
      'note': 'Sub-Lord is the strongest influencer.',
    };
  }

  /// Bhrigu Nandi Nadi: trine (1-5-9) and opposition (1-7) pairings.
  Map<String, Object?> calculateBhriguNadi(Map<String, Object?> birthData) {
    final planets = _asDouble(_planets(birthData));
    final combinations = <String>[];
    const pairs = [
      ('Jupiter', 'Saturn', 'Dharma-Karma Yoga (Profession)'),
      ('Mars', 'Venus', 'Passion/Relationship Intensity'),
      ('Sun', 'Jupiter', 'Jeevatma Yoga (Soul & Self)'),
      ('Moon', 'Jupiter', 'Gajakesari (Wealth/Wisdom)'),
      ('Rahu', 'Jupiter', 'Guru-Chandala (Unconventional Wisdom)'),
      ('Ketu', 'Mars', 'Technical/Spiritual Skill'),
    ];
    for (final (p1, p2, name) in pairs) {
      if (checkNadiTrineConnection(p1, p2, planets)) {
        combinations.add('$name: $p1 and $p2 in Trines (1-5-9).');
      } else if (checkNadiOpposition(p1, p2, planets)) {
        combinations.add('$name: $p1 and $p2 in Opposition (1-7).');
      }
    }
    final vj = checkNadiTrineConnection('Venus', 'Jupiter', planets);
    final vs = checkNadiTrineConnection('Venus', 'Saturn', planets);
    if (vj && vs) {
      combinations.add('Prosperity Yoga: Venus, Jupiter, Saturn in Trines.');
    }
    return {
      'system': 'Bhrigu Nandi Nadi',
      'significant_combinations': combinations,
      'rule': 'Planets in 1-5-9 and 1-7 relationships act as if conjoined.',
    };
  }

  /// Saptarishi Nadi: the navamsa chart.
  Map<String, Object?> calculateSaptarishiNadi(Map<String, Object?> birthData) {
    final d9Positions = <String, Object?>{};
    for (final MapEntry(key: p, value: lon) in _planets(birthData).entries) {
      final (sIdx, deg) = _d9(lon);
      d9Positions[p] = {
        'sign': zodiacSigns[sIdx],
        'navamsa_longitude': sIdx * 30 + deg,
      };
    }
    return {
      'system': 'Saptarishi Nadi',
      'navamsa_chart': d9Positions,
      'note': 'Predictions based on D9 planetary dispositions.',
    };
  }

  /// Dhruva Nadi: sayana positions and conjunctions with four fixed stars.
  /// Without `ayanamsa_value` the configured birth's ayanamsa is used.
  Map<String, Object?> calculateDhruvaNadi(Map<String, Object?> birthData) {
    var ayanamsaVal = birthData['ayanamsa_value'] as num?;
    if (ayanamsaVal == null) {
      try {
        final (jdBirth, _) = toJdUtc(config.birth);
        ayanamsaVal = getAyanamsa(jdBirth);
      } on Object {
        throw PyValueError('Dhruva_Nadi requires exact ayanamsa_value; '
            'dynamic Lahiri fallback derivation failed.');
      }
    }
    final aya = ayanamsaVal;
    final sayana = <String, num>{
      for (final MapEntry(:key, :value) in _planets(birthData).entries)
        key: (value is int && aya is int)
            ? pyIntMod(value + aya, 360)
            : pyMod((value + aya).toDouble(), 360),
    };
    const fixedStars = {
      'Regulus': 150.0,
      'Spica': 204.0,
      'Antares': 250.0,
      'Aldebaran': 70.0,
    };
    final conjunctions = <String>[];
    for (final MapEntry(key: p, value: lon) in sayana.entries) {
      for (final MapEntry(key: star, value: starLon) in fixedStars.entries) {
        if ((lon - starLon).abs() < 1.0) {
          conjunctions.add('$p conjunct Fixed Star $star');
        }
      }
    }
    return {
      'system': 'Dhruva Nadi',
      'basis': 'Sayana (Tropical)',
      'sayana_planets': {
        for (final MapEntry(:key, :value) in sayana.entries)
          key: toDmsNum(value),
      },
      'fixed_star_conjunctions': conjunctions,
    };
  }

  /// Kaushika Nadi: planets in the 12th from the ascendant and from Venus.
  Map<String, Object?> calculateKaushikaNadi(Map<String, Object?> birthData) {
    final planets = _planets(birthData);
    final ascLon = pyMapGet(birthData, 'ascendant')! as num;
    final ascSign = pyInt(ascLon / 30);
    final karmicBlocks = <String>[];
    List<String> get12th(int refSign) {
      final targetS = pyIntMod(refSign + 11, 12);
      return [
        for (final MapEntry(key: p, value: lon) in planets.entries)
          if (pyInt(lon / 30) == targetS) p,
      ];
    }

    final ps12Asc = get12th(ascSign);
    if (ps12Asc.isNotEmpty) {
      karmicBlocks.add('Self/General: Planets in 12th (${ps12Asc.join(', ')}) '
          'indicate karmic expenditure or spiritual potential.');
    }
    final venSign = pyInt(pyMapGet(planets, 'Venus') / 30);
    final ps12Ven = get12th(venSign);
    if (ps12Ven.isNotEmpty) {
      karmicBlocks.add(
          'Relationship: Planets in 12th from Venus (${ps12Ven.join(', ')}) '
          'indicate past karma affecting relationships.');
    }
    return {
      'system': 'Kaushika Nadi',
      'karmic_analysis': karmicBlocks,
      'remedial_note': 'Planets in 12th from Karakas often show areas needing '
          "'Shanti' or Pariharam.",
    };
  }

  /// Shuka Nadi: the ascendant's Nadi amsa.
  Map<String, Object?> calculateShukaNadi(Map<String, Object?> birthData) {
    final ascLon = pyMapGet(birthData, 'ascendant')! as num;
    return {
      'system': 'Shuka Nadi',
      'nadi_amsa': calculateNadiAmsa(ascLon, _signType(pyInt(ascLon / 30))),
    };
  }
}
