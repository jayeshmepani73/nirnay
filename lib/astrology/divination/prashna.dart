// Port of astrology/divination/prashna.py: Prashna (horary) analysis:
// Arudha and Chhatra rashis, directional significator, Mook Prashna,
// Prashna lagna strength and the overall verdict.
import '../core/constants_data.dart'
    show
        directionalSignificators,
        mookPrashnaRules,
        prashnaHouseMeanings,
        rashiNames,
        rashiNature;
import '../core/py_compat.dart';

/// Arudha rashi from a question number (remainder 0 is the 12th sign).
Map<String, Object?> calculateArudhaRashi(int questionNumber) {
  final remainder = pyIntMod(questionNumber, 12);
  final rashiIdx = remainder != 0 ? pyIntMod(remainder - 1, 12) : 11;
  final nature = pyMapGet(rashiNature, rashiIdx);
  final mobility = pyMapGet(nature, 'mobility');
  return {
    'question_number': questionNumber,
    'arudha_rashi_idx': rashiIdx,
    'arudha_rashi_name': pyListIndex(rashiNames, rashiIdx),
    'rashi_mobility': mobility,
    'rashi_element': pyMapGet(nature, 'element'),
    'rashi_gender': pyMapGet(nature, 'gender'),
    'interpretation': mobility.contains('Chara')
        ? 'Chara Rashi → question involves change/movement/travel'
        : (mobility.contains('Sthira')
            ? 'Sthira Rashi → question involves stability/fixed outcomes'
            : 'Dvisvabhava Rashi → dual outcome, mixed results'),
  };
}

/// Chhatra (umbrella) rashi: the 7th from the Prashna lagna.
Map<String, Object?> calculateChhatraRashi(int prashnaLagnaIdx) {
  final chhatraIdx = pyIntMod(prashnaLagnaIdx + 6, 12);
  return {
    'prashna_lagna_idx': prashnaLagnaIdx,
    'prashna_lagna_name': pyListIndex(rashiNames, prashnaLagnaIdx),
    'chhatra_rashi_idx': chhatraIdx,
    'chhatra_rashi_name': rashiNames[chhatraIdx],
    'meaning': 'The 7th house from Prashna Lagna acts as protective umbrella',
    'strength_note': 'If Chhatra lord is strong (exalted/own/friendly sign) '
        '→ protection assured',
  };
}

