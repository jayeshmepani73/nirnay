/// Port of `astronomy/jme_compat.py`: the small call surface the astrology
/// code uses on top of the JME engine.
///
/// Python configures the engine at import time from `JME_RUNTIME_ENGINE` and
/// `JME_KERNEL_PATH` and downloads `de440.bsp` when it is missing. A mobile
/// app cannot download a 114 MiB kernel at start-up, so here the caller passes
/// the engine name and kernel path to [configureJmeCompat] once, before any
/// other call. Everything after configuration matches Python call for call.
library;

import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';

import '../core/py_compat.dart';

JmeEph? _jmeInstance;

/// Per-function native call statistics, collected only while set (for
/// profiling; null in normal runs).
JmeStats? jmeStats;

/// Counts, total time and repeated identical-argument calls per wrapper.
class JmeStats {
  final calls = <String, int>{};
  final micros = <String, int>{};
  final repeats = <String, int>{};
  final _seen = <String, Set<String>>{};
  final _clock = Stopwatch()..start();

  T record<T>(String name, String key, T Function() body) {
    final t0 = _clock.elapsedMicroseconds;
    try {
      return body();
    } finally {
      micros[name] = (micros[name] ?? 0) + _clock.elapsedMicroseconds - t0;
      calls[name] = (calls[name] ?? 0) + 1;
      if (!(_seen[name] ??= <String>{}).add(key)) {
        repeats[name] = (repeats[name] ?? 0) + 1;
      }
    }
  }
}

/// Results of pure native calls made during one engine session, keyed by
/// every input including the sidereal mode; null outside a session.
Map<Object, Object>? _memo;
const _memoMax = 200000;

T _m<T extends Object>(Object key, T Function() body) {
  final m = _memo;
  if (m == null) {
    return body();
  }
  final hit = m[key];
  if (hit != null) {
    return hit as T;
  }
  final v = body();
  if (m.length >= _memoMax) {
    m.clear();
  }
  m[key] = v;
  return v;
}

/// Runs [body] as one engine session: identical pure calls (positions,
/// houses, rise/set, ayanamsa) are computed once, and the default True
/// Citra sidereal mode is restored afterwards for the next task sharing
/// the native engine.
T withEngineSession<T>(T Function() body) {
  final outer = _memo;
  _memo ??= <Object, Object>{};
  try {
    return body();
  } finally {
    if (outer == null) {
      _memo = null;
      setSidMode(JME_SIDEREAL_TRUE_CITRA);
    }
  }
}

T _st<T>(String name, String Function() key, T Function() body) {
  final s = jmeStats;
  return s == null ? body() : s.record(name, key(), body);
}

JmeBindings get _jme {
  final j = _jmeInstance;
  if (j == null) {
    throw StateError('configureJmeCompat() must be called first');
  }
  return j.bindings;
}

/// The underlying engine, for code that needs the raw wrapper.
JmeEph get jmeInstance {
  final j = _jmeInstance;
  if (j == null) {
    throw StateError('configureJmeCompat() must be called first');
  }
  return j;
}

(int, double, double) _sidMode = (JME_SIDEREAL_TRUE_CITRA, 0.0, 0.0);

const double _jplProbeJd = 2451545;

const int gregCal = JME_CALENDAR_GREGORIAN;
const int julCal = JME_CALENDAR_JULIAN;
const int calendarGregorian = JME_CALENDAR_GREGORIAN;
const int calendarJulian = JME_CALENDAR_JULIAN;

const int sun = JME_BODY_SUN;
const int moon = JME_BODY_MOON;
const int mercury = JME_BODY_MERCURY;
const int venus = JME_BODY_VENUS;
const int mars = JME_BODY_MARS_BARYCENTER;
const int jupiter = JME_BODY_JUPITER_BARYCENTER;
const int saturn = JME_BODY_SATURN_BARYCENTER;
const int meanNode = JME_BODY_MEAN_NODE;
const int trueNode = JME_BODY_TRUE_NODE;

