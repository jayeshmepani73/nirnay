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
  List<Map<String, dynamic>>? festivals,
  List<Map<String, dynamic>>? vrats,
  bool eclipseToday = false,
  Map<String, dynamic>? karmakalaDetails,
  Map<String, dynamic>? Function(DateTime date)? fetchSnapshot,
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
  final ayanamsa = ayanamsaUt(jme, momentJd);
  final sunLonNow = sunService.getBodyLongitude(momentJd, JME_BODY_SUN);
  final moonLonNow = sunService.getBodyLongitude(momentJd, JME_BODY_MOON);
  final sunLonRise = sunService.getBodyLongitude(sunriseJd, JME_BODY_SUN);
  final moonLonRise = sunService.getBodyLongitude(sunriseJd, JME_BODY_MOON);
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
    guruAsta: false,
    shukraAsta: false,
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
    sunriseLagnaSignIndex: _lagnaSignAt(lagnaTable, sunriseJd, ascSign),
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
  final shraddha = _stampShraddhaClocks(
    jme,
    _resolveShraddha(
      date: dayOrigin,
      snapshot: snapshot,
      hindu: hindu,
      festivals: festivals ?? const [],
      vrats: vrats ?? const [],
      kala: shraddhaKala,
      fetchSnapshot: fetchSnapshot,
    ),
  );
  final dayTypes = _dayTypes(
    jme: jme,
    sunService: sunService,
    latitude: latitude,
    longitude: longitude,
    sunriseJd: sunriseJd,
    noonJd: noonJd,
  );
  final punya = _sankrantiPunyaKaal(
    jme: jme,
    ctx: ctx,
    sunriseJd: sunriseJd,
    sunsetJd: sunsetJd,
    nextSunriseJd: nextSunriseJd,
    previousSunsetJd: (ctx['previous_sunset_jd'] as num?)?.toDouble(),
  );

  return {
    if (festivals != null) 'festivals': festivals,
    if (vrats != null) 'vrats': vrats,
    'Ishtkaal': DayContextEngine.ishtkaal(
      sunrise,
      moment,
      sunset: sunset,
      nextSunrise: nextSunrise,
    ),
    'Ishtkaal_Parts': DayContextEngine.ishtkaalParts(
      sunrise,
      moment,
      sunset: sunset,
      nextSunrise: nextSunrise,
    ),
    'Ishtkaal_30': DayContextEngine.ishtkaal(
      sunrise,
      moment,
      sunset: sunset,
      nextSunrise: nextSunrise,
    ),
    'Ishtkaal_30_Parts': DayContextEngine.ishtkaal30Parts(
      sunrise: sunrise,
      moment: moment,
      sunset: sunset,
      nextSunrise: nextSunrise,
    ),
    'Ishtkaal_60': DayContextEngine.ishtkaal60(
      sunrise,
      moment,
      nextSunrise: nextSunrise,
    ),
    'Ishtkaal_60_Parts': DayContextEngine.ishtkaal60Parts(
      sunrise: sunrise,
      moment: moment,
      nextSunrise: nextSunrise,
    ),
    'Ayanamsa': 'True Chitra',
    'Ayanamsa_Degree': '${ayanamsa.toStringAsFixed(6)}°',
    'sun_sunrise_lon': '${sunLonRise.toStringAsFixed(4)}°',
    'moon_sunrise_lon': '${moonLonRise.toStringAsFixed(4)}°',
    'tithi_fraction_left':
        '${(DayContextEngine.fractionRemaining(sunLonRise, moonLonRise) * 100).toStringAsFixed(1)}% left at sunrise',
    'tithi_fraction_left_now':
        '${(DayContextEngine.fractionRemaining(sunLonNow, moonLonNow) * 100).toStringAsFixed(1)}% left now',
    'Moon_Phase_At_Sunrise': phaseRise,
    'Current_Moon_Phase_At_Input_Now': phaseNow,
    'Day_Night_Measures': measures,
    'Day_Types': dayTypes,
    'Punya_Kaal': punya,
    'Changes_Today': _changesToday(
      sunriseTithi: tithi['name']?.toString() ?? '',
      nowTithi: OutputFormatter.tithiNameEn(nowTithi),
      sunriseNakshatra: nakshatra['name']?.toString() ?? '',
      nowNakshatra: OutputFormatter.nakshatraName(nowNak),
      sunriseYoga: yoga['name']?.toString() ?? '',
      nowYoga: OutputFormatter.yogaName(nowYoga),
      sankranti: punya,
    ),
    'sunrise_panchang': {
      'sunrise_time': snapshot['sunrise'],
      'sunset_time': snapshot['sunset'],
      'tithi': (tithi['index'] as num?)?.toInt() ?? 1,
      'tithi_name': tithi['name'] ??
          OutputFormatter.tithiNameEn((tithi['index'] as num?)?.toInt() ?? 1),
      'paksha': tithi['paksha'],
      'nakshatra': nakIndex + 1,
      'nakshatra_name': nakshatra['name'],
      'nakshatra_pada': nakshatra['pada'],
      'nakshatra_lord':
          DayContextEngine.nakshatraLord(nakIndex < 0 ? 0 : nakIndex),
      'yoga': (yoga['index'] as num?)?.toInt() ?? 1,
      'yoga_name': yoga['name'],
      'karana': (karana['index'] as num?)?.toInt() ?? 1,
      'karana_name': karana['name'],
      'vara': (vara['index'] as num?)?.toInt() ?? weekday,
      'vara_name': vara['name'] ??
          const [
            'Sunday',
            'Monday',
            'Tuesday',
            'Wednesday',
            'Thursday',
            'Friday',
            'Saturday'
          ][weekday % 7],
      'sun_sign': snapshot['Sun_Sign'],
      'moon_sign': snapshot['Moon_Sign'],
      'tithi_end': _endLabel(jme, snapshot, 'Tithi_Windows', sunriseJd),
      'nakshatra_end': _endLabel(jme, snapshot, 'Nakshatra_Windows', sunriseJd),
      'yoga_end': _endLabel(jme, snapshot, 'Yoga_Windows', sunriseJd),
      'karana_end': _endLabel(jme, snapshot, 'Karana_Windows', sunriseJd),
      'fraction_left':
          '${(DayContextEngine.fractionRemaining(sunLonRise, moonLonRise) * 100).toStringAsFixed(1)}% left',
    },
    'sunrise_limbs': {
      'nakshatra_pada': nakshatra['pada'],
      'nakshatra_lord':
          DayContextEngine.nakshatraLord(nakIndex < 0 ? 0 : nakIndex),
      'tithi_end': _endLabel(jme, snapshot, 'Tithi_Windows', sunriseJd),
    },
    'current_panchang': {
      'tithi': nowTithi,
      'tithi_name': OutputFormatter.tithiNameEn(nowTithi),
      'tithi_end': _endLabel(jme, snapshot, 'Tithi_Windows', momentJd),
      'fraction_left':
          '${(DayContextEngine.fractionRemaining(sunLonNow, moonLonNow) * 100).toStringAsFixed(1)}% left',
      'nakshatra': nowNak + 1,
      'nakshatra_name': OutputFormatter.nakshatraName(nowNak),
      'nakshatra_pada': ((moonLonNow % (360 / 27)) / (360 / 108)).floor() + 1,
      'nakshatra_end': _endLabel(jme, snapshot, 'Nakshatra_Windows', momentJd),
      'nakshatra_lord': DayContextEngine.nakshatraLord(nowNak),
      'yoga': nowYoga + 1,
      'yoga_name': OutputFormatter.yogaName(nowYoga),
      'yoga_end': _endLabel(jme, snapshot, 'Yoga_Windows', momentJd),
      'karana': nowKarana,
      'karana_name': OutputFormatter.karanaName(nowKarana),
      'karana_end': _endLabel(jme, snapshot, 'Karana_Windows', momentJd),
      'is_vishti': const {8, 15, 22, 29, 36, 43, 50, 57}.contains(nowKarana),
      'sun_sign': OutputFormatter.signName((sunLonNow / 30).floor() % 12),
      'moon_sign': OutputFormatter.signName((moonLonNow / 30).floor() % 12),
      'lagna': OutputFormatter.signName(ascSign),
      'lagna_degree': '${(ascNow % 30).toStringAsFixed(2)}°',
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
    'active_now': _activeNow(
      jme: jme,
      moment: moment.toLocal(),
      momentJd: momentJd,
      sunrise: sunrise,
      sunset: sunset,
      nextSunrise: nextSunrise,
      sunriseJd: sunriseJd,
      sunsetJd: sunsetJd,
      nextSunriseJd: nextSunriseJd,
      weekday: weekday,
      snapshot: snapshot,
      current: {
        'tithi': OutputFormatter.tithiNameEn(nowTithi),
        'nakshatra':
            '${OutputFormatter.nakshatraName(nowNak)} · pada ${((moonLonNow % (360 / 27)) / (360 / 108)).floor() + 1} · ${DayContextEngine.nakshatraLord(nowNak)}',
        'yoga': OutputFormatter.yogaName(nowYoga),
        'karana': OutputFormatter.karanaName(nowKarana),
        'lagna': OutputFormatter.signName(ascSign),
        'moon':
            '${phaseNow['name']} · ${(phaseNow['illumination_percent'] as num).toStringAsFixed(0)}%',
      },
      gowri: gowri,
      kala: kala,
      sandhya: sandhya,
      punya: punya,
      karmakalaDetails: karmakalaDetails,
      lagnaTable: lagnaTable,
      yogas: yogas,
      screening: screening,
      bhadra: snapshot['Bhadra'],
    ),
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

List<Map<String, dynamic>> _activeNow({
  required JmeEph jme,
  required DateTime moment,
  required double momentJd,
  required DateTime sunrise,
  required DateTime sunset,
  required DateTime nextSunrise,
  required double sunriseJd,
  required double sunsetJd,
  required double nextSunriseJd,
  required int weekday,
  required Map<String, dynamic> snapshot,
  required Map<String, String> current,
  required Map<String, dynamic> gowri,
  required Map<String, dynamic> kala,
  required Map<String, dynamic> sandhya,
  required Map<String, dynamic>? punya,
  required Map<String, dynamic>? karmakalaDetails,
  required List<Map<String, dynamic>> lagnaTable,
  required Map<String, dynamic> yogas,
  required Map<String, dynamic> screening,
  required Object? bhadra,
}) {
  final rows = <Map<String, dynamic>>[];
  void currentRow(String label, String value, String? until) {
    if (value.isEmpty) return;
    rows.add({
      'kind': 'current',
      'label': label,
      'value': value,
      'until': until ?? '',
    });
  }

  void openRow(String label, String value, String? until) {
    if (value.isEmpty) return;
    rows.add({
      'kind': 'open',
      'label': label,
      'value': value,
      'until': until ?? '',
    });
  }

  String untilWindow(String key) {
    final windows = snapshot[key];
    if (windows is! List) return '';
    for (final raw in windows.whereType<Map<dynamic, dynamic>>()) {
      final start = (raw['start_jd'] as num?)?.toDouble();
      final end = (raw['end_jd'] as num?)?.toDouble();
      if (start == null || end == null) continue;
      if (momentJd >= start && momentJd < end) {
        return OutputFormatter.formatJdTime(jme, end);
      }
    }
    return '';
  }

  currentRow('Tithi', current['tithi'] ?? '', untilWindow('Tithi_Windows'));
  currentRow('Nakshatra', current['nakshatra'] ?? '',
      untilWindow('Nakshatra_Windows'));
  currentRow('Yoga', current['yoga'] ?? '', untilWindow('Yoga_Windows'));
  currentRow('Karana', current['karana'] ?? '', untilWindow('Karana_Windows'));

  final lagna = _rowCoveringJd(lagnaTable, momentJd);
  currentRow(
    'Lagna',
    lagna?['sign_name']?.toString() ?? current['lagna'] ?? '',
    _jdEndLabel(jme, lagna?['end_jd']),
  );
  currentRow('Moon', current['moon'] ?? '', '');

  final hora = MuhurtaEngine(jme)
      .calculateHoraTable(sunrise, sunset, nextSunrise, weekday);
  final horaRow = _rowCoveringClock(hora, moment);
  currentRow(
    'Hora',
    horaRow == null ? '' : '${horaRow['name']} · ${horaRow['period']}',
    _clockEnd(horaRow?['end']),
  );

  final choghadiya = MuhurtaEngine(jme)
      .calculateChoghadiyaTable(sunrise, sunset, nextSunrise, weekday);
  final choghadiyaRow = _rowCoveringClock(choghadiya, moment);
  currentRow(
    'Choghadiya',
    choghadiyaRow == null
        ? ''
        : '${choghadiyaRow['name']} · ${choghadiyaRow['nature']}',
    _clockEnd(choghadiyaRow?['end']),
  );

  final gowriRows = <Map<String, dynamic>>[
    ..._mapList(gowri['day']),
    ..._mapList(gowri['night']),
  ];
  final gowriRow = _rowCoveringIso(gowriRows, moment);
  currentRow(
    'Gowri',
    gowriRow == null ? '' : '${gowriRow['label']} · ${gowriRow['quality']}',
    gowriRow?['end']?.toString(),
  );

  currentRow('Prahara',
      _activePrahara(momentJd, sunriseJd, sunsetJd, nextSunriseJd), '');

  final fivefold =
      _mapList(karmakalaDetails?['day_night_tenfold_kala_division']);
  final kalaDivision = _rowCoveringJd(fivefold, momentJd);
  currentRow(
    'Kala',
    kalaDivision?['name']?.toString() ??
        kalaDivision?['name_key']?.toString() ??
        '',
    _jdEndLabel(jme, kalaDivision?['end_jd']),
  );

  if (punya != null) {
    final start = (punya['punya_kaal_start_jd'] as num?)?.toDouble();
    final end = (punya['punya_kaal_end_jd'] as num?)?.toDouble();
    final label =
        '${punya['sankranti_name']} Sankranti · ${punya['punya_kaal_type']}'
            .replaceAll('_', ' ');
    final until = _jdEndLabel(jme, end);
    if (start != null && end != null && momentJd >= start && momentJd < end) {
      openRow('Punya kaal', label, until);
    } else {
      currentRow(
        'Punya kaal',
        '$label, ${_jdEndLabel(jme, start)} to $until',
        '',
      );
    }
  }

  final disha = screening['Disha_Shool'];
  if (disha is Map) {
    currentRow('Disha Shool', 'Avoid ${disha['direction_to_avoid']}', '');
  }

  for (final entry in _namedJdWindows(karmakalaDetails)) {
    if (!_containsJd(entry.value, momentJd)) continue;
    openRow(entry.key, 'Running', _jdEndLabel(jme, entry.value['end_jd']));
  }
  for (final window in _badTimes(sunriseJd, sunsetJd, weekday)) {
    if (!_containsJd(window, momentJd)) continue;
    openRow(window['name'].toString(), 'Running',
        _jdEndLabel(jme, window['end_jd']));
  }
  for (final window in _mapList(karmakalaDetails?['dur_muhurta'])) {
    if (!_containsJd(window, momentJd)) continue;
    openRow(window['name']?.toString() ?? 'Dur Muhurta', 'Running',
        _jdEndLabel(jme, window['end_jd']));
  }
  for (final window in _mapList(karmakalaDetails?['nakshatra_periods'])) {
    if (!_containsJd(window, momentJd)) continue;
    openRow(window['name']?.toString() ?? 'Nakshatra period', 'Running',
        _jdEndLabel(jme, window['end_jd']));
  }
  for (final entry in sandhya.entries) {
    final window = entry.value;
    if (window is! Map ||
        !_containsJd(Map<String, dynamic>.from(window), momentJd)) {
      continue;
    }
    openRow(
      window['name']?.toString() ?? _title(entry.key),
      'Running',
      _jdEndLabel(jme, window['end_jd']),
    );
  }
  for (final entry in _mapListOfNamed(kala['named_kala_velas'])) {
    if (!_containsIso(entry, moment)) continue;
    openRow(entry['name'].toString(), 'Running', entry['end']?.toString());
  }
  final panchak = screening['Panchak'];
  if (panchak is Map && panchak['is_present'] == true) {
    for (final window in _mapList(panchak['windows'])) {
      if (!_containsJd(window, momentJd)) continue;
      openRow(
        'Panchak',
        window['weekday_type']?.toString() ?? 'Running',
        _jdEndLabel(jme, window['end_jd']),
      );
    }
  }
  for (final window in _mapList(bhadra)) {
    if (!_containsJd(window, momentJd)) continue;
    openRow('Bhadra', window['name']?.toString() ?? 'Vishti',
        _jdEndLabel(jme, window['end_jd']));
  }
  final specials = yogas['Special_Yogas'];
  if (specials is Map) {
    final names = <String>[];
    specials.forEach((key, value) {
      if (key == 'summary') return;
      if (value is Map && value['is_present'] == true) {
        names.add(_title(key.toString()));
      }
    });
    if (names.isNotEmpty) {
      openRow('Special yoga', names.join(', '), '');
    }
  }
  final anandadi = yogas['Anandadi_Yoga'];
  if (anandadi is Map) {
    final currentYoga = anandadi['current'];
    if (currentYoga is Map &&
        (currentYoga['name'] ?? currentYoga['yoga_name']) != null) {
      currentRow(
        'Anandadi',
        (currentYoga['name'] ?? currentYoga['yoga_name']).toString(),
        '',
      );
    }
  }

  return rows;
}

Map<String, dynamic>? _rowCoveringJd(
    List<Map<String, dynamic>> rows, double jd) {
  for (final row in rows) {
    if (_containsJd(row, jd)) return row;
  }
  return null;
}

Map<String, dynamic>? _rowCoveringClock(
    List<Map<String, dynamic>> rows, DateTime moment) {
  for (final row in rows) {
    final start = row['start'];
    final end = row['end'];
    if (start is! DateTime || end is! DateTime) continue;
    if (!moment.isBefore(start) && moment.isBefore(end)) return row;
  }
  return null;
}

Map<String, dynamic>? _rowCoveringIso(
    List<Map<String, dynamic>> rows, DateTime moment) {
  for (final row in rows) {
    if (_containsIso(row, moment)) return row;
  }
  return null;
}

bool _containsJd(Map<String, dynamic> row, double jd) {
  final start = (row['start_jd'] as num?)?.toDouble();
  final end = (row['end_jd'] as num?)?.toDouble();
  if (start == null || end == null) return false;
  return jd >= start && jd < end;
}

bool _containsIso(Map<String, dynamic> row, DateTime moment) {
  final start = _parseStamp(row['start_iso'] ?? row['start']);
  final end = _parseStamp(row['end_iso'] ?? row['end']);
  if (start == null || end == null) return false;
  return !moment.isBefore(start) && moment.isBefore(end);
}

DateTime? _parseStamp(Object? raw) {
  if (raw is DateTime) return raw;
  if (raw is! String || raw.isEmpty) return null;
  try {
    return DateFormat('dd/MM/yyyy hh:mm:ss a').parse(raw);
  } on FormatException {
    return null;
  }
}

String _jdEndLabel(JmeEph jme, Object? endJd) {
  if (endJd is! num) return '';
  return OutputFormatter.formatJdTime(jme, endJd.toDouble());
}

String _clockEnd(Object? end) {
  if (end is! DateTime) return '';
  return DateFormat('hh:mm a').format(end);
}

String _activePrahara(
  double momentJd,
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
  if (momentJd >= sunriseJd && momentJd < sunsetJd && sunsetJd > sunriseJd) {
    final index = ((momentJd - sunriseJd) / ((sunsetJd - sunriseJd) / 4))
        .floor()
        .clamp(0, 3);
    return dayNames[index];
  }
  if (momentJd >= sunsetJd &&
      momentJd < nextSunriseJd &&
      nextSunriseJd > sunsetJd) {
    final index = ((momentJd - sunsetJd) / ((nextSunriseJd - sunsetJd) / 4))
        .floor()
        .clamp(0, 3);
    return nightNames[index];
  }
  return '';
}

List<Map<String, dynamic>> _badTimes(
    double sunriseJd, double sunsetJd, int weekday) {
  final part = (sunsetJd - sunriseJd) / 8.0;
  const rahu = [8, 2, 7, 5, 6, 4, 3];
  const gulika = [7, 6, 5, 4, 3, 2, 1];
  const yama = [5, 4, 3, 2, 1, 7, 6];
  Map<String, dynamic> one(String name, int partIndex) {
    final start = sunriseJd + ((partIndex - 1) * part);
    return {'name': name, 'start_jd': start, 'end_jd': start + part};
  }

  final day = weekday.clamp(0, 6);
  return [
    one('Rahu Kaal', rahu[day]),
    one('Gulika Kaal', gulika[day]),
    one('Yamaganda', yama[day]),
  ];
}

Iterable<MapEntry<String, Map<String, dynamic>>> _namedJdWindows(
  Map<String, dynamic>? details,
) sync* {
  if (details == null) return;
  const keys = {
    'pradosha': 'Pradosha',
    'nishitha': 'Nishita',
    'brahma_muhurta': 'Brahma Muhurta',
    'abhijit': 'Abhijit',
    'vijaya': 'Vijaya',
    'godhuli': 'Godhuli',
  };
  for (final entry in keys.entries) {
    final raw = details[entry.key];
    if (raw is Map) {
      yield MapEntry(entry.value, Map<String, dynamic>.from(raw));
    }
  }
}

List<Map<String, dynamic>> _mapList(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map<dynamic, dynamic>>()
      .map(Map<String, dynamic>.from)
      .toList();
}

List<Map<String, dynamic>> _mapListOfNamed(Object? raw) {
  if (raw is! Map) return const [];
  final rows = <Map<String, dynamic>>[];
  raw.forEach((key, value) {
    if (value is! List) return;
    for (final item in value.whereType<Map<dynamic, dynamic>>()) {
      rows.add(
          {'name': _title(key.toString()), ...Map<String, dynamic>.from(item)});
    }
  });
  return rows;
}

String _title(String key) => key
    .replaceAll('_', ' ')
    .split(' ')
    .where((part) => part.isNotEmpty)
    .map((part) => part[0].toUpperCase() + part.substring(1))
    .join(' ');

Map<String, dynamic> _dayTypes({
  required JmeEph jme,
  required SunService sunService,
  required double latitude,
  required double longitude,
  required double sunriseJd,
  required double? noonJd,
}) {
  final noon = noonJd ?? sunriseJd;
  final nextNoon = sunService.getSolarTransitsJd(
      noon + 0.6, latitude, longitude)['solar_noon'];
  final apparentSeconds =
      nextNoon == null ? 86400.0 : (nextNoon - noon) * 86400.0;
  return {
    'civil_day_length_seconds': 86400.0,
    'civil_day_length': '24h 00m 00s',
    'civil_day_note': 'Midnight to the next midnight.',
    'mean_solar_day_seconds': 86400.0,
    'mean_solar_day_length': '24h 00m 00s',
    'mean_solar_day_note': 'The average solar day.',
    'apparent_solar_day_seconds': apparentSeconds,
    'apparent_solar_day_length': _clockSpan(apparentSeconds),
    'apparent_solar_day_note': 'Today’s solar noon to tomorrow’s solar noon.',
    'apparent_solar_noon': OutputFormatter.formatJdTime(jme, noon),
  };
}

Map<String, dynamic>? _sankrantiPunyaKaal({
  required JmeEph jme,
  required Map<String, dynamic> ctx,
  required double sunriseJd,
  required double sunsetJd,
  required double nextSunriseJd,
  required double? previousSunsetJd,
}) {
  final rawRashi = ctx['sankranti_rashi'];
  final sankrantiJd = (ctx['sankranti_jd'] as num?)?.toDouble();
  if (rawRashi == null || sankrantiJd == null) return null;
  final name = rawRashi is num
      ? OutputFormatter.signName(rawRashi.toInt())
      : rawRashi.toString();
  const table = {
    'Makara': (16, 16, 'Maha Punya Kaal'),
    'Karka': (16, 16, 'Maha Punya Kaal'),
    'Mesha': (10, 10, 'Punya Kaal'),
    'Tula': (10, 10, 'Punya Kaal'),
    'Vrishabha': (7, 7, 'Sadharana Punya Kaal'),
    'Mithuna': (7, 7, 'Sadharana Punya Kaal'),
    'Simha': (7, 7, 'Sadharana Punya Kaal'),
    'Kanya': (7, 7, 'Sadharana Punya Kaal'),
    'Vrischika': (7, 7, 'Sadharana Punya Kaal'),
    'Dhanu': (7, 7, 'Sadharana Punya Kaal'),
    'Kumbha': (7, 7, 'Sadharana Punya Kaal'),
    'Meena': (7, 7, 'Sadharana Punya Kaal'),
  };
  final config = table[name];
  if (config == null) return null;
  final daytime = sankrantiJd >= sunriseJd && sankrantiJd <= sunsetJd;
  final dayGhati =
      (sunsetJd - sunriseJd) > 0 ? (sunsetJd - sunriseJd) / 30.0 : 0.0;
  final previousNight = previousSunsetJd != null && sunriseJd > previousSunsetJd
      ? (sunriseJd - previousSunsetJd) / 30.0
      : ((nextSunriseJd - sunsetJd) > 0
          ? (nextSunriseJd - sunsetJd) / 30.0
          : 0.0);
  final currentNight =
      (nextSunriseJd - sunsetJd) > 0 ? (nextSunriseJd - sunsetJd) / 30.0 : 0.0;
  final beforeGhati = daytime
      ? dayGhati
      : (sankrantiJd < sunriseJd ? previousNight : currentNight);
  final afterGhati =
      daytime ? dayGhati : (sankrantiJd < sunriseJd ? dayGhati : currentNight);
  final start = sankrantiJd - (config.$1 * beforeGhati);
  var end = sankrantiJd + (config.$2 * afterGhati);
  if (!daytime) {
    if (sankrantiJd < sunriseJd) {
      end = sunriseJd + (config.$2 * afterGhati);
    } else {
      end = nextSunriseJd + (config.$2 * dayGhati);
    }
  }
  return {
    'sankranti_name': name,
    'sankranti_jd': sankrantiJd,
    'sankranti_time': OutputFormatter.formatJdTime(jme, sankrantiJd),
    'punya_kaal_type': config.$3,
    'punya_kaal_start_jd': start,
    'punya_kaal_end_jd': end,
    'start': OutputFormatter.formatJdTime(jme, start),
    'end': OutputFormatter.formatJdTime(jme, end),
    'line':
        '$name Sankranti at ${OutputFormatter.formatJdTime(jme, sankrantiJd)}. ${config.$3} ${OutputFormatter.formatJdTime(jme, start)} to ${OutputFormatter.formatJdTime(jme, end)}.',
  };
}

List<String> _changesToday({
  required String sunriseTithi,
  required String nowTithi,
  required String sunriseNakshatra,
  required String nowNakshatra,
  required String sunriseYoga,
  required String nowYoga,
  required Map<String, dynamic>? sankranti,
}) =>
    [
      'Tithi at sunrise: $sunriseTithi. Now: $nowTithi.',
      'Nakshatra at sunrise: $sunriseNakshatra. Now: $nowNakshatra.',
      'Yoga at sunrise: $sunriseYoga. Now: $nowYoga.',
      if (sankranti != null)
        'Sankranti today: ${sankranti['sankranti_name']} at ${sankranti['sankranti_time']}.'
      else
        'No sankranti today.',
    ];

String _clockSpan(double seconds) {
  final total = seconds.round().abs();
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final secs = total % 60;
  return '${hours}h ${minutes.toString().padLeft(2, '0')}m ${secs.toString().padLeft(2, '0')}s';
}

int _lagnaSignAt(List<Map<String, dynamic>> table, double jd, int fallback) {
  for (final row in table) {
    final start = (row['start_jd'] as num?)?.toDouble();
    final end = (row['end_jd'] as num?)?.toDouble();
    if (start == null || end == null) continue;
    if (jd >= start && jd < end) {
      return (row['sign_index'] as num?)?.toInt() ?? fallback;
    }
  }
  return fallback;
}

String? _endLabel(
    JmeEph jme, Map<String, dynamic> snapshot, String key, double jd) {
  final windows = snapshot[key];
  if (windows is! List) return null;
  for (final raw in windows.whereType<Map<dynamic, dynamic>>()) {
    final start = (raw['start_jd'] as num?)?.toDouble();
    final end = (raw['end_jd'] as num?)?.toDouble();
    if (start == null || end == null) continue;
    if (jd >= start && jd < end) return OutputFormatter.formatJdTime(jme, end);
  }
  return null;
}

const _shraddhaKalaLabels = <String, String>{
  'kutapa': 'Kutapa (muhurta 8)',
  'rauhina': 'Rauhina (muhurta 9)',
  'aparahna': 'Aparāhna (muhurtas 10–12)',
  'kutapa_to_aparahna_end': 'Shraddha span (muhurtas 8–12)',
};

Map<String, dynamic> _stampShraddhaClocks(
    JmeEph jme, Map<String, dynamic> shraddha) {
  Map<String, dynamic> stampKala(Map<dynamic, dynamic> kala) {
    final next = <String, dynamic>{};
    for (final entry in kala.entries) {
      if (entry.value is Map) {
        final span = Map<String, dynamic>.from(entry.value as Map);
        final start = (span['start_jd'] as num?)?.toDouble();
        final end = (span['end_jd'] as num?)?.toDouble();
        if (start != null) {
          span['start'] = OutputFormatter.formatJdTime(jme, start);
        }
        if (end != null) {
          span['end'] = OutputFormatter.formatJdTime(jme, end);
        }
        span['name'] ??= _shraddhaKalaLabels[entry.key.toString()] ??
            _title(entry.key.toString());
        next[entry.key.toString()] = span;
      } else {
        next[entry.key.toString()] = entry.value;
      }
    }
    return next;
  }

  final memberships = shraddha['memberships'];
  final stamped = <Map<String, dynamic>>[];
  if (memberships is List) {
    for (final raw in memberships.whereType<Map<dynamic, dynamic>>()) {
      final item = Map<String, dynamic>.from(raw);
      final kala = item['shraddha_kala'];
      if (kala is Map) {
        item['shraddha_kala'] = stampKala(kala);
      }
      stamped.add(item);
    }
  }

  final topKala = shraddha['shraddha_kala'];
  final stampedTopKala = topKala is Map ? stampKala(topKala) : topKala;

  return <String, dynamic>{
    ...shraddha,
    if (stampedTopKala != null) 'shraddha_kala': stampedTopKala,
    'memberships': stamped,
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
  Map<String, dynamic>? Function(DateTime date)? fetchSnapshot,
}) {
  var resolved = const <String, dynamic>{};
  try {
    final yesterday =
        fetchSnapshot?.call(date.subtract(const Duration(days: 1)));
    final tomorrow = fetchSnapshot?.call(date.add(const Duration(days: 1)));
    resolved = resolveShannavatiForDate(
      date: date,
      today: snapshot,
      tomorrow: tomorrow ?? const <String, dynamic>{},
      yesterday: yesterday,
      fetchHistoricalSnapshot: fetchSnapshot,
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
  return {
    'nominal_count': nominalShannavatiCount(),
    'category_counts': nominalCategoryCounts(),
    'is_shannavati_day': memberships.isNotEmpty,
    'membership_count_today': memberships.length,
    'shraddha_kala': resolved['shraddha_kala'] ?? kala,
    'memberships': memberships,
  };
}

double _norm(double value) {
  var angle = value % 360.0;
  if (angle < 0) angle += 360.0;
  return angle;
}

double _toJd(JmeEph jme, DateTime time) => julianDayUt(jme, time);
