/// Port of `astrology/astronomy/surya_siddhanta.py`.
///
/// Surya Siddhanta planetary positions and the Vedanga Jyotisha five-year
/// yuga, with no modern ephemeris.
// ignore_for_file: constant_identifier_names, non_constant_identifier_names, prefer_int_literals
library;

import 'dart:math' as math;

import '../core/py_compat.dart';

/// CPython `math.degrees`: `x * (180.0 / pi)`.
double _degrees(double x) => (180.0 / math.pi) * x;

/// CPython `math.asin`, which raises for |x| > 1.
double _asin(double x) {
  if (x > 1.0 || x < -1.0) {
    throw PyValueError('math domain error');
  }
  return math.asin(x);
}

/// Surya Siddhanta algorithms for planetary positions.
class SuryaSiddhantaEngine {
  /// Revolutions per Mahayuga (4,320,000 Earth years).
  static const Map<String, int> REVOLUTIONS_MAHAYUGA = {
    'Sun': 4320000,
    'Moon': 57753336,
    'Mars': 2296832,
    'Mercury': 17937060, // Shighra for Mercury
    'Jupiter': 364220,
    'Venus': 7022376, // Shighra for Venus
    'Saturn': 146568,
    'Moon_Apogee': 488203,
    'Moon_Node': -232238, // Retrograde
  };

  /// Mandocca (apogee) degrees at epoch 3102 BCE.
  static const Map<String, double> MANDOCCA = {
    'Sun': 77.283333333,
    'Mars': 130.000000000,
    'Mercury': 220.450000000,
    'Jupiter': 171.300000000,
    'Venus': 79.833333333,
    'Saturn': 236.616666667,
  };

  static const int DAYS_IN_MAHAYUGA = 1577917828;

  /// Manda paridhi at the end of even and odd quadrants.
  static const Map<String, (double, double)> MANDA_PARIDHI = {
    'Sun': (13.666666667, 13.666666667), // 13 deg 40 min
    'Moon': (31.666666667, 31.833333333), // 31 deg 40 min, 31 deg 50 min
    'Mars': (75.0, 72.0),
    'Mercury': (30.0, 28.0),
    'Jupiter': (33.0, 32.0),
    'Venus': (12.0, 11.0),
    'Saturn': (49.0, 48.0),
  };

  /// Shighra paridhi (epicycle of the equation of anomaly).
  static const Map<String, (double, double)> SHIGHRA_PARIDHI = {
    'Mars': (235.0, 232.0),
    'Mercury': (133.0, 132.0),
    'Jupiter': (70.0, 72.0),
    'Venus': (262.0, 260.0),
    'Saturn': (39.0, 40.0),
  };

  /// Epoch of Kali Yuga: midnight at Ujjain, Feb 17-18, 3102 BCE (Julian).
  final double KALI_EPOCH_JD = 588465.500000000;

  /// 24 base Jya (sine) values (radius 3438).
  final List<int> JYA_TABLE = const [
    225,
    449,
    671,
    890,
    1105,
    1315,
    1520,
    1719,
    1910,
    2093,
    2267,
    2431,
    2585,
    2728,
    2859,
    2978,
    3084,
    3177,
    3256,
    3321,
    3372,
    3409,
    3431,
    3438,
  ];

  /// Jya (sine, R = 3438) by linear interpolation on the 24-value table.
  double getJya(double angleDeg) {
    // Reduce to first quadrant (0-90)
    var angle = pyMod(angleDeg, 360.0);
    if (angle > 180.0) {
      angle -= 180.0;
    }
    if (angle > 90.0) {
      angle = 180.0 - angle;
    }

    final minutes = angle * 60.0;
    final index = pyInt(pyFloorDiv(minutes, 225.0));
    final remainder = pyMod(minutes, 225.0);

    double val1;
    if (index == 0) {
      val1 = 0.0;
    } else {
      val1 = pyListIndex(JYA_TABLE, index - 1).toDouble();
    }

    if (index >= 24) {
      return 3438.000000000;
    }

    final val2 = pyListIndex(JYA_TABLE, index).toDouble();

    // Interpolate
    return val1 + (val2 - val1) * (remainder / 225.0);
  }

  /// Ahargana: days elapsed since the start of Kali Yuga (Ujjain time).
  double calculateAhargana(double jdUtc) {
    // Ujjain Longitude = 75deg 46min E; time diff = +0.210462963 days
    final jdUjjain = jdUtc + 0.210462963;
    return jdUjjain - KALI_EPOCH_JD;
  }