const int flgJme = JME_CALC_HIGH_PRECISION;
const int flgSidereal = JME_CALC_SIDEREAL;
const int flgSpeed = JME_CALC_SPEED;
const int flgTruePosition = JME_CALC_TRUE_POSITION;
const int flgNoAberration = JME_CALC_NO_ABERRATION;
const int flgHelctr = JME_CALC_HELIOCENTRIC;
const int flgEquatorial = JME_CALC_EQUATORIAL;
const int helio = JME_CALC_HELIOCENTRIC;

const int sidmLahiri = JME_SIDEREAL_LAHIRI;
const int sidmFaganBradley = JME_SIDEREAL_FAGAN_BRADLEY;
const int sidmRaman = JME_SIDEREAL_RAMAN;
const int sidmKrishnamurti = JME_SIDEREAL_KRISHNAMURTI;
const int sidmSsCitra = JME_SIDEREAL_SS_CITRA;
const int sidmSsRevati = JME_SIDEREAL_SS_REVATI;
const int sidmSuryasiddhanta = JME_SIDEREAL_SURYASIDDHANTA;
const int sidmTrueCitra = JME_SIDEREAL_TRUE_CITRA;
const int sidmTrueRevati = JME_SIDEREAL_TRUE_REVATI;
const int sidmUser = JME_SIDEREAL_USER;

const int calcRise = JME_RISE_RISE;
const int calcSet = JME_RISE_SET;
const int calcMtransit = JME_RISE_MERIDIAN_TRANSIT;
const int calcItransit = JME_RISE_ANTI_MERIDIAN_TRANSIT;
const int bitDiscCenter = JME_RISE_DISC_CENTER;
const int bitCivilTwilight = JME_RISE_CIVIL_TWILIGHT;
const int bitNauticTwilight = JME_RISE_NAUTICAL_TWILIGHT;
const int bitAstroTwilight = JME_RISE_ASTRONOMICAL_TWILIGHT;

const Map<String, int> _houseSystems = {
  'A': JME_HOUSE_EQUAL,
  'B': JME_HOUSE_ALCABITIUS,
  'C': JME_HOUSE_CAMPANUS,
  'E': JME_HOUSE_EQUAL,
  'G': JME_HOUSE_GAUQUELIN,
  'H': JME_HOUSE_AZIMUTHAL,
  'K': JME_HOUSE_KOCH,
  'M': JME_HOUSE_MORINUS,
  'O': JME_HOUSE_PORPHYRIUS,
  'P': JME_HOUSE_PLACIDUS,
  'R': JME_HOUSE_REGIOMONTANUS,
  'T': JME_HOUSE_POLICH_PAGE,
  'U': JME_HOUSE_KRUSINSKI,
  'V': JME_HOUSE_VEHLOW_EQUAL,
  'W': JME_HOUSE_WHOLE_SIGN,
  'X': JME_HOUSE_MERIDIAN,
};

const int calcHighPrecision = JME_CALC_HIGH_PRECISION;
const int ok = JME_OK;
const int eclipseVisible = JME_ECLIPSE_VISIBLE;
const int eclipseLunarTotal = JME_ECLIPSE_LUNAR_TOTAL;
const int eclipseLunarPartial = JME_ECLIPSE_LUNAR_PARTIAL;
const int eclipseSolarTotal = JME_ECLIPSE_SOLAR_TOTAL;
const int eclipseSolarAnnular = JME_ECLIPSE_SOLAR_ANNULAR;
const int eclipseSolarHybrid = JME_ECLIPSE_SOLAR_HYBRID;
const int eclipseLunarPenumbral = JME_ECLIPSE_LUNAR_PENUMBRAL;

/// Python `RuntimeError`.
class JmeRuntimeError implements Exception {
  JmeRuntimeError(this.message);
  final String message;
  @override
  String toString() => 'RuntimeError: $message';
}

/// Python `EphemerisError`: the engine rejected a calculation.
class EphemerisError extends JmeRuntimeError {
  EphemerisError(super.message);
  @override
  String toString() => 'EphemerisError: $message';
}

/// Python `EphemerisRangeError`: the instant is outside the loaded kernel.
class EphemerisRangeError extends EphemerisError {
  EphemerisRangeError(super.message);
  @override
  String toString() => 'EphemerisRangeError: $message';
}

String _decode(Pointer<Char> err) => err.cast<Utf8>().toDartString();

