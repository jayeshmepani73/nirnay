/// Port of `astrology/panchanga/panchanga.py`.
///
/// Longitudes are taken as `double` (the Python callers pass floats).
library;

import '../astronomy/ephemeris.dart' show getPlanets;
import '../astronomy/service.dart' show pyIntOf;
import '../astronomy/sun_service.dart';
import '../astronomy/sun_times.dart' show getBirthDatetime, getSunriseSunset;
import '../core/constants_data.dart'
    show
        charaKaranas,
        hinduMonths,
        nakshatraNames,
        rituMonthMapping,
        samvatsaraNames,
        sthiraKaranas,
        vimshottariOrder,
        yogaNames;
import '../core/core.dart' show getSign, normalize;
import '../core/enums.dart';
import '../core/py_compat.dart';

// =============================================================================
// ELEMENT CALCULATORS
// =============================================================================

(String, int, String) getNakshatraInfo(double longitude) {
  final totalMinutes = longitude * 60;
  final nakIdx = pyInt(pyFloorDiv(totalMinutes, 800));
  return (
    nakshatraNames[pyIntMod(nakIdx, 27)],
    pyInt(pyFloorDiv(pyMod(totalMinutes, 800), 200)) + 1,
    vimshottariOrder[pyIntMod(nakIdx, 9)],
  );
}

(String, int) getKarana(double sunLon, double moonLon) {
  final tAngle = normalize(moonLon - sunLon);
  final i = pyInt(tAngle / 6) + 1;
  final num = i < 60 ? i : 60;
  return (
    sthiraKaranas.containsKey(num)
        ? sthiraKaranas[num]!
        : charaKaranas[pyIntMod(num - 2, 7)],
    num,
  );
}

Map<String, Object?> calculateTithi(double sunLon, double moonLon) {
  final diff = normalize(moonLon - sunLon);
  final num = pyInt(diff / 12) + 1;
  final tithi = Tithi.of(num);
  final paksha = tithi.getPaksha();
  return {
    'index': num,
    'name': tithi.getName(),
    'paksha': paksha == Paksha.shukla ? 'Shukla' : 'Krishna',
    'paksha_name': paksha.getName(),
    'fraction_left': 1.0 - (pyMod(diff, 12) / 12.0),
  };
}

Map<String, Object?> calculateYoga(double sunLon, double moonLon) {
  final i = pyInt(normalize(sunLon + moonLon) / 13.3333333333);
  final idx = i < 26 ? i : 26;
  return {'index': idx + 1, 'name': pyListIndex(yogaNames, idx)};
}

Map<String, Object?> _varaFrom(PyDateTime sr, Map<String, Object> birthData) {
  final dt = getBirthDatetime(birthData);
  final actual = dt.addMicros(
    pyTimedeltaMicros(
      days: pyInt(dt.timestamp()) < pyInt(sr.timestamp()) ? -1 : 0,
    ),
  );
  final vIdx = pyIntMod(actual.weekday() + 1, 7);
  return {'index': vIdx, 'name': Vara.of(vIdx).getName()};
}

Map<String, Object?> calculateVara(Map<String, Object> birthData) {
  final (sr, _) = getSunriseSunset(birthData);
  return _varaFrom(sr, birthData);
}

// =============================================================================
// CALENDAR LOGIC
// =============================================================================

String getAyana(double sunLon) =>
    90 <= sunLon && sunLon < 270 ? 'Southward Course' : 'Northward Course';

String getRitu(double sunLon) {
  final sIdx = pyInt(sunLon / 30);
  const names = [
    'Spring',
    'Summer',
    'Monsoon',
    'Autumn',
    'Pre-winter',
    'Winter',
  ];
  return pyListIndex(names, rituMonthMapping[sIdx] ?? 0);
}

// Bārhaspatya model keys (panchang-core 11.0.0 parity).
const String modelClassicalSs = 'classical_ss';
const String modelGrahalaghava = 'grahalaghava';
const String modelMakaranda = 'makaranda';
const String modelModernEphemeris = 'modern_ephemeris';
const String defaultBrihaspatiModel = modelClassicalSs;
const String statusCanonical = 'canonical';
const String statusExperimental = 'experimental';
const String statusAstronomicalComparator = 'astronomical_comparator';
const String familyTraditionalBarhaspatya = 'traditional_barhaspatya';
const String familyTraditionalMeanJupiter = 'traditional_mean_jupiter';
const String familyModernEphemeris = 'modern_ephemeris';