  /// Madhyama Graha: mean longitude in degrees.
  double calculateMeanLongitude(String planet, double ahargana) {
    if (!REVOLUTIONS_MAHAYUGA.containsKey(planet)) {
      return 0.000000000;
    }
    final revs = REVOLUTIONS_MAHAYUGA[planet]!;
    final total = (revs * ahargana) / DAYS_IN_MAHAYUGA;
    final fraction = total - pyFloor(total);
    return fraction * 360.0;
  }

  /// Epicycle size interpolated by the quadrant of the anomaly.
  double interpolateParidhi(double trueAnomaly, double pEven, double pOdd) {
    final jyaAnomaly = getJya(trueAnomaly);
    // P = P_even - (P_even - P_odd) * |Jya(anomaly) / 3438|
    return pEven - (pEven - pOdd) * (jyaAnomaly / 3438.0).abs();
  }

  /// Manda Phala (equation of center) in degrees.
  double mandaEquation(String planet, double meanLon, double apogee) {
    final mandaKendra = pyMod(meanLon - apogee, 360.0);

    final par = MANDA_PARIDHI[planet];
    if (par == null) {
      return 0.000000000;
    }

    final (pEven, pOdd) = par;
    final p = interpolateParidhi(mandaKendra, pEven, pOdd);
    final jyaKendra = getJya(mandaKendra);

    var val = (p / 360.0) * (jyaKendra / 3438.0);
    if (val > 1.0) {
      val = 1.0;
    }
    if (val < -1.0) {
      val = -1.0;
    }

    var correction = _degrees(_asin(val));

    // Kendra in 0-180: Manda Phala is negative.
    if (0 <= mandaKendra && mandaKendra < 180) {
      correction = -correction.abs();
    } else {
      correction = correction.abs();
    }
    return correction;
  }

  /// Shighra Phala (equation of conjunction) in degrees.
  double shighraEquation(String planet, double meanLon, double shighrocca) {
    final shighraKendra = pyMod(shighrocca - meanLon, 360.0);

    final par = SHIGHRA_PARIDHI[planet];
    if (par == null) {
      return 0.000000000;
    }

    final (pEven, pOdd) = par;
    final p = interpolateParidhi(shighraKendra, pEven, pOdd);

    final bhujaJya = getJya(shighraKendra);

    // Koti-jya is sine of the complementary angle
    final kotiAngle = pyMod(shighraKendra + 90.0, 360.0);
    final kotiJya = getJya(kotiAngle);

    final bhujaPhala = (bhujaJya * p) / 360.0;
    final kotiPhala = (kotiJya * p) / 360.0;

    const rVal = 3438.0;

    double sphotaKoti;
    if (shighraKendra < 90.0 || shighraKendra >= 270.0) {
      sphotaKoti = rVal + kotiPhala;
    } else {
      sphotaKoti = rVal - kotiPhala;
    }

    final shighraKarna = math.sqrt(
      math.pow(sphotaKoti, 2).toDouble() + math.pow(bhujaPhala, 2).toDouble(),
    );

    final shighraJya = (bhujaPhala * rVal) / shighraKarna;

    var val = shighraJya / rVal;
    if (val > 1.0) {
      val = 1.0;
    }
    if (val < -1.0) {
      val = -1.0;
    }

    var correction = _degrees(_asin(val));

    // Additive in 0-180, subtractive in 180-360
    if (0 <= shighraKendra && shighraKendra < 180) {
      correction = correction.abs();
    } else {
      correction = -correction.abs();
    }
    return correction;
  }

  /// Spashta Graha (true longitude) via the Manda and Shighra operations.
  double calculateTrueLongitude(String planet, double ahargana) {
    final baseMeanLon = calculateMeanLongitude(planet, ahargana);
    final sunMeanLon = calculateMeanLongitude('Sun', ahargana);

    if (planet == 'Sun' || planet == 'Moon') {
      double apogee;
      if (planet == 'Sun') {
        // Apogee (Mandocca) for Sun slowly moves.
        apogee = MANDOCCA['Sun']! + (ahargana * 0.000000001);
      } else {
        apogee = calculateMeanLongitude('Moon_Apogee', ahargana);
      }
      final mandaPhala = mandaEquation(planet, baseMeanLon, apogee);
      return pyMod(baseMeanLon + mandaPhala, 360.0);
    }

    // Five visible planets: Shighra 1, Manda 1, Manda 2, Shighra 2.
    final apogee = pyMapGet(MANDOCCA, planet);

    double mLon;
    double sU;
    if (planet == 'Mercury' || planet == 'Venus') {
      mLon = sunMeanLon;
      sU = baseMeanLon;
    } else {
      mLon = baseMeanLon;
      sU = sunMeanLon;
    }

    // Step 1: Shighra 1 (Half)
    final sPhala1 = shighraEquation(planet, mLon, sU);
    final m1 = pyMod(mLon + (sPhala1 / 2.0), 360.0);

    // Step 2: Manda 1 (Half)
    final mPhala1 = mandaEquation(planet, m1, apogee);
    final m2 = pyMod(m1 + (mPhala1 / 2.0), 360.0);

    // Step 3: Manda 2 (Full) applied to the original mean
    final mPhala2 = mandaEquation(planet, m2, apogee);
    final m3 = pyMod(mLon + mPhala2, 360.0);

    // Step 4: Shighra 2 (Full) applied to the Manda Spashta
    final sPhala2 = shighraEquation(planet, m3, sU);
    return pyMod(m3 + sPhala2, 360.0);
  }
}

