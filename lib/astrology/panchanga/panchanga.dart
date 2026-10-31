/// The Python-shaped panchanga helpers of `astrology/panchanga/panchanga.py`
/// (733e3fd) that the report generator (`main.py`) calls.
///
/// These are the report's own small helpers over the astrology ephemeris
/// (instantaneous tithi/yoga/karana indices from two longitudes, the
/// 30/60-ghati Ishtkaal clock, the era-year and Samvatsara labels of the
/// birth calendar block, Kunda Lagna and the Muhurta Mahadosha checks).
/// The app's panchang (tithi windows, festivals, vrats, muhurta tables) is
/// the separate `lib/src` engine checked against panchang-core; nothing
/// here replaces or changes it.
library;

import '../astronomy/ephemeris.dart' show getPlanets;
import '../astronomy/sun_times.dart'
    show getBirthDatetime, getSunriseSunset, pyDateAddDays, pyDateOf;
import '../core/constants.dart';
import '../core/core.dart' show getSign, normalize;
import '../core/enums.dart';
import '../core/py_compat.dart';
import '../dasha/mudda.dart' show getNakshatraInfo;

export '../dasha/mudda.dart' show getNakshatraInfo;

/// get_karana: (name, 1-based index of the 60 half-tithis).
(String, int) getKarana(double sunLon, double moonLon) {
  final t = normalize(moonLon - sunLon);
  final n = (pyInt(t / 6) + 1) > 60 ? 60 : pyInt(t / 6) + 1;
  return (sthiraKaranas[n] ?? charaKaranas[pyIntMod(n - 2, 7)], n);
}

Map<String, Object?> calculateTithi(double sunLon, double moonLon) {
  final diff = normalize(moonLon - sunLon);
  final n = pyInt(diff / 12) + 1;
  final tithi = Tithi.of(n);
  final paksha = tithi.getPaksha();
  return {
    'index': n,
    'name': tithi.getName(),
    'paksha': paksha == Paksha.shukla ? 'Shukla' : 'Krishna',
    'paksha_name': paksha.getName(),
    'fraction_left': 1.0 - (pyMod(diff, 12) / 12.0),
  };
}

Map<String, Object?> calculateYoga(double sunLon, double moonLon) {
  final raw = pyInt(normalize(sunLon + moonLon) / 13.3333333333);
  final i = raw > 26 ? 26 : raw;
  return {'index': i + 1, 'name': yogaNames[i]};
}

Map<String, Object?> calculateVara(Map<String, Object> birth) {
  final (sr, _) = getSunriseSunset(birth);
  final dt = getBirthDatetime(birth);
  final back = dt.timestamp().truncate() < sr.timestamp().truncate();
  final actual = back ? dt.addMicros(-86400000000) : dt;
  final v = (actual.weekday() + 1) % 7;
  return {'index': v, 'name': Vara.of(v).getName()};
}

String getAyana(double sunLon) =>
    90 <= sunLon && sunLon < 270 ? 'Southward Course' : 'Northward Course';

String getRitu(double sunLon) {
  const names = [
    'Spring',
    'Summer',
    'Monsoon',
    'Autumn',
    'Pre-winter',
    'Winter'
  ];
  return names[rituMonthMapping[pyInt(sunLon / 30)] ?? 0];
}

Map<String, Object?> getHinduMonth(double sunLon, double moonLon,
    {String paksha = 'Shukla'}) {
  final base = (pyInt(sunLon / 30) + 1) % 12;
  final am = paksha == 'Shukla' ? base : pyIntMod(base - 1, 12);
  return {
    'Amanta': hinduMonths[am],
    'Purnimanta': hinduMonths[base],
    'Amanta_Index': am,
    'Purnimanta_Index': base,
  };
}

int getKaliSamvat(int v) => v + 3044;
int getGujaratiSamvat(int v, int m) => m < 7 ? v - 1 : v;

/// resolve_era_years_from_amanta_context with a civil date (y, m, d).
Map<String, int> resolveEraYearsFromAmantaContext(
    (int, int, int) amantaMonthStart, int amantaIndex) {
  final (year, month, _) = amantaMonthStart;
  final vikram = amantaIndex >= 9 && month <= 3 ? year + 56 : year + 57;
  return {
    'Vikram_Samvat': vikram,
    'Saka_Samvat': vikram - 135,
    'Kali_Samvat': getKaliSamvat(vikram),
    'Gujarati_Samvat': getGujaratiSamvat(vikram, amantaIndex),
  };
}

String getSamvatsaraSouth(int v) => samvatsaraNames[pyIntMod(v - 135 + 11, 60)];
String getSamvatsaraNorth(int v) => samvatsaraNames[pyIntMod(v + 9, 60)];
String getSamvatsaraGujarati(int g) => samvatsaraNames[pyIntMod(g + 8, 60)];

String getSamvatsaraBrihaspati((int, int, int) date) {
  final (year, month, day) = date;
  final eff = month * 100 + day >= 421 ? year : year - 1;
  return samvatsaraNames[pyIntMod(eff - 1973, 60)];
}

