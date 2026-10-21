/// Port of `astrology/advanced_transit_dasha.py`.
///
/// Advanced transit and dasha systems: Sarvatobhadra Chakra (Phaladeepika
/// Ch. 26), Kota Chakra, Sudarshana Chakra Dasha (BPHS Ch. 74), Niryana
/// Shoola Dasha (Jaimini) and the Jupiter-Saturn double transit.
// ignore_for_file: constant_identifier_names
library;

import 'core/constants_data.dart'
    show NATURAL_BENEFICS, NATURAL_MALEFICS, ZODIAC_SIGNS;
import 'core/py_compat.dart';

/// Python `int(x)` / `x % m` / `x / m` for an `int` or `float` age, keeping
/// Python's result type (an int age gives int remainders).
num _pyNumMod(num a, int m) =>
    a is int ? pyIntMod(a, m) : pyMod(a as double, m.toDouble());
int _pyIntOfDiv(num a, int m) =>
    a is int ? pyInt(pyIntTrueDiv(a, m)) : pyInt((a as double) / m);
int _pyIntOf(num a) => a is int ? a : pyInt(a as double);
num _pyNumSub(int a, num b) => b is int ? a - b : a - (b as double);

/// Python `repr(str)`.
String _pyReprStr(String s) {
  final quote = s.contains("'") && !s.contains('"') ? '"' : "'";
  final b = StringBuffer(quote);
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    if (ch == r'\') {
      b.write(r'\\');
    } else if (ch == quote) {
      b.write('\\$quote');
    } else if (ch == '\n') {
      b.write(r'\n');
    } else if (ch == '\r') {
      b.write(r'\r');
    } else if (ch == '\t') {
      b.write(r'\t');
    } else if (r < 0x20 || r == 0x7f) {
      b.write('\\x${r.toRadixString(16).padLeft(2, '0')}');
    } else {
      b.write(ch);
    }
  }
  b.write(quote);
  return b.toString();
}

/// Python `str(list_of_str)`.
String _pyStrList(List<String> v) => '[${v.map(_pyReprStr).join(', ')}]';

/// Iteration order of a CPython `set` of small non-negative ints built by
/// inserting [items] in order (table of 8 slots; no resize below 5 items).
List<int> _cpythonSmallIntSetOrder(List<int> items) {
  var mask = 7;
  var table = List<int?>.filled(8, null);
  var used = 0;

  void insert(int key) {
    var perturb = key;
    var i = key & mask;
    while (true) {
      final e = table[i];
      if (e == null) {
        table[i] = key;
        used++;
        return;
      }
      if (e == key) {
        return;
      }
      if (i + 9 <= mask) {
        for (var j = 1; j <= 9; j++) {
          final e2 = table[i + j];
          if (e2 == null) {
            table[i + j] = key;
            used++;
            return;
          }
          if (e2 == key) {
            return;
          }
        }
      }
      perturb >>= 5;
      i = (i * 5 + 1 + perturb) & mask;
    }
  }

  for (final k in items) {
    if (k < 0) {
      throw ArgumentError('negative set key');
    }
    insert(k);
    if (used * 5 >= mask * 3) {
      final old = [
        for (final e in table)
          if (e != null) e
      ];
      var size = 8;
      while (size <= used * 4) {
        size <<= 1;
      }
      mask = size - 1;
      table = List<int?>.filled(size, null);
      used = 0;
      for (final e in old) {
        insert(e);
      }
    }
  }
  return [
    for (final e in table)
      if (e != null) e
  ];
}

// ==============================================================================
// SARVATOBHADRA CHAKRA (Phaladeepika Chapter 26)
// ==============================================================================

/// Sarvatobhadra Chakra (Phaladeepika Ch. 26, verses 61-100): 9x9 grid of
/// 28 nakshatras (with Abhijit), rasis, tithis, varas and aksaras, used for
/// transit, Vedha, nakshatra timing and name-based predictions.
class SarvatobhadraChakra {
  /// Birth nakshatra index (0-27) including Abhijit.
  SarvatobhadraChakra(int janmaNakshatraIdx)
      : janmaNakshatraIdx = pyIntMod(janmaNakshatraIdx, 28) {
    _buildChakra();
  }

  /// 28 Nakshatras in SBC order (including Abhijit).
  static const List<String> SBC_NAKSHATRAS = [
    'Ashwini',
    'Bharani',
    'Krittika',
    'Rohini',
    'Mrigashirsha',
    'Ardra',
    'Punarvasu',
    'Pushya',
    'Ashlesha',
    'Magha',
    'Purva Phalguni',
    'Uttara Phalguni',
    'Hasta',
    'Chitra',
    'Swati',
    'Vishakha',
    'Anuradha',
    'Jyeshtha',
    'Mula',
    'Purvashadha',
    'Uttarashadha',
    'Abhijit',
    'Shravana',
    'Dhanishta',
    'Shatabhisha',
    'Purva Bhadrapada',
    'Uttara Bhadrapada',
    'Revati',
  ];