/// Civil Gregorian approximation only (month ≥ April).
///
/// Do **not** use for day/month Hindu_Calendar labels. Prefer
/// [resolveEraYearsFromAmantaContext] or values already present on the
/// Hindu_Calendar / hindu_calendar payload (Amānta / Chaitradi).
Map<String, Object?> getSamvat(int year, int month) {
  final adj = month >= 4 ? 0 : -1;
  return {'Vikram_Samvat': year + 57 + adj, 'Saka_Samvat': year - 78 + adj};
}

/// Read Amānta-resolved era years from a Hindu_Calendar map, if present.
Map<String, Object?>? eraYearsFromHinduCalendar(
  Map<String, Object?>? calendar,
) {
  if (calendar == null || calendar.isEmpty) {
    return null;
  }
  final vikramRaw = calendar['Vikram_Samvat'];
  if (vikramRaw == null) {
    return null;
  }
  final vikram = pyIntOf(vikramRaw);
  final saka = calendar['Saka_Samvat'];
  final kali = calendar['Kali_Samvat'];
  final gujarati = calendar['Gujarati_Samvat'];
  final amantaRaw = calendar['Amanta_Index'];
  final amantaIndex = pyIntOf(pyTruthy(amantaRaw) ? amantaRaw! : 0);
  return {
    'Vikram_Samvat': vikram,
    'Saka_Samvat': saka != null ? pyIntOf(saka) : vikram - 135,
    'Kali_Samvat': kali != null ? pyIntOf(kali) : getKaliSamvat(vikram),
    'Gujarati_Samvat': gujarati != null
        ? pyIntOf(gujarati)
        : getGujaratiSamvat(vikram, amantaIndex),
  };
}

/// Chaitradi Vikram from current Amānta month start (local datetime).
///
/// Matches panchang-core / calendar-period windows: Māgha–Phālguna (index ≥ 9)
/// starting in Jan–Mar use year+56; otherwise year+57. Chaitra Śukla Pratipadā
/// therefore opens the new Vikram year.
int resolveChaitradiVikramSamvat(PyDateTime amantaMonthStart, int amantaIndex) {
  final year = amantaMonthStart.year;
  final month = amantaMonthStart.month;
  if (amantaIndex >= 9 && month <= 3) {
    return year + 56;
  }
  return year + 57;
}

/// Full era-year block for day/month Hindu_Calendar (period-window parity).
Map<String, Object?> resolveEraYearsFromAmantaContext(
  PyDateTime amantaMonthStart,
  int amantaIndex,
) {
  final vikram = resolveChaitradiVikramSamvat(amantaMonthStart, amantaIndex);
  return {
    'Vikram_Samvat': vikram,
    'Saka_Samvat': vikram - 135,
    'Kali_Samvat': getKaliSamvat(vikram),
    'Gujarati_Samvat': getGujaratiSamvat(vikram, amantaIndex),
  };
}

/// Southern continuous 60-name cycle (Shaka / Ugadi-linked bare name).
String getSamvatsara(int vSamvat) => getSamvatsaraSouth(vSamvat);

// Equivalent to (Saka + 11) % 60 because Vikram − Saka = 135.
String getSamvatsaraSouth(int vSamvat) =>
    samvatsaraNames[pyIntMod(vSamvat - 135 + 11, 60)];

Map<String, Object?> getHinduMonth(
  double sunLon,
  double moonLon, [
  Object? paksha = 'Shukla',
]) {
  final base = pyIntMod(pyInt(sunLon / 30) + 1, 12);
  final am = paksha == 'Shukla' ? base : pyIntMod(base - 1, 12);
  return {
    'Amanta': hinduMonths[am],
    'Purnimanta': hinduMonths[base],
    'Amanta_Index': am,
    'Purnimanta_Index': base,
  };
}

int getKaliSamvat(int vSamvat) => vSamvat + 3044;

