// Parity of panchanga/*.py modules against Python goldens
// (tool/astrology_parity/gen_panchanga_goldens.py writes one gzip fixture per
// module under test/fixtures/astrology/panchanga/).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/sun_service.dart';
import 'package:nirnay_flutter/astrology/panchanga/kala_nirnaya.dart';
import 'package:nirnay_flutter/astrology/panchanga/panchanga.dart' as p;
import 'package:nirnay_flutter/astrology/panchanga/sankranti.dart';

import 'parity_support.dart';

final Map<String, Object?> g = {
  for (final f
      in Directory('test/fixtures/astrology/panchanga').listSync()
        ..sort((a, b) => a.path.compareTo(b.path)))
    if (f.path.endsWith('.json.gz')) ...loadCases(f.path),
};

List<Object?> _l(Object? v) => v! as List<Object?>;

// Golden-encoded value -> the Dart value the ported code receives.
Object? _dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('dt')) {
    return dt(v);
  }
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{
      for (final e in _l(v['map'])) _l(e)[0]! as String: _dec(_l(e)[1]),
    };
  }
  if (v is List) {
    return [for (final x in v) _dec(x)];
  }
  return v;
}

Map<String, Object> _birth(Object? v) => {
      for (final e in (_dec(v)! as Map<String, Object?>).entries)
        e.key: e.value!,
    };