  /// Vowels for corners (NE, SE, SW, NW).
  static const Map<String, List<String>> SBC_VOWELS = {
    'NE': ['A', 'AA', 'E', 'EE'],
    'SE': ['I', 'II', 'U', 'UU'],
    'SW': ['R', 'RI', 'L', 'LI'],
    'NW': ['O', 'OO', 'AM', 'AH'],
  };

  /// Consonants for sides.
  static const Map<String, List<String>> SBC_CONSONANTS = {
    'East': ['Bha', 'Ma', 'Da', 'Tha', 'Ta', 'Pa', ' Pha'],
    'South': ['Na', 'Ya', 'Ra', 'La', 'Va', 'Sha', 'Sa'],
    'West': ['Ksha', 'Tra', 'Gya', 'Gha', 'Nya', 'Cha'],
    'North': ['Kha', 'Ja', 'Bha', 'Dha', 'Fa', 'Dha'],
  };

  /// Vedha relationships: {nakshatra_index: [front, left, right]}.
  static const Map<int, List<int>> SBC_VEDHA_MAP = {
    0: [13, 6, 20], // Ashwini
    1: [14, 7, 21], // Bharani
    2: [15, 8, 22], // Krittika
    3: [16, 9, 23], // Rohini
    4: [17, 10, 24], // Mrigashirsha
    5: [18, 11, 25], // Ardra
    6: [19, 12, 26], // Punarvasu
    7: [20, 13, 27], // Pushya
    8: [21, 14, 0], // Ashlesha
    9: [22, 15, 1], // Magha
    10: [23, 16, 2], // Purva Phalguni
    11: [24, 17, 3], // Uttara Phalguni
    12: [25, 18, 4], // Hasta
    13: [26, 19, 5], // Chitra
    14: [27, 20, 6], // Swati
    15: [0, 21, 7], // Vishakha
    16: [1, 22, 8], // Anuradha
    17: [2, 23, 9], // Jyeshtha
    18: [3, 24, 10], // Mula
    19: [4, 25, 11], // Purvashadha
    20: [5, 26, 12], // Uttarashadha
    21: [6, 27, 13], // Abhijit
    22: [7, 0, 14], // Shravana
    23: [8, 1, 15], // Dhanishta
    24: [9, 2, 16], // Shatabhisha
    25: [10, 3, 17], // Purva Bhadrapada
    26: [11, 4, 18], // Uttara Bhadrapada
    27: [12, 5, 19], // Revati
  };

  final int janmaNakshatraIdx;
  late List<List<Map<String, Object>?>> chakraGrid;

  /// Build the 9x9 grid; nakshatras on the perimeter from bottom-left,
  /// clockwise.
  void _buildChakra() {
    chakraGrid = [
      for (var r = 0; r < 9; r++) List<Map<String, Object>?>.filled(9, null),
    ];
    final positions = _getPerimeterPositions();
    for (var i = 0; i < 28; i++) {
      final nakshatraIdx = i;
      if (i < positions.length) {
        final (row, col) = positions[i];
        chakraGrid[row][col] = {
          'type': 'nakshatra',
          'value': SBC_NAKSHATRAS[nakshatraIdx],
          'index': nakshatraIdx,
        };
      }
    }
  }

  /// Positions for the 28 nakshatras on the perimeter of the 9x9 grid.
  List<(int, int)> _getPerimeterPositions() {
    final positions = <(int, int)>[];
    // Bottom row (left to right) - 9 positions
    for (var col = 0; col < 9; col++) {
      positions.add((8, col));
    }
    // Right column (bottom to top, excluding corners) - 7 positions
    for (var row = 7; row > 0; row--) {
      positions.add((row, 8));
    }
    // Top row (right to left) - 9 positions
    for (var col = 8; col > -1; col--) {
      positions.add((0, col));
    }
    // Left column (top to bottom, excluding corners) - 7 positions
    for (var row = 1; row < 8; row++) {
      positions.add((row, 0));
    }
    return positions.sublist(0, 28);
  }

  /// Index of a nakshatra in the SBC system, or -1.
  int getNakshatraIndex(String nakshatraName) =>
      SBC_NAKSHATRAS.indexOf(nakshatraName);

