import 'package:intl/intl.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/engine/almanac/day_context.dart';
import 'package:nirnay_flutter/src/engine/almanac/gowri_engine.dart';
import 'package:nirnay_flutter/src/engine/almanac/electional_engine.dart';
import 'package:nirnay_flutter/src/engine/almanac/shraddha_engine.dart';
import 'package:nirnay_flutter/src/engine/almanac/special_yoga_engine.dart';
import 'package:nirnay_flutter/src/engine/muhurta_engine.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';

/// Assembles the day-level fields that panchang-core exposes beyond the
/// original five-limb card. Yoga, direction, and shraddha membership maps
/// are merged in by the caller when those engines have run.
Map<String, dynamic> buildAlmanacLayer({
  required JmeEph jme,
  required SunService sunService,
  required Map<String, dynamic> snapshot,
  required DateTime moment,
  required double latitude,
  required double longitude,
  List<Map<String, dynamic>> festivals = const [],
  List<Map<String, dynamic>> vrats = const [],
  bool eclipseToday = false,
  Map<String, dynamic>? karmakalaDetails,
}) {
  final ctx =
      snapshot['Resolution_Context'] as Map<String, dynamic>? ?? const {};
  final sunriseJd = (ctx['sunrise_jd'] as num?)?.toDouble() ?? 0;
  final sunsetJd = (ctx['sunset_jd'] as num?)?.toDouble() ?? 0;
  final nextSunriseJd = (ctx['next_sunrise_jd'] as num?)?.toDouble() ?? 0;
  final tithi = snapshot['Tithi'] as Map<String, dynamic>? ?? const {};
  final nakshatra = snapshot['Nakshatra'] as Map<String, dynamic>? ?? const {};
  final yoga = snapshot['Yoga'] as Map<String, dynamic>? ?? const {};
  final karana = snapshot['Karana'] as Map<String, dynamic>? ?? const {};
  final vara = snapshot['Vara'] as Map<String, dynamic>? ?? const {};
  final hindu = snapshot['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};

  final sunrise = jme.jdToUtcDateTime(sunriseJd).toLocal();
  final sunset = jme.jdToUtcDateTime(sunsetJd).toLocal();
  final nextSunrise = jme.jdToUtcDateTime(nextSunriseJd).toLocal();
  final momentJd = _toJd(jme, moment);
  final ayanamsa = jme.bindings.jme_get_ayanamsa(momentJd);
  final sunLonNow = sunService.getBodyLongitude(momentJd, JME_BODY_SUN);
  final moonLonNow = sunService.getBodyLongitude(momentJd, JME_BODY_MOON);
  final sunLonRise = sunService.getBodyLongitude(sunriseJd, JME_BODY_SUN);
  final moonLonRise = sunService.getBodyLongitude(sunriseJd, JME_BODY_MOON);
  final jupiter = sunService.getBodyLongitude(momentJd, JME_BODY_JUPITER);
  final venus = sunService.getBodyLongitude(momentJd, JME_BODY_VENUS);

  final nakIndex = ((nakshatra['index'] as num?)?.toInt() ?? 1) - 1;
  final nowNak = (moonLonNow / (360.0 / 27.0)).floor() % 27;
  final nowTithi =
      (DayContextEngine.fractionRemaining(sunLonNow, moonLonNow) >= 0)
          ? ((_norm(moonLonNow - sunLonNow) / 12.0).floor() + 1)
          : 1;
  final nowYoga = (_norm(sunLonNow + moonLonNow) / (360.0 / 27.0)).floor();
  final nowKarana = (_norm(moonLonNow - sunLonNow) / 6.0).floor() + 1;
  final weekday = (vara['index'] as num?)?.toInt() ?? (sunrise.weekday % 7);

  final muhurta = MuhurtaEngine(jme);
  final ascNow =
      muhurta.getAscendantSiderealAtJd(momentJd, latitude, longitude, ayanamsa);
  final ascSign = (ascNow / 30.0).floor() % 12;

  final solar = sunService.getSolarTransitsJd(sunriseJd, latitude, longitude);
  final noonJd = solar['solar_noon'];
  final sandhya = _sandhya(
    jme,
    sunriseJd: sunriseJd,
    sunsetJd: sunsetJd,
    nextSunriseJd: nextSunriseJd,
    noonJd: noonJd,
  );
  final prahara = _prahara(jme, sunriseJd, sunsetJd, nextSunriseJd);
  final shraddhaKala = _shraddhaKala(jme, sunriseJd, sunsetJd);
  final measures = DayContextEngine.dayNightMeasures(
    sunrise: sunrise,
    sunset: sunset,
    nextSunrise: nextSunrise,
  );
  final phaseNow = DayContextEngine.moonPhase(sunLonNow, moonLonNow);
  final phaseRise = DayContextEngine.moonPhase(sunLonRise, moonLonRise);
  final tithiStart = (ctx['tithi_start_jd'] as num?)?.toDouble();
  final tithiEnd = (ctx['tithi_end_jd'] as num?)?.toDouble();
  final observance = (tithiStart != null && tithiEnd != null)
      ? DayContextEngine.tithiObservance(
          tithiNumber: (tithi['index'] as num?)?.toInt() ?? 1,
          tithiStartJd: tithiStart,
          tithiEndJd: tithiEnd,
          sunriseJd: sunriseJd,
          nextSunriseJd: nextSunriseJd,
          prevTithiEndJd: tithiStart,
        )
      : null;

  final pradoshaStart = sunsetJd;
  final pradoshaEnd = sunsetJd + ((nextSunriseJd - sunsetJd) / 15.0) * 3.0;
  final nishitaStart = sunsetJd + ((nextSunriseJd - sunsetJd) / 15.0) * 7.0;
  final nishitaEnd = nishitaStart + ((nextSunriseJd - sunsetJd) / 15.0);
  final parana = DayContextEngine.vrataParana(
    tithiNumber: (tithi['index'] as num?)?.toInt() ?? 1,
    paksha: tithi['paksha']?.toString() ?? '',
    tithiStartJd: tithiStart ?? sunriseJd,
    tithiEndJd: tithiEnd ?? nextSunriseJd,
    sunriseJd: sunriseJd,
    sunsetJd: sunsetJd,
    nextSunriseJd: nextSunriseJd,
    moonriseJd: (snapshot['Moonrise_JD'] as num?)?.toDouble(),
    pradoshaStartJd: pradoshaStart,
    pradoshaEndJd: pradoshaEnd,
    nishitaStartJd: nishitaStart,
    nishitaEndJd: nishitaEnd,
  );
  if (parana != null && parana['parana_after_jd'] is num) {
    parana['parana_after'] = OutputFormatter.formatJdTime(
      jme,
      (parana['parana_after_jd'] as num).toDouble(),
    );
  }

  final gowri = GowriEngine.calculateGowri(
    sunrise: sunrise,
    sunset: sunset,
    nextSunrise: nextSunrise,
    weekdayIndex: weekday,
  );
  final kala = GowriEngine.calculateKalaVela(
    sunrise: sunrise,
    sunset: sunset,
    nextSunrise: nextSunrise,
    weekdayIndex: weekday,
  );

  final ritu = (hindu['Nirayana_Ritu'] ?? hindu['Ritu'] ?? '').toString();
  final guidance = DayContextEngine.mahadiksha(
    adhikaMasa: hindu['Is_Adhika'] == true,
    varshaRitu: ritu.toLowerCase().contains('varsha'),
    guruAsta: DayContextEngine.combust(sunLonNow, jupiter, 11),
    shukraAsta: DayContextEngine.combust(sunLonNow, venus, 10),
    eclipseException: eclipseToday,
  );

  final tenfold = karmakalaDetails?['day_night_tenfold_kala_division'];
  final lagnaTable = muhurta.calculateLagnaTable(
    sunrise,
    sunset,
    nextSunrise,
    ayanamsa,
    latitude,
    longitude,
  );
  final yogas = buildSpecialYogaPayload(
    jdStart: sunriseJd,
    jdEnd: nextSunriseJd,
    weekdayIndex: weekday,
    tithiNumber: (tithi['index'] as num?)?.toInt() ?? 1,
    moonLongitude: (jd) => sunService.getBodyLongitude(jd, JME_BODY_MOON),
    sunLongitude: (jd) => sunService.getBodyLongitude(jd, JME_BODY_SUN),
    lagnaTable: lagnaTable,
    hinduMonth: hindu,
    currentJd: momentJd,
  );
  final dayOrigin = DateTime(sunrise.year, sunrise.month, sunrise.day);
  final screening = buildElectionalPayload(
    weekdayIndex: weekday,
    tithiNumber: nowTithi,
    sunriseTithiNumber: (tithi['index'] as num?)?.toInt() ?? nowTithi,
    nakshatraIndex: nowNak,
    sunriseNakshatraIndex: nakIndex < 0 ? 0 : nakIndex,
    lagnaSignIndex: ascSign,
    moonSignIndex: (moonLonNow / 30).floor() % 12,
    yogaIndex: (yoga['index'] as num?)?.toInt() ?? (nowYoga + 1),
    yogaName: yoga['name']?.toString() ?? OutputFormatter.yogaName(nowYoga),
    karanaName: OutputFormatter.karanaName(nowKarana),
    isKrishnaPaksha: (tithi['paksha']?.toString() ?? '') == 'Krishna',
    sunriseDecimalHours: _decimalHours(dayOrigin, sunrise),
    sunsetDecimalHours: _decimalHours(dayOrigin, sunset),
    nextSunriseDecimalHours: _decimalHours(dayOrigin, nextSunrise),
    currentTimeDecimalHours: _decimalHours(dayOrigin, moment.toLocal()),
    tithiEndJd: tithiEnd ?? nextSunriseJd,
    jdStart: sunriseJd,
    jdEnd: nextSunriseJd,
    currentJd: momentJd,
    moonLongitude: moonLonNow,
    sunLongitude: sunLonNow,
    moonLongitudeAt: (jd) => sunService.getBodyLongitude(jd, JME_BODY_MOON),
    planetLongitudes: {
      'Sun': sunLonNow,
      'Moon': moonLonNow,
      'Jupiter': jupiter,
      'Venus': venus,
    },
    bhadraPeriods: (snapshot['Bhadra'] as List?)
        ?.whereType<Map<dynamic, dynamic>>()
        .map(Map<String, dynamic>.from)
        .toList(),
    sunriseDisplay: OutputFormatter.formatJdTime(jme, sunriseJd),
    sunsetDisplay: OutputFormatter.formatJdTime(jme, sunsetJd),
    nextSunriseDisplay: OutputFormatter.formatJdTime(jme, nextSunriseJd),
    currentTimeDisplay: DateFormat('hh:mm:ss a').format(moment.toLocal()),
    date: DateFormat('yyyy-MM-dd').format(dayOrigin),
  );
  final shraddha = _resolveShraddha(
    date: dayOrigin,
    snapshot: snapshot,
    hindu: hindu,
    festivals: festivals,
    vrats: vrats,
    kala: shraddhaKala,
  );

  return {
    'festivals': festivals,
    'vrats': vrats,
    'Ishtkaal': DayContextEngine.ishtkaal(sunrise, moment),
    'Ayanamsa': 'LAHIRI (Chitra Paksha)',
    'Ayanamsa_Degree': '${ayanamsa.toStringAsFixed(6)}°',
    'sun_sunrise_lon': '${sunLonRise.toStringAsFixed(4)}°',
    'moon_sunrise_lon': '${moonLonRise.toStringAsFixed(4)}°',
    'tithi_fraction_left':
        '${(DayContextEngine.fractionRemaining(sunLonRise, moonLonRise) * 100).toStringAsFixed(1)}% remaining at sunrise',
    'Moon_Phase_At_Sunrise': phaseRise,
    'Current_Moon_Phase_At_Input_Now': phaseNow,
    'Day_Night_Measures': measures,
    'sunrise_limbs': {
      'nakshatra_pada': nakshatra['pada'],
      'nakshatra_lord': DayContextEngine.nakshatraLord(nakIndex),
      'tithi_end':
          tithiEnd == null ? null : OutputFormatter.formatJdTime(jme, tithiEnd),
    },
    'current_panchang': {
      'tithi': nowTithi,
      'tithi_name': OutputFormatter.tithiNameEn(nowTithi),
      'nakshatra_name': OutputFormatter.nakshatraName(nowNak),
      'nakshatra_pada': ((moonLonNow % (360 / 27)) / (360 / 108)).floor() + 1,
      'nakshatra_lord': DayContextEngine.nakshatraLord(nowNak),
      'yoga_name': OutputFormatter.yogaName(nowYoga),
      'karana_name': OutputFormatter.karanaName(nowKarana),
      'is_vishti': const {8, 15, 22, 29, 36, 43, 50, 57}.contains(nowKarana),
      'sun_sign': OutputFormatter.signName((sunLonNow / 30).floor() % 12),
      'moon_sign': OutputFormatter.signName((moonLonNow / 30).floor() % 12),
      'lagna': OutputFormatter.signName(ascSign),
      'lagna_longitude': ascNow,
    },
    'Kunda_Lagna': DayContextEngine.kundaLagna(ascNow),
    'Sandhya': sandhya,
    'Prahara_Full_Day': prahara,
    'Gowri_Panchangam': gowri,
    'Kala_Vela': kala,
    'Shraddha_Kala': shraddhaKala,
    'Shannavati_Shraddha': shraddha,
    'Mahadiksha_Guidance': guidance,
    'Tithi_Observance_Analysis': observance,
    'Vrata_Parana': parana,
    'Bhadra': snapshot['Bhadra'],
    if (tenfold != null) 'DayNight_Tenfold_Kala_Division': tenfold,
    ...yogas,
    ...screening,
  };
}

Map<String, dynamic> _sandhya(
  JmeEph jme, {
  required double sunriseJd,
  required double sunsetJd,
  required double nextSunriseJd,
  double? noonJd,
}) {
  final nightSeconds = (nextSunriseJd - sunsetJd) * 86400.0;
  final nightGhati = nightSeconds / 30.0;
  final sandhyaSeconds = 3.0 * nightGhati;
  const halfMadhyahna = 1.5 * 24.0 * 60.0;
  final noon = noonJd ?? (sunriseJd + sunsetJd) / 2.0;
  Map<String, dynamic> window(String name, double start, double end) => {
        'name': name,
        'start': OutputFormatter.formatJdTime(jme, start),
        'end': OutputFormatter.formatJdTime(jme, end),
        'start_iso': OutputFormatter.formatJdIso(jme, start),
        'end_iso': OutputFormatter.formatJdIso(jme, end),
        'start_jd': start,
        'end_jd': end,
        'duration_seconds': (end - start) * 86400.0,
      };
  return {
    'source': 'Published Panchang dynamic night-ghati Sandhya convention',
    'calculation_basis': 'dynamic_ratrimana_30_ghati_sandhya',
    'sandhya_ghatikas': 3.0,
    'pratah_sandhya': window(
        'Pratah Sandhya', sunriseJd - sandhyaSeconds / 86400.0, sunriseJd),
    'madhyahna_sandhya': window(
      'Madhyahna Sandhya',
      noon - halfMadhyahna / 86400.0,
      noon + halfMadhyahna / 86400.0,
    ),
    'sayahna_sandhya':
        window('Sayam Sandhya', sunsetJd, sunsetJd + sandhyaSeconds / 86400.0),
  };
}

List<Map<String, dynamic>> _prahara(
  JmeEph jme,
  double sunriseJd,
  double sunsetJd,
  double nextSunriseJd,
) {
  const dayNames = [
    'Pratah Prahara',
    'Sangava Prahara',
    'Madhyahna Prahara',
    'Aparahna Prahara',
  ];
  const nightNames = [
    'Pradosha Prahara',
    'Nishitha Prahara',
    'Triyama Prahara',
    'Usha Prahara',
  ];
  final day = (sunsetJd - sunriseJd) / 4.0;
  final night = (nextSunriseJd - sunsetJd) / 4.0;
  final rows = <Map<String, dynamic>>[];
  for (var i = 0; i < 4; i++) {
    final start = sunriseJd + i * day;
    rows.add({
      'period': 'Day',
      'prahara_number': i + 1,
      'name': dayNames[i],
      'start': OutputFormatter.formatJdTime(jme, start),
      'end': OutputFormatter.formatJdTime(jme, start + day),
    });
  }
  for (var i = 0; i < 4; i++) {
    final start = sunsetJd + i * night;
    rows.add({
      'period': 'Night',
      'prahara_number': i + 5,
      'name': nightNames[i],
      'start': OutputFormatter.formatJdTime(jme, start),
      'end': OutputFormatter.formatJdTime(jme, start + night),
    });
  }
  return rows;
}

Map<String, dynamic> _shraddhaKala(
    JmeEph jme, double sunriseJd, double sunsetJd) {
  final muhurta = (sunsetJd - sunriseJd) / 15.0;
  Map<String, dynamic> span(String name, double from, double to) => {
        'name': name,
        'start': OutputFormatter.formatJdTime(jme, sunriseJd + from * muhurta),
        'end': OutputFormatter.formatJdTime(jme, sunriseJd + to * muhurta),
        'start_jd': sunriseJd + from * muhurta,
        'end_jd': sunriseJd + to * muhurta,
      };
  return {
    'kutapa': span('Kutapa (muhurta 8)', 7, 8),
    'rauhina': span('Rauhina (muhurta 9)', 8, 9),
    'aparahna': span('Aparahna (muhurtas 10–12)', 9, 12),
    'shraddha_panchaka': span('Shraddha span (muhurtas 8–12)', 7, 12),
  };
}

double _decimalHours(DateTime originDay, DateTime instant) {
  final origin = DateTime(originDay.year, originDay.month, originDay.day);
  return instant.difference(origin).inMicroseconds / 3600000000.0;
}

Map<String, dynamic> _resolveShraddha({
  required DateTime date,
  required Map<String, dynamic> snapshot,
  required Map<String, dynamic> hindu,
  required List<Map<String, dynamic>> festivals,
  required List<Map<String, dynamic>> vrats,
  required Map<String, dynamic> kala,
}) {
  var resolved = const <String, dynamic>{};
  try {
    resolved = resolveShannavatiForDate(
      date: date,
      today: snapshot,
      tomorrow: const <String, dynamic>{},
      resolvedFestivals: <dynamic>[...festivals, ...vrats],
      yogaWindows: snapshot['Yoga_Windows'] as List<dynamic>?,
      hinduCalendar: hindu,
    );
  } on Object {
    resolved = const {};
  }
  final memberships = <Map<String, dynamic>>[
    ...((resolved['memberships'] as List?) ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .map(Map<String, dynamic>.from),
  ];
  final seen = memberships
      .map((item) => (item['name'] ?? item['label'] ?? '').toString())
      .toSet();
  for (final item in [...festivals, ...vrats]) {
    final name = item['name']?.toString() ?? '';
    if (name.isEmpty || seen.contains(name) || !_isShraddhaObservance(name)) {
      continue;
    }
    memberships.add({
      'name': name,
      'label': name,
      'description': item['description'],
      'category': _shraddhaCategory(name),
    });
    seen.add(name);
  }
  return {
    'nominal_count': nominalShannavatiCount(),
    'category_counts': nominalCategoryCounts(),
    'is_shannavati_day': memberships.isNotEmpty,
    'membership_count_today': memberships.length,
    'shraddha_kala': resolved['shraddha_kala'] ?? kala,
    'memberships': memberships,
  };
}

bool _isShraddhaObservance(String name) {
  final lower = name.toLowerCase();
  return lower.contains('shraddha') ||
      lower.contains('manvadi') ||
      lower.contains('yuga diwas') ||
      lower.contains('pitru') ||
      lower.contains('mahalaya');
}

String _shraddhaCategory(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('manvadi')) return 'Manvadi';
  if (lower.contains('yuga')) return 'Yugadi';
  if (lower.contains('vyatipata')) return 'Vyatipata';
  if (lower.contains('vaidhriti')) return 'Vaidhriti';
  if (lower.contains('ashtaka')) return 'Ashtaka';
  if (lower.contains('anvashtaka')) return 'Anvashtaka';
  if (lower.contains('purvedyu')) return 'Purvedyu';
  if (lower.contains('sankranti')) return 'Sankranti';
  if (lower.contains('amavasya')) return 'Amavasya';
  return 'Mahalaya';
}

double _norm(double value) {
  var angle = value % 360.0;
  if (angle < 0) angle += 360.0;
  return angle;
}

double _toJd(JmeEph jme, DateTime time) {
  final utc = time.toUtc();
  final ut = utc.hour + utc.minute / 60.0 + utc.second / 3600.0;
  return jme.bindings.jme_julian_day(utc.year, utc.month, utc.day, ut, 1);
}
