/// Port of `astrology/panchanga/muhurta_chintamani.py`.
///
/// MUHURTA CHINTAMANI & HEMADRI ENGINE
/// Implements Ashtakoota (36-point) marriage compatibility with Boolean
/// decision trees and Hemadri's Vrata/Dana remedial mapping using
/// IF-ELIF-ELSE conditional logic.
library;

import '../core/py_compat.dart';

String _b(bool v) => v ? 'True' : 'False';

/// Python `str()` of an int or float score.
String _n(num v) => pyStrOf(v);

/// The 8-Koota (Ashtakoota) Guna Milan system from Muhurta Chintamani by
/// Daivajna Rama (1600 CE).
///
/// Total maximum score: 36 points; threshold >= 18 points for acceptable
/// marriage compatibility. Nakshatra indices index the tables as Python
/// lists do (negative indices count from the end).
class AshtakootaEngine {
  static const List<int> nakshatraRashi = [
    0,
    0,
    0,
    1,
    1,
    1,
    2,
    2,
    3,
    3,
    3,
    4,
    4,
    4,
    5,
    5,
    6,
    6,
    7,
    7,
    7,
    8,
    8,
    9,
    9,
    9,
    10,
    10,
    11
  ];

  static const List<int> nakshatraToRashi = [
    0,
    0,
    1,
    1,
    1,
    2,
    2,
    3,
    3,
    4,
    4,
    5,
    5,
    5,
    6,
    6,
    7,
    7,
    8,
    8,
    9,
    9,
    9,
    10,
    10,
    10,
    11
  ];

  static const List<int> rashiVarna = [2, 1, 0, 3, 2, 1, 0, 3, 2, 1, 0, 3];

  static const List<int> rashiVashya = [3, 0, 1, 2, 3, 1, 1, 4, 0, 2, 1, 2];

  static const List<int> nakshatraYoni = [
    0,
    1,
    2,
    3,
    3,
    4,
    5,
    2,
    5,
    6,
    6,
    7,
    8,
    9,
    8,
    9,
    10,
    10,
    4,
    11,
    12,
    11,
    13,
    0,
    13,
    7,
    1
  ];

  static const List<int> nakshatraGana = [
    0,
    1,
    2,
    0,
    0,
    1,
    0,
    0,
    2,
    2,
    1,
    0,
    0,
    2,
    0,
    2,
    0,
    2,
    2,
    1,
    0,
    0,
    2,
    2,
    1,
    1,
    0
  ];

  static const List<int> nakshatraNadi = [
    0,
    1,
    2,
    2,
    1,
    0,
    0,
    1,
    2,
    0,
    1,
    2,
    2,
    1,
    0,
    0,
    1,
    2,
    0,
    1,
    2,
    2,
    1,
    0,
    0,
    1,
    2
  ];

  static const List<int> rashiLord = [0, 1, 2, 3, 4, 2, 1, 0, 5, 6, 6, 5];

  static const Set<(int, int)> yoniEnemyPairs = {
    (0, 8),
    (1, 13),
    (2, 11),
    (3, 12),
    (4, 10),
    (5, 6),
    (7, 9)
  };

  static const Map<(int, int), int> grahaMaitri = {
    (0, 0): 2,
    (0, 1): 0,
    (0, 2): 0,
    (0, 3): 2,
    (0, 4): 2,
    (0, 5): 2,
    (0, 6): 1,
    (1, 0): 1,
    (1, 1): 2,
    (1, 2): 2,
    (1, 3): 1,
    (1, 4): 0,
    (1, 5): 1,
    (1, 6): 2,
    (2, 0): 1,
    (2, 1): 2,
    (2, 2): 2,
    (2, 3): 0,
    (2, 4): 2,
    (2, 5): 1,
    (2, 6): 1,
    (3, 0): 1,
    (3, 1): 1,
    (3, 2): 0,
    (3, 3): 2,
    (3, 4): 2,
    (3, 5): 2,
    (3, 6): 1,
    (4, 0): 2,
    (4, 1): 0,
    (4, 2): 1,
    (4, 3): 2,
    (4, 4): 2,
    (4, 5): 2,
    (4, 6): 0,
    (5, 0): 2,
    (5, 1): 1,
    (5, 2): 1,
    (5, 3): 2,
    (5, 4): 2,
    (5, 5): 2,
    (5, 6): 1,
    (6, 0): 1,
    (6, 1): 2,
    (6, 2): 2,
    (6, 3): 0,
    (6, 4): 0,
    (6, 5): 1,
    (6, 6): 2
  };