/// build_samvatsara_calendar_fields with the default (classical_ss) model.
Map<String, Object?> buildSamvatsaraCalendarFields(
    int vikram, int saka, int gujarati, (int, int, int)? date) {
  const model = 'classical_ss';
  final south = getSamvatsaraSouth(vikram);
  final north = getSamvatsaraNorth(vikram);
  final guj = getSamvatsaraGujarati(gujarati);
  final bri = date == null ? null : getSamvatsaraBrihaspati(date);
  final northDisplay = bri == null || north == bri ? north : '$north / $bri';
  return {
    'Samvatsara': south,
    'Samvatsara_South': south,
    'Samvatsara_South_Prefix': 'South',
    'Samvatsara_North': north,
    'Samvatsara_Brihaspati': bri,
    'Samvatsara_Brihaspati_Model': model,
    'Samvatsara_Brihaspati_Model_Status': 'canonical',
    'Samvatsara_North_Display': northDisplay,
    'Samvatsara_Gujarati': guj,
    'Samvatsara_Systems': {
      'south_shaka': {
        'region': 'South',
        'era': 'Shaka',
        'era_year': saka,
        'name': south,
        'system': 'south_lunisolar_continuous',
      },
      'north_vikram': {
        'region': 'North',
        'era': 'Vikram_Chaitradi',
        'era_year': vikram,
        'name': north,
        'system': 'north_lunisolar',
      },
      'north_brihaspati': {
        'region': 'North/Classical',
        'era': 'Barhaspatya_Mean_Sign',
        'era_year': null,
        'name': bri,
        'system': 'barhaspatya_mean_sign',
        'model': model,
        'model_status': 'canonical',
        'model_family': 'traditional_barhaspatya',
      },
      'gujarati_vikram': {
        'region': 'Gujarat',
        'era': 'Gujarati_Vikram',
        'era_year': gujarati,
        'name': guj,
        'system': 'gujarati_lunisolar',
      },
    },
  };
}

String _two(int v) => v.toString().padLeft(2, '0');

Map<String, Object> _sunDict((int, int, int) d, Map<String, Object> birth) => {
      'year': d.$1,
      'month': d.$2,
      'day': d.$3,
      'timezone': birth['timezone']!,
      'latitude': birth['latitude']!,
      'longitude': birth['longitude']!,
    };

/// get_panchanga: the instantaneous five limbs, sunrise/sunset of the
/// Hindu day and the Ishtkaal (ghati) clocks. Datetimes are [PyDateTime].
Map<String, Object?> getPanchanga(
    double sunLon, double moonLon, Map<String, Object> birth) {
  final tithi = calculateTithi(sunLon, moonLon);
  final vara = calculateVara(birth);
  final yoga = calculateYoga(sunLon, moonLon);
  final karana = getKarana(sunLon, moonLon);
  final nak = getNakshatraInfo(moonLon);
  final (sr, ss) = getSunriseSunset(birth);
  final dt = getBirthDatetime(birth);
  var relSr = sr;
  var relSs = ss;
  PyDateTime nextSr;
  if (dt.compareTo(sr) < 0) {
    (relSr, relSs) =
        getSunriseSunset(_sunDict(pyDateAddDays(pyDateOf(dt), -1), birth));
    nextSr = sr;
  } else {
    (nextSr, _) =
        getSunriseSunset(_sunDict(pyDateAddDays(pyDateOf(dt), 1), birth));
  }
  double secs(PyDateTime a, PyDateTime b) =>
      pyTotalSeconds(a.differenceMicros(b));

  double total30;
  if (dt.compareTo(relSs) <= 0) {
    final dina = secs(relSs, relSr);
    final el = secs(dt, relSr);
    total30 = dina > 0 ? 30.0 * (el / dina) : 0.0;
  } else {
    final ratri = secs(nextSr, relSs);
    final el = secs(dt, relSs);
    total30 = ratri > 0 ? 30.0 + 30.0 * (el / ratri) : 30.0;
  }
  final aho = secs(nextSr, relSr);
  final elA = secs(dt, relSr);
  final total60 = aho > 0 ? 60.0 * (elA / aho) : 0.0;

  Map<String, Object> parts(double total) {
    var norm = pyMod(total, 60);
    if (norm < 0) {
      norm += 60.0;
    }
    var gh = pyInt(norm);
    final totPl = (norm - gh) * 60.0;
    var pl = pyInt(totPl);
    var vp = pyRound((totPl - pl) * 60.0);
    if (vp >= 60) {
      vp = 0;
      pl += 1;
    }
    if (pl >= 60) {
      pl = 0;
      gh = (gh + 1) % 60;
    }
    return {
      'ghati': gh,
      'pala': pl,
      'vipala': vp,
      'formatted': '${_two(gh)}:${_two(pl)}:${_two(vp)}',
    };
  }

  final p30 = parts(total30);
  final p60 = parts(total60);
  Map<String, Object> ghp(Map<String, Object> p) =>
      {'ghati': p['ghati']!, 'pala': p['pala']!, 'vipala': p['vipala']!};
  final srPlanets = getPlanets({
    'year': relSr.year,
    'month': relSr.month,
    'day': relSr.day,
    'hour': relSr.hour,
    'minute': relSr.minute,
    'second': relSr.second,
    'timezone': birth['timezone']!,
    'latitude': birth['latitude']!,
    'longitude': birth['longitude']!,
  });
  return {
    'Tithi': tithi,
    'Vara': vara,
    'Nakshatra': {'name': nak.$1, 'pada': nak.$2, 'lord': nak.$3},
    'Yoga': yoga,
    'Karana': {'name': karana.$1, 'index': karana.$2},
    'Sunrise': relSr.strftime('%H:%M:%S'),
    'Sunset': relSs.strftime('%H:%M:%S'),
    'Ishtkaal': p30['formatted'],
    'Ishtkaal_30': p30['formatted'],
    'Ishtkaal_30_Parts': ghp(p30),
    'Ishtkaal_60': p60['formatted'],
    'Ishtkaal_60_Parts': ghp(p60),
    'Ishtkaal_Parts': ghp(p30),
    'sun_sunrise_lon': srPlanets['Sun'],
    'moon_sunrise_lon': srPlanets['Moon'],
    'sunrise_hm': [relSr.hour, relSr.minute],
    'sunrise_dt': relSr,
    'sunset_dt': relSs,
    'next_sunrise_dt': nextSr,
  };
}

