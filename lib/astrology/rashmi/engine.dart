/// Port of `astrology/rashmi/engine.py`: classical Rashmi (planetary rays),
/// each text returned on its own (Parashara, Mansagari, Phaladeepika, Uttara
/// Kalamrita, Saravali, Brihat Samhita).
library;

import '../core/constants_data.dart'
    show
        debilitationSigns,
        deepExaltation,
        exaltationSigns,
        maxRays,
        shadbalaGrahas,
        signLords;
import '../core/core.dart' show getSign, normalize;
import '../core/py_compat.dart';
import '../horoscope/divisional.dart' show divisional;
import '../horoscope/relationships.dart' show compoundRelation;
import '../utils.dart' show getMoolatrikonaStatus;

const Set<String> _benefics = {'Jupiter', 'Venus', 'Mercury'};

double _baseRays(String planet, double lon) {
  final absExalt = pyMapGet(exaltationSigns, planet) * 30.0 +
      pyMapGet(deepExaltation, planet);
  final absDebil = normalize(absExalt + 180.0);
  var dist = normalize(lon - absDebil);
  if (dist > 180.0) {
    dist = 360.0 - dist;
  }
  return (dist / 180.0) * pyMapGet(maxRays, planet);
}

String _signLord(int signIdx) => pyMapGet(signLords, signIdx);

String _relation(String planet, int signIdx, Map<String, num> planets) {
  final lord = _signLord(signIdx);
  if (lord == planet) {
    return 'own';
  }
  return compoundRelation(planet, lord, planets);
}

bool _ownDwadasamsa(String planet, double lon) {
  final (d12Sign, _) = divisional(lon, 12);
  return pyMapGet(signLords, d12Sign) == planet;
}

(double, String) _bphsFactor(
  String planet,
  double lon,
  Map<String, num> planets,
) {
  final signIdx = getSign(lon);
  if (signIdx == pyMapGet(exaltationSigns, planet)) {
    return (3.0, 'exaltation sign');
  }
  if (getMoolatrikonaStatus(planet, lon)) {
    return (2.0, 'moolatrikona');
  }
  final owned = [
    for (final e in signLords.entries)
      if (e.value == planet) e.key,
  ];
  if (owned.contains(signIdx)) {
    return (1.0, 'own sign');
  }
  return switch (_relation(planet, signIdx, planets)) {
    'GreatFriend' => (4.0 / 3.0, 'intimate friend'),
    'Friend' => (6.0 / 5.0, 'friend'),
    'Neutral' => (1.0, 'neutral'),
    'Enemy' => (0.5, 'enemy'),
    'GreatEnemy' => (2.0 / 5.0, 'bitter enemy'),
    _ => (1.0, 'neutral'),
  };
}

String _parasharaReading(double n) {
  if (n <= 5) {
    return 'Poor and unhappy, even in a well-to-do family.';
  }
  if (n <= 10) {
    return 'Poor, and living by manual work, without wife and children.';
  }
  const bands = {
    11: 'Meagre wealth and few children.',
    12: 'Meagre wealth, wicked, and dull.',
    13: 'A thief.',
    14: 'Wealthy, learned, and with a family.',
    15: 'Of good qualities, head of the family, and proficient.',
    16: 'Most distinguished in the family.',
    17: 'An employer of many.',
    18: 'Maintains a large family.',
    19: 'Earns a good reputation and becomes well known.',
    20: 'A large family and many relatives.',
    21: 'Maintains and protects about fifty people.',
    22: 'Very charitable and kind.',
    23: 'Well cultured and happy.',
  };
  final band = bands[pyInt(n)];
  if (band != null) {
    return band;
  }
  if (n <= 30) {
    return 'Healthy, powerful, well connected, and rich.';
  }
  if (n <= 40) {
    return 'A high official or minister, supporting a hundred to a thousand '
        'people.';
  }
  if (n <= 50) {
    return 'A ruler.';
  }
  return "A sovereign. The results still follow the family's condition at "
      'birth.';
}

String _mansagariReading(double total) {
  if (total <= 5) {
    return 'Unhappy, without family, troubled, poor, and harsh in speech.';
  }
  if (total <= 10) {
    return 'Without helpful relatives, living far from birth, and unfortunate.';
  }
  if (total <= 15) {
    return 'A respected chief, head of the family, and inclined to dharma.';
  }
  if (total <= 20) {
    return 'A praised dignitary in a high post.';
  }
  if (total <= 25) {
    return 'Radiant, courageous, learned, brave, and renowned.';
  }
  if (total <= 30) {
    return 'Supported by the powerful, and a trusted adviser or minister.';
  }
  if (total <= 37) {
    return 'Wealthy, in a commanding position, or a ruler.';
  }
  return 'A king or ruler, stronger as the ray total rises.';
}

/// Python `a - b` then `% 360` with int/float semantics.
bool _moonIsWaxing(Map<String, num> planets) {
  final moon = pyMapGet(planets, 'Moon');
  final sun = pyMapGet(planets, 'Sun');
  final diff = moon is int && sun is int
      ? pyIntMod(moon - sun, 360)
      : normalize(moon.toDouble() - sun.toDouble());
  return diff < 180.0;
}

bool _isBenefic(String planet, Map<String, num> planets) =>
    planet == 'Moon' ? _moonIsWaxing(planets) : _benefics.contains(planet);