/// Loaded JPL kernel name and its first/last JD (TDB), or null without JPL.
(String, double, double)? kernelCoverage() => using((a) {
      final first = a<Double>();
      final last = a<Double>();
      final continuous = a<Int>();
      if (_jme.jme_jpl_coverage(first, last, continuous, a<Char>(256)) != 0) {
        return null;
      }
      final raw = _jme.jme_jpl_file();
      var name = 'JPL kernel';
      if (raw != nullptr) {
        final path = raw.cast<Utf8>().toDartString();
        if (path.isNotEmpty) {
          name = path.substring(path.lastIndexOf('/') + 1);
        }
      }
      return (name, first.value, last.value);
    });

String _jdLabel(double jd) {
  final (y, m, d, _) = revjul(jd);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${y.toString().padLeft(4, '0')}-${two(m)}-${two(d)}';
}

EphemerisError _ephemerisFailure(double jdUt, String what, String detail) {
  final coverage = kernelCoverage();
  final engine = detail.trim().isEmpty ? 'no engine message' : detail.trim();
  if (coverage != null) {
    final (name, first, last) = coverage;
    final jdTdb = jdUt + _jme.jme_delta_t(jdUt);
    if (!(first <= jdTdb && jdTdb <= last)) {
      return EphemerisRangeError(
        '$what: JD ${pyReprFloat(jdUt)} UT (${_jdLabel(jdUt)}) is outside the '
        'coverage of ephemeris kernel $name: JD ${pyReprFloat(first)} to '
        '${pyReprFloat(last)} TDB (${_jdLabel(first)} to ${_jdLabel(last)}). '
        'Engine: $engine',
      );
    }
  }
  return EphemerisError('$what failed at JD ${pyReprFloat(jdUt)} UT: $engine');
}

/// Throws unless the engine can serve the geocentric Sun at [jdUt].
void _requireKernelTime(double jdUt, String what) => using((a) {
      final err = a<Char>(256);
      final rc = _jme.jme_calc_ut(jdUt, sun, JME_CALC_NONE, a<Double>(6), err);
      if (rc < 0) {
        throw _ephemerisFailure(jdUt, what, _decode(err));
      }
    });

/// Python `_house_system`: JME house-system id from an int or a code string.
int houseSystemCode(Object value) {
  if (value is int) {
    return value;
  }
  final key = pyUpper(pyStrIndex(value as String, 0));
  return _houseSystems[key] ?? JME_HOUSE_PLACIDUS;
}

void _setAstroModels(String models) {
  using((a) {
    final err = a<Char>(256);
    final rc = _jme.jme_set_astro_models_checked(
      models.toNativeUtf8(allocator: a).cast(),
      err,
    );
    if (rc != 0) {
      final m = _decode(err);
      throw JmeRuntimeError(m.isEmpty ? 'astro models were rejected' : m);
    }
  });
}

bool _activateJplIfUsable(String kernelPath) => using((a) {
      final error = a<Char>(256);
      final dir = kernelPath.contains('/')
          ? kernelPath.substring(0, kernelPath.lastIndexOf('/'))
          : '.';
      _jme.jme_set_ephemeris_path(dir.toNativeUtf8(allocator: a).cast());
      if (_jme.jme_jpl_open(
              kernelPath.toNativeUtf8(allocator: a).cast(), error) !=
          JME_OK) {
        return false;
      }
      for (final body in [sun, moon, mercury, venus, mars, jupiter, saturn]) {
        final values = a<Double>(6);
        if (_jme.jme_calc_ut(
              _jplProbeJd,
              body,
              JME_CALC_NONE,
              values,
              a<Char>(256),
            ) !=
            JME_OK) {
          _jme.jme_jpl_close();
          return false;
        }
      }
      _setAstroModels('ENGINE=JPL');
      return true;
    });