bool isVishtiKarana(double sunLon, double moonLon) => const [
      8,
      15,
      22,
      29,
      36,
      43,
      50,
      57
    ].contains(getKarana(sunLon, moonLon).$2);

Map<String, Object?> calculatePanchakaRahita(
    int tithi, int vara, int nak, int lagna) {
  final total = tithi + vara + nak + lagna;
  final r = total % 9;
  const doshas = {
    1: ('Mrityu Panchaka', 'Highly Inauspicious - Danger'),
    2: ('Agni Panchaka', 'Inauspicious - Risk of Fire/Loss'),
    4: ('Raja Panchaka', 'Inauspicious - Administrative/State Troubles'),
    6: ('Chora Panchaka', 'Inauspicious - Risk of Theft'),
    8: ('Roga Panchaka', 'Inauspicious - Disease/Illness'),
  };
  String name;
  String desc;
  bool good;
  if (doshas.containsKey(r)) {
    (name, desc) = doshas[r]!;
    good = false;
  } else if (r == 0) {
    name = 'Nish-Panchaka';
    desc = 'Extremely Auspicious - Flawless';
    good = true;
  } else {
    name = 'Shubha Panchaka';
    desc = 'Auspicious';
    good = true;
  }
  return {
    'sum': total,
    'remainder': r,
    'panchaka_name': name,
    'description': desc,
    'is_auspicious': good,
  };
}

List<Map<String, Object?>> check21Mahadoshas(
    Map<String, double> tPlanets, double ascLon, int ascSign) {
  final out = <Map<String, Object?>>[];
  final signs = {for (final e in tPlanets.entries) e.key: getSign(e.value)};
  final houses = {
    for (final e in signs.entries)
      e.key: pyIntMod(e.value - ascSign + 12, 12) + 1
  };
  if (houses['Venus'] == 6) {
    out.add({
      'name': 'Bhrigu Shatka',
      'desc': 'Venus in 6th House. Disastrous for partnerships.',
      'severity': 'High',
    });
  }
  if (houses['Mars'] == 8) {
    out.add({
      'name': 'Kujasthama',
      'desc': 'Mars in 8th House. Indicates accidents or sudden breaks.',
      'severity': 'High',
    });
  }
  const malefics = ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'];
  if (malefics.any((m) => houses[m] == 2) &&
      malefics.any((m) => houses[m] == 12)) {
    out.add({
      'name': 'Karthari Dosha',
      'desc': 'Lagna is hemmed between malefics in 2nd and 12th.',
      'severity': 'High',
    });
  }
  if (signs.containsKey('Moon')) {
    final m = signs['Moon'];
    final conj = [
      for (final e in signs.entries)
        if (e.key != 'Moon' &&
            e.key != 'Rahu' &&
            e.key != 'Ketu' &&
            e.value == m)
          e.key,
    ];
    if (conj.isNotEmpty) {
      out.add({
        'name': 'Sagraha Chandra',
        'desc': 'Moon conjunct ${conj.join(', ')}. Mental stress/instability.',
        'severity': 'Medium',
      });
    }
  }
  final in17 = [
    for (final m in malefics)
      if (houses[m] == 1 || houses[m] == 7) m,
  ];
  if (in17.isNotEmpty) {
    out.add({
      'name': 'Udayasta Ashuddhi',
      'desc': 'Malefics ${in17.join(', ')} in Ascendant or 7th house.',
      'severity': 'Medium',
    });
  }
  return out;
}

Map<String, Object?> calculateKundaLagna(double ascLon) {
  final k = pyMod(ascLon * 81.0, 360);
  final (n, p, l) = getNakshatraInfo(k);
  return {
    'kunda_longitude': k,
    'nakshatra': n,
    'pada': p,
    'lord': l,
    'formula': '(Asc * 81) % 360',
  };
}
