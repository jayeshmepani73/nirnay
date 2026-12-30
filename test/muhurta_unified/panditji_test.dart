import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_classifier.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/almanac.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/pandit_scan.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/auto_sky.dart'
    show skyAutoFacts;
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/direction.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/panditji.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/sky.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_windows.dart';
import '../astrology/parity_support.dart' show ensureJme;

void main() {
  late UnifiedRules data;
  late PanditjiBuckets buckets;
  late Json bucketDoc;

  setUpAll(() {
    data = UnifiedRules(
        File('assets/muhurta_unified/muhurta_activity_rules.json')
            .readAsStringSync());
    bucketDoc = jsonDecode(
        File('assets/muhurta_unified/panditji_field_buckets.json')
            .readAsStringSync()) as Json;
    buckets = PanditjiBuckets(bucketDoc);
  });

  test('bucket counts match the design', () {
    expect(bucketDoc['field_count'], 224);
    expect(bucketDoc['activity_count'], 59);
    expect(bucketDoc['bucket_counts'], {
      'AUTO': 99,
      'DEFAULT': 30,
      'GENUINE': 20,
      'DROP': 75,
    });
    final fields = bucketDoc['fields']! as Json;
    expect(fields.length, 224);
    final info = data.doc['caller_field_info']! as Json;
    expect(fields.keys.toSet(), info.keys.toSet());
  });

  test('questions per activity', () {
    expect(bucketDoc['activities_with_zero_questions'], 51);
    expect(bucketDoc['max_questions_on_an_activity'], 1);
    expect(bucketDoc['sum_questions_before'], 485);
    expect(bucketDoc['sum_questions_after'], 8);
    const expected = {
      'vivah': ['death'],
      'travel': ['direction'],
      'griha_pravesh_new': <String>[],
      'griha_pravesh_old': <String>[],
      'griha_pravesh_after_travel': ['depart_return'],
      'garbhadhana': ['pregnancy'],
      'simantonnayana': ['pregnancy'],
      'pumsavana': ['pregnancy'],
      'upanayana': <String>[],
      'new_clothes': <String>[],
      'shaving': <String>[],
      'vedarambha': <String>[],
      'keshanta': <String>[],
      'annaprashana': <String>[],
      'dviragamana': ['marriage_date'],
      'bride_entry': ['marriage_date'],
      'upakarma': <String>[],
    };
    for (final e in expected.entries) {
      expect(buckets.questionsFor(e.key), e.value, reason: e.key);
    }
    expect(buckets.peopleFor('vivah').map((p) => p['id']), ['bride', 'groom']);
    expect(buckets.peopleFor('travel').map((p) => p['id']), ['doer']);
    expect(buckets.peopleFor('annaprashana').map((p) => p['id']), ['child']);
    expect(buckets.peopleFor('simantonnayana').map((p) => p['id']), ['mother']);
    expect(buckets.peopleFor('pumsavana'), isEmpty);
    expect(buckets.peopleFor('griha_pravesh_new'), isEmpty);
    final cat = bucketDoc['question_catalog']! as Json;
    expect((cat['tradition']! as Json)['ask'], contains('removed'));
    expect((cat['ritukala']! as Json)['ask'], contains('removed'));
    expect((cat['death']! as Json)['title'],
        contains('Any death in the close family'));
    expect((cat['death']! as Json)['ask'], contains('Not sure'));
    for (final row in buckets.activities) {
      final qs = [
        for (final q in row['questions']! as List<Object?>) q! as String,
      ];
      expect(qs.length, lessThanOrEqualTo(2));
      expect(qs, isNot(contains('tradition')));
      expect(qs, isNot(contains('ritukala')));
      expect(qs, isNot(contains('travel_kind')));
      expect(qs, isNot(contains('sex')));
      expect(buckets.questionsFor(row['id']! as String), qs);
    }
  });

  test('default ctx for vivah is ordinary and post-puberty', () {
    final ctx = defaultCtx(data, buckets, 'vivah');
    expect(ctx['girl.post_puberty'], isTrue);
    expect(ctx['girl.pre_puberty'], isFalse);
    expect(ctx['girl.near_puberty'], isFalse);
    expect(ctx.containsKey('marriage.form'), isFalse);
    expect(ctx['marriage.preparations_made'], isFalse);
    expect(ctx['wish.daughter_dear_to_husband'], isFalse);
    expect(
      ctx.keys.where((k) => k.startsWith('planet.') || k.startsWith('region.')),
      isEmpty,
    );
  });

  test('auto facts from activity and place', () {
    final flags = regionFlags(23.25, 69.67);
    expect(flags['region.ganga_godavari_band'], isTrue);
    expect(flags['region.north_bhagirathi_or_south_godavari'], isFalse);
    final bhuj = {'latitude': 23.25, 'longitude': 69.67};
    expect(autoFacts('griha_pravesh_new', place: bhuj)['entry.type'], 'new');
    expect(autoFacts('griha_pravesh_old', place: bhuj)['entry.type'],
        'old_repaired');
    expect(autoFacts('griha_pravesh_after_travel', place: bhuj)['entry.type'],
        'after_travel');
    final south = regionFlags(13.08, 80.27);
    expect(south['region.ganga_godavari_band'], isFalse);
    expect(south['region.north_bhagirathi_or_south_godavari'], isTrue);
  });

  test('ignores tradition and ritukala answers', () {
    final ctx = applyGenuine({
      'questions': {
        'tradition': {'veda': 'rigveda', 'varna': 'brahmana'},
        'ritukala': true,
        'travel_kind': 'pilgrimage',
        'sex': 'male',
        'death': true,
      },
    });
    expect(ctx.containsKey('performer.veda'), isFalse);
    expect(ctx.containsKey('performer.varna'), isFalse);
    expect(ctx.containsKey('wife.in_rtukala'), isFalse);
    expect(ctx.containsKey('travel.kind'), isFalse);
    expect(ctx.containsKey('subject.sex'), isFalse);
    expect(ctx['pratikula.active'], isTrue);
  });

  test('derived facts from birth and marriage dates', () {
    final ctx = buildCtx(
      data,
      buckets,
      'bride_entry',
      genuine: {
        'questions': {
          'birth': {
            'date': [2000, 6, 1],
            'nakshatra': 'Rohini',
          },
          'marriage_date': [2026, 1, 10],
        },
      },
      civil: (2026, 12, 4),
    );
    expect(ctx['janma.nakshatra'], 'Rohini');
    expect(ctx['birth.one_year_elapsed'], isTrue);
    expect(ctx['marriage.more_than_a_month_ago'], isTrue);
    expect(ctx['entry.house_is_new'], isTrue);
  });

  test('default variant selection pins every group', () {
    final sel = defaultVariantSelection(data);
    final groups = data.doc['groups']! as List;
    expect(sel.length, 53);
    expect(sel.keys.toSet(), {
      for (final g in groups) (g! as Json)['id']! as String,
    });
    for (final raw in groups) {
      final g = raw! as Json;
      final opts = {
        for (final o in g['options']! as List<Object?>)
          (o! as Json)['id']! as String,
      };
      expect(opts, contains(sel[g['id']! as String]));
    }
  });

  test('late-only overlay is not the default', () {
    final sel = defaultVariantSelection(data);
    expect(sel['P8F-DHS-ANNA-VARA'], 'NOT_ADOPTED');
    expect(sel['SUPV-VAIKH-NAMA-LIMIT'], anyOf('FIFTY', 'FORTY'));
    expect(
      sel['SUPV-VGRS-TRAVEL-AFTER-MARRIAGE'],
      anyOf('ONE_NIGHT', 'THREE_NIGHTS', 'TWELVE_NIGHTS', 'YEAR'),
    );
  });

  test('pinned vivah is one variant combination', () {
    final rite = data.rites('vivah').first;
    final unpinned = RuleCfg();
    final pinned = panditjiCfg(data);
    expect(_nCombos(data, 'vivah', rite, unpinned), greaterThanOrEqualTo(1000));
    expect(_nCombos(data, 'vivah', rite, pinned), 1);
    expect(unpinned.variantSelection, isEmpty);
  });

  test('work rank tables', () {
    expect(workRank('Asvalayana Grhyasutra'), 1);
    expect(workRank('Manusmrti'), 2);
    expect(workRank('Brhat Samhita (Varahamihira)'), 3);
    expect(workRank('Muhurta Chintamani'), 4);
    expect(workRank('Nirnayasindhu (Kamalakara)'), 4);
    expect(workRank('Samskara Ratnamala (Bhatta Gopinatha Dikshita)'), 5);
    expect(workRank('Baudhayaniya Brahmakarmasamuccaya'), 5);
  });

  test('direction from a destination city', () {
    const bhujLat = 23.2472446;
    const bhujLon = 69.668339;
    expect(directionFromCity(bhujLat, bhujLon, 'Mumbai'), 'south');
    expect(directionFromCity(bhujLat, bhujLon, 'Bombay'), 'south');
    expect(directionFromCity(bhujLat, bhujLon, 'Delhi'), 'east');
    expect(directionFromCity(bhujLat, bhujLon, 'Karachi'), 'west');
    expect(directionFromCity(bhujLat, bhujLon, 'Not A Real City'), isNull);
    expect(normalizeDirection('East'), 'east');
    final derived = autoFacts('travel',
        place: {'latitude': bhujLat, 'longitude': bhujLon},
        ctx: {'_destination_city': 'Mumbai'});
    expect(derived['dir'], 'south');
    final typed = buildCtx(
      data,
      buckets,
      'travel',
      place: {'latitude': bhujLat, 'longitude': bhujLon},
      genuine: {
        'questions': {'direction': 'East', 'destination_city': 'Mumbai'},
      },
    );
    expect(typed['dir'], 'east');
  });

  test('bride entry uses the wedding date as departure', () {
    expect(buckets.questionsFor('bride_entry'), ['marriage_date']);
    final ctx = autoFacts(
      'bride_entry',
      ctx: applyGenuine({
        'questions': {
          'marriage_date': [2026, 1, 10],
        },
      }),
    );
    expect((ctx['events']! as Json)['marriage'], [2026, 1, 10]);
    expect((ctx['events']! as Json)['departure'], [2026, 1, 10]);
  });

  test('auto sky facts at Bhuj 4 Dec 2026', () {
    final sky = Sky(
      latitude: 23.2472446,
      longitude: 69.668339,
      timezone: 'Asia/Kolkata',
      startDate: (2026, 11, 20),
      days: 30,
      month: defaultMonthFn(),
    );
    final s = sky.startJd + 14 + 10 / 24.0;
    expect(sky.dayOf(s).$4, (2026, 12, 4));
    final f = ruleFacts(sky, s, 'amanta');
    expect(f['hari'], isFalse);
    expect(f['adhika'], isFalse);
    expect(f['jup'], 'Leo');
    final auto = skyAutoFacts(sky, s, f);
    expect(auto['planet.jupiter_asta'], isFalse);
    expect(auto['planet.venus_asta'], isFalse);
    expect(auto['planet.jupiter_vakra_or_aticara'], isFalse);
    expect(auto['venus.visible_side'], 'east');
    expect(auto['venus.in_own_friend_or_exaltation_sign'], isTrue);
    expect(auto['day.has_eclipse'], isFalse);
    expect(auto['day.has_solar_eclipse'], isFalse);
    expect(auto['masa.is_kshaya'], isFalse);
    expect(auto['paksha_days'], 14);
    expect(auto['day.tithi_kshaya'], isFalse);
    expect(auto['tithi.is_kshaya'], isFalse);
    expect(auto['day.is_surya_sankranti'], isFalse);
    expect(auto['day.is_vrata_day'], isTrue);
    expect(auto['day.pradosha'], isFalse);
    expect(auto['period.holashtaka'], isFalse);
    expect(auto['sun.has_risen'], isTrue);
    expect(auto['event.festival_within_ten_days'], isTrue);
    expect(auto['day.touched_by_two_tithis'], isTrue);
    expect(auto['day.touched_by_two_nakshatras'], isTrue);
    final withSky = autoFacts('vivah',
        facts: f,
        place: {
          'latitude': 23.2472446,
          'longitude': 69.668339,
        },
        sky: sky,
        s: s);
    expect(withSky['planet.jupiter_asta'], auto['planet.jupiter_asta']);
    expect(withSky['day.has_eclipse'], auto['day.has_eclipse']);
    final without = autoFacts('vivah', facts: f, place: {
      'latitude': 23.2472446,
      'longitude': 69.668339,
    });
    expect(without.containsKey('planet.jupiter_vakra_or_aticara'), isFalse);
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');

  test('almanac layer at Bhuj 4 Dec 2026', () {
    final sky = Sky(
      latitude: 23.2472446,
      longitude: 69.668339,
      timezone: 'Asia/Kolkata',
      startDate: (2026, 11, 20),
      days: 30,
      month: defaultMonthFn(),
    );
    final s = sky.startJd + 14 + 10 / 24.0;
    final day = almanacForDay(sky, s);
    expect(day['civil'], (2026, 12, 4));
    expect(day['vara_idx'], 5);
    final intervals = (day['intervals']! as List).cast<Map<String, Object?>>();
    final kinds = {for (final r in intervals) r['kind']};
    for (final k in [
      'rahu_kaal',
      'yamaganda',
      'gulika',
      'dur_muhurta',
      'varjyam',
      'abhijit',
      'choghadiya',
    ]) {
      expect(kinds, contains(k), reason: k);
    }
    final rahu = intervals.where((r) => r['kind'] == 'rahu_kaal').toList();
    expect(rahu, hasLength(1));
    expect(rahu[0]['good'], isFalse);
    final abhijit = intervals.where((r) => r['kind'] == 'abhijit').toList();
    expect(abhijit, hasLength(1));
    expect(abhijit[0]['good'], isTrue);
    final rise = day['rise']! as double;
    final sset = day['sunset']! as double;
    expect(rahu[0]['start']! as double,
        closeTo(rise + 3 * (sset - rise) / 8, 1e-9));
    final subs = clipTextWindow(rise, sset, day, on: true);
    final good = subs.where((x) => x['almanac_good'] == true).toList();
    final bad = subs.where((x) => x['almanac_good'] == false).toList();
    expect(good, isNotEmpty);
    expect(bad, isNotEmpty);
    expect(
        bad.any((x) => (x['avoided']! as List).contains('Rahu Kaal')), isTrue);
    expect(
        good.any((x) => (x['preferred']! as List).contains('Abhijit')), isTrue);
    final off = clipTextWindow(rise, sset, day, on: false);
    expect(off, hasLength(1));
    expect(off[0]['almanac_good'], isNull);
    final over = overlayWindows([
      {'start': rise, 'end': sset, 'status': 'doable'},
    ], sky, on: true);
    expect(over[0]['almanac_good'], isTrue);
    expect(over[0]['subwindows'], isNotEmpty);
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');

  test('sarvakala eke is not the default', () {
    final sel = defaultVariantSelection(data);
    expect(sel['SUPV-ASVGS-VIVAH-SARVAKALA'], 'NOT_ADOPTED');
    expect(sel['SUPV-SRM-VIVAH-SARVAKALA'], 'RESTRICTED_GOPINATHA');
  });

  test('why list names dimension and text at Bhuj 4 Dec 2026 10:00 IST', () {
    final sky = Sky(
      latitude: 23.2472446,
      longitude: 69.668339,
      timezone: 'Asia/Kolkata',
      startDate: (2026, 12, 4),
      days: 3,
      month: defaultMonthFn(),
    );
    // 10:00 IST = 04:30 UT
    final now =
        DateTime.utc(2026, 12, 4, 4, 30).millisecondsSinceEpoch / 86400000.0 +
            2440587.5;
    const bhuj = {
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'timezone': 'Asia/Kolkata',
    };
    // A 3-day sky checks the Why list at the chosen instant.
    final r = panditScan(
      data,
      buckets,
      bhuj,
      'vivah',
      nowJd: now,
      almanacOn: true,
      months: 12,
      limit: 3,
      sky: sky, // first/only chunk: 3 days — still checks API shape; full
      // 12-month early-stop is covered when sky is omitted in the next test.
      // The base Why expectation is without vivah dosha cancellations.
      cancellationsOn: false,
    );
    expect(r['civil'], (2026, 12, 4));
    expect(r['add_birth_details'], isTrue);
    final why = (r['verdict']! as Map)['why']! as List;
    expect(why, isNotEmpty);
    expect(
      why.any((i) =>
          (i as Map)['dimension'].toString().contains('weekday') &&
          '${i['detail']}'.contains('Friday morning') &&
          '${i['detail']}'.contains('next good time') &&
          '${i['detail']}'.contains('12:41')),
      isTrue,
      reason: '$why',
    );
    expect(
      why.every((i) =>
          !'${(i as Map)['detail']}'.contains('texts disagree') &&
          !'${i['detail']}'.contains('fails on ') &&
          !'${i['dimension']}'.contains('_') &&
          !'${i['dimension']}'.contains('+')),
      isTrue,
    );
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');

  test('pandit scan vivah at Bhuj 4 Dec 2026', () {
    const bhuj = {
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'timezone': 'Asia/Kolkata',
    };
    final now =
        DateTime.utc(2026, 12, 4, 4, 30).millisecondsSinceEpoch / 86400000.0 +
            2440587.5;
    final r = panditScan(
      data,
      buckets,
      bhuj,
      'vivah',
      nowJd: now,
      almanacOn: true,
      months: 12,
      limit: 3,
    );
    expect(r['civil'], (2026, 12, 4));
    expect(r['almanac_on'], isTrue);
    final v = r['verdict']! as Map<String, Object?>;
    expect(v['status'], anyOf('doable', 'doable_with_caution', 'not_doable'));
    expect(v['why'], isNotEmpty);
    expect(
        (r['rites']! as Map).keys.toSet(), {'marriage', 'groom_goes_to_bride'});
    final windows = r['windows']! as List;
    expect(windows.length, lessThanOrEqualTo(3));
    for (final raw in windows) {
      final w = raw as Map<String, Object?>;
      expect(w['end']! as double, greaterThan(r['now_jd']! as double));
      expect(w['start_ist']! as String, contains('+05:30'));
      expect(w['end_ist'], isNotNull);
    }
    expect((r['timings']! as Map)['total_ms'], greaterThan(0));
    final gold = _loadPanditScanGolden();
    // The base golden is the scan without vivah dosha cancellations.
    final rBase = panditScan(
      data,
      buckets,
      bhuj,
      'vivah',
      nowJd: now,
      almanacOn: true,
      months: 12,
      limit: 3,
      cancellationsOn: false,
    );
    _assertScanMatchesGolden(Map<String, Object?>.from(rBase),
        Map<String, Object?>.from(gold['vivah']! as Map));
    // Two people: age is a caution, not a veto of every date. The next
    // windows stay the same as the no-people scan.
    const bride = {
      'year': 1998,
      'month': 5,
      'day': 12,
      'hour': 10,
      'minute': 15,
      'second': 0,
      'timezone': 'Asia/Kolkata',
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'gender': 'female',
    };
    const groom = {
      'year': 1995,
      'month': 11,
      'day': 3,
      'hour': 8,
      'minute': 30,
      'second': 0,
      'timezone': 'Asia/Kolkata',
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'gender': 'male',
    };
    final two = panditScan(
      data,
      buckets,
      bhuj,
      'vivah',
      nowJd: now,
      people: const {'bride': bride, 'groom': groom},
      almanacOn: true,
      months: 12,
      limit: 3,
    );
    final twoWindows = two['windows']! as List;
    expect(twoWindows.length, windows.length);
    expect(twoWindows.length, 3);
    for (var i = 0; i < windows.length; i++) {
      final a = windows[i] as Map;
      final b = twoWindows[i] as Map;
      expect(a['start'], b['start']);
      expect(a['end'], b['end']);
    }
    expect((two['verdict']! as Map)['caution'], isTrue);
    final age = [
      for (final raw in (two['verdict']! as Map)['why']! as List)
        if ((raw as Map)['dimension'] == 'age') raw
    ];
    expect(age.any((i) => i['caution'] == true), isTrue);
    expect(age.every((i) => i['ok'] == true || i['caution'] == true), isTrue);
    expect(age.any((i) => '${i['detail']}'.contains('odd year of the bride')),
        isTrue);
    expect(
      ((two['verdict']! as Map)['why']! as List)
          .every((i) => !'${(i as Map)['detail']}'.contains('texts disagree')),
      isTrue,
    );
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');

  test('a short prebuilt sky is not cached as a 12-month scan', () {
    const bhuj = {
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'timezone': 'Asia/Kolkata',
    };
    const now = 2461378.6875;
    final shortSky = Sky(
      latitude: 23.2472446,
      longitude: 69.668339,
      timezone: 'Asia/Kolkata',
      startDate: (2026, 12, 4),
      days: 3,
      month: defaultMonthFn(),
    );
    panditScan(
      data,
      buckets,
      bhuj,
      'vivah',
      nowJd: now,
      almanacOn: true,
      months: 12,
      limit: 3,
      sky: shortSky,
      cancellationsOn: false,
    );
    final r = panditScan(
      data,
      buckets,
      bhuj,
      'vivah',
      nowJd: now,
      almanacOn: true,
      months: 12,
      limit: 3,
      cancellationsOn: false,
    );
    final windows = r['windows']! as List;
    expect(windows.length, 3);
    expect((windows[1] as Map)['start'], closeTo(2461384.760536333, 1e-9));
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');

  test('pandit scan travel at Bhuj 4 Dec 2026 matches golden', () {
    const bhuj = {
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'timezone': 'Asia/Kolkata',
    };
    final now =
        DateTime.utc(2026, 12, 4, 4, 30).millisecondsSinceEpoch / 86400000.0 +
            2440587.5;
    final r = panditScan(
      data,
      buckets,
      bhuj,
      'travel',
      nowJd: now,
      almanacOn: true,
      months: 1,
      limit: 3,
    );
    final gold = _loadPanditScanGolden();
    _assertScanMatchesGolden(Map<String, Object?>.from(r),
        Map<String, Object?>.from(gold['travel']! as Map));
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');

  test('coarse skip matches the full 12-month travel scan', () {
    const bhuj = {
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'timezone': 'Asia/Kolkata',
    };
    const now = 2461378.6875; // 4 Dec 2026 10:00 IST
    final r = panditScan(
      data,
      buckets,
      bhuj,
      'travel',
      nowJd: now,
      almanacOn: true,
      months: 12,
      limit: 3,
      skipCoarse: true,
    );
    expect(r['days_scanned'], 120);
    _assertWindows(
      r['windows']! as List,
      [
        {
          'start': 2461497.809154295,
          'end': 2461497.823310982,
          'start_ist': '2027-04-02T12:55:10.931079+05:30',
          'end_ist': '2027-04-02T13:15:34.068842+05:30',
          'preferred': ['Abhijit', 'Shubh'],
          'almanac_good': true,
          'status': 'doable',
        },
        {
          'start': 2461497.7306315764,
          'end': 2461497.744578773,
          'start_ist': '2027-04-02T11:02:06.568199+05:30',
          'end_ist': '2027-04-02T11:22:11.606000+05:30',
          'preferred': ['Amrit'],
          'almanac_good': true,
          'status': 'doable',
        },
        {
          'start': 2461498.162361588,
          'end': 2461498.193905555,
          'start_ist': '2027-04-02T21:23:48.041191+05:30',
          'end_ist': '2027-04-02T22:09:13.439967+05:30',
          'preferred': ['Labh'],
          'almanac_good': true,
          'status': 'doable',
        },
      ],
      'travel-12m-skip',
    );
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');

  test('vivah with two people keeps list-form birth events', () {
    const bhuj = {
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'timezone': 'Asia/Kolkata',
    };
    const bride = {
      'name': 'Asha',
      'year': 1998,
      'month': 5,
      'day': 12,
      'hour': 10,
      'minute': 15,
      'second': 0,
      'timezone': 'Asia/Kolkata',
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'gender': 'female',
    };
    const groom = {
      'name': 'Rohan',
      'year': 1995,
      'month': 11,
      'day': 3,
      'hour': 8,
      'minute': 30,
      'second': 0,
      'timezone': 'Asia/Kolkata',
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'gender': 'male',
    };
    final ctx = ctxFromPeople(
      data,
      buckets,
      'vivah',
      {'bride': bride, 'groom': groom},
      place: bhuj,
      civil: (2026, 12, 4),
    );
    // RuleEnv used to throw when events.birth was a JSON list (the UI shape).
    final env = RuleEnv(ctx, null, null, panditjiCfg(data));
    expect(env.events['birth'], (1998, 5, 12));
    expect(ctx['subject.sex'], 'female');
    expect(ctx['couple.moon_sign_distance'], isA<int>());
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');

  test('planet-state tie stays contested', () {
    const bhuj = {
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'timezone': 'Asia/Kolkata',
    };
    // First Labh window that appeared when planet_state was wrongly demoted.
    const jd = 2461447.427614948;
    final sky = Sky(
      latitude: 23.2472446,
      longitude: 69.668339,
      timezone: 'Asia/Kolkata',
      startDate: (2027, 2, 8),
      days: 8,
      month: defaultMonthFn(),
    );
    final r = panditScan(
      data,
      buckets,
      bhuj,
      'travel',
      nowJd: jd,
      almanacOn: true,
      months: 1,
      limit: 3,
      sky: sky,
    );
    expect((r['verdict']! as Map)['text_status'], 'contested');
    expect(
      ((r['verdict']! as Map)['why']! as List)
          .every((i) => !'${(i as Map)['detail']}'.contains('texts disagree')),
      isTrue,
    );
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');

  test('bride and groom year ordinals are separate', () {
    const bhuj = {
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'timezone': 'Asia/Kolkata',
    };
    const bride = {
      'year': 1998,
      'month': 5,
      'day': 12,
      'hour': 10,
      'minute': 15,
      'second': 0,
      'timezone': 'Asia/Kolkata',
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'gender': 'female',
    };
    const groom = {
      'year': 1995,
      'month': 11,
      'day': 3,
      'hour': 8,
      'minute': 30,
      'second': 0,
      'timezone': 'Asia/Kolkata',
      'latitude': 23.2472446,
      'longitude': 69.668339,
      'gender': 'male',
    };
    final ctx = ctxFromPeople(
      data,
      buckets,
      'vivah',
      {'bride': bride, 'groom': groom},
      place: bhuj,
      civil: (2026, 12, 4),
    );
    // Bride: 28y 6m → 29th year (odd). Groom: 31y 1m → 32nd year (even).
    expect(ctx['girl.year_ordinal_from_birth'], 29);
    expect(ctx['groom.year_ordinal_from_birth'], 32);
    expect(ctx['subject.year_ordinal_from_birth'], 29);
  }, skip: ensureJme() ? false : 'de440.bsp kernel not available');
}

Map<String, Object?> _loadPanditScanGolden() => jsonDecode(
      File('test/fixtures/muhurta_unified/pandit_scan_bhuj.json')
          .readAsStringSync(),
    ) as Map<String, Object?>;

void _assertJd(Object? got, Object? expected, String label) {
  expect((got! as num).toDouble(), closeTo((expected! as num).toDouble(), 1e-9),
      reason: label);
}

void _assertWindows(List<dynamic> got, List<dynamic> expected, String label) {
  expect(got.length, expected.length, reason: label);
  for (var i = 0; i < expected.length; i++) {
    final g = Map<String, Object?>.from(got[i] as Map);
    final e = Map<String, Object?>.from(expected[i] as Map);
    _assertJd(g['start'], e['start'], '$label[$i].start');
    _assertJd(g['end'], e['end'], '$label[$i].end');
    expect(g['start_ist'], e['start_ist'], reason: '$label[$i].start_ist');
    expect(g['end_ist'], e['end_ist'], reason: '$label[$i].end_ist');
    expect(g['status'], e['status'], reason: '$label[$i].status');
    expect(List<Object?>.from((g['preferred'] as List?) ?? const []),
        List<Object?>.from((e['preferred'] as List?) ?? const []),
        reason: '$label[$i].preferred');
    expect(g['almanac_good'], e['almanac_good'],
        reason: '$label[$i].almanac_good');
  }
}

void _assertWhy(List<dynamic> got, List<dynamic> expected) {
  expect(got.length, expected.length, reason: 'why length');
  for (var i = 0; i < expected.length; i++) {
    final g = Map<String, Object?>.from(got[i] as Map);
    final e = Map<String, Object?>.from(expected[i] as Map);
    for (final k in ['ok', 'caution', 'dimension', 'detail', 'text', 'id']) {
      expect(g[k], e[k], reason: 'why[$i].$k');
    }
  }
}

void _assertScanMatchesGolden(
    Map<String, Object?> r, Map<String, Object?> expected) {
  final civil = r['civil']! as (int, int, int);
  expect([civil.$1, civil.$2, civil.$3], expected['civil']);
  _assertJd(r['now_jd'], expected['now_jd'], 'now_jd');
  final av = Map<String, Object?>.from(r['verdict']! as Map);
  final ev = Map<String, Object?>.from(expected['verdict']! as Map);
  expect(av['status'], ev['status']);
  expect(av['text_status'], ev['text_status']);
  _assertWindows(
      r['windows']! as List, expected['windows']! as List, 'windows');
  _assertWhy(av['why']! as List, ev['why']! as List);
  final rites = r['rites']! as Map;
  final expRites = expected['rites']! as Map;
  expect(rites.keys.toSet(), expRites.keys.toSet());
  for (final k in expRites.keys) {
    final gr = Map<String, Object?>.from(rites[k]! as Map);
    final er = Map<String, Object?>.from(expRites[k]! as Map);
    final gv = Map<String, Object?>.from(gr['verdict']! as Map);
    expect(gv['status'], er['status'], reason: 'rite $k status');
    expect(gv['text_status'], er['text_status'], reason: 'rite $k text');
    _assertWindows(gr['windows']! as List, er['windows']! as List, 'rites.$k');
  }
}

int _nCombos(UnifiedRules data, String act, String rite, RuleCfg cfg) {
  final p = data.plan(act, rite,
      ext: cfg.includeExtended, supp: cfg.includeSupplement);
  var n = 1;
  for (final d in dimensions(p, const {}, cfg)) {
    n *= d.$2.length;
  }
  return n;
}