int getGujaratiSamvat(int vSamvat, int mIdx) =>
    mIdx < 7 ? vSamvat - 1 : vSamvat;

/// Northern Chaitradi Vikram era-linked name (VS 2083 → Siddharthi).
String getSamvatsaraNorth(int vSamvat) =>
    samvatsaraNames[pyIntMod(vSamvat + 9, 60)];

/// Gujarati Kartika New Year year-name (Gujarati 2082 → Pingala).
String getSamvatsaraGujarati(int gujaratiSamvat) =>
    samvatsaraNames[pyIntMod(gujaratiSamvat + 8, 60)];

/// Mean-Bṛhaspati (mean-Jovian) name for a civil date.
///
/// Default model classical_ss uses the package continuous approx:
/// transition ≈ 21 April (md ≥ 421). Epoch year 1973 → index 0 so that
/// 2026 after 21 Apr → Raudri and before → Siddharthi.
///
/// Optional model keys are accepted for API parity with panchang-core 11.0.0;
/// non-classical models currently share the same continuous name spine
/// (full projection engines live in panchang-core PHP).
///
/// [date] is a [PyDateTime] (Python `date` / `datetime`) or any other value,
/// read through `str(date)` as an ISO date `YYYY-MM-DD`.
String getSamvatsaraBrihaspati(Object date, {String? model}) {
  final int year;
  final int monthDay;
  if (date is PyDateTime) {
    year = date.year;
    monthDay = date.month * 100 + date.day;
  } else {
    // Accept ISO date string YYYY-MM-DD
    final s = pyStrOf(date);
    final parts = (s.length > 10 ? s.substring(0, 10) : s).split('-');
    year = pyIntOf(pyListIndex(parts, 0));
    monthDay =
        pyIntOf(pyListIndex(parts, 1)) * 100 + pyIntOf(pyListIndex(parts, 2));
  }
  final effectiveYear = monthDay >= 421 ? year : year - 1;
  return samvatsaraNames[pyIntMod(effectiveYear - 1973, 60)];
}

/// Full regional Saṃvatsara block for Hindu_Calendar payloads (11.0.0 parity).
Map<String, Object?> buildSamvatsaraCalendarFields(
  int vikramSamvat,
  Object? sakaSamvat,
  int gujaratiSamvat, {
  Object? date,
  String? model,
}) {
  final m = pyStrip(
    model == null || model.isEmpty ? defaultBrihaspatiModel : model,
  ).toLowerCase();
  var brihaspatiModel = m.isEmpty ? defaultBrihaspatiModel : m;
  if (const ['classical', 'ss', 'default'].contains(brihaspatiModel)) {
    brihaspatiModel = modelClassicalSs;
  }
  final south = getSamvatsaraSouth(vikramSamvat);
  final north = getSamvatsaraNorth(vikramSamvat);
  final gujarati = getSamvatsaraGujarati(gujaratiSamvat);
  final brihaspati = date != null
      ? getSamvatsaraBrihaspati(date, model: brihaspatiModel)
      : null;
  final northDisplay = brihaspati == null || north == brihaspati
      ? north
      : '$north / $brihaspati';
  var modelStatus = statusCanonical;
  var modelFamily = familyTraditionalBarhaspatya;
  if (brihaspatiModel == modelMakaranda ||
      brihaspatiModel == modelGrahalaghava) {
    modelStatus = statusExperimental;
    modelFamily = familyTraditionalMeanJupiter;
  } else if (brihaspatiModel == modelModernEphemeris) {
    modelStatus = statusAstronomicalComparator;
    modelFamily = familyModernEphemeris;
  }

  return {
    'Samvatsara': south,
    'Samvatsara_South': south,
    'Samvatsara_South_Prefix': 'South',
    'Samvatsara_North': north,
    'Samvatsara_Brihaspati': brihaspati,
    'Samvatsara_Brihaspati_Model': brihaspatiModel,
    'Samvatsara_Brihaspati_Model_Status': modelStatus,
    'Samvatsara_North_Display': northDisplay,
    'Samvatsara_Gujarati': gujarati,
    'Samvatsara_Systems': {
      'south_shaka': {
        'region': 'South',
        'era': 'Shaka',
        'era_year': sakaSamvat,
        'name': south,
        'system': 'south_lunisolar_continuous',
      },
      'north_vikram': {
        'region': 'North',
        'era': 'Vikram_Chaitradi',
        'era_year': vikramSamvat,
        'name': north,
        'system': 'north_lunisolar',
      },
      'north_brihaspati': {
        'region': 'North/Classical',
        'era': 'Barhaspatya_Mean_Sign',
        'era_year': null,
        'name': brihaspati,
        'system': 'barhaspatya_mean_sign',
        'model': brihaspatiModel,
        'model_status': modelStatus,
        'model_family': modelFamily,
      },
      'gujarati_vikram': {
        'region': 'Gujarat',
        'era': 'Gujarati_Vikram',
        'era_year': gujaratiSamvat,
        'name': gujarati,
        'system': 'gujarati_lunisolar',
      },
    },
  };
}

