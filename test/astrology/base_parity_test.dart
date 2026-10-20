// Parity of the astrology base layer against Python golden fixtures
// (tool/astrology_parity/gen_base_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/ephemeris.dart' as eph;
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jme;
import 'package:nirnay_flutter/astrology/core/config.dart' as config;
import 'package:nirnay_flutter/astrology/core/core.dart' as core;
import 'package:nirnay_flutter/astrology/core/enums.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/core/py_tz.dart';
import 'package:nirnay_flutter/astrology/core/runtime_clock.dart' as rc;

import 'parity_support.dart';

List<Object?> l(Object? v) => v! as List<Object?>;

Map<String, Object> birthOf(Object? v) {
  final out = <String, Object>{};
  for (final e in l((v! as Map)['map'])) {
    final kv = l(e);
    final val = kv[1];
    out[kv[0]! as String] = isFloat(val) ? f(val) : val!;
  }
  return out;
}

void main() {
  group('py_compat', () {
    test('float % and //', () {
      for (final c in cases('py_mod')) {
        final r = l(c);
        expectSame(r[2], () => pyMod(f(r[0]), f(r[1])), 'mod $r');
      }
      for (final c in cases('py_floordiv')) {
        final r = l(c);
        expectSame(r[2], () => pyFloorDiv(f(r[0]), f(r[1])), 'floordiv $r');
      }
    });
    test('round', () {
      for (final c in cases('py_round')) {
        final r = l(c);
        expectSame(r[1], () => pyRound(f(r[0])), 'round $r');
      }
      for (final c in cases('py_round_digits')) {
        final r = l(c);
        expectSame(
          r[2],
          () => pyRoundDigits(f(r[0]), r[1]! as int),
          'round digits $r',
        );
      }
    });
    test('float formatting', () {
      for (final c in cases('fmt')) {
        final r = l(c);
        final x = f(r[0]);
        expect(pyFormatF(x, 2), r[1], reason: '.2f $r');
        expect(pyFormatF(x, 6), r[2], reason: '.6f $r');
        expect(pyFormatG(x, 14), r[3], reason: '.14g $r');
        expect(pyFormatG(x, 6), r[4], reason: '.6g $r');
        expect(pyFormatE(x, 3), r[5], reason: '.3e $r');
        expect(pyReprFloat(x), r[6], reason: 'repr $r');
      }
    });
    test('timedelta float construction', () {
      for (final c in cases('timedelta_days')) {
        final r = l(c);
        expect(pyTimedeltaMicros(days: f(r[0])), r[1], reason: '$r');
      }
      for (final c in cases('timedelta_seconds')) {
        final r = l(c);
        expect(pyTimedeltaMicros(seconds: f(r[0])), r[1], reason: '$r');
      }
    });
    test('pytz localize and UTC conversion', () {
      for (final c in cases('pytz_localize')) {
        final r = l(c);
        final zone = PyTzZone(r[0]! as String);
        final local = zone.localize(dt(r[1]), isDst: r[2]! as bool);
        expectSame(r[3], () => local, 'localize $r');
        expectSame(r[4], local.toUtc, 'utc $r');
      }
    });
  });

  group('core.py', () {
    test('ints beyond 64 bits are refused, not saturated', () {
      for (final c in cases('int_overflow')) {
        expect(() => pyInt(f(c)), throwsUnsupportedError, reason: '$c');
      }
    });
    test('angles and signs', () {
      for (final c in cases('core_to_dms')) {
        final r = l(c);
        expectSame(r[1], () => core.toDms(f(r[0])), 'to_dms $r');
      }
      for (final c in cases('core_normalize')) {
        final r = l(c);
        expectSame(r[1], () => core.normalize(f(r[0])), 'normalize $r');
      }
      for (final c in cases('core_get_angular_distance')) {
        final r = l(c);
        expectSame(
          r[2],
          () => core.getAngularDistance(f(r[0]), f(r[1])),
          'dist $r',
        );
      }
      for (final c in cases('core_get_sign')) {
        final r = l(c);
        expectSame(r[1], () => core.getSign(f(r[0])), 'sign $r');
      }
      for (final c in cases('core_get_sign_lon')) {
        final r = l(c);
        expectSame(r[1], () => core.getSignLon(f(r[0])), 'sign_lon $r');
      }
      for (final c in cases('core_count_signs')) {
        final r = l(c);
        expect(
          core.countSigns(r[0]! as int, r[1]! as int, forward: r[2]! as bool),
          r[3],
          reason: '$r',
        );
      }
      for (final c in cases('core_get_house_num_from_lagna')) {
        final r = l(c);
        expect(
          core.getHouseNumFromLagna(r[0]! as int, r[1]! as int),
          r[2],
          reason: '$r',
        );
      }
      for (final c in cases('core_get_navamsa_sign')) {
        final r = l(c);
        expectSame(r[1], () => core.getNavamsaSign(f(r[0])), 'navamsa $r');
      }
      for (final c in cases('core_signed_diff')) {
        final r = l(c);
        expectSame(
          r[2],
          () => core.signedDiff(f(r[0]), f(r[1])),
          'signed $r',
        );
      }
      for (final c in cases('core_minimal_angular_separation')) {
        final r = l(c);
        expectSame(
          r[2],
          () => core.minimalAngularSeparation(f(r[0]), f(r[1])),
          'sep $r',
        );
      }
      for (final c in cases('core_format_angle')) {
        final r = l(c);
        expectSame(r[1], () => core.formatAngle(f(r[0]), 'dms'), 'dms $r');
        expectSame(r[2], () => core.formatAngle(f(r[0])), 'deg $r');
      }
    });
    test('durations and periods', () {
      for (final c in cases('core_get_duration_ymd')) {
        final r = l(c);
        expectSame(
          r[2],
          () => core.getDurationYmd(f(r[0]), f(r[1])),
          'ymd $r',
        );
      }
      for (final c in cases('core_format_duration')) {
        final r = l(c);
        expectSame(r[1], () => core.formatDuration(f(r[0])), 'dur $r');
      }
      for (final c in cases('core_add_period')) {
        final r = l(c);
        final d = isFloat(r[3]) ? f(r[3]) : r[3]! as int;
        expectSame(
          r[4],
          () => core.addPeriod(dt(r[0]), r[1]! as int, r[2]! as int, d),
          'add_period $r',
        );
      }
    });
    test('time helpers', () {
      for (final c in cases('core_time')) {
        final r = l(c);
        final d = dt(r[0]);
        expectSame(r[1], () => core.toDecimalHours(d), 'dec $r');
        expect(core.formatTime(d), r[2]);
        expect(core.formatTime(d, '24h'), r[3]);
        expect(core.formatDateTime(d), r[4]);
        expect(core.formatDateTime(d, 'indian_24h'), r[5]);
        expect(core.formatDateTime(d, 'iso8601'), r[6]);
      }
      for (final c in cases('core_diff')) {
        final r = l(c);
        expectSame(
          r[2],
          () => core.getTimeDiffMinutesPrecise(dt(r[0]), dt(r[1])),
          'diff $r',
        );
        expectSame(
          r[3],
          () => core.toDecimalHoursFromBase(dt(r[0]), dt(r[1])),
          'base $r',
        );
      }
      for (final c in cases('core_diff_aware')) {
        final r = l(c);
        expectSame(
          r[2],
          () => core.getTimeDiffMinutesPrecise(dt(r[0]), dt(r[1])),
          'diff aware $r',
        );
      }
      for (final c in cases('core_time_aware')) {
        final r = l(c);
        expect(core.formatDateTime(dt(r[0]), 'iso8601'), r[1]);
      }
    });
  });

  group('runtime_clock.py', () {
    test('parse, ensure, configure', () {
      for (final c in cases('runtime_parse')) {
        final r = l(c);
        expectSame(r[1], () => rc.parseUtcInstant(r[0]! as String), '$r');
      }
      for (final c in cases('runtime_ensure_utc')) {
        final r = l(c);
        expectSame(r[1], () => rc.ensureUtc(dt(r[0])), '$r');
      }
      for (final c in cases('runtime_configure')) {
        final r = l(c);
        final env = (r[1]! as Map).cast<String, String>();
        expectSame(
          r[2],
          () => rc.configureRun(l(r[0]).cast<String>(), env),
          '$r',
        );
      }
    });
  });

  group('enums.py', () {
    test('members and methods', () {
      final e = goldens()['enums']! as Map<String, Object?>;
      final dartEnums = <String, List<dynamic>>{
        'Vara': Vara.values,
        'Tithi': Tithi.values,
        'Paksha': Paksha.values,
        'Nakshatra': Nakshatra.values,
        'Yoga': Yoga.values,
        'Karana': Karana.values,
        'Masa': Masa.values,
        'Ritu': Ritu.values,
        'Samvatsara': Samvatsara.values,
        'Muhurta': Muhurta.values,
        'Hora': Hora.values,
        'Choghadiya': Choghadiya.values,
        'Rasi': Rasi.values,
        'CalendarType': CalendarType.values,
      };
      for (final MapEntry(key: name, value: rows) in e.entries) {
        final members = dartEnums[name]!;
        final rl = l(rows);
        expect(members.length, rl.length, reason: name);
        for (var i = 0; i < rl.length; i++) {
          final row = rl[i]! as Map<String, Object?>;
          final dynamic m = members[i];
          expect(m.value, row['value'], reason: '$name $i');
          expect(m.name_, row['name'], reason: '$name $i');
          Object? call(String k) => switch (k) {
                'get_name' => m.getName(),
                'get_deity' => m.getDeity(),
                'get_symbol' => m.getSymbol(),
                'get_ruling_planet' => m.getRulingPlanet(),
                'get_description' => m.getDescription(),
                'get_nature' => m.getNature(),
                'is_auspicious' => m.isAuspicious(),
                'get_base_quality' => m.getBaseQuality(),
                'is_base_auspicious' => m.isBaseAuspicious(),
                'get_normalized_index' => m.getNormalizedIndex(),
                'get_paksha' => (m.getPaksha() as Paksha).value,
                _ => throw ArgumentError(k),
              };
          for (final k in row.keys) {
            if (k != 'value' && k != 'name') {
              expect(call(k), row[k], reason: '$name.$k $i');
            }
          }
        }
      }
    });
    test('classifiers and sequences', () {
      for (final c in cases('enum_tithi_from_angle')) {
        final r = l(c);
        expectSame(r[1], () => Tithi.fromAngle(f(r[0])).value, 'tithi $r');
        expectSame(
          r[2],
          () => Tithi.getFractionRemainingAtAngle(f(r[0])),
          'frac $r',
        );
      }
      for (final c in cases('enum_nak')) {
        final r = l(c);
        expectSame(
          r[1],
          () => Nakshatra.fromLongitude(f(r[0])).value,
          'nak $r',
        );
        expectSame(r[2], () => Nakshatra.getPada(f(r[0])), 'pada $r');
        expectSame(r[3], () => Yoga.fromAngle(f(r[0])).value, 'yoga $r');
      }
      for (final c in cases('enum_karana')) {
        final r = l(c);
        expect(
          Karana.fromTithi(r[0]! as int, f(r[1])).value,
          r[2],
          reason: '$r',
        );
      }
      final s = goldens()['enum_seq']! as Map<String, Object?>;
      expect([
        for (final m in Muhurta.getDaySequence()) m.value,
      ], s['muhurta_day']);
      expect([
        for (final m in Muhurta.getNightSequence()) m.value,
      ], s['muhurta_night']);
      expect([
        for (var i = -1; i < 8; i++) Muhurta.getWeekdayDurMuhurtaIndexes(i),
      ], s['muhurta_weekday']);
      expect([
        for (final v in Vara.values)
          [for (final h in Hora.getSequence(v)) h.value],
      ], s['hora']);
      expect([
        for (final v in Vara.values)
          [for (final h in Choghadiya.getDaySequence(v)) h.value],
      ], s['chog_day']);
      expect([
        for (final v in Vara.values)
          [for (final h in Choghadiya.getNightSequence(v)) h.value],
      ], s['chog_night']);
      for (final c in cases('enum_of_errors')) {
        final r = l(c);
        expectSame(r[1], () => Nakshatra.of(r[0]! as int).value, '$r');
      }
    });
  });

  group('jme_compat.py + ephemeris.py + config.py (de440.bsp)', () {
    final ready = ensureJme();
    final skip = ready
        ? false
        : 'de440.bsp not found; set JME_KERNEL_PATH to run the JME parity';

    test('engine and calendar', () {
      expectSame(goldens()['jme_engine'], () => jme.RESOLVED_ENGINE, 'engine');
      for (final c in cases('jme_julday')) {
        final r = l(c);
        expectSame(
          r[5],
          () => jme.julday(
            r[0]! as int,
            r[1]! as int,
            r[2]! as int,
            f(r[3]),
            r[4]! as int,
          ),
          'julday $r',
        );
      }
      for (final c in cases('jme_revjul')) {
        final r = l(c);
        expectSame(r[1], () => jme.revjul(f(r[0])), 'revjul $r');
        expectSame(r[2], () => jme.jdToUtc(f(r[0])), 'jd_to_utc $r');
      }
      final t = cases('jme_tables');
      expectSame(t[0], jme.leapSecondTableInfo, 'leap');
      expectSame(t[1], jme.deltaTIersTableInfo, 'dT');
      expect(jme.getJplCenterPolicy(), t[2]);
      for (final c in cases('jme_time_scale')) {
        final r = l(c);
        expectSame(
          r[3],
          () => jme.timeScaleConvert(f(r[0]), 0, r[1]! as int, r[2]! as int),
          'tsc $r',
        );
      }
    }, skip: skip);

    test('ayanamsa', () {
      const sid = <String, int>{
        'SIDM_FAGAN_BRADLEY': jme.SIDM_FAGAN_BRADLEY,
        'SIDM_KRISHNAMURTI': jme.SIDM_KRISHNAMURTI,
        'SIDM_LAHIRI': jme.SIDM_LAHIRI,
        'SIDM_RAMAN': jme.SIDM_RAMAN,
        'SIDM_SS_CITRA': jme.SIDM_SS_CITRA,
        'SIDM_SS_REVATI': jme.SIDM_SS_REVATI,
        'SIDM_SURYASIDDHANTA': jme.SIDM_SURYASIDDHANTA,
        'SIDM_TRUE_CITRA': jme.SIDM_TRUE_CITRA,
        'SIDM_TRUE_REVATI': jme.SIDM_TRUE_REVATI,
      };
      for (final c in cases('jme_ayanamsa')) {
        final r = l(c);
        expectSame(
          r[3],
          () => jme.getAyanamsaUt(
            f(r[0]),
            model: sid[r[1]],
            trueOfDate: r[2]! as bool,
          ),
          'ayanamsa $r',
        );
      }
    }, skip: skip);

    test('calc_ut, houses, rise_trans, misc, eclipses', () {
      const bodies = {
        'SUN': jme.SUN,
        'MOON': jme.MOON,
        'MERCURY': jme.MERCURY,
        'VENUS': jme.VENUS,
        'MARS': jme.MARS,
        'JUPITER': jme.JUPITER,
        'SATURN': jme.SATURN,
        'MEAN_NODE': jme.MEAN_NODE,
        'TRUE_NODE': jme.TRUE_NODE,
      };
      const flags = {
        'JME': jme.FLG_JME,
        'JME_SID': jme.FLG_JME | jme.FLG_SIDEREAL,
        'JME_SPEED': jme.FLG_JME | jme.FLG_SPEED,
        'JME_SID_SPEED': jme.FLG_JME | jme.FLG_SIDEREAL | jme.FLG_SPEED,
        'TRUEPOS': jme.FLG_JME | jme.FLG_TRUE_POSITION,
        'EQU': jme.FLG_JME | jme.FLG_EQUATORIAL | jme.FLG_SPEED,
        'HELIO': jme.FLG_JME | jme.FLG_HELCTR,
      };
      for (final c in cases('jme_calc_ut')) {
        final r = l(c);
        final mode = r[3] == 'KP' ? jme.SIDM_KRISHNAMURTI : jme.SIDM_TRUE_CITRA;
        expectSame(
          r[4],
          () => jme.withSiderealMode(
            mode,
            () => jme.calcUt(f(r[0]), bodies[r[1]]!, flags[r[2]]!),
          ),
          'calc_ut $r',
        );
      }
      for (final c in cases('jme_houses')) {
        final r = l(c);
        expectSame(
          r[4],
          () => jme.houses(f(r[0]), f(r[1]), f(r[2]), r[3]!),
          'houses $r',
        );
      }
      const geo = [69.666667, 23.25, 110.0];
      for (final c in cases('jme_rise_trans')) {
        final r = l(c);
        expectSame(
          r[4],
          () => jme.riseTrans(
            f(r[0]),
            bodies[r[1]]!,
            r[2]! as int,
            geo,
            flags: r[3]! as int,
          ),
          'rise $r',
        );
      }
      for (final c in cases('jme_misc')) {
        final r = l(c);
        final j = f(r[0]);
        expectSame(r[1], () => jme.timeEqu(j), 'time_equ $r');
        expect(jme.dayOfWeek(j), r[2]);
        expectSame(r[3], () => jme.sidtime(j), 'sidtime $r');
        expectSame(r[4], () => jme.siderealTimeEx(j), 'gst app $r');
        expectSame(
          r[5],
          () => jme.siderealTimeEx(j, apparent: false),
          'gst mean $r',
        );
      }
      for (final c in cases('jme_eclipse')) {
        final r = l(c);
        final j = f(r[0]);
        expectSame(r[1], () => jme.lunEclipseWhen(j, jme.FLG_JME, false), 'l');
        expectSame(
          r[2],
          () => jme.solEclipseWhenGlob(j, jme.FLG_JME, 0, false),
          's',
        );
        expectSame(
          r[3],
          () => jme.lunEclipseWhenLoc(j, jme.FLG_JME, geo, false),
          'll',
        );
        expectSame(
          r[4],
          () => jme.solEclipseWhenLoc(j, jme.FLG_JME, geo, false),
          'sl',
        );
        expectSame(r[5], () => jme.lunEclipseHow(j, jme.FLG_JME, geo), 'lh');
        expectSame(r[6], () => jme.solEclipseHow(j, jme.FLG_JME, geo), 'sh');
      }
    }, skip: skip);

    test('kernel edges raise instead of returning placeholders', () {
      const geo = [69.666667, 23.25, 110.0];
      for (final c in cases('jme_kernel_edges')) {
        final r = l(c);
        final j = f(r[0]);
        expectSame(r[1], jme.kernelCoverage, 'coverage $j');
        expectSame(
          r[2],
          () => jme.calcUt(j, jme.SUN, jme.FLG_JME | jme.FLG_SIDEREAL),
          'sun $j',
        );
        expectSame(
          r[3],
          () => jme.calcUt(j, jme.MOON, jme.FLG_JME | jme.FLG_SPEED),
          'moon $j',
        );
        expectSame(
          r[4],
          () => jme.calcUt(j, jme.MEAN_NODE, jme.FLG_JME | jme.FLG_SIDEREAL),
          'node $j',
        );
        expectSame(r[5], () => jme.timeEqu(j), 'time_equ $j');
        expectSame(
          r[6],
          () => jme.riseTrans(j, jme.SUN, jme.CALC_RISE, geo),
          'rise $j',
        );
        expectSame(
          r[7],
          () => jme.lunEclipseWhen(j, jme.FLG_JME, false),
          'lunar eclipse $j',
        );
        expectSame(
          r[8],
          () => jme.solEclipseWhenLoc(j, jme.FLG_JME, geo, false),
          'solar eclipse $j',
        );
      }
      for (final c in cases('ephemeris_kernel_edges')) {
        final r = l(c);
        expectSame(
          r[1],
          () => eph.calculatePlanets(dt(r[0]), 23.25, 69.666667),
          'calculate_planets $r',
        );
      }
    }, skip: skip);

    test('ephemeris.py and config.py', () {
      for (final c in cases('ephemeris')) {
        final row = c! as Map<String, Object?>;
        final b = birthOf(row['birth']);
        expectSame(row['to_jd_utc'], () => eph.toJdUtc(b), 'jd $b');
        expectSame(row['get_planets'], () => eph.getPlanets(b), 'planets $b');
        expectSame(
          row['get_full_orbital_data'],
          () => eph.getFullOrbitalData(b),
          'orbital $b',
        );
        expectSame(row['get_ascendant'], () => eph.getAscendant(b), 'asc $b');
        expectSame(row['get_julian_day'], () => eph.getJulianDay(b), 'jd $b');
      }
      for (final c in cases('ephemeris_ayanamsa')) {
        final r = l(c);
        expectSame(r[1], () => eph.getAyanamsa(f(r[0])), 'ayan $r');
      }
      for (final c in cases('ephemeris_bridges')) {
        final r = l(c);
        final d = dt(r[0]);
        expectSame(
          r[1],
          () => eph.calculatePlanets(d, 23.25, 69.666667),
          'planets $r',
        );
        expectSame(
          r[2],
          () => eph.calculateHouses(d, 23.25, 69.666667),
          'houses $r',
        );
      }
      final cfg = goldens()['config']! as Map<String, Object?>;
      expectSame(cfg['AYANAMSA_DEG'], () => config.AYANAMSA_DEG, 'ayan deg');
      expect(config.AYANAMSA, cfg['AYANAMSA']);
      expect(config.DIVISIONS, cfg['DIVISIONS']);
      expectSame(cfg['BIRTH'], () => config.BIRTH, 'BIRTH');
      expectSame(cfg['CURRENT'], () => config.CURRENT, 'CURRENT');
      expect(config.PANCHANGA_CALENDAR_TYPE, cfg['PANCHANGA_CALENDAR_TYPE']);
      expect(config.PANCHANGA_LOCALE, cfg['PANCHANGA_LOCALE']);
      expect(
        config.PANCHANG_SHANNAVATI_PROFILE,
        cfg['PANCHANG_SHANNAVATI_PROFILE'],
      );
      expect(config.NAME, cfg['NAME']);
    }, skip: skip);
  });
}