/// The six Prashna subsystems for a question moment.
Map<String, Object?> calculatePrashnaAnalysis(
  int ascSignIdx,
  int moonSignIdx, {
  int? questionNumber,
  String? questionDirection,
  String? activeNadi,
  List<String>? planetsInKendra,
  List<String>? planetsInTrikona,
  List<String>? maleficsInDusthana,
  int? lagnaLordSignIdx,
}) {
  final result = <String, Object?>{
    'source': 'Praśna Mārga (1649 CE) / Praśna Tantra / Krishneeya',
  };

  result['system_1_arudha_rashi'] = questionNumber != null
      ? calculateArudhaRashi(questionNumber)
      : {'note': 'No question number provided — use Mook Prashna (System 4)'};

  result['system_2_chhatra_rashi'] = calculateChhatraRashi(ascSignIdx);

  if (questionDirection != null && questionDirection.isNotEmpty) {
    final dirInfo =
        directionalSignificators[questionDirection] ?? const <String, String>{};
    result['system_3_directional_significator'] = {
      'direction': questionDirection,
      'significator_planet': dirInfo['planet'] ?? 'Unknown',
      'nature': dirInfo['nature'] ?? '',
      'element': dirInfo['element'] ?? '',
      'interpretation': 'Question relates to matters of '
          '${dirInfo['planet'] ?? 'unknown'} — ${dirInfo['nature'] ?? ''}',
    };
  } else {
    result['system_3_directional_significator'] = {
      'note': 'No direction provided — significator not computed',
    };
  }

  final nadi =
      (activeNadi != null && activeNadi.isNotEmpty) ? activeNadi : null;
  if (nadi != null) {
    final mook = mookPrashnaRules[nadi] ?? const <String, String>{};
    result['system_4_mook_prashna'] = {
      'active_nadi': nadi,
      'answer_tendency': mook['answer_tendency'] ?? 'Unknown',
      'querent_condition': mook['querent_condition'] ?? '',
      'success_probability': mook['success_probability'] ?? '',
    };
  } else {
    result['system_4_mook_prashna'] = {
      'note': 'No active Nadi provided — Mook Prashna not applicable',
    };
  }

  // `x or []`: an empty list is also replaced by a new empty list.
  List<String> orEmpty(List<String>? l) =>
      (l == null || l.isEmpty) ? <String>[] : l;
  final kendra = orEmpty(planetsInKendra);
  final trikona = orEmpty(planetsInTrikona);
  final dusthana = orEmpty(maleficsInDusthana);
  final lagnaStrong = kendra.isNotEmpty || trikona.isNotEmpty;
  final maleficsContained = dusthana.isNotEmpty;

  var dignity = 'Unknown';
  if (lagnaLordSignIdx != null) {
    final d = pyIntMod(lagnaLordSignIdx - ascSignIdx, 12);
    if (lagnaLordSignIdx == ascSignIdx) {
      dignity = 'Own Sign (Svakshetra) — Strong';
    } else if (const [3, 5, 8].contains(d)) {
      dignity = 'Trikona/Friendly — Moderate';
    } else if (const [6, 11].contains(d)) {
      dignity = 'Dusthana from Lagna — Weak';
    } else {
      dignity = 'Neutral position';
    }
  }

  result['system_5_prashna_lagna_strength'] = {
    'prashna_lagna': pyListIndex(rashiNames, ascSignIdx),
    'moon_sign': pyListIndex(rashiNames, moonSignIdx),
    'benefics_in_kendra': orEmpty(planetsInKendra),
    'benefics_in_trikona': orEmpty(planetsInTrikona),
    'malefics_in_dusthana': orEmpty(maleficsInDusthana),
    'lagna_lord_dignity': dignity,
    'is_lagna_strong': lagnaStrong,
    'are_malefics_contained': maleficsContained,
  };

  var score = 0;
  final reasons = <String>[];
  if (lagnaStrong) {
    score += 2;
    reasons.add('Benefics in Kendra/Trikona — supportive');
  } else {
    reasons.add('No benefics in Kendra/Trikona — weak support');
  }
  if (maleficsContained) {
    score += 1;
    reasons.add('Malefics contained in Dusthana — obstacles controlled');
  }
  if (nadi != null && nadi.contains('Ida')) {
    score += 1;
    reasons.add('Ida Nadi active — favorable for gentle queries');
  } else if (nadi != null && nadi.contains('Pingala')) {
    score += 1;
    reasons.add('Pingala active — favorable for assertive queries');
  }
  if (questionNumber != null && questionNumber != 0) {
    final arudha = calculateArudhaRashi(questionNumber);
    if ((arudha['interpretation']! as String).contains('Chara')) {
      score += 1;
      reasons.add('Chara Arudha — situation is dynamic, change possible');
    }
  }
  final moonFromLagna = pyIntMod(moonSignIdx - ascSignIdx, 12) + 1;
  if (const [1, 4, 7, 10].contains(moonFromLagna)) {
    score += 1;
    reasons.add(
        'Moon in ${moonFromLagna}th from Lagna (Kendra) — strong Prashna chart');
  }

  final String verdict;
  if (score >= 4) {
    verdict = 'STRONGLY FAVORABLE — desired outcome very likely';
  } else if (score >= 2) {
    verdict = 'MODERATELY FAVORABLE — outcome possible with effort';
  } else if (score >= 1) {
    verdict = 'WEAKLY FAVORABLE — significant obstacles expected';
  } else {
    verdict = 'UNFAVORABLE — desired outcome unlikely';
  }
  result['system_6_prashna_verdict'] = {
    'score': score,
    'max_score': 6,
    'verdict': verdict,
    'factors': reasons,
  };
  result['reference_house_meanings'] = prashnaHouseMeanings;
  return result;
}