  /// Bhakoot (Rashi position) dosha offsets: 2/12, 5/9, 6/8 relationships.
  static const Set<int> bhakootDoshaOffsets = {2, 5, 6, 8, 11};

  /// Returns rashi index (0-11) for a given nakshatra index (0-26).
  int getRashi(int nakshatraIdx) {
    if (0 <= nakshatraIdx && nakshatraIdx <= 26) {
      return nakshatraToRashi[nakshatraIdx];
    }
    return 0;
  }

  /// Varna Koota (1 point max).
  Map<String, Object> calculateVarna(int nakBride, int nakGroom) {
    final vBride = rashiVarna[getRashi(nakBride)];
    final vGroom = rashiVarna[getRashi(nakGroom)];
    final score = vGroom >= vBride ? 1 : 0;
    return {
      'koota': 'Varna',
      'max_points': 1,
      'score': score,
      'bride_varna': vBride,
      'groom_varna': vGroom,
      'logic': 'IF groom_varna($vGroom) >= bride_varna($vBride) THEN 1 ELSE 0',
    };
  }

  /// Vashya Koota (2 points max).
  Map<String, Object> calculateVashya(int nakBride, int nakGroom) {
    final vBride = rashiVashya[getRashi(nakBride)];
    final vGroom = rashiVashya[getRashi(nakGroom)];
    int score;
    if (vBride == vGroom) {
      score = 2;
    } else if ((vBride == 1 && [0, 2].contains(vGroom)) ||
        (vGroom == 1 && [0, 2].contains(vBride))) {
      score = 1;
    } else {
      score = 0;
    }
    return {
      'koota': 'Vashya',
      'max_points': 2,
      'score': score,
      'bride_vashya': vBride,
      'groom_vashya': vGroom,
    };
  }

  /// Tara Koota (3 points max):
  /// Tara = ((groom_nak - bride_nak) mod 27) mod 9.
  Map<String, Object> calculateTara(int nakBride, int nakGroom) {
    final diff = pyIntMod(nakGroom - nakBride, 27);
    final tara = pyIntMod(diff, 9);

    // 1=Sampat, 3=Kshema, 5=Sadhaka, 7=Mitra are auspicious
    const auspiciousTaras = {1, 3, 5, 7};

    num score;
    if (auspiciousTaras.contains(tara)) {
      score = 3;
    } else if ({0, 8}.contains(tara)) {
      // Janma and Ati-Mitra: partially auspicious
      score = 1.5;
    } else {
      score = 0;
    }

    const taraNames = [
      'Janma',
      'Sampat',
      'Vipat',
      'Kshema',
      'Pratyari',
      'Sadhaka',
      'Vadha',
      'Mitra',
      'Ati-Mitra',
    ];

    return {
      'koota': 'Tara',
      'max_points': 3,
      'score': score,
      'tara_index': tara,
      'tara_name': taraNames[tara],
      'logic': '((groom_nak($nakGroom) - bride_nak($nakBride)) mod 27) mod 9 '
          '= $tara',
    };
  }

  /// Yoni Koota (4 points max).
  Map<String, Object> calculateYoni(int nakBride, int nakGroom) {
    final yBride = pyListIndex(nakshatraYoni, nakBride);
    final yGroom = pyListIndex(nakshatraYoni, nakGroom);
    int score;
    if (yBride == yGroom) {
      score = 4;
    } else {
      final pair = (
        yBride < yGroom ? yBride : yGroom,
        yBride > yGroom ? yBride : yGroom,
      );
      score = yoniEnemyPairs.contains(pair) ? 0 : 2; // else Neutral
    }
    return {
      'koota': 'Yoni',
      'max_points': 4,
      'score': score,
      'bride_yoni': yBride,
      'groom_yoni': yGroom,
    };
  }

