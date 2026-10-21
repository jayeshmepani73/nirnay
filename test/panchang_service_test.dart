import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/kala_nirnaya.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

bool _hasBundledHostJme() {
  try {
    return File(JmeLoader.findLibraryPath()).existsSync();
  } on JmeLibraryNotFoundError {
    return false;
  }
}

const _referenceSignNames = [
  'Aries',
  'Taurus',
  'Gemini',
  'Cancer',
  'Leo',
  'Virgo',
  'Libra',
  'Scorpio',
  'Sagittarius',
  'Capricorn',
  'Aquarius',
  'Pisces',
];

int _referenceSignIndex(Object? name) {
  final index = _referenceSignNames.indexOf(name.toString());
  expect(index, isNonNegative, reason: 'Unknown reference sign $name');
  return index;
}

int _appSignIndex(Object? name) {
  final index =
      List.generate(12, OutputFormatter.signName).indexOf(name.toString());
  expect(index, isNonNegative, reason: 'Unknown app sign $name');
  return index;
}

String _canonicalMonth(Object? name) =>
    name.toString() == 'Ashwin' ? 'Ashvina' : name.toString();

File? _referenceFile(String fileName) {
  final candidates = [
    'test/fixtures/reference/$fileName',
    '../panchang-core/scripts/output/amanta/en/$fileName',
  ];

  for (final path in candidates) {
    final file = File(path);
    if (file.existsSync()) {
      return file;
    }
  }

  return null;
}

Map<String, List<Map<String, dynamic>>> _groupByDate(
  List<Map<String, dynamic>> rows,
) {
  final out = <String, List<Map<String, dynamic>>>{};
  for (final row in rows) {
    out.putIfAbsent(row['date'] as String, () => []).add(row);
  }
  for (final dateRows in out.values) {
    dateRows
        .sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
  }
  return out;
}