  /// Whether a transit causes Vedha to the natal nakshatra (Phaladeepika
  /// Ch. 26, verses 70-85): Across (14 ahead), Fore (7 ahead), Hind (7
  /// behind).
  Map<String, Object?> checkVedha(
    int transitNakshatraIdx,
    int natalNakshatraIdx,
  ) {
    final frontIdx = pyIntMod(transitNakshatraIdx + 14, 28);
    final leftIdx = pyIntMod(transitNakshatraIdx + 7, 28);
    final rightIdx = pyIntMod(transitNakshatraIdx - 7, 28);

    final result = <String, Object?>{
      'has_vedha': false,
      'vedha_type': null,
      'transit_nakshatra': pyListIndex(SBC_NAKSHATRAS, transitNakshatraIdx),
      'natal_nakshatra': pyListIndex(SBC_NAKSHATRAS, natalNakshatraIdx),
      'result': 'No Vedha',
      'vedha_vectors': {
        'across': SBC_NAKSHATRAS[frontIdx],
        'fore': SBC_NAKSHATRAS[leftIdx],
        'hind': SBC_NAKSHATRAS[rightIdx],
      },
    };

    if (natalNakshatraIdx == frontIdx) {
      result['has_vedha'] = true;
      result['vedha_type'] = 'Across';
      result['result'] = 'Across Vedha - Direct obstruction';
    } else if (natalNakshatraIdx == leftIdx) {
      result['has_vedha'] = true;
      result['vedha_type'] = 'Fore';
      result['result'] = 'Fore Vedha - Obstruction from left';
    } else if (natalNakshatraIdx == rightIdx) {
      result['has_vedha'] = true;
      result['vedha_type'] = 'Hind';
      result['result'] = 'Hind Vedha - Obstruction from right';
    }

    return result;
  }

  /// Planet transit analysis (Phaladeepika Ch. 26, verses 86-100).
  Map<String, Object?> analyzePlanetTransit(
    String planet,
    int transitNakshatraIdx,
    int janmaNakshatraIdx,
  ) {
    final vedhaResult = checkVedha(transitNakshatraIdx, janmaNakshatraIdx);
    final isBenefic = NATURAL_BENEFICS.contains(planet);

    String finalResult;
    if (vedhaResult['has_vedha']! as bool) {
      if (isBenefic) {
        finalResult =
            'Benefic $planet with Vedha - Results mixed, ultimately favorable';
      } else {
        finalResult =
            'Malefic $planet with Vedha - Strong obstruction, challenging period';
      }
    } else {
      if (isBenefic) {
        finalResult =
            'Benefic $planet without Vedha - Highly auspicious transit';
      } else {
        finalResult = 'Malefic $planet without Vedha - Moderate challenges';
      }
    }

    return {
      'planet': planet,
      'transit_nakshatra': pyListIndex(SBC_NAKSHATRAS, transitNakshatraIdx),
      'janma_nakshatra': pyListIndex(SBC_NAKSHATRAS, janmaNakshatraIdx),
      'vedha_analysis': vedhaResult,
      'planet_nature': isBenefic ? 'Benefic' : 'Malefic',
      'final_result': finalResult,
    };
  }
}

// ==============================================================================
// KOTA CHAKRA (Fortress Chart)
// ==============================================================================

/// Kota Chakra (fortress chart): nakshatra-based transit warnings over four
/// zones counted from the Janma nakshatra.
class KotaChakra {
  /// Birth nakshatra index (0-27).
  KotaChakra(int janmaNakshatraIdx)
      : janmaNakshatraIdx = pyIntMod(janmaNakshatraIdx, 28) {
    _buildChakra();
  }

  /// Zone definitions (counting from Janma Nakshatra).
  static const Map<String, List<int>> ZONE_OFFSETS = {
    'Stambha': [1, 5, 8, 12, 15, 19, 22, 26], // Central Pillar
    'Durgantara': [2, 6, 9, 13, 16, 20, 23, 27], // Moat
    'Prakaara': [3, 7, 10, 14, 17, 21, 24, 0], // Fortress Wall
    'Bahya': [4, 11, 18, 25], // Outer Region
  };

  /// Zone interpretations.
  static const Map<String, Map<String, String>> ZONE_MEANINGS = {
    'Stambha': {
      'nature': 'Central support',
      'transit_effect': 'Critical period, core life areas affected',
      'recommendation': 'Exercise caution in major decisions',
    },
    'Durgantara': {
      'nature': 'Protective moat',
      'transit_effect': 'Challenges that test resilience',
      'recommendation': 'Focus on defense, avoid aggression',
    },
    'Prakaara': {
      'nature': 'Fortress wall',
      'transit_effect': 'External pressures and conflicts',
      'recommendation': 'Strengthen position, avoid unnecessary risks',
    },
    'Bahya': {
      'nature': 'Outer region',
      'transit_effect': 'Minor influences, peripheral matters',
      'recommendation': 'Normal activities with awareness',
    },
  };

  final int janmaNakshatraIdx;
  late Map<String, List<int>> zones;
  late List<int> ingressRel;
  late List<int> egressRel;