/// Vedanga Jyotisha five-year yuga of Rishi Lagadha: Samvatsara,
/// Parivatsara, Idavatsara, Anuvatsara, Idvatsara.
class VedangaJyotishaEngine {
  final int SOLAR_YEARS_PER_YUGA = 5;
  final int CIVIL_DAYS_PER_YUGA = 1830; // Savana days
  final int LUNAR_MONTHS_PER_YUGA = 62; // 60 regular + 2 Adhika
  final int TITHIS_PER_YUGA = 1860; // 62 * 30
  final int SIDEREAL_MONTHS_PER_YUGA = 67;
  final int NAKSHATRA_SECTORS_MOON = 1809; // 67 * 27
  final int NAKSHATRA_SECTORS_SUN = 135; // 5 * 27
  final int ADHIKA_MASA_PER_YUGA = 2;

  late final double TITHI_DURATION_DAYS =
      pyIntTrueDiv(CIVIL_DAYS_PER_YUGA, TITHIS_PER_YUGA);
  late final double KSHAYA_TITHI_INTERVAL = pyIntTrueDiv(
    CIVIL_DAYS_PER_YUGA,
    TITHIS_PER_YUGA - CIVIL_DAYS_PER_YUGA,
  );
  late final double NAKSHATRA_DURATION_DAYS =
      pyIntTrueDiv(CIVIL_DAYS_PER_YUGA, NAKSHATRA_SECTORS_MOON);

  /// Year of the five-year yuga from days since the epoch.
  Map<String, Object> calculateYugaStatus(double ahargana) {
    final cyclePosition = pyMod(ahargana, CIVIL_DAYS_PER_YUGA.toDouble());
    final yearFraction = cyclePosition / (CIVIL_DAYS_PER_YUGA / 5.0);

    var yearIdx = pyInt(yearFraction);
    if (yearIdx >= 5) {
      yearIdx = 4;
    }
    const names = [
      'Samvatsara',
      'Parivatsara',
      'Idavatsara',
      'Anuvatsara',
      'Idvatsara',
    ];

    return {
      'yuga_year_name': pyListIndex(names, yearIdx),
      'yuga_year_index': yearIdx + 1,
      'progress_within_year': yearFraction - yearIdx,
    };
  }

  /// Vedanga Jyotisha tithi from Ahargana, with Kshaya Tithi and Adhika
  /// Masa detection.
  Map<String, Object> calculateTithi(double ahargana) {
    final cycleDays = pyMod(ahargana, CIVIL_DAYS_PER_YUGA.toDouble());

    final elapsedTithis = (cycleDays * TITHIS_PER_YUGA) / CIVIL_DAYS_PER_YUGA;

    final tithiInMonth = pyMod(elapsedTithis, 30.0);
    var tithiNumber = pyInt(tithiInMonth) + 1;
    if (tithiNumber > 30) {
      tithiNumber = 30;
    }

    var lunarMonthIndex = pyInt(elapsedTithis / 30.0) + 1;
    if (lunarMonthIndex > 62) {
      lunarMonthIndex = 62;
    }

    final prevDayTithis =
        ((cycleDays - 1.0) * TITHIS_PER_YUGA) / CIVIL_DAYS_PER_YUGA;
    final tithisElapsedToday = elapsedTithis - prevDayTithis;
    final isKshayaTithi = tithisElapsedToday > 1.0;

    const adhikaPositions = {13, 26, 39, 52};
    final isAdhikaMasa = adhikaPositions.contains(lunarMonthIndex);

    final paksha = tithiNumber <= 15 ? 'Shukla' : 'Krishna';
    final pakshaTithi = tithiNumber <= 15 ? tithiNumber : tithiNumber - 15;

    return {
      'elapsed_tithis_in_yuga': elapsedTithis,
      'lunar_month_in_yuga': lunarMonthIndex,
      'tithi_number_in_month': tithiNumber,
      'paksha': paksha,
      'paksha_tithi': pakshaTithi,
      'tithi_fraction_elapsed': tithiInMonth - pyInt(tithiInMonth),
      'is_kshaya_tithi': isKshayaTithi,
      'is_adhika_masa': isAdhikaMasa,
      'tithi_duration_days': TITHI_DURATION_DAYS,
      'kshaya_interval_days': KSHAYA_TITHI_INTERVAL,
    };
  }