Map<String, Object> _resolveSunMoonEngine(String requested) {
  final expected = const {
    'JPL': JME_ENGINE_ID_JPL,
    'MOSHIER': JME_ENGINE_ID_MOSHIER,
    'VSOP_ELP_MEEUS': JME_ENGINE_ID_VSOP87_ELP82B,
  }[requested];
  const names = {1: 'JPL', 2: 'MOSHIER', 3: 'VSOP_ELP_MEEUS'};
  final resolved = <String, Object>{'requested': requested};
  using((a) {
    final err = a<Char>(256);
    for (final (label, body) in [('sun', sun), ('moon', moon)]) {
      final engineId = a<Int>();
      final substituted = a<Int>();
      final rc = _jme.jme_calc_resolve_engine(
        _jplProbeJd,
        body,
        engineId,
        substituted,
        err,
      );
      if (rc != 0) {
        final m = _decode(err);
        throw JmeRuntimeError(
          m.isEmpty ? 'unable to resolve the $label engine' : m,
        );
      }
      if (substituted.value != 0) {
        throw JmeRuntimeError(
          'JME substituted a different center for the $label',
        );
      }
      final found = engineId.value;
      if (expected != null && found != expected) {
        throw JmeRuntimeError(
          'Configured JME engine $requested expects id $expected, '
          'but the $label resolves to id $found',
        );
      }
      resolved[label] = found;
      resolved['${label}_name'] = names[found] ?? '$found';
    }
  });
  return resolved;
}

/// Engine resolution recorded at configuration (Python `RESOLVED_ENGINE`).
Map<String, Object> resolvedEngine = const {};

/// Changes whenever the ephemeris engine or its data files change, so cached
/// astronomical values are not reused with another engine.
int get engineGeneration => _engineGeneration;
int _engineGeneration = 0;
(String, String?)? _configuredEngine;

/// Python's import-time set-up: True Citra sidereal mode, then the engine.
///
/// `engine` is Python's `JME_RUNTIME_ENGINE` (default `JPL`); `kernelPath` is
/// `JME_KERNEL_PATH`. With `JPL` an unusable kernel raises, as in Python.
void configureJmeCompat({
  String engine = 'JPL',
  String? kernelPath,
  JmeEph? instance,
}) {
  final requestedConfig = (engine, kernelPath);
  if (instance != null || requestedConfig != _configuredEngine) {
    _engineGeneration++;
  }
  _configuredEngine = instance == null ? requestedConfig : null;
  _jmeInstance = instance ?? JmeEph();
  _memo?.clear();
  using((a) {
    _jme.jme_set_sidereal_mode_checked(
      JME_SIDEREAL_TRUE_CITRA,
      0,
      0,
      a<Char>(256),
    );
  });
  _sidMode = (JME_SIDEREAL_TRUE_CITRA, 0.0, 0.0);
  final requested = pyUpper(pyStrip(engine));
  if (requested == 'AUTO') {
    _setAstroModels('ENGINE=AUTO');
  } else if (requested == 'VSOP_ELP_MEEUS') {
    _setAstroModels('ENGINE=VSOP_ELP_MEEUS');
  } else if (requested == 'MOSHIER') {
    _setAstroModels('ENGINE=MOSHIER');
  } else if (requested == 'JPL') {
    if (kernelPath == null || !_activateJplIfUsable(kernelPath)) {
      throw JmeRuntimeError(
        'ENGINE=JPL requested but kernel is unusable: $kernelPath',
      );
    }
  } else {
    _setAstroModels('ENGINE=MOSHIER');
  }
  resolvedEngine = _resolveSunMoonEngine(
    requested.isEmpty ? 'JPL' : requested,
  );
}

/// Julian day UT from wall-clock UTC fields (Python `jd_from_datetime` after
/// converting an aware value to UTC).
double jdFromUtcFields(
  int year,
  int month,
  int day,
  int hour,
  int minute,
  int second,
  int microsecond,
) {
  final h = hour + minute / 60.0 + (second + microsecond / 1000000.0) / 3600.0;
  return julday(year, month, day, h);
}

double julday(int year, int month, int day, double hour,
        [int gregflag = gregCal]) =>
    _st('julday', () => '$year|$month|$day|$hour|$gregflag',
        () => _jme.jme_julian_day(year, month, day, hour, gregflag));

(int, int, int, double) revjul(double jd, [int gregflag = gregCal]) => _st(
    'revjul',
    () => '$jd|$gregflag',
    () => using((a) {
          final y = a<Int>();
          final m = a<Int>();
          final d = a<Int>();
          final h = a<Double>();
          _jme.jme_reverse_julian_day(jd, gregflag, y, m, d, h);
          return (y.value, m.value, d.value, h.value);
        }));