  /// Graha Maitri Koota (5 points max): friendship between the Rashi lords.
  Map<String, Object> calculateGrahaMaitri(int nakBride, int nakGroom) {
    final lordBride = rashiLord[getRashi(nakBride)];
    final lordGroom = rashiLord[getRashi(nakGroom)];
    num score;
    if (lordBride == lordGroom) {
      score = 5;
    } else {
      final f1 = grahaMaitri[(lordBride, lordGroom)] ?? 1;
      final f2 = grahaMaitri[(lordGroom, lordBride)] ?? 1;
      if (f1 == 2 && f2 == 2) {
        score = 5;
      } else if ((f1 == 2 && f2 == 1) || (f1 == 1 && f2 == 2)) {
        score = 4;
      } else if (f1 == 1 && f2 == 1) {
        score = 3;
      } else if ((f1 == 2 && f2 == 0) || (f1 == 0 && f2 == 2)) {
        score = 1;
      } else if ((f1 == 0 && f2 == 1) || (f1 == 1 && f2 == 0)) {
        score = 0.5;
      } else {
        score = 0;
      }
    }
    return {
      'koota': 'Graha_Maitri',
      'max_points': 5,
      'score': score,
      'bride_lord': lordBride,
      'groom_lord': lordGroom,
    };
  }

  /// Gana Koota (6 points max).
  Map<String, Object> calculateGana(int nakBride, int nakGroom) {
    final gBride = pyListIndex(nakshatraGana, nakBride);
    final gGroom = pyListIndex(nakshatraGana, nakGroom);
    const ganaNames = ['Deva', 'Manushya', 'Rakshasa'];
    final pair = {gBride, gGroom};
    int score;
    if (gBride == gGroom) {
      score = 6;
    } else if (pair.length == 2 && pair.containsAll([0, 1])) {
      score = 5;
    } else if (pair.length == 2 && pair.containsAll([1, 2])) {
      score = 1;
    } else {
      // Deva-Rakshasa
      score = 0;
    }
    return {
      'koota': 'Gana',
      'max_points': 6,
      'score': score,
      'bride_gana': ganaNames[gBride],
      'groom_gana': ganaNames[gGroom],
    };
  }

  /// Bhakoot Koota (7 points max).
  Map<String, Object> calculateBhakoot(int nakBride, int nakGroom) {
    final rBride = getRashi(nakBride);
    final rGroom = getRashi(nakGroom);
    final diff = pyIntMod(rGroom - rBride, 12);
    final hasDosha = bhakootDoshaOffsets.contains(diff);
    final score = hasDosha ? 0 : 7;
    return {
      'koota': 'Bhakoot',
      'max_points': 7,
      'score': score,
      'rashi_difference': diff,
      'bhakoot_dosha': hasDosha,
      'logic':
          'diff = ($rGroom - $rBride) mod 12 = $diff, dosha = ${_b(hasDosha)}',
    };
  }

  /// Nadi Koota (8 points max) — most critical.
  Map<String, Object> calculateNadi(int nakBride, int nakGroom) {
    final nBride = pyListIndex(nakshatraNadi, nakBride);
    final nGroom = pyListIndex(nakshatraNadi, nakGroom);
    const nadiNames = ['Aadi (Vata)', 'Madhya (Pitta)', 'Antya (Kapha)'];
    final hasDosha = nBride == nGroom;
    final score = hasDosha ? 0 : 8;
    return {
      'koota': 'Nadi',
      'max_points': 8,
      'score': score,
      'bride_nadi': nadiNames[nBride],
      'groom_nadi': nadiNames[nGroom],
      'nadi_dosha': hasDosha,
      'logic': 'IF bride_nadi($nBride) != groom_nadi($nGroom) THEN 8 ELSE 0',
    };
  }