  /// Vedanga Jyotisha nakshatra from Ahargana.
  Map<String, Object> calculateNakshatra(double ahargana) {
    final cycleDays = pyMod(ahargana, CIVIL_DAYS_PER_YUGA.toDouble());

    final elapsedNakshatras =
        (cycleDays * NAKSHATRA_SECTORS_MOON) / CIVIL_DAYS_PER_YUGA;

    const nakshatraNames = [
      'Ashvini',
      'Bharani',
      'Krittika',
      'Rohini',
      'Mrigashira',
      'Ardra',
      'Punarvasu',
      'Pushya',
      'Ashlesha',
      'Magha',
      'Purva Phalguni',
      'Uttara Phalguni',
      'Hasta',
      'Chitra',
      'Svati',
      'Vishakha',
      'Anuradha',
      'Jyeshtha',
      'Mula',
      'Purva Ashadha',
      'Uttara Ashadha',
      'Shravana',
      'Dhanishtha',
      'Shatabhisha',
      'Purva Bhadrapada',
      'Uttara Bhadrapada',
      'Revati',
    ];

    final nakshatraIndex = pyInt(pyMod(elapsedNakshatras, 27.0));

    return {
      'elapsed_nakshatras_in_yuga': elapsedNakshatras,
      'nakshatra_index': nakshatraIndex,
      'nakshatra_name': pyListIndex(nakshatraNames, nakshatraIndex),
      'nakshatra_fraction_elapsed': pyMod(elapsedNakshatras, 1.0),
      'nakshatra_duration_days': NAKSHATRA_DURATION_DAYS,
    };
  }

  /// Combined Vedanga Jyotisha report.
  Map<String, Object> generateFullReport(double ahargana) => {
        'yuga_cycle': calculateYugaStatus(ahargana),
        'tithi': calculateTithi(ahargana),
        'nakshatra': calculateNakshatra(ahargana),
        'constants': {
          'civil_days_per_yuga': CIVIL_DAYS_PER_YUGA,
          'tithis_per_yuga': TITHIS_PER_YUGA,
          'lunar_months_per_yuga': LUNAR_MONTHS_PER_YUGA,
          'sidereal_months_per_yuga': SIDEREAL_MONTHS_PER_YUGA,
          'adhika_masa_per_yuga': ADHIKA_MASA_PER_YUGA,
        },
      };
}

/// Surya Siddhanta ephemeris report for a UTC datetime.
Map<String, Object> generateAncientEphemeris(PyDateTime dateUtc) {
  final engine = SuryaSiddhantaEngine();
  final vjEngine = VedangaJyotishaEngine();

  var y = dateUtc.year;
  var m = dateUtc.month;
  final d = dateUtc.day +
      dateUtc.hour / 24.0 +
      dateUtc.minute / 1440.0 +
      dateUtc.second / 86400.0;

  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = pyFloor(y / 100.0);
  final b = 2 - a + pyFloor(a / 4.0);
  final jdUtc =
      (pyFloor(365.25 * (y + 4716.0)) + pyFloor(30.6001 * (m + 1.0))) +
          d +
          b -
          1524.5;

  final ahargana = engine.calculateAhargana(jdUtc);
  final vjReport = vjEngine.generateFullReport(ahargana);

  final planets = <String, Object>{};
  final report = <String, Object>{
    'Datetime_UTC': dateUtc.strftime('%Y-%m-%d %H:%M:%S'),
    'Julian_Day_UTC': jdUtc,
    'Surya_Siddhanta_Ahargana': ahargana,
    'Vedanga_Jyotisha': vjReport,
    'Planets': planets,
  };

  for (final p in const [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ]) {
    planets[p] = {
      'Madhyama_Graha_Mean_Lon': engine.calculateMeanLongitude(p, ahargana),
      'Spashta_Graha_True_Lon': engine.calculateTrueLongitude(p, ahargana),
    };
  }

  return report;
}
