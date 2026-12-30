// Classical vivah dosha cancellations: defaults, variant options, guards, and
// parity with the astrology engine on Tuesday 29 Dec 2026 at Bhuj (IST).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/pandit_scan.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/panditji.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_classifier.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/sky.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/vivah_cancellations.dart';
import '../astrology/parity_support.dart' show ensureJme;

const bhuj = {
  'name': 'Bhuj',
  'latitude': 23.2472446,
  'longitude': 69.668339,
  'altitude': 0.0,
  'timezone': 'Asia/Kolkata',
};

const puri = {
  'name': 'Puri',
  'latitude': 19.8135,
  'longitude': 85.8312,
  'altitude': 0.0,
  'timezone': 'Asia/Kolkata',
};

/// Julian day of an IST wall-clock time.
double istJd(int y, int mo, int d, int h, int mi, [int s = 0]) =>
    DateTime.utc(y, mo, d, h, mi, s)
            .subtract(const Duration(hours: 5, minutes: 30))
            .millisecondsSinceEpoch /
        86400000.0 +
    2440587.5;

Json _p(int signIdx, String sign, int navIdx,
        {bool combust = false, bool retro = false}) =>
    {
      'sign_idx': signIdx,
      'sign': sign,
      'nav_idx': navIdx,
      'is_combust': combust,
      'is_retrograde': retro,
    };

Map<String, Json> basePlanets([Map<String, Json> overrides = const {}]) {
  final pl = <String, Json>{
    'Sun': _p(8, 'Sagittarius', 0),
    'Moon': _p(4, 'Leo', 4),
    'Mars': _p(4, 'Leo', 4),
    'Mercury': _p(8, 'Sagittarius', 0, combust: true),
    'Jupiter': _p(4, 'Leo', 4, retro: true),
    'Venus': _p(6, 'Libra', 6),
    'Saturn': _p(11, 'Pisces', 11),
  };
  overrides.forEach((k, v) {
    pl[k] = {...pl[k]!, ...v};
  });
  return pl;
}

List<String> titles(Object? cancs) =>
    [for (final c in (cancs as List? ?? const [])) '${(c as Map)['title']}'];