(int, int, int, int, int, double) jdToUtc(double jd,
        [int gregflag = gregCal]) =>
    _st(
        'jdToUtc',
        () => '$jd|$gregflag',
        () => using((a) {
              final y = a<Int>();
              final mo = a<Int>();
              final d = a<Int>();
              final h = a<Int>();
              final mi = a<Int>();
              final s = a<Double>();
              _jme.jme_jd_to_utc(jd, gregflag, y, mo, d, h, mi, s);
              return (y.value, mo.value, d.value, h.value, mi.value, s.value);
            }));

void setEphePath(String path) => using((a) {
      _engineGeneration++;
      _jme.jme_set_ephemeris_path(path.toNativeUtf8(allocator: a).cast());
    });

void setSidMode(int mode, [double t0 = 0.0, double ayanT0 = 0.0]) {
  final target = (mode, t0, ayanT0);
  if (_sidMode == target) {
    return;
  }
  using((a) {
    final err = a<Char>(256);
    final rc = _jme.jme_set_sidereal_mode_checked(mode, t0, ayanT0, err);
    if (rc != 0) {
      final m = _decode(err);
      throw JmeRuntimeError(m.isEmpty ? 'sidereal mode was rejected' : m);
    }
  });
  _sidMode = target;
}

/// Python `with sidereal_mode(...)`: set a mode for [body], then restore.
T withSiderealMode<T>(
  int mode,
  T Function() body, [
  double t0 = 0.0,
  double ayanT0 = 0.0,
]) {
  final previous = getSidMode();
  final target = (mode, t0, ayanT0);
  if (previous == target) {
    return body();
  }
  setSidMode(mode, t0, ayanT0);
  try {
    return body();
  } finally {
    setSidMode(previous.$1, previous.$2, previous.$3);
  }
}

(int, double, double) getSidMode() => _sidMode;

/// True-of-date ayanamsa for the active sidereal model (default) or [model].
double getAyanamsaUt(double jd, {int? model, bool trueOfDate = true}) => _m(
    ('ayan', jd, model, trueOfDate, _sidMode),
    () =>
        _st('getAyanamsaUt', () => '$jd|$model|$trueOfDate|${_sidMode.$1}', () {
          final chosen = model ?? _sidMode.$1;
          final flags = trueOfDate ? JME_AYANAMSA_TRUE : JME_AYANAMSA_MEAN;
          return using((a) {
            final val = a<Double>();
            final err = a<Char>(256);
            final rc = _jme.jme_get_ayanamsa_ex2_ut(
                jd, chosen, flags, val, nullptr, err);
            if (rc != 0) {
              final m = _decode(err);
              throw JmeRuntimeError(
                  m.isEmpty ? 'ayanamsa calculation failed' : m);
            }
            return val.value;
          });
        }));

/// Checked topocentric observer position. Rejects NaN and |lat| > 90.
void setTopoChecked(double lon, double lat, [double alt = 0.0]) => using((a) {
      final err = a<Char>(256);
      final rc = _jme.jme_set_topo_checked(lon, lat, alt, err);
      if (rc != 0) {
        final m = _decode(err);
        throw JmeRuntimeError(
            m.isEmpty ? 'topocentric position was rejected' : m);
      }
    });

const setTopo = setTopoChecked;

(double, double) timeScaleConvert(
  double jd1,
  double jd2,
  int fromScale,
  int toScale,
) =>
    using((a) {
      final o1 = a<Double>();
      final o2 = a<Double>();
      final err = a<Char>(256);
      final rc = _jme.jme_time_scale_convert(
          jd1, jd2, fromScale, toScale, o1, o2, err);
      if (rc != 0) {
        final m = _decode(err);
        throw JmeRuntimeError(m.isEmpty ? 'time scale conversion failed' : m);
      }
      return (o1.value, o2.value);
    });

