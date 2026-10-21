/// Port of `astrology/panchanga/muhurta/__init__.py`: the legacy wrappers
/// and re-exports of the muhurta calculators.
library;

import '../../core/constants_data.dart' show chandrabalaHouses, navataraNames;
import '../../core/py_compat.dart';
import 'chogadiya_calculator.dart';
import 'daily_periods_calculator.dart';
import 'hora_calculator.dart';
import 'inauspicious_periods_calculator.dart';

export 'chogadiya_calculator.dart';
export 'daily_periods_calculator.dart';
export 'gowri_panchangam_calculator.dart';
export 'hora_calculator.dart';
export 'inauspicious_periods_calculator.dart';
export 'lagna_table_calculator.dart';

// =============================================================================
// LEGACY WRAPPERS FOR ASTROLOGY MODULE COMPATIBILITY
// =============================================================================

Map<String, Object?> calculateHora(
  PyDateTime sunriseDt,
  PyDateTime sunsetDt,
  PyDateTime nextSunriseDt,
  PyDateTime currentDt,
  int varaIdx,
) =>
    HoraCalculator()
        .calculateHora(sunriseDt, sunsetDt, nextSunriseDt, currentDt, varaIdx);

Map<String, Object?> calculateChogadiya(
  PyDateTime sunriseDt,
  PyDateTime sunsetDt,
  PyDateTime nextSunriseDt,
  PyDateTime currentDt,
  int varaIdx,
) =>
    ChogadiyaCalculator().calculateChogadiya(
        sunriseDt, sunsetDt, nextSunriseDt, currentDt, varaIdx);

Map<String, Object?> calculateBadTimes(
  PyDateTime sunriseDt,
  PyDateTime sunsetDt,
  int varaIdx,
) =>
    InauspiciousPeriodsCalculator()
        .calculateBadTimes(sunriseDt, sunsetDt, varaIdx);

Map<String, Object?> calculateAbhijitMuhurta(
  PyDateTime sunriseDt,
  PyDateTime sunsetDt,
) {
  final res =
      DailyPeriodsCalculator().calculateAbhijitMuhurta(sunriseDt, sunsetDt);
  return {
    'source': 'Muhūrta Chintāmaṇi / Nārada Saṁhitā',
    'abhijit_start': res['abhijit_start'],
    'abhijit_end': res['abhijit_end'],
    'solar_noon': res['daylight_midpoint'],
    'muhurta_duration_minutes': res['muhurta_duration_minutes'],
    'muhurta_number': res['muhurta_number'],
    'nature': 'Sarva Dosha Nashaka — destroys all doshas',
    'suitable_for': 'ALL auspicious activities (except funerals/antya-karma)',
    'note': 'Universally auspicious regardless of Tithi, Nakshatra, or Yoga',
  };
}

Map<String, Object?> calculateTarabala(int birthNakIdx, int transitNakIdx) {
  final count = pyIntMod(transitNakIdx - birthNakIdx, 27) + 1;
  final remainder = pyIntMod(count, 9);
  final taraNum = remainder != 0 ? remainder : 9;
  final paryaya = pyIntFloorDiv(count - 1, 9) + 1;
  final taraInfo = navataraNames[taraNum]!;

  var paryayaRejected = false;
  var rejectionReason = '';
  if (taraNum == 7) {
    paryayaRejected = true;
    rejectionReason = 'Naidhana Tara is rejected in all three Paryayas';
  } else if (taraNum == 1 && paryaya == 1) {
    paryayaRejected = true;
    rejectionReason = 'Janma Tara in 1st Paryaya (Nakshatras 1-9) — reject';
  } else if (taraNum == 3 && paryaya == 2) {
    paryayaRejected = true;
    rejectionReason = 'Vipat Tara in 2nd Paryaya (Nakshatras 10-18) — reject';
  } else if (taraNum == 5 && paryaya == 3) {
    paryayaRejected = true;
    rejectionReason = 'Pratyak Tara in 3rd Paryaya (Nakshatras 19-27) — reject';
  }

  final auspicious = taraInfo['auspicious'];
  return {
    'source': 'Muhūrta Chintāmaṇi / Nārada Saṁhitā',
    'birth_nakshatra_idx': birthNakIdx,
    'transit_nakshatra_idx': transitNakIdx,
    'count': count,
    'tara_number': taraNum,
    'tara_name': taraInfo['name'],
    'tara_english': taraInfo['english'],
    'tara_nature': taraInfo['nature'],
    // `a and not b`: a when a is falsy.
    'is_tarabala_good': pyTruthy(auspicious) ? !paryayaRejected : auspicious,
    'paryaya': paryaya,
    'paryaya_rejected': paryayaRejected,
    'rejection_reason': rejectionReason,
  };
}

Map<String, Object?> calculateChandrabala(
  int birthMoonSign,
  int transitMoonSign,
) {
  final house = pyIntMod(transitMoonSign - birthMoonSign, 12) + 1;
  final houseInfo = chandrabalaHouses[house]!;
  return {
    'source': 'Muhūrta Chintāmaṇi / Kālaprakāśikā',
    'birth_moon_sign_idx': birthMoonSign,
    'transit_moon_sign_idx': transitMoonSign,
    'house_from_moon': house,
    'nature': houseInfo['nature'],
    'effect': houseInfo['effect'],
    'is_chandrabala_good': houseInfo['good'],
    'is_ashtama_chandra': house == 8,
    'auspicious_houses': [1, 3, 6, 7, 10, 11],
    'inauspicious_houses': [2, 4, 5, 8, 9, 12],
  };
}