  void _buildChakra() {
    zones = {};

    // 0-based relative indices
    const stambhaRel = [3, 10, 17, 24];
    const madhyaRel = [2, 4, 9, 11, 16, 18, 23, 25];
    const prakaaraRel = [1, 5, 8, 12, 15, 19, 22, 26];
    const bahyaRel = [0, 6, 7, 13, 14, 20, 21, 27];

    const relMap = {
      'Stambha (Innermost)': stambhaRel,
      'Madhya (Inner-Middle)': madhyaRel,
      'Prakaara (Boundary)': prakaaraRel,
      'Bahya (Exterior)': bahyaRel,
    };

    for (final MapEntry(key: zoneName, value: offsets) in relMap.entries) {
      zones[zoneName] = [
        for (final offset in offsets) pyIntMod(janmaNakshatraIdx + offset, 28),
      ];
    }

    // Ingress (entering) vs Egress (exiting)
    ingressRel = [0, 1, 2, 3, 7, 8, 9, 10, 14, 15, 16, 17, 21, 22, 23, 24];
    egressRel = [4, 5, 6, 11, 12, 13, 18, 19, 20, 25, 26, 27];
  }

  /// Zone of a nakshatra index.
  String getZone(int nakshatraIdx) {
    for (final MapEntry(key: zoneName, value: indices) in zones.entries) {
      if (indices.contains(nakshatraIdx)) {
        return zoneName;
      }
    }
    return 'Unknown';
  }

  /// Planet transit through the Kota Chakra.
  Map<String, Object> analyzeTransit(
    String planet,
    int transitNakshatraIdx, {
    bool isRetro = false,
  }) {
    final zone = getZone(transitNakshatraIdx);
    final zoneKey = !zone.contains('(') ? zone : zone.split(' (')[0];
    final zoneInfo = ZONE_MEANINGS[zoneKey] ?? const <String, String>{};

    // Path: Ingress vs Egress
    final relIdx = pyIntMod(transitNakshatraIdx - janmaNakshatraIdx + 28, 28);
    var path = ingressRel.contains(relIdx) ? 'Ingress' : 'Egress';

    // Retrograde planets reverse their path logic (Rahu/Ketu always retro)
    if (isRetro || const ['Rahu', 'Ketu'].contains(planet)) {
      path = path == 'Ingress' ? 'Egress' : 'Ingress';
    }

    const fastPlanets = ['Moon', 'Mercury', 'Venus', 'Sun'];
    final isFast = fastPlanets.contains(planet);
    final isBenefic = NATURAL_BENEFICS.contains(planet);
    final isMalefic = NATURAL_MALEFICS.contains(planet);

    String severity;
    String result;
    if (zone.contains('Stambha')) {
      if (isMalefic) {
        severity = 'High';
        result =
            'WARNING: $planet in Stambha Bhaga - Critical period, core life areas under stress';
      } else {
        severity = 'Moderate';
        result =
            '$planet in Stambha Bhaga - Important transformations, exercise caution';
      }
    } else if (zone.contains('Madhya') || zone.contains('Durgantara')) {
      if (isBenefic) {
        severity = 'Low';
        result =
            '$planet in Madhya/Durgantara - Auspicious period, challenges overcome easily';
      } else {
        severity = 'Moderate';
        result =
            '$planet in Madhya/Durgantara - Testing period, maintain patience';
      }
    } else if (zone.contains('Prakaara')) {
      if (isMalefic) {
        severity = 'High';
        result =
            'WARNING: $planet in Prakaara Bhaga - External conflicts, defend position';
      } else {
        severity = 'Low';
        result = '$planet in Prakaara - Minor external pressures, manageable';
      }
    } else {
      // Bahya
      if (isFast) {
        severity = 'Very Low';
        result = '$planet in Bahya Bhaga - Fast moving, minimal impact';
      } else {
        severity = 'Low';
        result = '$planet in Bahya Bhaga - Peripheral matters, routine period';
      }
    }

    return {
      'planet': planet,
      'transit_nakshatra': pyListIndex(
        SarvatobhadraChakra.SBC_NAKSHATRAS,
        transitNakshatraIdx,
      ),
      'zone': zone,
      'path': path,
      'severity': severity,
      'result': result,
      'recommendation': zoneInfo['recommendation'] ?? 'Exercise caution',
    };
  }

  /// Kota Swami (lord) and Kota Paala (guard) zones for a transit.
  Map<String, Object> getKotaSwamiPaala(int transitNakshatraIdx) {
    final swamiZone = zones['Stambha'] ?? const <int>[];
    final paalaZone = zones['Prakaara'] ?? const <int>[];

    return {
      'kota_swami_zone': 'Stambha',
      'kota_paala_zone': 'Prakaara',
      'swami_nakshatras': [
        for (final i in swamiZone)
          pyListIndex(SarvatobhadraChakra.SBC_NAKSHATRAS, i),
      ],
      'paala_nakshatras': [
        for (final i in paalaZone)
          pyListIndex(SarvatobhadraChakra.SBC_NAKSHATRAS, i),
      ],
    };
  }
}