double siderealTimeEx(double jdUt, {bool apparent = true}) => _st(
    'siderealTimeEx',
    () => '$jdUt|$apparent',
    () => using((a) {
          final hours = a<Double>();
          final err = a<Char>(256);
          final rc =
              _jme.jme_sidereal_time_ex(jdUt, apparent ? 1 : 0, hours, err);
          if (rc != 0) {
            final m = _decode(err);
            throw JmeRuntimeError(m.isEmpty ? 'sidereal time failed' : m);
          }
          return hours.value;
        }));

void setJplCenterPolicy(int policy) => using((a) {
      final err = a<Char>(256);
      final rc = _jme.jme_set_jpl_center_policy(policy, err);
      if (rc != 0) {
        final m = _decode(err);
        throw JmeRuntimeError(m.isEmpty ? 'JPL center policy was rejected' : m);
      }
    });

int getJplCenterPolicy() => _jme.jme_get_jpl_center_policy();

(double, double) leapSecondTableInfo() => using((a) {
      final v = a<Double>();
      final l = a<Double>();
      final err = a<Char>(256);
      final rc = _jme.jme_leap_second_table_info(v, l, err);
      if (rc != 0) {
        final m = _decode(err);
        throw JmeRuntimeError(m.isEmpty ? 'leap second table info failed' : m);
      }
      return (v.value, l.value);
    });

(double, double, double) deltaTIersTableInfo() => using((a) {
      final f = a<Double>();
      final lo = a<Double>();
      final l = a<Double>();
      final err = a<Char>(256);
      final rc = _jme.jme_delta_t_iers_table_info(f, lo, l, err);
      if (rc != 0) {
        final m = _decode(err);
        throw JmeRuntimeError(m.isEmpty ? 'Delta-T IERS table info failed' : m);
      }
      return (f.value, lo.value, l.value);
    });

/// Which engine computes a body; substituted=true means a silent fallback.
(int, bool) resolveEngine(double jdEt, int body) => using((a) {
      final e = a<Int>();
      final s = a<Int>();
      final err = a<Char>(256);
      final rc = _jme.jme_calc_resolve_engine(jdEt, body, e, s, err);
      if (rc != 0) {
        final m = _decode(err);
        throw JmeRuntimeError(m.isEmpty ? 'engine resolution failed' : m);
      }
      return (e.value, s.value != 0);
    });

// Python reuses one module-level result buffer for calc_ut.
final Pointer<Double> _calcUtBuf = malloc<Double>(6);
final Pointer<Char> _calcUtSerr = malloc<Char>(256);

/// Returns ((lon, lat, dist, speedLon, speedLat, speedDist), retflag).
(List<double>, int) calcUt(double jd, int planet, [int flags = flgJme]) => _m(
    ('calcUt', jd, planet, flags, _sidMode),
    () => _st('calcUt', () => '$jd|$planet|$flags|$_sidMode', () {
          final retflag =
              _jme.jme_calc_ut(jd, planet, flags, _calcUtBuf, _calcUtSerr);
          if (retflag < 0) {
            throw _ephemerisFailure(
                jd, 'calc_ut(body=$planet)', _decode(_calcUtSerr));
          }
          for (var i = 0; i < 6; i++) {
            if (!_calcUtBuf[i].isFinite) {
              throw EphemerisError(
                'calc_ut(body=$planet) returned a non-finite value at JD '
                '${pyReprFloat(jd)} UT',
              );
            }
          }
          return (
            List<double>.unmodifiable(
                [for (var i = 0; i < 6; i++) _calcUtBuf[i]]),
            retflag,
          );
        }));

/// Returns (cusps 1..12, ascmc 0..9).
(List<double>, List<double>) houses(
  double jd,
  double latitude,
  double longitude, [
  Object hsys = 'P',
]) =>
    _m(
        ('houses', jd, latitude, longitude, hsys),
        () => _st(
            'houses',
            () => '$jd|$latitude|$longitude|$hsys',
            () => using((a) {
                  final cusps = a<Double>(13);
                  final ascmc = a<Double>(10);
                  final rc = _jme.jme_houses(jd, latitude, longitude,
                      houseSystemCode(hsys), cusps, ascmc);
                  if (rc < 0) {
                    throw EphemerisError(
                        'houses failed at JD ${pyReprFloat(jd)} UT (code $rc)');
                  }
                  return (
                    List<double>.unmodifiable(
                        [for (var i = 1; i < 13; i++) cusps[i]]),
                    List<double>.unmodifiable(
                        [for (var i = 0; i < 10; i++) ascmc[i]]),
                  );
                })));