void main() {
  test('panchanga/panchanga.py pure functions', () {
    expectSame(
      g['pa_consts'],
      () => [
        p.modelClassicalSs,
        p.modelGrahalaghava,
        p.modelMakaranda,
        p.modelModernEphemeris,
        p.defaultBrihaspatiModel,
        p.statusCanonical,
        p.statusExperimental,
        p.statusAstronomicalComparator,
        p.familyTraditionalBarhaspatya,
        p.familyTraditionalMeanJupiter,
        p.familyModernEphemeris,
      ],
      'constants',
    );
    for (final c in _l(g['pa_elem'])) {
      final r = _l(c);
      final s = f(r[0]);
      final m = f(r[1]);
      final pk = r[2];
      final calls = <Object? Function()>[
        () => p.getNakshatraInfo(m),
        () => p.getKarana(s, m),
        () => p.calculateTithi(s, m),
        () => p.calculateYoga(s, m),
        () => p.getAyana(s),
        () => p.getRitu(s),
        () => p.getHinduMonth(s, m, pk),
        () => p.isVishtiKarana(s, m),
        () => p.calculateKundaLagna(s),
      ];
      final engine = <Object? Function()?>[
        () => p.PanchangaEngine.getNakshatraInfo(m),
        () => p.PanchangaEngine.getKarana(s, m),
        () => p.PanchangaEngine.calculateTithi(s, m),
        () => p.PanchangaEngine.calculateYoga(s, m),
        () => p.PanchangaEngine.getAyana(s),
        () => p.PanchangaEngine.getRitu(s),
        null,
        () => p.PanchangaEngine.isVishtiKarana(s, m),
        null,
      ];
      for (var i = 0; i < calls.length; i++) {
        expectSame(r[3 + i], calls[i], 'elem $i $r');
        if (engine[i] != null) {
          expectSame(r[3 + i], engine[i]!, 'engine $i $r');
        }
      }
    }
    for (final c in _l(g['pa_rahita'])) {
      final r = _l(c);
      final a = [for (final x in r.take(4)) x! as int];
      expectSame(
        r[4],
        () => p.calculatePanchakaRahita(a[0], a[1], a[2], a[3]),
        'rahita $r',
      );
      expectSame(
        r[4],
        () => p.PanchangaEngine.calculatePanchakaRahita(a[0], a[1], a[2], a[3]),
        'engine rahita $r',
      );
    }
    for (final c in _l(g['pa_era'])) {
      final r = _l(c);
      final y = r[0]! as int;
      final mo = r[1]! as int;
      final vs = r[2]! as int;
      final mi = r[3]! as int;
      final ams = dt(r[4]);
      final pairs = <(Object? Function(), Object? Function())>[
        (() => p.getSamvat(y, mo), () => p.PanchangaEngine.getSamvat(y, mo)),
        (
          () => p.getSamvatsara(vs),
          () => p.PanchangaEngine.getSamvatsara(vs),
        ),
        (
          () => p.getSamvatsaraSouth(vs),
          () => p.PanchangaEngine.getSamvatsaraSouth(vs),
        ),
        (
          () => p.getSamvatsaraNorth(vs),
          () => p.PanchangaEngine.getSamvatsaraNorth(vs),
        ),
        (
          () => p.getSamvatsaraGujarati(vs),
          () => p.PanchangaEngine.getSamvatsaraGujarati(vs),
        ),
        (
          () => p.getKaliSamvat(vs),
          () => p.PanchangaEngine.getKaliSamvat(vs),
        ),
        (
          () => p.getGujaratiSamvat(vs, mi),
          () => p.PanchangaEngine.getGujaratiSamvat(vs, mi),
        ),
        (
          () => p.resolveChaitradiVikramSamvat(ams, mi),
          () => p.PanchangaEngine.resolveChaitradiVikramSamvat(ams, mi),
        ),
        (
          () => p.resolveEraYearsFromAmantaContext(ams, mi),
          () => p.PanchangaEngine.resolveEraYearsFromAmantaContext(ams, mi),
        ),
      ];
      for (var i = 0; i < pairs.length; i++) {
        expectSame(r[5 + i], pairs[i].$1, 'era $i $r');
        expectSame(r[5 + i], pairs[i].$2, 'engine era $i $r');
      }
    }
    for (final c in _l(g['pa_eracal'])) {
      final r = _l(c);
      final cal = _dec(r[0]) as Map<String, Object?>?;
      expectSame(r[1], () => p.eraYearsFromHinduCalendar(cal), 'cal $r');
      expectSame(
        r[1],
        () => p.PanchangaEngine.eraYearsFromHinduCalendar(cal),
        'engine cal $r',
      );
    }
    for (final c in _l(g['pa_brih'])) {
      final r = _l(c);
      final d = _dec(r[0]);
      final md = r[1] as String?;
      final vs = r[2]! as int;
      final gs = r[4]! as int;
      if (d != null) {
        expectSame(
          r[5],
          () => p.getSamvatsaraBrihaspati(d, model: md),
          'brih $r',
        );
        expectSame(
          r[5],
          () => p.PanchangaEngine.getSamvatsaraBrihaspati(d, model: md),
          'engine brih $r',
        );
      }
      expectSame(
        r[6],
        () => p.buildSamvatsaraCalendarFields(vs, r[3], gs, date: d, model: md),
        'fields $r',
      );
      expectSame(
        r[6],
        () => p.PanchangaEngine.buildSamvatsaraCalendarFields(
          vs,
          r[3],
          gs,
          date: d,
          model: md,
        ),
        'engine fields $r',
      );
    }
  });

  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';

  test('panchanga/panchanga.py with ephemeris', skip: skip, () {
    for (final c in _l(g['pa_day'])) {
      final r = _l(c);
      final b = _birth(r[0]);
      final s = f(r[1]);
      final m = f(r[2]);
      final tp = {
        for (final e in (_dec(r[3])! as Map<String, Object?>).entries)
          e.key: e.value! as double,
      };
      final asc = f(r[4]);
      final asg = r[5]! as int;
      expectSame(r[6], () => p.calculateVara(b), 'vara $r');
      expectSame(
        r[6],
        () => p.PanchangaEngine.calculateVara(b),
        'engine vara $r',
      );
      expectSame(
        r[7],
        () => p.PanchangaEngine.calculateVara(b, SunService()),
        'engine vara service $r',
      );
      expectSame(r[8], () => p.getPanchanga(s, m, b), 'panchanga $r');
      expectSame(
        r[9],
        () => p.check21Mahadoshas(tp, asc, asg),
        'mahadoshas $r',
      );
    }
  });

  test('panchanga/kala_nirnaya.py', () {
    expectSame(
      g['kn_consts'],
      () => [
        KalaNirnayaEngine.ghatiInMinutes,
        KalaNirnayaEngine.palaInSeconds,
        KalaNirnayaEngine.ghatikaPerDay,
        KalaNirnayaEngine.arunodayaGhatikas,
        KalaNirnayaEngine.arunodayaMinutes,
        KalaNirnayaEngine.arunodayaMinGhatikas,
        KalaNirnayaEngine.arunodayaMaxGhatikas,
        KalaNirnayaEngine.dashamiVedhaThresholdGhatikasFromPreviousSunrise,
        KalaNirnayaEngine.dashamiVedhaThresholdMinutesFromPreviousSunrise,
        KalaNirnayaEngine.sankrantiPunyaKaal,
        KalaNirnayaEngine.tithiNames,
      ],
      'constants',
    );
    double? o(Object? v) => v == null ? null : f(v);
    for (final c in _l(g['kn_report'])) {
      final r = _l(c);
      final a = _l(r[0]);
      final e = KalaNirnayaEngine(f(a[0]), f(a[1]));
      expectSame(
        r[2],
        () => e.generateKalaNirnayaReport(
          a[2]! as int,
          f(a[3]),
          f(a[4]),
          f(a[5]),
          f(a[6]),
          f(a[7]),
          f(a[8]),
          previousSunriseJd: o(a[9]),
          dvadashiEndJd: o(a[10]),
          thirdSunriseJd: o(a[11]),
          dashamiStartJd: o(a[12]),
          followingPakshaEndVriddhi: r[1] as bool?,
        ),
        'report $r',
      );
    }
    final e0 = KalaNirnayaEngine(0, 0);
    for (final c in _l(g['kn_ekadashi'])) {
      final r = _l(c);
      final a = _l(r[0]);
      expectSame(
        r[3],
        () => e0.determineEkadashi(
          f(a[0]),
          f(a[1]),
          f(a[2]),
          f(a[3]),
          f(a[4]),
          f(a[5]),
          tradition: r[1]! as String,
          previousSunriseJd: o(a[6]),
          arunodayaGhatikas: f(a[7]),
          sunsetJd: o(a[8]),
          dvadashiEndJd: o(a[9]),
          thirdSunriseJd: o(a[10]),
          dashamiStartJd: o(a[11]),
          followingPakshaEndVriddhi: r[2] as bool?,
        ),
        'ekadashi $r',
      );
    }
    for (final c in _l(g['kn_punya'])) {
      final r = _l(c);
      final a = _l(r[1]);
      expectSame(
        r[2],
        () => e0.calculatePunyaKaal(
          r[0]! as String,
          f(a[0]),
          f(a[1]),
          f(a[2]),
          f(a[3]),
          o(a[4]),
        ),
        'punya $r',
      );
    }
  });

  test('panchanga/sankranti.py',
      skip: ensureJme() ? false : 'de440.bsp not found', () {
    for (final c in _l(g['sk_category'])) {
      final r = _l(c);
      expectSame(r[1], () => getTithiCategory(r[0]! as int), 'category $r');
    }
    for (final c in _l(g['sk_rows'])) {
      final r = _l(c);
      final a = _l(r[0]);
      final y = a[0]! as int;
      final tz = a[1]! as String;
      final la = f(a[2]);
      final lo = f(a[3]);
      expectSame(
          r[1], () => findMakarSankrantiIngress(y, tz, la, lo), 'ingress $a');
      expectSame(
          r[2], () => calculateSankrantiPhala(y, tz, la, lo), 'phala $a');
    }
  });
}
