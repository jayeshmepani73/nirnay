// Port of astrology/medical/svara.py: Shiva Svarodaya breath (Svara)
// engine: Nadi dominance, Tattva cycle, breath length, travel directions,
// activity compatibility and Svara Prashna.
import '../core/constants_data.dart'
    show
        deathSigns,
        genderPrediction,
        longevityRules,
        nadiActivityMatrix,
        nadiAuspiciousDirections,
        prashnaRules,
        tattvaActivityMatrix,
        tattvaBreathLength;
import '../core/py_compat.dart';

const List<Map<String, Object>> _tattvas = [
  {
    'name': 'Prithvi (Earth)',
    'dur': 20,
    'desc': 'Auspicious, Stable/Grounding (20 mins)',
  },
  {
    'name': 'Aap (Water)',
    'dur': 16,
    'desc': 'Auspicious, Growth/Nourishment (16 mins)',
  },
  {
    'name': 'Tejas (Fire)',
    'dur': 12,
    'desc': 'Mixed, Conflict/Action/Digestion (12 mins)',
  },
  {
    'name': 'Vayu (Air)',
    'dur': 8,
    'desc': 'Inauspicious, Movement/Instability (8 mins)',
  },
  {
    'name': 'Akasha (Ether)',
    'dur': 4,
    'desc': 'Inauspicious, Spiritual/Void (4 mins)',
  },
];