  /// Complete 36-point Ashtakoota Guna Milan with the master decision tree.
  Map<String, Object> calculateAshtakoota(int nakBride, int nakGroom) {
    final varna = calculateVarna(nakBride, nakGroom);
    final vashya = calculateVashya(nakBride, nakGroom);
    final tara = calculateTara(nakBride, nakGroom);
    final yoni = calculateYoni(nakBride, nakGroom);
    final grahaMaitri = calculateGrahaMaitri(nakBride, nakGroom);
    final gana = calculateGana(nakBride, nakGroom);
    final bhakoot = calculateBhakoot(nakBride, nakGroom);
    final nadi = calculateNadi(nakBride, nakGroom);

    // Left-to-right as Python adds; int stays int until a float joins.
    var total = varna['score']! as num;
    for (final k in [vashya, tara, yoni, grahaMaitri, gana, bhakoot, nadi]) {
      total = total + (k['score']! as num);
    }

    final nadiDosha = nadi['nadi_dosha']! as bool;
    final bhakootDosha = bhakoot['bhakoot_dosha']! as bool;

    final logicTrace = <String>[
      'Total Score = ${_n(total)}/36',
      'Nadi Dosha = ${_b(nadiDosha)}',
      'Bhakoot Dosha = ${_b(bhakootDosha)}',
    ];

    String verdict;
    if (total >= 18 && !nadiDosha && !bhakootDosha) {
      verdict = 'EXCELLENT_MATCH';
      logicTrace.add(
        'IF score >= 18 AND NOT nadi_dosha AND NOT bhakoot_dosha -> EXCELLENT',
      );
    } else if (total >= 18 && nadiDosha) {
      verdict = 'RISKY_MATCH';
      logicTrace
          .add('IF score >= 18 AND nadi_dosha -> RISKY (remedies needed)');
    } else if (total >= 18 && bhakootDosha) {
      verdict = 'ACCEPTABLE_WITH_DOSHA';
      logicTrace.add(
        'IF score >= 18 AND bhakoot_dosha -> ACCEPTABLE but watch finances',
      );
    } else if (total >= 12) {
      verdict = 'BELOW_AVERAGE';
      logicTrace.add('IF score >= 12 AND < 18 -> BELOW_AVERAGE');
    } else {
      verdict = 'INCOMPATIBLE';
      logicTrace.add('IF score < 12 -> INCOMPATIBLE');
    }

    return {
      'bride_nakshatra_index': nakBride,
      'groom_nakshatra_index': nakGroom,
      'kootas': {
        'varna': varna,
        'vashya': vashya,
        'tara': tara,
        'yoni': yoni,
        'graha_maitri': grahaMaitri,
        'gana': gana,
        'bhakoot': bhakoot,
        'nadi': nadi,
      },
      'total_score': total,
      'max_score': 36,
      'percentage': (total / 36.0) * 100.0,
      'verdict': verdict,
      'nadi_dosha': nadiDosha,
      'bhakoot_dosha': bhakootDosha,
      'logic_trace': logicTrace,
    };
  }
}

/// Remedial mapping from Hemadri's Chaturvarga Chintamani (13th Century):
/// planetary afflictions to Danas (Donations) and Vratas (Observances).
class HemadriRemedialEngine {
  /// Shadbala thresholds (in Shashtiamsha/Rupas).
  static const Map<String, double> shadbalaThresholds = {
    'Sun': 390,
    'Moon': 360,
    'Mars': 300,
    'Mercury': 420,
    'Jupiter': 390,
    'Venus': 330,
    'Saturn': 300,
  };

  /// Dusthana houses (6th, 8th, 12th) — malefic placements.
  static const Set<int> dusthanaHouses = {6, 8, 12};

  /// Python `str(DUSTHANA_HOUSES)`: CPython iterates this small-int set in
  /// hash-slot order.
  static const String _dusthanaHousesRepr = '{8, 12, 6}';