void main() {
  late UnifiedRules data;
  late PanditjiBuckets buckets;
  late Sky skyDec29;
  final skip = ensureJme() ? null : 'de440.bsp kernel not available';

  setUpAll(() {
    data = UnifiedRules(
        File('assets/muhurta_unified/muhurta_activity_rules.json')
            .readAsStringSync());
    buckets = PanditjiBuckets(jsonDecode(
        File('assets/muhurta_unified/panditji_field_buckets.json')
            .readAsStringSync()) as Json);
    if (skip == null) {
      skyDec29 = Sky(
        latitude: 23.2472446,
        longitude: 69.668339,
        timezone: 'Asia/Kolkata',
        startDate: (2026, 12, 29),
        days: 1,
        month: defaultMonthFn(),
      );
    }
  });

  test('default config has cancellations enabled, Arsha-first', () {
    final cfg = panditjiCfg(data);
    expect(cfg.cancellationsOn, isTrue);
    final opts = cancellationOptions(cfg);
    expect(opts['blanket_benefic_houses'], 'kendra');
    expect(opts['mahadosha_guard'], 'strict');
    expect(opts['godhuli_mode'], 'eastern_only');
    expect(opts['vishti_cancellation_mode'], 'mc_1_44');
    expect(opts['siddhi_yoga_mode'], 'on');
    final off = panditjiCfg(data, cancellationsOn: false);
    expect(cancellationsEnabled(off), isFalse);
    final v = panditjiCfg(data,
        cancellations: {'mahadosha_guard': 'permissive', 'unknown': 'x'});
    expect(cancellationOptions(v)['mahadosha_guard'], 'permissive');
    expect(cancellationOptions(v).containsKey('unknown'), isFalse);
  });

  test('combust and debilitated benefics are rejected', () {
    expect(isStrongBenefic('Mercury', {'sign_idx': 8, 'is_combust': true}),
        isFalse);
    expect(isStrongBenefic('Mercury', {'sign_idx': 11, 'is_combust': false}),
        isFalse); // Pisces debilitated
    expect(isStrongBenefic('Mercury', {'sign_idx': 2, 'is_combust': false}),
        isTrue);
    expect(isStrongBenefic('Jupiter', {'sign_idx': 9, 'is_combust': false}),
        isFalse); // Capricorn debilitated
    expect(isStrongBenefic('Jupiter', {'sign_idx': 3, 'is_combust': false}),
        isTrue); // Cancer exalted
    expect(isStrongBenefic('Venus', {'sign_idx': 5, 'is_combust': false}),
        isFalse); // Virgo debilitated
    expect(isStrongBenefic('Venus', {'sign_idx': 6, 'is_combust': false}),
        isTrue); // Libra own sign
    expect(isStrongBenefic('Mars', {'sign_idx': 9, 'is_combust': false}),
        isFalse); // not a benefic
  });

  group('rules on the 29 Dec 2026 sky', () {
    Json apply(Json v, Json facts, Json ctx, RuleCfg cfg, Map<String, Json> pl,
            {Sky? sky, double? jd}) =>
        applyVivahCancellations(v,
            facts: facts,
            ctx: ctx,
            sky: sky ?? skyDec29,
            jd: jd ?? skyDec29.startJd + 0.5,
            cfg: cfg,
            planets: pl);

    test('Samskara Ganapati combined-prohibition guard', () {
      final baseV = <String, Object?>{
        'status': 'doable',
        'grade': 'A',
        'fail_factors': <String>[],
        'contested': <String>[],
        'vetoes': <String>[],
      };
      final facts = <String, Object?>{
        'sun': 'Aries',
        'masa': 'Vaishakha',
        'adhika': true,
        'ritu': 'Vasanta',
        'lagna': 'Libra',
        'nav': 'Aries',
        'vara': 'Monday',
        'nak': 'Rohini',
        'karana': 'Bava',
        'tnum': 5,
        'tord': 5,
        'day': true,
        'night': false,
        'abhijit': false,
      };
      final resOff = apply(baseV, facts, {},
          panditjiCfg(data, cancellationsOn: false), basePlanets());
      expect(resOff['status'], 'not_now');
      expect(
          (resOff['vetoes']! as List)
              .any((x) => '$x'.endsWith('-099a') && '$x'.startsWith('VIVAH-')),
          isTrue);
      expect(resOff['fail_factors'], contains('season'));

      final resOn = apply(baseV, facts, {},
          panditjiCfg(data, cancellationsOn: true), basePlanets());
      expect(resOn['status'], 'not_now');
      expect(resOn['fail_factors'], contains('season'));

      final factsVarsha = {
        ...facts,
        'sun': 'Cancer',
        'adhika': false,
        'ritu': 'Varsha'
      };
      final resVarsha = apply(
          baseV,
          factsVarsha,
          {'region.north_bhagirathi_or_south_godavari': true},
          panditjiCfg(data, cancellationsOn: false),
          basePlanets());
      expect(resVarsha['status'], 'not_now');
      expect(
          (resVarsha['vetoes']! as List)
              .any((x) => '$x'.endsWith('-099a') && '$x'.startsWith('VIVAH-')),
          isTrue);
    }, skip: skip);

    test('mahadosha guard strict vs permissive', () {
      final v = <String, Object?>{
        'status': 'not_now',
        'grade': null,
        'fail_factors': ['planet_state'],
        'contested': <String>[],
        'vetoes': ['VIVAH-SUP-099b'],
      };
      final facts = <String, Object?>{
        'lagna': 'Libra',
        'nav': 'Aries',
        'vara': 'Monday',
        'nak': 'Rohini',
        'karana': 'Bava',
        'tnum': 5,
        'tord': 5,
        'day': true,
        'night': false,
        'abhijit': true,
      };
      final ctx = <String, Object?>{
        'planet.jupiter_asta': true,
        'planet.jupiter_or_venus_asta': true,
      };
      final pl = basePlanets({
        'Jupiter': {'is_combust': true}
      });
      final strict = apply(v, facts, ctx,
          panditjiCfg(data, cancellations: {'mahadosha_guard': 'strict'}), pl);
      expect(strict['status'], 'not_now');
      expect(strict['fail_factors'], contains('planet_state'));
      final perm = apply(
          v,
          facts,
          ctx,
          panditjiCfg(data, cancellations: {'mahadosha_guard': 'permissive'}),
          pl);
      expect(perm['status'], 'doable');
      expect(
          titles(perm['cancellations_applied']), contains('Abhijit muhurta'));
    }, skip: skip);

    test('Abhijit excluded on Wednesday', () {
      final v = <String, Object?>{
        'status': 'not_now',
        'grade': null,
        'fail_factors': ['nakshatra'],
        'contested': <String>[],
        'vetoes': ['VIVAH-087'],
      };
      final facts = <String, Object?>{
        'lagna': 'Pisces',
        'nav': 'Aries',
        'vara': 'Wednesday',
        'nak': 'PurvaPhalguni',
        'karana': 'Bava',
        'tnum': 5,
        'tord': 5,
        'day': true,
        'night': false,
        'abhijit': true,
      };
      final wed = apply(v, facts, {}, panditjiCfg(data), basePlanets());
      expect(wed['status'], 'not_now');
      final tue = apply(v, {...facts, 'vara': 'Tuesday'}, {}, panditjiCfg(data),
          basePlanets());
      expect(tue['status'], 'doable');
      expect(titles(tue['cancellations_applied']).first, 'Abhijit muhurta');
    }, skip: skip);

    test('kendra vs kendra_trikona option', () {
      final v = <String, Object?>{
        'status': 'not_now',
        'grade': null,
        'fail_factors': ['vara'],
        'contested': <String>[],
        'vetoes': ['VIVAH-070e'],
      };
      final facts = <String, Object?>{
        'lagna': 'Sagittarius',
        'nav': 'Aries',
        'vara': 'Tuesday',
        'nak': 'Rohini',
        'karana': 'Bava',
        'tnum': 5,
        'tord': 5,
        'day': true,
        'night': false,
        'abhijit': false,
      };
      final k = apply(
          v,
          facts,
          {},
          panditjiCfg(data,
              cancellations: {'blanket_benefic_houses': 'kendra'}),
          basePlanets());
      expect(k['status'], 'not_now');
      final kt = apply(
          v,
          facts,
          {},
          panditjiCfg(data,
              cancellations: {'blanket_benefic_houses': 'kendra_trikona'}),
          basePlanets());
      expect(kt['status'], 'doable');
      final first = (kt['cancellations_applied']! as List).first as Map;
      expect('${first['title']}', contains('trikona'));
      expect('${first['source']}', contains('Muhurta Chintamani 6.89-91'));
    }, skip: skip);

    test('targeted Sun-sign month and Jupiter own sign', () {
      final vm = <String, Object?>{
        'status': 'not_now',
        'grade': null,
        'fail_factors': ['masa'],
        'contested': <String>[],
        'vetoes': ['VIVAH-SUP-103b'],
      };
      final factsM = <String, Object?>{
        'masa': 'Pausha',
        'sun': 'Capricorn',
        'adhika': false,
        'hari': false,
        'ritu': 'Shishira',
        'lagna': 'Pisces',
        'nav': 'Aries',
        'vara': 'Monday',
        'nak': 'Rohini',
        'karana': 'Bava',
        'tnum': 5,
        'tord': 5,
        'day': true,
        'night': false,
        'abhijit': false,
      };
      final rm = apply(vm, factsM, {}, panditjiCfg(data), basePlanets());
      expect(rm['status'], 'doable');
      expect(titles(rm['cancellations_applied']).first,
          'Sun-sign month allowance');

      final vj = <String, Object?>{
        'status': 'not_now',
        'grade': null,
        'fail_factors': ['planet_state'],
        'contested': <String>[],
        'vetoes': ['VIVAH-SUP-099b'],
      };
      final factsJ = {...factsM, 'masa': 'Magha', 'jup': 'Sagittarius'};
      final rj = apply(
          vj,
          factsJ,
          {'planet.jupiter_vakra_or_aticara': true},
          panditjiCfg(data),
          basePlanets({
            'Jupiter': {
              'sign_idx': 8,
              'sign': 'Sagittarius',
              'is_combust': false
            }
          }));
      expect(rj['status'], 'doable');
      expect(titles(rj['cancellations_applied']).first,
          'Jupiter in own or exalted sign');
    }, skip: skip);

    test('Godhuli eastern default, Pitambara guard', () {
      final skyPuri = Sky(
        latitude: 19.8135,
        longitude: 85.8312,
        timezone: 'Asia/Kolkata',
        startDate: (2026, 12, 29),
        days: 1,
        month: defaultMonthFn(),
      );
      final sset = skyPuri.dayOf(skyPuri.startJd + 0.5).$2!;
      final jd = sset - 0.002;
      expect(isInGodhuli(skyPuri, jd, 'Tuesday'), isTrue);
      final v = <String, Object?>{
        'status': 'not_now',
        'grade': null,
        'fail_factors': ['vara', 'nakshatra'],
        'contested': <String>[],
        'vetoes': ['VIVAH-070e'],
      };
      final facts = <String, Object?>{
        'lagna': 'Pisces',
        'nav': 'Aries',
        'vara': 'Tuesday',
        'nak': 'PurvaPhalguni',
        'karana': 'Bava',
        'tnum': 5,
        'tord': 5,
        'day': true,
        'night': false,
        'abhijit': false,
      };
      final blocked = apply(
          v,
          facts,
          {'region.name': 'kalinga'},
          panditjiCfg(data),
          basePlanets({
            'Moon': {'sign_idx': 4, 'sign': 'Leo'},
            'Mars': {'sign_idx': 2, 'sign': 'Gemini'},
          }),
          sky: skyPuri,
          jd: jd);
      expect(blocked['status'], 'not_now');
      final ok = apply(
          v,
          facts,
          {'region.name': 'kalinga'},
          panditjiCfg(data),
          basePlanets({
            'Moon': {'sign_idx': 3, 'sign': 'Cancer'},
            'Mars': {'sign_idx': 2, 'sign': 'Gemini'},
          }),
          sky: skyPuri,
          jd: jd);
      expect(ok['status'], 'doable');
      expect(
          titles(ok['cancellations_applied']).first, 'Godhuli dusk suspension');
      final off = apply(
          v,
          facts,
          {'region.name': 'kalinga'},
          panditjiCfg(data, cancellations: {'godhuli_mode': 'off'}),
          basePlanets({
            'Moon': {'sign_idx': 3, 'sign': 'Cancer'},
            'Mars': {'sign_idx': 2, 'sign': 'Gemini'},
          }),
          sky: skyPuri,
          jd: jd);
      expect(titles(off['cancellations_applied']),
          isNot(contains('Godhuli dusk suspension')));
    }, skip: skip);

    test('cancellation cuts are empty when cancellations are off', () {
      expect(
          cancellationCuts(skyDec29, skyDec29.startJd, skyDec29.endJd,
              panditjiCfg(data, cancellationsOn: false)),
          isEmpty);
      final cuts = cancellationCuts(
          skyDec29, skyDec29.startJd, skyDec29.endJd, panditjiCfg(data));
      expect(cuts, isNotEmpty);
      expect(cuts, [...cuts]..sort());
    }, skip: skip);
  });

  group('29 Dec 2026 Bhuj parity with astrology', () {
    late Json gold;
    setUpAll(() {
      gold = jsonDecode(File(
              'test/fixtures/muhurta_unified/vivah_cancellations_bhuj_2026-12-29.json')
          .readAsStringSync()) as Json;
    });

    void checkSpans(String key, bool on, bool alm) {
      final r = panditScan(
        data,
        buckets,
        bhuj,
        'vivah',
        nowJd: istJd(2026, 12, 29, 0, 0),
        months: 1,
        limit: 500,
        almanacOn: alm,
        cancellationsOn: on,
      );
      final ws = [
        for (final w in r['windows']! as List)
          if ('${w['start_ist']}'.startsWith('2026-12-29')) w
      ]..sort((a, b) => (a['start']! as num).compareTo(b['start']! as num));
      final exp = gold[key]! as List;
      expect(ws.length, exp.length, reason: '$key span count');
      for (var i = 0; i < exp.length; i++) {
        final g = ws[i] as Map;
        final e = exp[i] as Map;
        expect(g['start'], e['start'], reason: '$key[$i].start');
        expect(g['end'], e['end'], reason: '$key[$i].end');
        expect(g['start_ist'], e['start_ist'], reason: '$key[$i].start_ist');
        expect(g['end_ist'], e['end_ist'], reason: '$key[$i].end_ist');
        expect(g['status'], e['status']);
        expect(jsonEncode(g['cancellations_applied'] ?? const []),
            jsonEncode(e['cancellations_applied']),
            reason: '$key[$i].cancellations_applied');
      }
    }

    test('cancellations OFF: 0 doable spans on 29 Dec', () {
      checkSpans('off_text', false, false);
      checkSpans('off_almanac', false, true);
      expect(gold['off_text'], isEmpty);
    }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));

    test('cancellations ON (default): same 16 doable spans', () {
      checkSpans('on_text', true, false);
      checkSpans('on_almanac', true, true);
      expect((gold['on_text']! as List).length, 16);
      // Default scan (no switch) equals explicit ON.
      final r = panditScan(data, buckets, bhuj, 'vivah',
          nowJd: istJd(2026, 12, 29, 0, 0),
          months: 1,
          limit: 500,
          almanacOn: false);
      final ws = [
        for (final w in r['windows']! as List)
          if ('${w['start_ist']}'.startsWith('2026-12-29')) w
      ];
      expect(ws.length, 16);
    }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));

    test('instant verdicts at 12:45, 19:00 and 23:55 IST', () {
      final inst = gold['instants']! as Json;
      for (final label in ['1245', '1900', '2355']) {
        final h = int.parse(label.substring(0, 2));
        final m = int.parse(label.substring(2));
        for (final on in [false, true]) {
          final r = panditScan(data, buckets, bhuj, 'vivah',
              nowJd: istJd(2026, 12, 29, h, m),
              months: 1,
              limit: 5,
              cancellationsOn: on);
          final e = inst['${label}_${on ? 'on' : 'off'}']! as Json;
          final v = r['verdict']! as Json;
          expect(v['text_status'], e['text_status'], reason: '$label $on');
          expect(jsonEncode(v['cancellations_applied']),
              jsonEncode(e['cancellations_applied']),
              reason: '$label $on cancellations');
          List<Map<String, Object?>> noIds(Object? w) => [
                for (final i in w! as List)
                  Map<String, Object?>.of(i as Map<String, Object?>)
                    ..remove('id')
              ];
          expect(jsonEncode(noIds(v['why'])), jsonEncode(noIds(e['why'])),
              reason: '$label $on why');
          final rites = e['rites']! as Json;
          for (final k in rites.keys) {
            final rv = ((r['rites']! as Map)[k] as Map)['verdict'] as Map;
            final er = rites[k]! as Json;
            expect(rv['text_status'], er['text_status'], reason: '$label $k');
            expect(jsonEncode(rv['cancellations_applied']),
                jsonEncode(er['cancellations_applied']));
          }
        }
      }
    }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));
  });
}