// ==============================================================================
// SUDARSHANA CHAKRA DASHA (BPHS Chapter 74)
// ==============================================================================

/// Sudarshana Chakra Dasha (BPHS Ch. 74): three 12-year wheels running from
/// the Lagna, the Moon sign and the Sun sign, one year per house.
class SudarshanaChakraDasha {
  SudarshanaChakraDasha({
    required int lagnaIdx,
    required int moonIdx,
    required int sunIdx,
    this.planetPositions,
  })  : lagnaIdx = pyIntMod(lagnaIdx, 12),
        moonIdx = pyIntMod(moonIdx, 12),
        sunIdx = pyIntMod(sunIdx, 12);

  final int lagnaIdx;
  final int moonIdx;
  final int sunIdx;
  final Map<String, double>? planetPositions;

  /// Each house gets 1 year.
  final int dashaLengthYears = 12;

  /// The three wheels (Lagna, Moon, Sun): house number -> planets.
  Map<String, Map<int, List<String>>> buildWheels() {
    final pp = planetPositions;
    if (pp == null || pp.isEmpty) {
      return {};
    }

    Map<int, List<String>> chart(int refSign) {
      final h = {for (var i = 1; i < 13; i++) i: <String>[]};
      for (final MapEntry(key: p, value: lon) in pp.entries) {
        final pSign = pyInt(lon / 30);
        final houseNum = pyIntMod(pSign - refSign + 12, 12) + 1;
        h[houseNum]!.add(p);
      }
      return h;
    }

    return {
      'Lagna_Wheel': chart(lagnaIdx),
      'Moon_Wheel': chart(moonIdx),
      'Sun_Wheel': chart(sunIdx),
    };
  }

  Map<String, Object> _wheel(int house, int sign, num remaining) => {
        'house': house,
        'sign_idx': sign,
        'sign_name': ZODIAC_SIGNS[sign],
        'lord': _getSignLord(sign),
        'remaining_years': remaining,
      };

  /// Current dasha of all three wheels for an age in years (int or float).
  Map<String, Object> getCurrentDasha(num ageYears) {
    final completedCycles = _pyIntOfDiv(ageYears, dashaLengthYears);
    final currentCycleYear = _pyNumMod(ageYears, dashaLengthYears);

    // Current house index (0-11) for each wheel
    final currentHouse = _pyIntOf(currentCycleYear);

    final lagnaDashaSign = pyIntMod(lagnaIdx + currentHouse, 12);
    final moonDashaSign = pyIntMod(moonIdx + currentHouse, 12);
    final sunDashaSign = pyIntMod(sunIdx + currentHouse, 12);

    final remainingYears = _pyNumSub(dashaLengthYears, currentCycleYear);

    return {
      'age': ageYears,
      'completed_cycles': completedCycles,
      'current_cycle_year': currentCycleYear,
      'lagna_dasha': _wheel(currentHouse + 1, lagnaDashaSign, remainingYears),
      'moon_dasha': _wheel(currentHouse + 1, moonDashaSign, remainingYears),
      'surya_dasha': _wheel(currentHouse + 1, sunDashaSign, remainingYears),
      'interpretation':
          _interpretTripleDasha(lagnaDashaSign, moonDashaSign, sunDashaSign),
    };
  }

  String _getSignLord(int signIdx) {
    const lords = [
      'Mars', // Aries
      'Venus', // Taurus
      'Mercury', // Gemini
      'Moon', // Cancer
      'Sun', // Leo
      'Mercury', // Virgo
      'Venus', // Libra
      'Mars', // Scorpio
      'Jupiter', // Sagittarius
      'Saturn', // Capricorn
      'Saturn', // Aquarius
      'Jupiter', // Pisces
    ];
    return lords[pyIntMod(signIdx, 12)];
  }

  /// Combined effect of the three dashas (BPHS Ch. 74 principles).
  String _interpretTripleDasha(int lagnaSign, int moonSign, int sunSign) {
    final lagnaToMoon = pyIntMod(moonSign - lagnaSign + 12, 12) + 1;
    final lagnaToSun = pyIntMod(sunSign - lagnaSign + 12, 12) + 1;
    final moonToSun = pyIntMod(sunSign - moonSign + 12, 12) + 1;

    const kendraHouses = [1, 4, 7, 10];
    const trikonaHouses = [1, 5, 9];
    const dusthanaHouses = [6, 8, 12];

    int count(List<int> set) =>
        [lagnaToMoon, lagnaToSun, moonToSun].where(set.contains).length;

    final kendraCount = count(kendraHouses);
    final trikonaCount = count(trikonaHouses);
    final dusthanaCount = count(dusthanaHouses);

    if (trikonaCount >= 2) {
      return 'Highly auspicious period - All three wheels in harmonious positions. Excellent for spiritual growth and major achievements.';
    } else if (kendraCount >= 2) {
      return 'Strong stable period - Good for material accomplishments and establishing foundations.';
    } else if (dusthanaCount >= 2) {
      return 'Challenging period - Multiple dashas in difficult houses. Exercise caution, focus on remedial measures.';
    } else {
      return 'Mixed period - Some areas of life flourish while others face challenges. Balance is key.';
    }
  }