  /// Classical Hemadri Dana (Donation) prescriptions per planet.
  static const Map<String, Map<String, Object>> danaPrescriptions = {
    'Sun': {
      'primary_dana': 'Wheat (Godhuma)',
      'metal': 'Gold (Suvarna)',
      'cloth': 'Red/Copper cloth',
      'animal': 'Red/Brown cow',
      'gem': 'Ruby (Manikya)',
      'food': 'Ghee and Jaggery',
      'deity': 'Lord Surya',
      'day': 'Sunday',
      'mantra_count': 7000
    },
    'Moon': {
      'primary_dana': 'Rice (Chawal)',
      'metal': 'Silver (Rajata)',
      'cloth': 'White cloth',
      'animal': 'White cow',
      'gem': 'Pearl (Moti)',
      'food': 'Milk and Rice Kheer',
      'deity': 'Lord Shiva / Parvati',
      'day': 'Monday',
      'mantra_count': 11000
    },
    'Mars': {
      'primary_dana': 'Red Lentils (Masoor Dal)',
      'metal': 'Copper (Tamra)',
      'cloth': 'Red cloth',
      'animal': 'Red bull',
      'gem': 'Red Coral (Moonga)',
      'food': 'Jaggery sweets',
      'deity': 'Lord Hanuman / Kartikeya',
      'day': 'Tuesday',
      'mantra_count': 10000
    },
    'Mercury': {
      'primary_dana': 'Moong Dal (Green Gram)',
      'metal': 'Bronze (Kansya)',
      'cloth': 'Green cloth',
      'animal': 'Green parrot (symbolic)',
      'gem': 'Emerald (Panna)',
      'food': 'Green vegetables',
      'deity': 'Lord Vishnu',
      'day': 'Wednesday',
      'mantra_count': 9000
    },
    'Jupiter': {
      'primary_dana': 'Turmeric (Haldi) and Chana Dal',
      'metal': 'Gold (Suvarna)',
      'cloth': 'Yellow cloth',
      'animal': 'Yellow/Tawny cow',
      'gem': 'Yellow Sapphire (Pukhraj)',
      'food': 'Banana and Yellow sweets',
      'deity': 'Lord Brihaspati / Dakshinamurti',
      'day': 'Thursday',
      'mantra_count': 19000
    },
    'Venus': {
      'primary_dana': 'White Rice and Ghee',
      'metal': 'Silver (Rajata)',
      'cloth': 'White/Cream silk',
      'animal': 'White horse (symbolic)',
      'gem': 'Diamond (Heera)',
      'food': 'Sweet curd and Sugar',
      'deity': 'Goddess Lakshmi / Mahalakshmi',
      'day': 'Friday',
      'mantra_count': 16000
    },
    'Saturn': {
      'primary_dana': 'Black Urad Dal / Sesame (Til)',
      'metal': 'Iron (Loha)',
      'cloth': 'Black/Dark blue cloth',
      'animal': 'Black cow with iron horns',
      'gem': 'Blue Sapphire (Neelam)',
      'food': 'Sesame oil and Black sesame',
      'deity': 'Lord Shani / Bhairava',
      'day': 'Saturday',
      'mantra_count': 23000
    },
  };

  /// Hemadri Vrata (Observance) prescriptions mapped to Tithis.
  static const Map<int, Map<String, String>> tithiVratas = {
    1: {
      'vrata': 'Prathama Vrata',
      'deity': 'Agni',
      'benefit': 'Fire element harmony'
    },
    3: {
      'vrata': 'Tritiya Vrata (Akshaya)',
      'deity': 'Parvati-Gauri',
      'benefit': 'Eternal merit'
    },
    4: {
      'vrata': 'Chaturthi Vrata (Vinayaka)',
      'deity': 'Lord Ganesha',
      'benefit': 'Obstacle removal'
    },
    6: {
      'vrata': 'Shashthi Vrata (Skanda)',
      'deity': 'Lord Kartikeya',
      'benefit': 'Progeny and health'
    },
    8: {
      'vrata': 'Ashtami Vrata (Durga)',
      'deity': 'Goddess Durga',
      'benefit': 'Protection'
    },
    9: {
      'vrata': 'Navami Vrata (Rama)',
      'deity': 'Lord Rama',
      'benefit': 'Dharma and righteousness'
    },
    11: {
      'vrata': 'Ekadashi Vrata (Vishnu)',
      'deity': 'Lord Vishnu',
      'benefit': 'Moksha and purity'
    },
    13: {
      'vrata': 'Trayodashi Vrata (Pradosha)',
      'deity': 'Lord Shiva',
      'benefit': 'Sin removal'
    },
    14: {
      'vrata': 'Chaturdashi Vrata (Shivaratri)',
      'deity': 'Lord Shiva',
      'benefit': 'Liberation'
    },
    15: {
      'vrata': 'Purnima/Amavasya Vrata',
      'deity': 'Various',
      'benefit': 'Ancestor worship'
    },
  };