// =============================================================================
// MAIN PANCHANGA
// =============================================================================

Map<String, Object> _dayBirth(PyDateTime d, Map<String, Object> birthData) => {
      'year': d.year,
      'month': d.month,
      'day': d.day,
      'timezone': pyMapGet(birthData, 'timezone'),
      'latitude': pyMapGet(birthData, 'latitude'),
      'longitude': pyMapGet(birthData, 'longitude'),
    };

Map<String, Object> _ghatiParts(double totalGh) {
  var norm = pyMod(totalGh, 60);
  if (norm < 0) {
    norm += 60.0;
  }
  var gh = pyInt(norm);
  final remGh = norm - gh;
  final totPl = remGh * 60.0;
  var pl = pyInt(totPl);
  final remPl = totPl - pl;
  var vp = pyRound(remPl * 60.0);
  if (vp >= 60) {
    vp = 0;
    pl += 1;
  }
  if (pl >= 60) {
    pl = 0;
    gh = pyIntMod(gh + 1, 60);
  }
  String two(int v) => v < 0
      ? '-${(-v).toString().padLeft(1, '0')}'
      : v.toString().padLeft(2, '0');
  return {
    'ghati': gh,
    'pala': pl,
    'vipala': vp,
    'formatted': '${two(gh)}:${two(pl)}:${two(vp)}',
  };
}