Pointer<Double> _geopos(Arena a, List<double> values) {
  final p = a<Double>(3);
  p[0] = values[0];
  p[1] = values[1];
  p[2] = values.length > 2 ? values[2] : 0.0;
  return p;
}

/// Rise/set/transit search from [jd]. A negative return with the kernel
/// covering the search window means the event does not occur and is
/// returned; a window outside the kernel throws [EphemerisRangeError].
(int, List<double>) riseTrans(
  double jd,
  int body,
  int rsmi,
  List<double> geopos, {
  double atpress = 0.0,
  double attemp = 0.0,
  int flags = flgJme,
}) =>
    _m(
        (
          'riseTrans',
          jd,
          body,
          rsmi,
          geopos[0],
          geopos[1],
          geopos.length > 2 ? geopos[2] : 0.0,
          atpress,
          attemp,
          flags,
          _sidMode
        ),
        () => _st(
            'riseTrans',
            () => '$jd|$body|$rsmi|$geopos|$atpress|$attemp|$flags',
            () => using((a) {
                  final tret = a<Double>(10);
                  final ret = _jme.jme_rise_trans(
                    jd,
                    body,
                    nullptr,
                    flags,
                    rsmi,
                    _geopos(a, geopos),
                    atpress,
                    attemp,
                    tret,
                    a<Char>(256),
                  );
                  if (ret < 0) {
                    _requireKernelTime(jd, 'rise_trans');
                    _requireKernelTime(jd + 1.0, 'rise_trans');
                  }
                  return (
                    ret,
                    List<double>.unmodifiable(
                        [for (var i = 0; i < 10; i++) tret[i]])
                  );
                })));

double timeEqu(double jd) => _st(
    'timeEqu',
    () => '$jd',
    () => using((a) {
          final v = a<Double>();
          v.value = 0.0;
          final err = a<Char>(256);
          final rc = _jme.jme_time_equ(jd, v, err);
          if (rc < 0) {
            throw _ephemerisFailure(jd, 'time_equ', _decode(err));
          }
          if (!v.value.isFinite) {
            throw EphemerisError(
                'time_equ returned a non-finite value at JD ${pyReprFloat(jd)} UT');
          }
          return v.value;
        }));

int dayOfWeek(double jd) =>
    _st('dayOfWeek', () => '$jd', () => _jme.jme_day_of_week(jd));

double sidtime(double jd) =>
    _st('sidtime', () => '$jd', () => _jme.jme_sidereal_time(jd));

const String _jplStateFailure = 'JPL body state computation failed';

/// "No eclipse found" is returned unchanged; a start outside the kernel, or a
/// search that ran into a body-state failure, throws.
void _checkEclipse(double jd, int ret, Pointer<Char> serr) {
  if (ret >= 0) {
    return;
  }
  _requireKernelTime(jd, 'eclipse search');
  final detail = _decode(serr);
  if (detail.contains(_jplStateFailure)) {
    throw _ephemerisFailure(jd, 'eclipse search', detail);
  }
}

List<double> _list(Pointer<Double> p, int n) =>
    List<double>.unmodifiable([for (var i = 0; i < n; i++) p[i]]);

(int, List<double>, String) lunEclipseWhen(
        double jd, int flags, bool backward) =>
    _st(
        'lunEclipseWhen',
        () => '',
        () => using((a) {
              final tret = a<Double>(10);
              final serr = a<Char>(256);
              final ret = _jme.jme_lun_eclipse_when(
                  jd, flags, 0, tret, backward ? 1 : 0, serr);
              _checkEclipse(jd, ret, serr);
              return (ret, _list(tret, 10), _decode(serr));
            }));

(int, List<double>, String) lunEclipseHow(
  double jd,
  int flags,
  List<double> geopos,
) =>
    _st(
        'lunEclipseHow',
        () => '',
        () => using((a) {
              final attr = a<Double>(20);
              final serr = a<Char>(256);
              final ret = _jme.jme_lun_eclipse_how(
                  jd, flags, _geopos(a, geopos), attr, serr);
              _checkEclipse(jd, ret, serr);
              return (ret, _list(attr, 20), _decode(serr));
            }));