  /// Hemadri Remedial Mapping using strict IF-ELIF-ELSE conditional logic.
  ///
  /// [shadbalaValue] and [housePlacement] are Python numbers (int or float).
  Map<String, Object> prescribeRemedy(
    String planet,
    num shadbalaValue,
    num housePlacement,
  ) {
    final threshold = shadbalaThresholds[planet];
    if (threshold == null) {
      return {'error': 'Unknown planet: $planet'};
    }
    final isWeak = shadbalaValue < threshold;
    // `in` on a set of ints: a float equal to the int matches.
    final isDusthana = dusthanaHouses.any((h) => h == housePlacement);
    final dana = danaPrescriptions[planet]!;

    final shadbalaLine = 'Shadbala(${_n(shadbalaValue)}) < '
        'Threshold(${_n(threshold)}) = ${_b(isWeak)}';
    final houseLine = 'House(${_n(housePlacement)}) in '
        'Dusthana$_dusthanaHousesRepr = ${_b(isDusthana)}';
    final logicTrace = <String>[shadbalaLine, houseLine];

    String severity;
    String recommendation;
    if (isWeak && isDusthana) {
      severity = 'SEVERE';
      recommendation = 'Full Dana + Mantra Japa + Gemstone';
      logicTrace
          .add('DECISION: Weak AND Dusthana -> SEVERE -> Full remedy suite');
    } else if (isWeak && !isDusthana) {
      severity = 'MODERATE';
      recommendation = 'Dana + Mantra Japa (Gemstone optional)';
      logicTrace
          .add('DECISION: Weak but NOT Dusthana -> MODERATE -> Dana + Mantra');
    } else if (!isWeak && isDusthana) {
      severity = 'MILD';
      recommendation = 'Preventive Dana on prescribed day';
      logicTrace
          .add('DECISION: Strong but Dusthana -> MILD -> Preventive Dana');
    } else {
      severity = 'NONE';
      recommendation = 'No remedy needed. Planet is strong and well-placed.';
      logicTrace.add('DECISION: Strong AND good house -> No remedy needed');
    }

    return {
      'planet': planet,
      'shadbala_value': shadbalaValue,
      'shadbala_threshold': threshold,
      'house_placement': housePlacement,
      'severity': severity,
      'recommendation': recommendation,
      'prescribed_dana': dana,
      'logic_trace': logicTrace,
    };
  }

  /// Maps a Tithi to the appropriate Vrata from Hemadri's Vrata Khanda.
  Map<String, Object> prescribeVrata(num tithiNumber) {
    Map<String, String>? vrata;
    for (final e in tithiVratas.entries) {
      if (e.key == tithiNumber) {
        vrata = e.value;
        break;
      }
    }
    if (vrata != null) {
      return {
        'tithi': tithiNumber,
        'has_specific_vrata': true,
        'vrata_name': vrata['vrata']!,
        'presiding_deity': vrata['deity']!,
        'spiritual_benefit': vrata['benefit']!,
      };
    }
    return {
      'tithi': tithiNumber,
      'has_specific_vrata': false,
      'vrata_name': 'General Ishta-Devata Puja',
      'presiding_deity': 'Personal deity',
      'spiritual_benefit': 'General merit',
    };
  }

  /// Comprehensive Hemadri remedial report for all afflicted planets.
  ///
  /// [planetData]: maps with keys "planet", "shadbala", "house".
  Map<String, Object> generateFullRemedialReport(
    List<Map<String, Object>> planetData, {
    num currentTithi = 1,
  }) {
    final remedies = [
      for (final pd in planetData)
        prescribeRemedy(
          pyMapGet(pd, 'planet') as String,
          pyMapGet(pd, 'shadbala') as num,
          pyMapGet(pd, 'house') as num,
        ),
    ];
    final vrata = prescribeVrata(currentTithi);
    return {
      'planetary_remedies': remedies,
      'tithi_vrata': vrata,
      'source_text':
          'Hemadri Chaturvarga Chintamani (Vrata Khanda & Dana Khanda)',
    };
  }
}