Map<String, Object?> calculateRashmiSystems(
  Map<String, num> planets, [
  Map<String, Object?>? planetaryStates,
]) {
  final states = planetaryStates != null && planetaryStates.isNotEmpty
      ? planetaryStates
      : const <String, Object?>{};
  final bphsRows = <String, Map<String, Object?>>{};
  final mansagariRows = <String, Map<String, Object?>>{};
  final phalaRows = <String, Map<String, Object?>>{};
  final ukRows = <String, Map<String, Object?>>{};
  final saravaliRows = <String, Map<String, Object?>>{};
  var bphsTotal = 0.0;
  var mansagariTotal = 0.0;
  var phalaTotal = 0.0;
  var ukTotal = 0.0;

  for (final planet in shadbalaGrahas) {
    final lon = pyMapGet(planets, planet).toDouble();
    final base = _baseRays(planet, lon);
    final signIdx = getSign(lon);
    final (factor, place) = _bphsFactor(planet, lon, planets);
    final bphsRays = base * factor;
    final state = (states.containsKey(planet)
        ? states[planet]
        : <String, Object?>{})! as Map<String, Object?>;
    final retro = pyTruthy(
        state.containsKey('is_retrograde') ? state['is_retrograde'] : false);
    final debilitated = signIdx == pyMapGet(debilitationSigns, planet);
    final exaltedSign = signIdx == pyMapGet(exaltationSigns, planet);
    final own = _signLord(signIdx) == planet;
    final ownD12 = _ownDwadasamsa(planet, lon);
    final relation = _relation(planet, signIdx, planets);

    var mansagari = base;
    var mansagariRule = 'pro-rata only';
    if (exaltedSign) {
      mansagari = base * 3.0;
      mansagariRule = 'exaltation sign, trebled';
    } else if (debilitated && retro) {
      mansagari = base * 2.0;
      mansagariRule = 'debilitated and retrograde, doubled';
    } else if (debilitated) {
      mansagari = base * (15.0 / 16.0);
      mansagariRule = 'debilitated, reduced by one sixteenth';
    } else if (own || ownD12 || relation == 'GreatFriend') {
      mansagari = base * 2.0;
      mansagariRule = 'own sign, own dwadasamsa, or intimate friend, doubled';
    }

    final phala = base * (retro ? 3.0 : 1.0);
    final uk = retro ? pyMapGet(maxRays, planet) : base;

    final String saravali;
    if (retro && _isBenefic(planet, planets)) {
      saravali = 'Retrograde benefic. Saravali treats it as strong, and its '
          'favourable results become more intense.';
    } else if (retro) {
      saravali = 'Retrograde malefic. Saravali treats it as strong, and its '
          'harsh results become more intense.';
    } else {
      saravali = 'Direct. Saravali gives this planet no extra ray count.';
    }

    bphsRows[planet] = {
      'base_rays': base,
      'place': place,
      'factor': factor,
      'rays': bphsRays,
      'degree_in_sign': pyMod(lon, 30),
      'retrograde': retro,
    };
    mansagariRows[planet] = {
      'rays': mansagari,
      'rule': mansagariRule,
      'retrograde': retro,
    };
    phalaRows[planet] = {
      'rays': phala,
      'avastha': retro ? 'Shakta' : 'ordinary',
      'rule': retro ? 'three-fold rays' : 'pro-rata rays',
    };
    ukRows[planet] = {
      'rays': uk,
      'rule': retro ? 'exaltation maximum' : 'pro-rata rays',
      'sign_relation': relation,
      'retrograde_in_enemy_sign':
          retro && (relation == 'Enemy' || relation == 'GreatEnemy'),
    };
    saravaliRows[planet] = {'retrograde': retro, 'reading': saravali};

    bphsTotal += bphsRays;
    mansagariTotal += mansagari;
    phalaTotal += phala;
    ukTotal += uk;
  }

  Map<String, Object?> rays(Map<String, Map<String, Object?>> rows) =>
      {for (final e in rows.entries) e.key: e.value['rays']};

  return {
    'parashara': {
      'source': 'Brihat Parashara Hora Shastra',
      'rays': rays(bphsRows),
      'planets': bphsRows,
      'total_rays': bphsTotal,
      'reading': _parasharaReading(bphsTotal),
    },
    'mansagari': {
      'source': 'Mansagari of Janardan Harji',
      'rays': rays(mansagariRows),
      'planets': mansagariRows,
      'total_rays': mansagariTotal,
      'reading': _mansagariReading(mansagariTotal),
    },
    'phaladeepika': {
      'source': 'Phaladeepika of Mantreshwara',
      'rays': rays(phalaRows),
      'planets': phalaRows,
      'total_rays': phalaTotal,
      'reading':
          'A retrograde planet is in Shakta avastha and casts three-fold rays. '
              'A direct planet keeps the rays earned from its degree.',
    },
    'uttara_kalamrita': {
      'source': 'Uttara Kalamrita of Kalidasa',
      'rays': rays(ukRows),
      'planets': ukRows,
      'total_rays': ukTotal,
      'reading':
          'A retrograde planet is given the ray strength of its deep exaltation. '
              'When that planet also occupies an enemy sign, the text notes the '
              'paradox but does not publish a further fraction, so the sign '
              'relation is kept beside the rays.',
    },
    'saravali': {
      'source': 'Saravali of Kalyanavarma',
      'planets': saravaliRows,
      'reading': 'Saravali does not publish a ray total. It says a retrograde '
          'planet is strong: a benefic intensifies good results, and a malefic '
          'intensifies harsh results.',
    },
    'brihat_samhita': {
      'source': 'Brihat Samhita of Varahamihira',
      'name': 'Rasmi Ketu',
      'kind': 'comet',
      'reading': 'Varahamihira names an ashy-crested comet, Rasmi Ketu. '
          'It is not one of the seven planets and it is not a birth-chart ray '
          'total.',
    },
  };
}