  /// Annual prediction combining the dashas with transit sign indices.
  Map<String, Object> getAnnualPrediction(
    num ageYears,
    Map<String, int> transitPlanets,
  ) {
    final dashaInfo = getCurrentDasha(ageYears);

    final lagnaDashaLord =
        (dashaInfo['lagna_dasha']! as Map<String, Object>)['lord']! as String;
    final moonDashaLord =
        (dashaInfo['moon_dasha']! as Map<String, Object>)['lord']! as String;
    final sunDashaLord =
        (dashaInfo['surya_dasha']! as Map<String, Object>)['lord']! as String;

    final lagnaLordTransit = transitPlanets[lagnaDashaLord] ?? -1;
    final moonLordTransit = transitPlanets[moonDashaLord] ?? -1;
    final sunLordTransit = transitPlanets[sunDashaLord] ?? -1;

    bool isStrongPlacement(int signIdx) {
      const strongSigns = [0, 3, 4, 7, 9];
      return strongSigns.contains(signIdx);
    }

    final strongCount = [lagnaLordTransit, moonLordTransit, sunLordTransit]
        .where(isStrongPlacement)
        .length;

    String annualOutcome;
    if (strongCount >= 2) {
      annualOutcome =
          'Excellent year - Dasha lords well-placed in transit. Major positive developments expected.';
    } else if (strongCount == 1) {
      annualOutcome =
          'Moderate year - Mixed results. Some areas progress while others remain stagnant.';
    } else {
      annualOutcome =
          'Challenging year - Dasha lords weakly placed. Focus on consolidation and remedial measures.';
    }

    return {
      'dasha_analysis': dashaInfo,
      'transit_analysis': {
        'lagna_dasha_lord_transit': lagnaLordTransit,
        'moon_dasha_lord_transit': moonLordTransit,
        'sun_dasha_lord_transit': sunLordTransit,
        'strong_placements': strongCount,
      },
      'annual_prediction': annualOutcome,
    };
  }
}

// ==============================================================================
// NIRYANA SHOOLA DASHA
// ==============================================================================

/// Niryana Shoola Dasha (Jaimini Upadesa Sutras, BPHS): eight signs of four
/// years each from the Lagna: Lagna, 4th, 7th, 8th, 10th, 11th, 12th, 2nd.
class NiryanaShoolaDasha {
  NiryanaShoolaDasha(int lagnaIdx, int seventhHouseIdx)
      : lagnaIdx = pyIntMod(lagnaIdx, 12),
        seventhHouseIdx = pyIntMod(seventhHouseIdx, 12) {
    // Starting point: the Lagna.
    startingHouse = this.lagnaIdx;
    _buildDashaSequence();
  }

  /// Shoola Dasha sequence from Lagna (house offsets).
  static const List<int> SHOOLA_SEQUENCE = [0, 3, 6, 7, 9, 10, 11, 1];

  static const int DASHA_LENGTH_YEARS = 4;
  static const int TOTAL_CYCLE_YEARS = 32;

  final int lagnaIdx;
  final int seventhHouseIdx;
  late int startingHouse;
  late List<int> dashaSequence;

  void _buildDashaSequence() {
    dashaSequence = [
      for (final houseOffset in SHOOLA_SEQUENCE)
        pyIntMod(startingHouse + houseOffset, 12),
    ];
  }

  /// Current Shoola Dasha for an age in years (int or float).
  Map<String, Object> getCurrentDasha(num ageYears) {
    final cyclePosition = _pyNumMod(ageYears, TOTAL_CYCLE_YEARS);
    final completedCycles = _pyIntOfDiv(ageYears, TOTAL_CYCLE_YEARS);

    var dashaIndex = _pyIntOfDiv(cyclePosition, DASHA_LENGTH_YEARS);
    dashaIndex = dashaIndex < 7 ? dashaIndex : 7;

    final currentSignIdx = pyListIndex(dashaSequence, dashaIndex);
    final yearsInCurrentDasha = _pyNumMod(cyclePosition, DASHA_LENGTH_YEARS);
    final remainingYears = _pyNumSub(DASHA_LENGTH_YEARS, yearsInCurrentDasha);

    final houseFromLagna = pyIntMod(currentSignIdx - lagnaIdx + 12, 12) + 1;

    return {
      'age': ageYears,
      'completed_cycles': completedCycles,
      'current_dasha_index': dashaIndex,
      'current_sign_idx': currentSignIdx,
      'current_sign_name': ZODIAC_SIGNS[currentSignIdx],
      'house_from_lagna': houseFromLagna,
      'years_in_dasha': yearsInCurrentDasha,
      'remaining_years': remainingYears,
      'interpretation': _interpretShoolaHouse(houseFromLagna),
      'transformation_focus': _getTransformationFocus(houseFromLagna),
    };
  }