void main() {
  test('PanchangService generates correct today payload', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();

    // Set ephemeris path to kernels
    jme.configureEngine(
        'MOSHIER'); // Use analytical for test simplicity or JPL if file exists

    final service = PanchangService(jme);
    final now = DateTime(2026, 6, 8, 12, 0);
    final result = service.getTodayPanchang(
        latitude: 23.2472446, longitude: 69.668339, time: now);

    expect(result['sunrise_panchang']['tithi'], isNotNull);
    expect(result['current_panchang']['nakshatra'], isNotNull);
  });

  test('Today payload exposes Ekadashi observance details on an Ekadashi day',
      () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');

    final service = PanchangService(jme);
    final result = service.getTodayPanchang(
      latitude: 23.2472446,
      longitude: 69.668339,
      time: DateTime(2026, 1, 14, 12, 0),
    );

    final observance = result['Ekadashi_Observance'] as Map<String, dynamic>?;
    expect(observance, isNotNull);
    expect(observance!['phase_tithi_number'], 11);
    expect(
      (observance['ekadashi_smarta'] as Map<String, dynamic>)['status'],
      'Shuddha_Ekadashi',
    );
    expect(
      (observance['parana'] as Map<String, dynamic>)['parana_available'],
      isTrue,
    );
    expect(
      (observance['parana']
          as Map<String, dynamic>)['hari_vasara_classification_label'],
      isNotEmpty,
    );
  });

  test('KalaNirnayaEngine enforces first six ghatis for actual parana window',
      () {
    final engine = KalaNirnayaEngine(23.2472446, 69.668339);

    final resolved =
        engine.resolveParanaWindows(100.025, 100.7, const [], 100.1);
    final allowed = resolved['allowed_windows']!;

    expect(resolved['restricted_windows'], isEmpty);
    expect(allowed, hasLength(1));
    expect(
        (allowed.first['start_jd'] as num).toDouble(), closeTo(100.025, 1e-12));
    expect((allowed.first['end_jd'] as num).toDouble(), closeTo(100.1, 1e-12));
  });

  test('KalaNirnayaEngine ignores a restricted nakshatra that starts later',
      () {
    final engine = KalaNirnayaEngine(23.2472446, 69.668339);

    final resolved = engine.resolveParanaWindows(
        100.025,
        100.2,
        [
          {
            'nakshatra': 'Revati',
            'pada': 4,
            'start_jd': 100.15,
            'end_jd': 100.18,
          }
        ],
        null);
    final allowed = resolved['allowed_windows']!;

    expect(resolved['restricted_windows'], isEmpty);
    expect(allowed, hasLength(1));
    expect(
        (allowed.first['start_jd'] as num).toDouble(), closeTo(100.025, 1e-12));
    expect((allowed.first['end_jd'] as num).toDouble(), closeTo(100.2, 1e-12));
  });

  test(
      'KalaNirnayaEngine reopens Dvadashi when active block consumes morning cap',
      () {
    final engine = KalaNirnayaEngine(23.2472446, 69.668339);

    final resolved = engine.resolveParanaWindows(
        100.025,
        100.3,
        [
          {
            'nakshatra': 'Revati',
            'pada': 4,
            'start_jd': 100.0,
            'end_jd': 100.2,
          }
        ],
        100.1);
    final restricted = resolved['restricted_windows']!;
    final allowed = resolved['allowed_windows']!;

    expect(restricted, hasLength(1));
    expect(allowed, hasLength(1));
    expect(
        (allowed.first['start_jd'] as num).toDouble(), closeTo(100.2, 1e-12));
    expect((allowed.first['end_jd'] as num).toDouble(), closeTo(100.3, 1e-12));
  });

  test('PanchangService returns visible eclipses for a known range', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');

    final service = PanchangService(jme);
    final result = service.getEclipses(
      startYear: 2026,
      endYear: 2028,
      latitude: 23.2472446,
      longitude: 69.668339,
      timezone: 'Asia/Kolkata',
    );

    expect(result, isNotEmpty);

    final first = result.values.first as Map<String, dynamic>;
    expect(first['type'], anyOf('Solar', 'Lunar'));
    expect(first['visibility_window'], isA<Map<String, dynamic>>());
    expect(first['sutak'], isA<Map<String, dynamic>>());
    expect(first['ritual_boundary'], isA<Map<String, dynamic>>());
    expect(first['post_eclipse_ritual'], isA<Map<String, dynamic>>());
  });

  test('Visible eclipse output matches selected panchang-core references', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');

    final service = PanchangService(jme);
    final result = service.getEclipses(
      startYear: 2026,
      endYear: 2032,
      latitude: 23.2472446,
      longitude: 69.668339,
      timezone: 'Asia/Kolkata',
    );

    expect(result.length, 9);
    expect(
        result.keys,
        containsAll(<String>[
          '02/08/2027',
          '06/07/2028',
          '31/12/2028',
          '21/12/2029',
          '01/06/2030',
          '16/06/2030',
          '21/05/2031',
          '25/04/2032',
          '19/10/2032',
        ]));

    final solar2027 = result['02/08/2027'] as Map<String, dynamic>;
    expect(solar2027['type'], 'Solar');
    expect(
      (solar2027['visibility_window'] as Map<String, dynamic>)['start'],
      matches(RegExp(r'^02/08/2027 03:[34]\d:\d{2} PM$')),
    );
    expect(
      (solar2027['visibility_window'] as Map<String, dynamic>)['end'],
      matches(RegExp(r'^02/08/2027 05:2\d:\d{2} PM$')),
    );

    final lunar2032 = result['25/04/2032'] as Map<String, dynamic>;
    expect(lunar2032['type'], 'Lunar');
    expect(
      (lunar2032['visibility_window'] as Map<String, dynamic>)['start'],
      matches(RegExp(r'^25/04/2032 07:[01]\d:\d{2} PM$')),
    );
    expect(
      (lunar2032['visibility_window'] as Map<String, dynamic>)['end'],
      matches(RegExp(r'^25/04/2032 10:[23]\d:\d{2} PM$')),
    );
    expect(
      ((lunar2032['sutak'] as Map<String, dynamic>)['duration_hours'] as num)
          .toDouble(),
      greaterThan(10.0),
    );
    expect(
      (solar2027['ritual_boundary'] as Map<String, dynamic>)['type'],
      isNotNull,
    );
    expect(
      (solar2027['post_eclipse_ritual']
          as Map<String, dynamic>)['starts_after'],
      isNotNull,
    );
  });

  test('Month calendar exposes PHP-style tithi display metadata', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');

    final service = PanchangService(jme);
    final month = service.getMonthCalendar(
      year: 2026,
      month: 6,
      latitude: 23.2472446,
      longitude: 69.668339,
    )['2026-06'] as Map<String, dynamic>;

    final amavasyaTransition = month['2026-06-15'] as Map<String, dynamic>;
    final tithiDisplay =
        amavasyaTransition['tithi_display'] as Map<String, dynamic>;
    expect(tithiDisplay['display'], '30/1');
    expect(tithiDisplay['has_multiple_tithis'], isTrue);
    expect(tithiDisplay['has_kshaya_tithi'], isTrue);

    final startOfMonth = month['2026-06-01'] as Map<String, dynamic>;
    expect(
      (startOfMonth['nakshatra_padas'] as List).isNotEmpty,
      isTrue,
    );
  });

  test('Yearly vrats include derived Vaishnava Ekadashi observances', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');

    final service = PanchangService(jme);
    final result = service.getYearlyVrats(2026, 23.2472446, 69.668339);
    final items = (result['items'] as List).cast<Map<String, dynamic>>();
    final names = items.map((row) => row['name'] as String).toSet();

    expect(names, contains('ISKCON Ekadashi'));
    expect(names, contains('Mahadwadashi'));
    expect(names, contains('Padmini Ekadashi'));
    expect(names, contains('Parama Ekadashi'));
  });

  test('Month calendar matches selected panchang-core reference dates', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final monthReference = _referenceFile('month_2026_06.json');
    if (monthReference == null) {
      return;
    }

    final reference =
        jsonDecode(monthReference.readAsStringSync()) as Map<String, dynamic>;
    final referenceCalendar =
        (reference['calendar'] as Map<String, dynamic>?) ?? reference;

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);
    final month = service.getMonthCalendar(
      year: 2026,
      month: 6,
      latitude: 23.2472446,
      longitude: 69.668339,
    )['2026-06'] as Map<String, dynamic>;

    final june15 = month['2026-06-15'] as Map<String, dynamic>;
    final june15Ref = referenceCalendar['2026-06-15'] as Map<String, dynamic>;
    expect(
      (june15['tithi_display'] as Map<String, dynamic>)['display'],
      (june15Ref['tithi_display'] as Map<String, dynamic>)['display'],
    );

    final june1 = month['2026-06-01'] as Map<String, dynamic>;
    final june1Ref = referenceCalendar['2026-06-01'] as Map<String, dynamic>;
    expect(
      (june1['nakshatra_padas'] as List).length,
      (june1Ref['nakshatra_padas'] as List).length,
    );
  });

  test(
      'Month calendar matches panchang-core reference for all 12 months in 2026',
      () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);

    for (var monthIdx = 1; monthIdx <= 12; monthIdx++) {
      final monthStr = monthIdx.toString().padLeft(2, '0');
      final fileName = 'month_2026_$monthStr.json';
      final refFile = _referenceFile(fileName);
      expect(refFile, isNotNull, reason: 'Missing reference file $fileName');

      final reference =
          jsonDecode(refFile!.readAsStringSync()) as Map<String, dynamic>;
      final referenceCalendar =
          (reference['calendar'] as Map<String, dynamic>?) ?? reference;

      final generatedMonthMap = service.getMonthCalendar(
        year: 2026,
        month: monthIdx,
        latitude: 23.2472446,
        longitude: 69.668339,
      )['2026-$monthStr'] as Map<String, dynamic>;

      expect(generatedMonthMap.keys.length, referenceCalendar.keys.length,
          reason: 'Month $monthIdx has mismatched day count');

      for (final dateKey in referenceCalendar.keys) {
        final refDay = referenceCalendar[dateKey] as Map<String, dynamic>;
        final genDay = generatedMonthMap[dateKey] as Map<String, dynamic>?;

        expect(genDay, isNotNull,
            reason:
                'Month $monthIdx date $dateKey is missing in generated calendar');

        // 1. Tithi index and name
        final refTithi = refDay['tithi'] as Map<String, dynamic>;
        final genTithi = genDay!['tithi'] as Map<String, dynamic>;
        expect(genTithi['index'], refTithi['index'],
            reason: '$dateKey: tithi index mismatch');
        expect(genTithi['name'], refTithi['name'],
            reason: '$dateKey: tithi name mismatch');

        // 2. Tithi display display, indexes, multiple/kshaya flags
        final refTithiDisplay = refDay['tithi_display'] as Map<String, dynamic>;
        final genTithiDisplay = genDay['tithi_display'] as Map<String, dynamic>;
        expect(genTithiDisplay['display'], refTithiDisplay['display'],
            reason: '$dateKey: tithi_display.display mismatch');
        expect(genTithiDisplay['has_multiple_tithis'],
            refTithiDisplay['has_multiple_tithis'],
            reason: '$dateKey: tithi_display.has_multiple_tithis mismatch');
        expect(genTithiDisplay['has_kshaya_tithi'],
            refTithiDisplay['has_kshaya_tithi'],
            reason: '$dateKey: tithi_display.has_kshaya_tithi mismatch');

        // 3. Nakshatra name & pada
        final refNak = refDay['nakshatra'] as Map<String, dynamic>;
        final genNak = genDay['nakshatra'] as Map<String, dynamic>;
        expect(genNak['name'], refNak['name'],
            reason: '$dateKey: nakshatra name mismatch');
        expect(genNak['pada'], refNak['pada'],
            reason: '$dateKey: nakshatra pada mismatch');

        // 4. Yoga and Karana name
        final refYoga = refDay['yoga'] as Map<String, dynamic>;
        final genYoga = genDay['yoga'] as Map<String, dynamic>;
        expect(genYoga['name'], refYoga['name'],
            reason: '$dateKey: yoga name mismatch');

        final refKarana = refDay['karana'] as Map<String, dynamic>;
        final genKarana = genDay['karana'] as Map<String, dynamic>;
        expect(genKarana['name'], refKarana['name'],
            reason: '$dateKey: karana name mismatch');

        // 5. Sun/Moon sign
        // The app labels signs in Sanskrit; panchang-core's English payload uses
        // western names. Compare the sign each label stands for.
        expect(_appSignIndex(genDay['sun_sign']),
            _referenceSignIndex(refDay['sun_sign']),
            reason: '$dateKey: sun_sign mismatch');
        expect(_appSignIndex(genDay['moon_sign']),
            _referenceSignIndex(refDay['moon_sign']),
            reason: '$dateKey: moon_sign mismatch');

        // 6. Hindu calendar Month_Amanta, Is_Adhika
        final refHindu = refDay['hindu_calendar'] as Map<String, dynamic>;
        final genHindu = genDay['hindu_calendar'] as Map<String, dynamic>;
        // The engine keys Ashvina by its Sanskrit form; panchang-core prints Ashwin.
        expect(_canonicalMonth(genHindu['Month_Amanta']),
            _canonicalMonth(refHindu['Month_Amanta']),
            reason: '$dateKey: Month_Amanta mismatch');
        expect(genHindu['Is_Adhika'], refHindu['Is_Adhika'],
            reason: '$dateKey: Is_Adhika mismatch');

        // 7. Festivals, Vrats (verify list of names matches)
        final refFestsRaw =
            (refDay['festivals'] as List).cast<Map<String, dynamic>>();
        final refFests = refDay['vrats'] != null
            ? refFestsRaw
            : refFestsRaw.where((f) => f['fasting'] != true).toList();
        final refVrats = <Map<String, dynamic>>[];
        if (refDay['vrats'] != null) {
          refVrats
              .addAll((refDay['vrats'] as List).cast<Map<String, dynamic>>());
        } else {
          refVrats.addAll(refFestsRaw.where((f) => f['fasting'] == true));
          if (refDay['daily_observances'] != null) {
            refVrats.addAll((refDay['daily_observances'] as List)
                .cast<Map<String, dynamic>>());
          }
        }

        final genFests =
            (genDay['festivals'] as List).cast<Map<String, dynamic>>();
        final refFestNames = refFests.map((f) => f['name'] as String).toList()
          ..sort();
        final genFestNames = genFests.map((f) => f['name'] as String).toList()
          ..sort();
        expect(genFestNames, refFestNames,
            reason: '$dateKey: festivals list mismatch');

        final genVrats = [
          ...(genDay['vrats'] as List).cast<Map<String, dynamic>>(),
          ...(genDay['daily_observances'] as List? ?? const [])
              .cast<Map<String, dynamic>>(),
        ];
        final refVratNames = refVrats.map((v) => v['name'] as String).toList()
          ..sort();
        final genVratNames = genVrats.map((v) => v['name'] as String).toList()
          ..sort();
        expect(genVratNames, refVratNames,
            reason: '$dateKey: vrats list mismatch');
      }
    }
  });

  test(
      'Daily panchang detail exposes rise-set times, live sun, sunrise moon + segments',
      () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);
    final detailMoment = DateTime(2026, 6, 10, 18, 16);

    final result = service.getDailyPanchang(
      date: detailMoment,
      latitude: 23.2472446,
      longitude: 69.668339,
    );

    final detailMomentUtc = detailMoment.toUtc();
    final detailMomentJd = jme.bindings.jme_julian_day(
      detailMomentUtc.year,
      detailMomentUtc.month,
      detailMomentUtc.day,
      detailMomentUtc.hour +
          detailMomentUtc.minute / 60.0 +
          detailMomentUtc.second / 3600.0,
      JME_CALENDAR_GREGORIAN,
    );
    final expectedSunSign = OutputFormatter.signName(
      (service.sunService.getBodyLongitude(detailMomentJd, JME_BODY_SUN) / 30)
          .floor(),
    );
    final expectedLiveMoonSign = OutputFormatter.signName(
      (service.sunService.getBodyLongitude(detailMomentJd, JME_BODY_MOON) / 30)
          .floor(),
    );
    final sunriseJd =
        (result['Resolution_Context']['sunrise_jd'] as num).toDouble();
    final expectedSunriseMoonSign = OutputFormatter.signName(
      (service.sunService.getBodyLongitude(sunriseJd, JME_BODY_MOON) / 30)
          .floor(),
    );

    expect(result['sun_sign'], expectedSunSign);
    expect(result['Sun_Sign'], expectedSunSign);
    // Day moon sign is always at sunrise; live value is moon_sign_now only.
    expect(result['moon_sign'], expectedSunriseMoonSign);
    expect(result['Moon_Sign'], expectedSunriseMoonSign);
    expect(result['moon_sign_now'], expectedLiveMoonSign);

    final segments =
        (result['moon_sign_segments'] as List?)?.cast<Map<String, dynamic>>() ??
            const <Map<String, dynamic>>[];
    expect(segments, isNotEmpty);
    expect(segments.first['name'], expectedSunriseMoonSign);
    expect(result['moon_sign_display'], isA<String>());
    expect(
      (result['moon_sign_display'] as String).contains(expectedSunriseMoonSign),
      isTrue,
    );
    if (segments.length >= 2) {
      expect(
        result['moon_sign_display'],
        contains('till'),
      );
      expect(
        result['moon_sign_display'],
        contains('from'),
      );
    }

    expect(
      result['sunrise_iso'],
      matches(RegExp(r'^\d{2}/\d{2}/\d{4} \d{2}:\d{2}:\d{2} [AP]M$')),
    );
    expect(
      result['sunset_iso'],
      matches(RegExp(r'^\d{2}/\d{2}/\d{4} \d{2}:\d{2}:\d{2} [AP]M$')),
    );
    expect(
      result['moonrise_iso'],
      anyOf(
        isNull,
        matches(RegExp(r'^\d{2}/\d{2}/\d{4} \d{2}:\d{2}:\d{2} [AP]M$')),
      ),
    );
    expect(
      result['moonset_iso'],
      anyOf(
        isNull,
        matches(RegExp(r'^\d{2}/\d{2}/\d{4} \d{2}:\d{2}:\d{2} [AP]M$')),
      ),
    );
  });

  test('Moon sign dual display on rashi transit day (Bhuj 2026-07-26)', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);

    final result = service.getDailyPanchang(
      date: DateTime(2026, 7, 26),
      latitude: 23.2472446,
      longitude: 69.668339,
    );

    final segments =
        (result['moon_sign_segments'] as List?)?.cast<Map<String, dynamic>>() ??
            const <Map<String, dynamic>>[];
    expect(segments.length, greaterThanOrEqualTo(1));
    expect(result['moon_sign'], segments.first['name']);
    expect(result['moon_sign_display'], isNotEmpty);

    // On this day the Moon typically leaves Vrischika mid-morning for Dhanu.
    if (segments.length >= 2) {
      expect(segments[0]['name'], isNot(equals(segments[1]['name'])));
      final display = result['moon_sign_display'] as String;
      expect(display, contains('till'));
      expect(display, contains('from'));
      expect(display, contains(segments[0]['name'] as String));
      expect(display, contains(segments[1]['name'] as String));
    }
  });

  test('Month calendar moon visibility matches panchang-core day semantics',
      () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final monthReference = _referenceFile('month_2026_06.json');
    if (monthReference == null) {
      return;
    }

    final reference =
        jsonDecode(monthReference.readAsStringSync()) as Map<String, dynamic>;
    final referenceCalendar =
        (reference['calendar'] as Map<String, dynamic>?) ?? reference;

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);
    final month = service.getMonthCalendar(
      year: 2026,
      month: 6,
      latitude: 23.2472446,
      longitude: 69.668339,
    )['2026-06'] as Map<String, dynamic>;

    for (final dateKey in ['2026-06-01', '2026-06-06', '2026-06-10']) {
      final refDay = referenceCalendar[dateKey] as Map<String, dynamic>;
      final genDay = month[dateKey] as Map<String, dynamic>;

      expect(genDay['moonrise'] == null, refDay['moonrise'] == null,
          reason: '$dateKey: moonrise nullability mismatch');
      expect(genDay['moonset'] == null, refDay['moonset'] == null,
          reason: '$dateKey: moonset nullability mismatch');
      expect(genDay['moonrise_date'], refDay['moonrise_date'],
          reason: '$dateKey: moonrise_date mismatch');
      expect(genDay['moonset_date'], refDay['moonset_date'],
          reason: '$dateKey: moonset_date mismatch');
      expect(genDay['moonset_day_relation'], refDay['moonset_day_relation'],
          reason: '$dateKey: moonset_day_relation mismatch');
      expect(
        (genDay['moon_visibility'] as Map<String, dynamic>)['starts_on'],
        refDay['moonrise_date'],
        reason: '$dateKey: moon_visibility.starts_on mismatch',
      );
      expect(
        (genDay['moon_visibility'] as Map<String, dynamic>)['ends_on'],
        refDay['moonset_date'],
        reason: '$dateKey: moon_visibility.ends_on mismatch',
      );
      expect(
        (genDay['moon_visibility']
            as Map<String, dynamic>)['ends_day_relation'],
        refDay['moonset_day_relation'],
        reason: '$dateKey: moon_visibility.ends_day_relation mismatch',
      );
    }
  });

  test(
      'Today payload exposes moonrise and moonset for known core reference date',
      () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);

    final result = service.getTodayPanchang(
      latitude: 23.2472446,
      longitude: 69.668339,
      time: DateTime(2026, 6, 11, 17, 49),
    );

    final sunrisePanchang =
        result['sunrise_panchang'] as Map<String, dynamic>? ?? const {};
    final hinduCalendar =
        result['hindu_calendar'] as Map<String, dynamic>? ?? const {};
    expect(sunrisePanchang['moonrise_time'], isNotNull);
    expect(sunrisePanchang['moonset_time'], isNotNull);
    expect(hinduCalendar['Paksha'], 'Krishna');
    expect(hinduCalendar['Tithi_Day_Number'], 11);
  });

  test('Month calendar marks post-Adhika Jyeshtha as Nij month', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);
    final month = service.getMonthCalendar(
      year: 2026,
      month: 6,
      latitude: 23.2472446,
      longitude: 69.668339,
    )['2026-06'] as Map<String, dynamic>;

    final day = month['2026-06-17'] as Map<String, dynamic>;
    final hinduCalendar = day['hindu_calendar'] as Map<String, dynamic>;

    expect(hinduCalendar['Month_Amanta'], 'Jyeshtha');
    expect(hinduCalendar['Is_Adhika'], isFalse);
    expect(hinduCalendar['Is_Nija'], isTrue);
    expect(hinduCalendar['Tithi_Day_Number'], 3);
  });

  test('Yearly festivals and vrats match selected panchang-core references',
      () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final festivalReference = _referenceFile('festivals_only_2026.json');
    final vratReference = _referenceFile('vrats_2026.json');
    if (festivalReference == null || vratReference == null) {
      return;
    }

    final festivalJson = jsonDecode(festivalReference.readAsStringSync())
        as Map<String, dynamic>;
    final vratJson =
        jsonDecode(vratReference.readAsStringSync()) as Map<String, dynamic>;
    final festivalByDate = (festivalJson['festivals']
        as Map<String, dynamic>)['by_date'] as Map<String, dynamic>;
    final vratByDate = (vratJson['vrats'] as Map<String, dynamic>)['by_date']
        as Map<String, dynamic>;

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);

    final festivals = (service.getYearlyFestivals(
            2026, 23.2472446, 69.668339)['items'] as List)
        .cast<Map<String, dynamic>>();
    final vrats =
        (service.getYearlyVrats(2026, 23.2472446, 69.668339)['items'] as List)
            .cast<Map<String, dynamic>>();

    Map<String, dynamic>? findByNameAndDate(
      List<Map<String, dynamic>> rows,
      String name,
      String date,
    ) {
      for (final row in rows) {
        if (row['name'] == name && row['date'] == date) {
          return row;
        }
      }
      return null;
    }

    final arudraRef = (festivalByDate['2026-01-03'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((row) => row['name'] == 'Arudra Darshan');
    final thaiPoosamRef = (vratByDate['2026-02-01'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((row) => row['name'] == 'Thai Poosam');
    final mahaShivaratriRef = (vratByDate['2026-02-15'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((row) => row['name'] == 'Maha Shivaratri');

    final arudra = findByNameAndDate(festivals, 'Arudra Darshan', '2026-01-03');
    final thaiPoosam = findByNameAndDate(vrats, 'Thai Poosam', '2026-02-01');
    final mahaShivaratri =
        findByNameAndDate(vrats, 'Maha Shivaratri', '2026-02-15');

    expect(arudra, isNotNull);
    expect(arudra!['observance_note'], arudraRef['observance_note']);

    expect(thaiPoosam, isNotNull);
    expect(
      thaiPoosam!['observance_note'],
      thaiPoosamRef['observance_note'],
    );

    expect(mahaShivaratri, isNotNull);
    expect(
      mahaShivaratri!['observance_note'],
      mahaShivaratriRef['observance_note'],
    );
  });

  test('Yearly festivals and vrats match selected exception-note dates', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final festivalReference = _referenceFile('festivals_only_2026.json');
    final vratReference = _referenceFile('vrats_2026.json');
    if (festivalReference == null || vratReference == null) {
      return;
    }

    final festivalJson = jsonDecode(festivalReference.readAsStringSync())
        as Map<String, dynamic>;
    final vratJson =
        jsonDecode(vratReference.readAsStringSync()) as Map<String, dynamic>;
    final festivalByDate = (festivalJson['festivals']
        as Map<String, dynamic>)['by_date'] as Map<String, dynamic>;
    final vratByDate = (vratJson['vrats'] as Map<String, dynamic>)['by_date']
        as Map<String, dynamic>;

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);

    final festivals = (service.getYearlyFestivals(
            2026, 23.2472446, 69.668339)['items'] as List)
        .cast<Map<String, dynamic>>();
    final vrats =
        (service.getYearlyVrats(2026, 23.2472446, 69.668339)['items'] as List)
            .cast<Map<String, dynamic>>();

    Map<String, dynamic>? findByNameAndDate(
      List<Map<String, dynamic>> rows,
      String name,
      String date,
    ) {
      for (final row in rows) {
        if (row['name'] == name && row['date'] == date) {
          return row;
        }
      }
      return null;
    }

    void expectRowMatches(
      List<Map<String, dynamic>> rows,
      Map<String, dynamic> referenceRow,
      String date,
    ) {
      final actual =
          findByNameAndDate(rows, referenceRow['name'] as String, date);
      expect(actual, isNotNull,
          reason: 'Missing ${referenceRow['name']} on $date');
      expect(actual!['observance_note'], referenceRow['observance_note']);
    }

    final selectedFestivalCases = <String, List<String>>{
      '2026-10-25': ['Kojagari Lakshmi Puja'],
      '2026-11-05': ['Vagh Baras'],
      '2026-11-06': ['Dhanteras', 'Yama Deepam'],
      '2026-11-08': ['Lakshmi Puja (Deepavali)', 'Ashwina Amavasya'],
    };

    final selectedVratCases = <String, List<String>>{
      '2026-01-02': ['Shri Satyanarayana Vrat'],
      '2026-01-16': ['Masik Shivaratri'],
      '2026-01-30': ['Shukra Pradosh Vrat'],
      '2026-02-14': ['Shani Pradosh Vrat'],
      '2026-02-15': ['Maha Shivaratri'],
      '2026-10-25': ['Shri Satyanarayana Vrat', 'Ashvina Purnima'],
      '2026-11-06': ['Shukra Pradosh Vrat'],
    };

    for (final entry in selectedFestivalCases.entries) {
      final referenceRows = (festivalByDate[entry.key] as List)
          .cast<Map<String, dynamic>>()
          .where((row) => entry.value.contains(row['name']))
          .toList(growable: false);
      for (final row in referenceRows) {
        expectRowMatches(festivals, row, entry.key);
      }
    }

    for (final entry in selectedVratCases.entries) {
      final referenceRows = (vratByDate[entry.key] as List)
          .cast<Map<String, dynamic>>()
          .where((row) => entry.value.contains(row['name']))
          .toList(growable: false);
      for (final row in referenceRows) {
        expectRowMatches(vrats, row, entry.key);
      }
    }
  });

  test('Month calendars match 9.3.0 rule-refined observances', () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);

    Map<String, dynamic> monthReference(int month) {
      final file =
          _referenceFile('month_2026_${month.toString().padLeft(2, '0')}.json');
      expect(file, isNotNull, reason: 'Missing month reference for $month');
      final json = jsonDecode(file!.readAsStringSync()) as Map<String, dynamic>;
      return (json['calendar'] as Map<String, dynamic>?) ?? json;
    }

    Map<String, dynamic> generatedMonth(int month) {
      final key = '2026-${month.toString().padLeft(2, '0')}';
      return service.getMonthCalendar(
        year: 2026,
        month: month,
        latitude: 23.2472446,
        longitude: 69.668339,
      )[key] as Map<String, dynamic>;
    }

    Map<String, dynamic> findByName(
      List<Map<String, dynamic>> rows,
      String name,
    ) =>
        rows.firstWhere((row) => row['name'] == name);

    void expectFestivalRow(int month, String date, String name) {
      final referenceDay = monthReference(month)[date] as Map<String, dynamic>;
      final generatedDay = generatedMonth(month)[date] as Map<String, dynamic>;
      final referenceRow = findByName(
        (referenceDay['festivals'] as List).cast<Map<String, dynamic>>(),
        name,
      );
      final actualRow = findByName(
        [
          ...(generatedDay['festivals'] as List).cast<Map<String, dynamic>>(),
          ...(generatedDay['vrats'] as List? ?? const [])
              .cast<Map<String, dynamic>>(),
        ],
        name,
      );
      expect(actualRow['observance_note'], referenceRow['observance_note']);
    }

    expectFestivalRow(9, '2026-09-12', 'Samaveda Upakarma');
    expectFestivalRow(9, '2026-09-23', 'Vamana Jayanti');
    expectFestivalRow(11, '2026-11-08', 'Lakshmi Puja (Deepavali)');
    expectFestivalRow(11, '2026-11-09', 'Govardhan Puja');
    expectFestivalRow(3, '2026-03-04', 'Phuldolotsava');
    expectFestivalRow(3, '2026-03-27', 'Swaminarayan Jayanti (Hari-Nom)');
    expectFestivalRow(3, '2026-03-26', 'Rama Navami (Smarta)');
  });

  test('Yearly festivals and vrats match full-year reference names and notes',
      () {
    if (!_hasBundledHostJme()) {
      return;
    }

    final festivalReference = _referenceFile('festivals_only_2026.json');
    final vratReference = _referenceFile('vrats_2026.json');
    if (festivalReference == null || vratReference == null) {
      return;
    }

    final festivalJson = jsonDecode(festivalReference.readAsStringSync())
        as Map<String, dynamic>;
    final vratJson =
        jsonDecode(vratReference.readAsStringSync()) as Map<String, dynamic>;
    final festivalByDate = (festivalJson['festivals']
        as Map<String, dynamic>)['by_date'] as Map<String, dynamic>;
    final vratByDate = (vratJson['vrats'] as Map<String, dynamic>)['by_date']
        as Map<String, dynamic>;

    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final service = PanchangService(jme);

    final actualFestivals = _groupByDate((service.getYearlyFestivals(
            2026, 23.2472446, 69.668339)['items'] as List)
        .cast<Map<String, dynamic>>());
    final actualVrats = _groupByDate(
        (service.getYearlyVrats(2026, 23.2472446, 69.668339)['items'] as List)
            .cast<Map<String, dynamic>>());

    void compareDataset(
      String label,
      Map<String, dynamic> referenceByDate,
      Map<String, List<Map<String, dynamic>>> actualByDate,
    ) {
      final allDates = <String>{...referenceByDate.keys, ...actualByDate.keys}
          .toList()
        ..sort();
      for (final date in allDates) {
        final referenceRows = ((referenceByDate[date] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map((row) => {
                  'name': row['name'],
                  'observance_note': row['observance_note'],
                })
            .toList(growable: false)
          ..sort(
              (a, b) => (a['name'] as String).compareTo(b['name'] as String));
        final actualRows = (actualByDate[date] ?? const [])
            .map((row) => {
                  'name': row['name'],
                  'observance_note': row['observance_note'],
                })
            .toList(growable: false)
          ..sort(
              (a, b) => (a['name'] as String).compareTo(b['name'] as String));

        expect(
          actualRows,
          referenceRows,
          reason: '$label mismatch on $date',
        );
      }
    }

    compareDataset('festivals', festivalByDate, actualFestivals);
    compareDataset('vrats', vratByDate, actualVrats);
  });
}