Map<String, Object?> getPanchanga(
  double sunLon,
  double moonLon,
  Map<String, Object> birthData,
) {
  final tithi = calculateTithi(sunLon, moonLon);
  final vara = calculateVara(birthData);
  final yoga = calculateYoga(sunLon, moonLon);
  final karana = getKarana(sunLon, moonLon);
  final nak = getNakshatraInfo(moonLon);
  final (sr, ss) = getSunriseSunset(birthData);
  final dt = getBirthDatetime(birthData);
  var relSr = sr;
  var relSs = ss;
  final PyDateTime nextSr;
  if (dt.compareTo(sr) < 0) {
    final prevDate = dt.addMicros(pyTimedeltaMicros(days: -1));
    (relSr, relSs) = getSunriseSunset(_dayBirth(prevDate, birthData));
    nextSr = sr;
  } else {
    final nextDate = dt.addMicros(pyTimedeltaMicros(days: 1));
    (nextSr, _) = getSunriseSunset(_dayBirth(nextDate, birthData));
  }

  double secs(PyDateTime a, PyDateTime b) =>
      pyTotalSeconds(a.differenceMicros(b));

  // 1. Dynamic 30-Ghati Clock (Dinamana = 30 Gh, Ratrimana = 30 Gh)
  final double total30;
  if (dt.compareTo(relSs) <= 0) {
    final dinamana = secs(relSs, relSr);
    final elapsed = secs(dt, relSr);
    total30 = dinamana > 0 ? 30.0 * (elapsed / dinamana) : 0.0;
  } else {
    final ratrimana = secs(nextSr, relSs);
    final elapsed = secs(dt, relSs);
    total30 = ratrimana > 0 ? 30.0 + 30.0 * (elapsed / ratrimana) : 30.0;
  }

  // 2. Dynamic 60-Ghati Clock (Ahoratri = 60 Gh, Sunrise to next Sunrise)
  final ahoratri = secs(nextSr, relSr);
  final elapsedAhoratri = secs(dt, relSr);
  final total60 = ahoratri > 0 ? 60.0 * (elapsedAhoratri / ahoratri) : 0.0;

  final parts30 = _ghatiParts(total30);
  final parts60 = _ghatiParts(total60);

  // Calculate Sun at Sunrise
  // dictionary for get_planets
  final srDict = <String, Object>{
    'year': relSr.year,
    'month': relSr.month,
    'day': relSr.day,
    'hour': relSr.hour,
    'minute': relSr.minute,
    'second': relSr.second,
    'timezone': pyMapGet(birthData, 'timezone'),
    'latitude': pyMapGet(birthData, 'latitude'),
    'longitude': pyMapGet(birthData, 'longitude'),
  };
  final srPlanets = getPlanets(srDict);
  final sunAtSunrise = pyMapGet(srPlanets, 'Sun');
  final moonAtSunrise = pyMapGet(srPlanets, 'Moon'); // For Sree Lagna

  Map<String, Object> gpv(Map<String, Object> p) =>
      {'ghati': p['ghati']!, 'pala': p['pala']!, 'vipala': p['vipala']!};

  return {
    'Tithi': tithi,
    'Vara': vara,
    'Nakshatra': {'name': nak.$1, 'pada': nak.$2, 'lord': nak.$3},
    'Yoga': yoga,
    'Karana': {'name': karana.$1, 'index': karana.$2},
    'Sunrise': relSr.strftime('%H:%M:%S'),
    'Sunset': relSs.strftime('%H:%M:%S'),
    'Ishtkaal': parts30['formatted'],
    'Ishtkaal_30': parts30['formatted'],
    'Ishtkaal_30_Parts': gpv(parts30),
    'Ishtkaal_60': parts60['formatted'],
    'Ishtkaal_60_Parts': gpv(parts60),
    'Ishtkaal_Parts': gpv(parts30),
    'sun_sunrise_lon': sunAtSunrise,
    'moon_sunrise_lon': moonAtSunrise,
    'sunrise_hm': (relSr.hour, relSr.minute),
    'sunrise_dt': relSr,
    'sunset_dt': relSs,
    'next_sunrise_dt': nextSr,
  };
}

bool isVishtiKarana(double sunLon, double moonLon) {
  // Vishti is the 7th Karana names (Bhadra is another name for it)
  // It occurs in half of certain tithis.
  // Total karanas = 60.
  final (_, idx) = getKarana(sunLon, moonLon);
  return const [8, 15, 22, 29, 36, 43, 50, 57].contains(idx);
}

// =============================================================================
// MUHURTA (ELECTIONAL) MATHEMATICS
// =============================================================================

/// Calculates Panchaka Rahita for determining the auspiciousness of a Muhurta
/// (time selection).
/// Sum = Tithi (1-30) + Vara (1=Sun...7=Sat) + Nakshatra (1-27) + Lagna (1-12)
/// Remainder = Sum % 9.
Map<String, Object?> calculatePanchakaRahita(
  int tithiNum,
  int varaNum,
  int nakNum,
  int lagnaNum,
) {
  final total = tithiNum + varaNum + nakNum + lagnaNum;
  final r = pyIntMod(total, 9);

  const doshas = {
    1: ('Mrityu Panchaka', 'Highly Inauspicious - Danger'),
    2: ('Agni Panchaka', 'Inauspicious - Risk of Fire/Loss'),
    4: ('Raja Panchaka', 'Inauspicious - Administrative/State Troubles'),
    6: ('Chora Panchaka', 'Inauspicious - Risk of Theft'),
    8: ('Roga Panchaka', 'Inauspicious - Disease/Illness'),
  };

  final String name;
  final String desc;
  final bool isGood;
  if (doshas.containsKey(r)) {
    (name, desc) = doshas[r]!;
    isGood = false;
  } else if (r == 0) {
    name = 'Nish-Panchaka';
    desc = 'Extremely Auspicious - Flawless';
    isGood = true;
  } else {
    // 3, 5, 7
    name = 'Shubha Panchaka';
    desc = 'Auspicious';
    isGood = true;
  }

  return {
    'sum': total,
    'remainder': r,
    'panchaka_name': name,
    'description': desc,
    'is_auspicious': isGood,
  };
}