  String _interpretShoolaHouse(int house) {
    const interpretations = {
      1: '1st House Shoola - Physical transformation, identity crisis, rebirth of self. Health requires attention.',
      2: '2nd House Shoola - Family transformations, wealth fluctuations, speech-related challenges.',
      3: '3rd House Shoola - Sibling matters, courage tests, communication breakthroughs.',
      4: "4th House Shoola - Home/property changes, mother's health, emotional foundation shifts.",
      5: '5th House Shoola - Children matters, creative transformation, past life merit activation.',
      6: '6th House Shoola - Health challenges, enemy defeat, service-oriented transformation.',
      7: '7th House Shoola - Partnership transformations, marriage tests, business relationship changes.',
      8: '8th House Shoola - Major transformation, longevity matters, occult interests, inheritance.',
      9: '9th House Shoola - Dharma shifts, guru relationships, fortune changes, spiritual awakening.',
      10: '10th House Shoola - Career transformation, public status changes, father matters.',
      11: '11th House Shoola - Gains after struggles, friend circle changes, aspiration fulfillment.',
      12: '12th House Shoola - Losses leading to growth, spiritual liberation, foreign connections.',
    };
    return interpretations[house] ?? 'General transformation period';
  }

  String _getTransformationFocus(int house) {
    const focusAreas = {
      1: 'Self-identity and physical body',
      2: 'Resources and family foundation',
      3: 'Communication and courage',
      4: 'Emotional security and home',
      5: 'Creativity and progeny',
      6: 'Health and daily routine',
      7: 'Relationships and partnerships',
      8: 'Deep transformation and shared resources',
      9: 'Philosophy and higher learning',
      10: 'Career and public standing',
      11: 'Social networks and aspirations',
      12: 'Spiritual liberation and letting go',
    };
    return focusAreas[house] ?? 'General life transformation';
  }

  /// Longevity indicators from the Shoola starting point.
  Map<String, Object> getLongevityIndicators() {
    final marakaPositions = [
      pyIntMod(startingHouse + 1, 12), // 2nd from start
      pyIntMod(startingHouse + 7, 12), // 8th from start
    ];
    final longevityPositions = [
      pyIntMod(startingHouse + 2, 12), // 3rd from start (Ayur bhava)
      pyIntMod(startingHouse + 7, 12), // 8th from start (Ayur bhava)
    ];
    return {
      'starting_sign_idx': startingHouse,
      'starting_sign_name': ZODIAC_SIGNS[startingHouse],
      'maraka_signs': [for (final i in marakaPositions) ZODIAC_SIGNS[i]],
      'longevity_signs': [for (final i in longevityPositions) ZODIAC_SIGNS[i]],
      'note':
          'Full longevity calculation requires additional factors including Rudra determination, planetary aspects, and dasha-lord strength.',
    };
  }
}

// ==============================================================================
// DOUBLE TRANSIT THEORY (Jupiter-Saturn Conjunction)
// ==============================================================================

/// Double transit (K.N. Rao): Jupiter and Saturn in or aspecting the same
/// sign activate that life area.
class DoubleTransitAnalyzer {
  DoubleTransitAnalyzer(int jupiterSignIdx, int saturnSignIdx)
      : jupiterSign = pyIntMod(jupiterSignIdx, 12),
        saturnSign = pyIntMod(saturnSignIdx, 12) {
    isConjunction = jupiterSign == saturnSign;
    _calculateAspects();
  }

  /// Jupiter's special aspects (5th, 7th, 9th) as house offsets.
  static const List<int> JUPITER_ASPECTS = [4, 6, 8];

  /// Saturn's special aspects (3rd, 7th, 10th) as house offsets.
  static const List<int> SATURN_ASPECTS = [2, 6, 9];

  final int jupiterSign;
  final int saturnSign;
  late bool isConjunction;
  late List<int> jupiterAspectedHouses;
  late List<int> saturnAspectedHouses;
  late List<int> commonAspectedHouses;

