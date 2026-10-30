/// Jaimini special lagnas: Varnada, the time-based lagnas (Hora, Ghatika,
/// Vighati, Bhava, Pranapada), Sree Lagna and Indu Lagna.
library;

import '../core/constants_data.dart';
import '../core/core.dart';
import '../core/py_compat.dart';

/// Odd signs are Aries, Gemini, Leo, Libra, Sagittarius and Aquarius, which
/// are the even indices counted from 0.
bool isOddSign(int signIdx) => pyIntMod(signIdx, 2) == 0;

/// Varnada Lagna sign from the lagna sign and the Hora Lagna sign.
int getVarnadaLagnaSign(int lagnaSign, int horaLagnaSign) {
  final lOdd = isOddSign(lagnaSign);
  final hlOdd = isOddSign(horaLagnaSign);

  final countL = lOdd
      ? countSigns(lagnaSign, 0, forward: true)
      : countSigns(lagnaSign, 11, forward: false);
  final countHl = hlOdd
      ? countSigns(horaLagnaSign, 0, forward: true)
      : countSigns(horaLagnaSign, 11, forward: false);

  var finalCount = lOdd == hlOdd ? countL + countHl : (countL - countHl).abs();
  if (finalCount == 0) {
    finalCount = 12;
  }
  while (finalCount > 12) {
    finalCount -= 12;
  }

  return lOdd
      ? pyIntMod(0 + finalCount - 1, 12)
      : pyIntMod(11 - (finalCount - 1), 12);
}

/// Start + (time difference * rate), modulo 360.
double calculateTimeBasedLagna(
  double startLon,
  double diffMin,
  double rateDegPerMin,
) {
  final increment = diffMin * rateDegPerMin;
  return pyMod(startLon + increment, 360.0);
}

/// Hora Lagna: one sign per 2.5 ghatis (0.5 degree per minute).
double calculateHoraLagnaLongitude(double sunriseDeg, double diffMin) =>
    calculateTimeBasedLagna(sunriseDeg, diffMin, 0.5);

/// Ghatika Lagna: one sign per ghati (1.25 degrees per minute).
double calculateGhatikaLagnaLongitude(double sunriseDeg, double diffMin) =>
    calculateTimeBasedLagna(sunriseDeg, diffMin, 1.25);

/// Vighati Lagna: one sign per vighati (75 degrees per minute).
double calculateVighatiLagnaLongitude(double sunriseDeg, double diffMin) =>
    calculateTimeBasedLagna(sunriseDeg, diffMin, 75.0);

/// Bhava Lagna: one sign per two hours (0.25 degree per minute).
double calculateBhavaLagnaLongitude(double sunriseDeg, double diffMin) =>
    calculateTimeBasedLagna(sunriseDeg, diffMin, 0.25);

/// Pranapada Lagna (BPHS ch. 3): five degrees per minute, plus 0, 240 or
/// 120 degrees for a movable, fixed or dual Sun sign.
double calculatePranapadaLagnaLongitude(double sunSunriseDeg, double diffMin) {
  final ppBase = calculateTimeBasedLagna(sunSunriseDeg, diffMin, 5.0);
  final sunSign = pyInt(sunSunriseDeg / 30);
  final rem3 = pyIntMod(sunSign, 3);
  final addAdj = const [0.0, 240.0, 120.0][rem3];
  return pyMod(ppBase + addAdj, 360.0);
}

/// Sree Lagna, proportional method: ascendant + (Moon's progress through its
/// nakshatra * 360), modulo 360.
double calculateSreeLagnaProportional(double ascLon, double moonLon) {
  const nakSpan = 360.0 / 27.0;
  final traversed = pyMod(moonLon, nakSpan);
  final proportion = traversed / nakSpan;
  final multiplier = proportion * 360.0;
  return pyMod(ascLon + multiplier, 360.0);
}

/// Indu Lagna (wealth), from the rays of the ninth lords from the
/// ascendant and the Moon.
double calculateInduLagna(double ascLon, double moonLon) {
  final ascSign = pyInt(ascLon / 30);
  final monSign = pyInt(moonLon / 30);

  final lordAsc = pyMapGet(signLords, pyIntMod(ascSign + 8, 12));
  final lordMon = pyMapGet(signLords, pyIntMod(monSign + 8, 12));

  final totalRays =
      (planetaryRays[lordAsc] ?? 0) + (planetaryRays[lordMon] ?? 0);
  var remainder = pyIntMod(totalRays, 12);
  if (remainder == 0) {
    remainder = 12;
  }

  final induSignIdx = pyIntMod(monSign + remainder - 1, 12);
  final moonRelativeDeg = pyMod(moonLon, 30);
  return (induSignIdx * 30.0) + moonRelativeDeg;
}

/// All Jaimini special lagnas for a birth time and sunrise.
Map<String, double> calculateAllJaiminiLagnas(
  double lagnaLon,
  double sunSunriseLon,
  double moonNatalLon,
  PyDateTime birthDt,
  PyDateTime sunriseDt,
) {
  final diffMin = getTimeDiffMinutesPrecise(birthDt, sunriseDt);

  final hlLon = calculateHoraLagnaLongitude(sunSunriseLon, diffMin);
  final glLon = calculateGhatikaLagnaLongitude(sunSunriseLon, diffMin);
  final vglLon = calculateVighatiLagnaLongitude(sunSunriseLon, diffMin);
  final blLon = calculateBhavaLagnaLongitude(sunSunriseLon, diffMin);
  final ppLon = calculatePranapadaLagnaLongitude(sunSunriseLon, diffMin);
  final slLon = calculateSreeLagnaProportional(lagnaLon, moonNatalLon);
  final induLon = calculateInduLagna(lagnaLon, moonNatalLon);

  final vlSignIdx = getVarnadaLagnaSign(getSign(lagnaLon), getSign(hlLon));
  final vlLon = (vlSignIdx * 30.0) + 15.0;

  return {
    'Hora Lagna': hlLon,
    'Ghatika Lagna': glLon,
    'Vighati Lagna': vglLon,
    'Bhava Lagna': blLon,
    'Pranapada Lagna': ppLon,
    'Sree Lagna': slLon,
    'Indu Lagna': induLon,
    'Varnada Lagna': vlLon,
  };
}