/// Evaluates a given moment against a subset of the classical 21 Mahadoshas
/// for Muhurta. Returns a list of active doshas. If empty, the Muhurta is
/// mathematically clean of these core flaws.
List<Map<String, Object?>> check21Mahadoshas(
  Map<String, double> tPlanets,
  double ascLon,
  int ascSign,
) {
  final activeDoshas = <Map<String, Object?>>[];

  // Pre-calculate sign placements
  final signs = {
    for (final e in tPlanets.entries) e.key: getSign(e.value),
  };

  int getHouse(int pSign) => pyIntMod(pSign - ascSign + 12, 12) + 1;

  final houses = {for (final e in signs.entries) e.key: getHouse(e.value)};

  // 1. Bhrigu Shatka (Venus in 6th house is an absolute flaw for marriages/starts)
  if (houses['Venus'] == 6) {
    activeDoshas.add({
      'name': 'Bhrigu Shatka',
      'desc': 'Venus in 6th House. Disastrous for partnerships.',
      'severity': 'High',
    });
  }

  // 2. Kujasthama (Mars in 8th house)
  if (houses['Mars'] == 8) {
    activeDoshas.add({
      'name': 'Kujasthama',
      'desc': 'Mars in 8th House. Indicates accidents or sudden breaks.',
      'severity': 'High',
    });
  }

  // 3. Karthari Dosha (Malefics in 12th and 2nd houses flanking the Lagna)
  const malefics = ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'];
  final hasMalefic2nd = malefics.any((m) => houses[m] == 2);
  final hasMalefic12th = malefics.any((m) => houses[m] == 12);
  if (hasMalefic2nd && hasMalefic12th) {
    activeDoshas.add({
      'name': 'Karthari Dosha',
      'desc': 'Lagna is hemmed between malefics in 2nd and 12th.',
      'severity': 'High',
    });
  }

  // 4. Sagraha Chandra (Moon conjunct any planet)
  if (signs.containsKey('Moon')) {
    final mSign = signs['Moon'];
    final conjunct = [
      for (final e in signs.entries)
        if (e.key != 'Moon' &&
            !const ['Rahu', 'Ketu'].contains(e.key) &&
            e.value == mSign)
          e.key,
    ];
    if (conjunct.isNotEmpty) {
      activeDoshas.add({
        'name': 'Sagraha Chandra',
        'desc':
            'Moon conjunct ${conjunct.join(', ')}. Mental stress/instability.',
        'severity': 'Medium',
      });
    }
  }

  // 5. Udayasta Shuddhi constraint (1st and 7th house should ideally be
  // benefic or empty)
  final maleficsIn17 = [
    for (final m in malefics)
      if (const [1, 7].contains(houses[m])) m,
  ];
  if (maleficsIn17.isNotEmpty) {
    activeDoshas.add({
      'name': 'Udayasta Ashuddhi',
      'desc': 'Malefics ${maleficsIn17.join(', ')} in Ascendant or 7th house.',
      'severity': 'Medium',
    });
  }

  return activeDoshas;
}

/// Calculates Kunda Lagna for Birth Time Rectification.
/// Formula: (Ascendant Longitude in Degrees * 81) % 360.
/// The resulting point must fall in the Birth Nakshatra or its trines
/// (1, 10, 19). Precision: 9 Decimals.
Map<String, Object?> calculateKundaLagna(double ascLon) {
  final kundaVal = pyMod(ascLon * 81.0, 360);

  // Identify Nakshatra
  final (nakName, pada, lord) = getNakshatraInfo(kundaVal);

  return {
    'kunda_longitude': kundaVal,
    'nakshatra': nakName,
    'pada': pada,
    'lord': lord,
    'formula': '(Asc * 81) % 360',
  };
}

abstract final class PanchangaEngine {
  static Map<String, Object?> calculateTithi(double sunLon, double moonLon) =>
      _calculateTithi(sunLon, moonLon);