  void _calculateAspects() {
    jupiterAspectedHouses = [
      for (final offset in JUPITER_ASPECTS) pyIntMod(jupiterSign + offset, 12),
      jupiterSign, // 1st house (self)
    ];
    saturnAspectedHouses = [
      for (final offset in SATURN_ASPECTS) pyIntMod(saturnSign + offset, 12),
      saturnSign, // 1st house (self)
    ];

    // list(set(jupiter) & set(saturn)): CPython iterates the second set
    // (or the smaller one) in its slot order and adds the members found in
    // the other to a new set.
    var so = _cpythonSmallIntSetOrder(jupiterAspectedHouses);
    var other = _cpythonSmallIntSetOrder(saturnAspectedHouses);
    if (other.length > so.length) {
      final t = so;
      so = other;
      other = t;
    }
    commonAspectedHouses = _cpythonSmallIntSetOrder([
      for (final k in other)
        if (so.contains(k)) k,
    ]);
  }

  /// Double transit effects from the Lagna.
  Map<String, Object> analyzeDoubleTransit(int lagnaIdx) {
    final jupiterHouse = pyIntMod(jupiterSign - lagnaIdx + 12, 12) + 1;
    final saturnHouse = pyIntMod(saturnSign - lagnaIdx + 12, 12) + 1;

    List<int> fromLagna(List<int> hs) =>
        [for (final h in hs) pyIntMod(h - lagnaIdx + 12, 12) + 1];

    String mainEffect;
    if (isConjunction) {
      mainEffect =
          'JUPITER-SATURN CONJUNCTION in ${ZODIAC_SIGNS[jupiterSign]} - Extremely powerful karmic activation. Major life restructuring in ${jupiterHouse}th house matters.';
    } else if (commonAspectedHouses.isNotEmpty) {
      mainEffect = 'Jupiter and Saturn aspecting common houses: ${_pyStrList([
            for (final h in commonAspectedHouses) ZODIAC_SIGNS[h]
          ])}. These life areas activated for karmic resolution.';
    } else {
      mainEffect =
          'Jupiter and Saturn operating independently. Jupiter brings opportunities while Saturn demands discipline.';
    }

    return {
      'jupiter_position': {
        'sign': ZODIAC_SIGNS[jupiterSign],
        'house_from_lagna': jupiterHouse,
        'aspects': fromLagna(jupiterAspectedHouses),
      },
      'saturn_position': {
        'sign': ZODIAC_SIGNS[saturnSign],
        'house_from_lagna': saturnHouse,
        'aspects': fromLagna(saturnAspectedHouses),
      },
      'is_conjunction': isConjunction,
      'common_aspected_houses': fromLagna(commonAspectedHouses),
      'main_effect': mainEffect,
      'recommendation': _getRecommendation(jupiterHouse, saturnHouse),
    };
  }

  String _getRecommendation(int jupiterHouse, int saturnHouse) {
    if (isConjunction) {
      return 'Major karmic period. Patience and discipline essential. Long-term planning favored over quick gains. Spiritual practices highly beneficial.';
    } else if (commonAspectedHouses.isNotEmpty) {
      return 'Focus on ${jupiterHouse}th and ${saturnHouse}th house matters. Balanced approach between expansion (Jupiter) and consolidation (Saturn) required.';
    } else {
      return 'Jupiter and Saturn in different areas. Manage competing demands. Jupiter brings opportunities; Saturn requires sustained effort.';
    }
  }

  /// Double transit combined with the current dasha lord's sign.
  Map<String, Object> analyzeWithDasha(String dashaLord, int dashaLordSign) {
    final dashaLordPos = pyIntMod(dashaLordSign, 12);

    final withJupiter = dashaLordPos == jupiterSign;
    final withSaturn = dashaLordPos == saturnSign;
    final aspectedByJupiter = jupiterAspectedHouses.contains(dashaLordPos);
    final aspectedBySaturn = saturnAspectedHouses.contains(dashaLordPos);

    String effect;
    if (withJupiter && withSaturn) {
      effect =
          'EXTREMELY POWERFUL: Dasha lord under both Jupiter and Saturn influence. This period will define major life direction.';
    } else if (withJupiter) {
      effect =
          "Dasha lord with Jupiter: Auspicious period, opportunities related to dasha lord's significations.";
    } else if (withSaturn) {
      effect =
          'Dasha lord with Saturn: Period of hard work and delayed but lasting results.';
    } else if (aspectedByJupiter && aspectedBySaturn) {
      effect =
          'Dasha lord aspected by both: Balanced period with both opportunities and responsibilities.';
    } else {
      effect =
          "Dasha lord operating independently. Focus on dasha lord's natural significations.";
    }

    return {
      'dasha_lord': dashaLord,
      'dasha_lord_position': dashaLordPos,
      'dasha_transit_interaction': {
        'with_jupiter': withJupiter || aspectedByJupiter,
        'with_saturn': withSaturn || aspectedBySaturn,
      },
      'interpretation': effect,
    };
  }
}