(int, List<double>, List<double>, String) lunEclipseWhenLoc(
  double jd,
  int flags,
  List<double> geopos,
  bool backward,
) =>
    _st(
        'lunEclipseWhenLoc',
        () => '',
        () => using((a) {
              final tret = a<Double>(10);
              final attr = a<Double>(20);
              final serr = a<Char>(256);
              final ret = _jme.jme_lun_eclipse_when_loc(
                jd,
                flags,
                _geopos(a, geopos),
                tret,
                attr,
                backward ? 1 : 0,
                serr,
              );
              _checkEclipse(jd, ret, serr);
              return (ret, _list(tret, 10), _list(attr, 20), _decode(serr));
            }));

/// Python passes [body] in the native `epheflag` slot; kept identical.
(int, List<double>, String) solEclipseWhenGlob(
  double jd,
  int flags,
  int body,
  bool backward,
) =>
    _st(
        'solEclipseWhenGlob',
        () => '',
        () => using((a) {
              final tret = a<Double>(10);
              final serr = a<Char>(256);
              final ret = _jme.jme_sol_eclipse_when_glob(
                jd,
                flags,
                body,
                tret,
                backward ? 1 : 0,
                serr,
              );
              _checkEclipse(jd, ret, serr);
              return (ret, _list(tret, 10), _decode(serr));
            }));

(int, List<double>, String) solEclipseHow(
  double jd,
  int flags,
  List<double> geopos,
) =>
    _st(
        'solEclipseHow',
        () => '',
        () => using((a) {
              final attr = a<Double>(20);
              final serr = a<Char>(256);
              final ret = _jme.jme_sol_eclipse_how(
                  jd, flags, _geopos(a, geopos), attr, serr);
              _checkEclipse(jd, ret, serr);
              return (ret, _list(attr, 20), _decode(serr));
            }));

(int, List<double>, List<double>, String) solEclipseWhenLoc(
  double jd,
  int flags,
  List<double> geopos,
  bool backward,
) =>
    _st(
        'solEclipseWhenLoc',
        () => '',
        () => using((a) {
              final tret = a<Double>(10);
              final attr = a<Double>(20);
              final serr = a<Char>(256);
              final ret = _jme.jme_sol_eclipse_when_loc(
                jd,
                flags,
                _geopos(a, geopos),
                tret,
                attr,
                backward ? 1 : 0,
                serr,
              );
              _checkEclipse(jd, ret, serr);
              return (ret, _list(tret, 10), _list(attr, 20), _decode(serr));
            }));

/// `jme_calc_ut` called directly, keeping the return code and error text
/// (astronomy/chandra_yallop.py `_calc_ut_raw`). A negative code raises the
/// same ephemeris failure as `calc_ut`.
(List<double>, int, String) calcUtRaw(double jd, int body, int flags) => _st(
    'calcUtRaw',
    () => '$jd|$body|$flags|$_sidMode',
    () => using((a) {
          final values = a<Double>(6);
          final serr = a<Char>(256);
          final rc = _jme.jme_calc_ut(jd, body, flags, values, serr);
          if (rc < 0) {
            throw _ephemerisFailure(jd, 'calc_ut(body=$body)', _decode(serr));
          }
          return ([for (var i = 0; i < 6; i++) values[i]], rc, _decode(serr));
        }));

/// `jme_pheno_ut` called directly; returns the 20 attribute slots
/// (astronomy/chandra_yallop.py `chandra_yallop_pheno_moon`).
List<double> phenoUtRaw(double jd, int body, int flags, String what) => _st(
    'phenoUtRaw',
    () => '$jd|$body|$flags',
    () => using((a) {
          final attr = a<Double>(20);
          final serr = a<Char>(256);
          final rc = _jme.jme_pheno_ut(jd, body, flags, attr, serr);
          if (rc < 0) {
            throw _ephemerisFailure(jd, what, _decode(serr));
          }
          return [for (var i = 0; i < 20; i++) attr[i]];
        }));

const int flgNoNutation = JME_CALC_NO_NUTATION;