  static (String, int) getKarana(double sunLon, double moonLon) =>
      _getKarana(sunLon, moonLon);

  static Map<String, Object?> calculateYoga(double sunLon, double moonLon) =>
      _calculateYoga(sunLon, moonLon);

  static (String, int, String) getNakshatraInfo(double moonLon) =>
      _getNakshatraInfo(moonLon);

  static Map<String, Object?> calculateVara(
    Map<String, Object> birthData, [
    SunService? sunService,
  ]) {
    final PyDateTime sr;
    if (sunService != null) {
      (sr, _) = sunService.getSunriseSunset(birthData);
    } else {
      (sr, _) = getSunriseSunset(birthData);
    }
    return _varaFrom(sr, birthData);
  }

  static Map<String, Object?> getSamvat(int y, int m) => _getSamvat(y, m);

  static int resolveChaitradiVikramSamvat(
    PyDateTime amantaMonthStart,
    int amantaIndex,
  ) =>
      _resolveChaitradiVikramSamvat(amantaMonthStart, amantaIndex);

  static Map<String, Object?> resolveEraYearsFromAmantaContext(
    PyDateTime amantaMonthStart,
    int amantaIndex,
  ) =>
      _resolveEraYearsFromAmantaContext(amantaMonthStart, amantaIndex);

  static Map<String, Object?>? eraYearsFromHinduCalendar(
    Map<String, Object?>? calendar,
  ) =>
      _eraYearsFromHinduCalendar(calendar);

  static String getSamvatsara(int v) => _getSamvatsara(v);

  static String getSamvatsaraSouth(int v) => _getSamvatsaraSouth(v);

  static String getSamvatsaraNorth(int v) => _getSamvatsaraNorth(v);

  static String getSamvatsaraGujarati(int v) => _getSamvatsaraGujarati(v);

  static String getSamvatsaraBrihaspati(Object date, {String? model}) =>
      _getSamvatsaraBrihaspati(date, model: model);

  static Map<String, Object?> buildSamvatsaraCalendarFields(
    int vikramSamvat,
    Object? sakaSamvat,
    int gujaratiSamvat, {
    Object? date,
    String? model,
  }) =>
      _buildSamvatsaraCalendarFields(
        vikramSamvat,
        sakaSamvat,
        gujaratiSamvat,
        date: date,
        model: model,
      );

  static int getKaliSamvat(int v) => _getKaliSamvat(v);

  static int getGujaratiSamvat(int v, int m) => _getGujaratiSamvat(v, m);

  static String getRitu(double s) => _getRitu(s);

  static String getAyana(double s) => _getAyana(s);

  static bool isVishtiKarana(double s, double m) => _isVishtiKarana(s, m);

  static Map<String, Object?> calculatePanchakaRahita(
    int t,
    int v,
    int n,
    int l,
  ) =>
      _calculatePanchakaRahita(t, v, n, l);
}

// Top-level aliases so the static members can delegate to the same-named
// module functions.
const _calculateTithi = calculateTithi;
const _getKarana = getKarana;
const _calculateYoga = calculateYoga;
const _getNakshatraInfo = getNakshatraInfo;
const _getSamvat = getSamvat;
const _resolveChaitradiVikramSamvat = resolveChaitradiVikramSamvat;
const _resolveEraYearsFromAmantaContext = resolveEraYearsFromAmantaContext;
const _eraYearsFromHinduCalendar = eraYearsFromHinduCalendar;
const _getSamvatsara = getSamvatsara;
const _getSamvatsaraSouth = getSamvatsaraSouth;
const _getSamvatsaraNorth = getSamvatsaraNorth;
const _getSamvatsaraGujarati = getSamvatsaraGujarati;
const _getSamvatsaraBrihaspati = getSamvatsaraBrihaspati;
const _buildSamvatsaraCalendarFields = buildSamvatsaraCalendarFields;
const _getKaliSamvat = getKaliSamvat;
const _getGujaratiSamvat = getGujaratiSamvat;
const _getRitu = getRitu;
const _getAyana = getAyana;
const _isVishtiKarana = isVishtiKarana;
const _calculatePanchakaRahita = calculatePanchakaRahita;