/// Svara state at [currentDt] for a day starting at [sunriseDt].
Map<String, Object?> calculateSvaraShastra(
  PyDateTime sunriseDt,
  PyDateTime currentDt,
  int tithiNum,
  String paksha, {
  String? queryDirection,
}) {
  final diffSeconds = pyTotalSeconds(currentDt.differenceMicros(sunriseDt));
  if (diffSeconds < 0) {
    return {'error': 'Time is before sunrise'};
  }

  var startNadi = paksha == 'Shukla' ? 'Left (Ida)' : 'Right (Pingala)';
  final tithiBlock = pyIntMod(tithiNum - 1, 15) + 1;
  if (const [4, 5, 6, 10, 11, 12].contains(tithiBlock)) {
    startNadi = paksha == 'Shukla' ? 'Right (Pingala)' : 'Left (Ida)';
  }

  final minutesSinceSunrise = diffSeconds / 60.0;
  final currentHourIdx = pyInt(pyFloorDiv(minutesSinceSunrise, 60));
  final isAlternate = pyIntMod(currentHourIdx, 2) != 0;
  final String currentNadi;
  if (isAlternate) {
    currentNadi = startNadi == 'Left (Ida)' ? 'Right (Pingala)' : 'Left (Ida)';
  } else {
    currentNadi = startNadi;
  }

  final minInHour = pyMod(minutesSinceSunrise, 60);
  final isSushumna = minInHour >= 58;
  final displayNadi = isSushumna ? 'Sushumna (Both)' : currentNadi;

  var elapsed = 0;
  var selected = _tattvas.last;
  for (final t in _tattvas) {
    if (minInHour < elapsed + (t['dur']! as int)) {
      selected = t;
      break;
    }
    elapsed += t['dur']! as int;
  }
  final tattvaName = selected['name']! as String;
  final minutesInTattva = minInHour - elapsed;

  final breath = tattvaBreathLength[tattvaName] ?? const <String, Object>{};
  final direction = nadiAuspiciousDirections[currentNadi] ??
      <String, Object>{
        'auspicious': <Object?>[],
        'inauspicious': <Object?>[],
        'travel_note': 'Sushumna active — avoid all travel.',
      };
  final tattvaActs =
      tattvaActivityMatrix[tattvaName] ?? const <String, Object>{};
  final nadiActs = nadiActivityMatrix[displayNadi] ??
      nadiActivityMatrix['Sushumna (Both)'] ??
      const <String, Object>{};

  final directionMatch =
      prashnaRules['question_direction_match']! as Map<String, List<String>>;
  Map<String, Object?> prashna;
  if (isSushumna) {
    prashna = {
      'answer': 'VOID',
      'explanation': prashnaRules['question_during_sushumna'],
    };
  } else if (queryDirection != null && queryDirection.isNotEmpty) {
    final matching = directionMatch[currentNadi] ?? const <String>[];
    if (matching.contains(queryDirection)) {
      prashna = {
        'query_direction': queryDirection,
        'active_nadi': currentNadi,
        'answer': 'YES — Siddhi (Success)',
        'explanation': prashnaRules['question_from_active_side'],
      };
    } else {
      prashna = {
        'query_direction': queryDirection,
        'active_nadi': currentNadi,
        'answer': 'NO — Failure predicted',
        'explanation': prashnaRules['question_from_inactive_side'],
      };
    }
  } else {
    final matching = directionMatch[currentNadi] ?? const <String>[];
    prashna = {
      'answer': 'Ask from direction ${matching.join('/')} for YES; '
          'other directions = NO',
      'active_nadi': currentNadi,
    };
  }

  final tattvaAuspicious =
      const ['Prithvi (Earth)', 'Aap (Water)'].contains(tattvaName);
  final fireAirInIda =
      const ['Tejas (Fire)', 'Vayu (Air)'].contains(tattvaName) &&
          currentNadi.contains('Left');
  final overall = (tattvaAuspicious || fireAirInIda) && !isSushumna;

  return {
    'source': 'Shiva Svarodaya (395 Verses) — Lord Shiva to Parvati',
    'timing': {
      'minutes_since_sunrise': minutesSinceSunrise,
      'current_hour_block': currentHourIdx + 1,
      'minutes_in_current_tattva': minutesInTattva,
    },
    'system_1_nadi_dominance': {
      'initial_at_sunrise': startNadi,
      'current_dominance': displayNadi,
      'nadi_type': isSushumna
          ? 'Transition/Void'
          : (currentNadi.contains('Left') ? 'Lunar/Chandra' : 'Solar/Surya'),
    },
    'system_2_tattva_cycle': {
      'active_tattva': tattvaName,
      'description': selected['desc'],
      'cycle_order':
          'Prithvi(20m) → Aap(16m) → Tejas(12m) → Vayu(8m) → Akasha(4m)',
    },
    'system_3_breath_length': {
      'tattva': tattvaName,
      'exhalation_length_fingers': breath['fingers'] ?? 'N/A',
      'exhalation_length_inches': breath['inches'] ?? 'N/A',
      'identification_quality': breath['quality'] ?? 'N/A',
    },
    'system_4_directional_prediction': {
      'auspicious_travel_directions': direction['auspicious'] ?? <Object?>[],
      'inauspicious_travel_directions':
          direction['inauspicious'] ?? <Object?>[],
      'travel_guidance': direction['travel_note'] ?? '',
    },
    'system_5_activity_compatibility': {
      'by_tattva': {
        'nature': tattvaActs['nature'] ?? '',
        'suitable_activities': tattvaActs['suitable_activities'] ?? <Object?>[],
        'unsuitable_for': tattvaActs['unsuitable_for'] ?? '',
        'general_outcome': tattvaActs['general_outcome'] ?? '',
        'special_rule': tattvaActs['special_rule'] ?? '',
      },
      'by_nadi': {
        'nature': nadiActs['nature'] ?? '',
        'suitable_activities': nadiActs['suitable_activities'] ?? <Object?>[],
        'unsuitable_for': nadiActs['unsuitable_for'] ?? '',
        'verse_ref': nadiActs['verse_ref'] ?? '',
      },
    },
    'system_6_prashna_svara': prashna,
    'overall_auspiciousness': {
      'is_auspicious': overall,
      'reason': isSushumna
          ? 'Sushumna active — avoid all worldly activities'
          : (overall
              ? '$tattvaName is auspicious in '
                  '${currentNadi.contains('Left') ? 'Ida' : 'Pingala'} Nadi'
              : '$tattvaName is inauspicious in '
                  '${currentNadi.contains('Right') ? 'Pingala' : 'Ida'} Nadi '
                  'for material work'),
    },
    'reference_constants': {
      'system_7_longevity_rules': longevityRules,
      'system_9_gender_prediction': genderPrediction,
      'system_10_death_signs': deathSigns,
    },
  };
}
