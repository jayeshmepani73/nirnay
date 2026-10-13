import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';

/// Julian day UT, including milliseconds and microseconds.
double julianDayUt(JmeEph jme, DateTime time) {
  final utc = time.toUtc();
  final ut = utc.hour +
      utc.minute / 60.0 +
      (utc.second + utc.millisecond / 1000.0 + utc.microsecond / 1000000.0) /
          3600.0;
  return jme.bindings.jme_julian_day(
    utc.year,
    utc.month,
    utc.day,
    ut,
    JME_CALENDAR_GREGORIAN,
  );
}

/// True Citra (Spica at 180°) on the true equinox of date.
double ayanamsaUt(
  JmeEph jme,
  double jdUt, {
  int model = JME_SIDEREAL_TRUE_CITRA,
  bool trueOfDate = true,
}) {
  final rc = jme.bindings.jme_get_ayanamsa_ex2_ut(
    jdUt,
    model,
    trueOfDate ? JME_AYANAMSA_TRUE : JME_AYANAMSA_MEAN,
    _ayanamsaBuffer,
    _ayanamsaRateBuffer,
    _ayanamsaErrorBuffer,
  );
  if (rc != 0) {
    throw StateError(_cString(_ayanamsaErrorBuffer));
  }
  return _ayanamsaBuffer.value;
}

// JME calls are synchronous and PanchangService serializes native work, so
// these isolate-local buffers can be reused without allocating on every probe.
final Pointer<Double> _ayanamsaBuffer = calloc<Double>();
final Pointer<Double> _ayanamsaRateBuffer = calloc<Double>();
final Pointer<Char> _ayanamsaErrorBuffer = calloc<Char>(256);
final Pointer<Double> _bodyResultsBuffer = calloc<Double>(6);
final Pointer<Char> _bodyErrorBuffer = calloc<Char>(256);

class SunService {
  SunService(this.jme);
  final JmeEph jme;
  static bool _siderealModeSet = false;
  static final Expando<Map<String, double>> _longitudeCaches =
      Expando<Map<String, double>>('JME body longitudes');
  static const int _longitudeCacheMax = 50000;
  static const int _longitudeCacheTrimTo = 40000;

  /// True Citra, Spica at 180°, true equinox of date.
  void setAyanamsa(double jd) {
    if (_siderealModeSet) {
      return;
    }
    final err = calloc<Char>(256);
    try {
      final rc = jme.bindings.jme_set_sidereal_mode_checked(
        JME_SIDEREAL_TRUE_CITRA,
        0,
        0,
        err,
      );
      if (rc != 0) {
        throw StateError(_serrMessage(err));
      }
      _siderealModeSet = true;
    } finally {
      calloc.free(err);
    }
  }

  /// Safe decode of C serr buffers (may be empty or non-UTF8 on some failures).
  static String _serrMessage(Pointer<Char> serr) {
    try {
      return serr.cast<Utf8>().toDartString();
    } on Object catch (_) {
      return 'jme_rise_trans failed (non-utf8 serr)';
    }
  }

  /// Get sunrise and sunset as UTC Julian Days.
  Map<String, double> getSunriseSunsetJd(double jd, double lat, double lon,
      {double elevation = 0.0}) {
    final geopos = calloc<Double>(3);
    geopos[0] = lon;
    geopos[1] = lat;
    geopos[2] = elevation;

    final tret = calloc<Double>(1);
    final serr = calloc<Char>(256);

    // Flags from PHP: JME_CALC_TRUE_POSITION (flags) | JME_RISE_RISE (event)
    // PANCHANGA_VISIBLE_UPPER_LIMB_FLAGS = 0 (default)
    const riseTransFlags = JME_CALC_TRUE_POSITION;
    const panchangaVisibleUpperLimbFlags = 0;

    // Callers pass local civil midnight (or midnight ± N days). Do not floor
    // to 12:00 UT: that searches the previous local day west of UTC.
    final searchJd = jd;

    // Sunrise
    var rc = jme.bindings.jme_rise_trans(
        searchJd,
        JME_BODY_SUN,
        nullptr, // null object name
        riseTransFlags,
        JME_RISE_RISE | panchangaVisibleUpperLimbFlags,
        geopos,
        1013.25, // pressure
        15, // temp
        tret,
        serr);

    if (rc != JME_OK) {
      final msg = _serrMessage(serr);
      calloc.free(geopos);
      calloc.free(tret);
      calloc.free(serr);
      throw Exception('Sunrise failed: $msg');
    }
    final sunriseJd = tret[0];

    // Sunset — search from just after sunrise on the same civil day.
    rc = jme.bindings.jme_rise_trans(
        sunriseJd > 0 ? sunriseJd + 1e-6 : searchJd,
        JME_BODY_SUN,
        nullptr,
        riseTransFlags,
        JME_RISE_SET | panchangaVisibleUpperLimbFlags,
        geopos,
        1013.25,
        15,
        tret,
        serr);

    if (rc != JME_OK) {
      final msg = _serrMessage(serr);
      calloc.free(geopos);
      calloc.free(tret);
      calloc.free(serr);
      throw Exception('Sunset failed: $msg');
    }
    final sunsetJd = tret[0];

    calloc.free(geopos);
    calloc.free(tret);
    calloc.free(serr);

    return {'sunrise': sunriseJd, 'sunset': sunsetJd};
  }

  Map<String, Map<String, double>> getTwilightTimesJd(
      double jd, double lat, double lon,
      {double elevation = 0.0}) {
    final searchJd = jd - 0.5;
    final sunBounds = getSunriseSunsetJd(
      searchJd,
      lat,
      lon,
      elevation: elevation,
    );
    final sunriseJd = sunBounds['sunrise'] ?? 0.0;
    final sunsetJd = sunBounds['sunset'] ?? 0.0;

    final geopos = calloc<Double>(3);
    geopos[0] = lon;
    geopos[1] = lat;
    geopos[2] = elevation;

    final tret = calloc<Double>(1);
    final serr = calloc<Char>(256);

    const riseTransFlags = JME_CALC_TRUE_POSITION;

    Map<String, double> getRiseSetWithFlag(
      int twilightFlag,
      double fallbackDepressionDegrees,
    ) {
      double? riseJd;
      double? setJd;

      var rc = jme.bindings.jme_rise_trans(
          searchJd,
          JME_BODY_SUN,
          nullptr,
          riseTransFlags,
          JME_RISE_RISE | twilightFlag,
          geopos,
          1013.25,
          15,
          tret,
          serr);
      if (rc == JME_OK) riseJd = tret[0];

      rc = jme.bindings.jme_rise_trans(
          searchJd,
          JME_BODY_SUN,
          nullptr,
          riseTransFlags,
          JME_RISE_SET | twilightFlag,
          geopos,
          1013.25,
          15,
          tret,
          serr);
      if (rc == JME_OK) setJd = tret[0];

      final fallbackOffsetJd = fallbackDepressionDegrees / 360.0;

      return {
        'dawn':
            riseJd ?? (sunriseJd > 0.0 ? sunriseJd - fallbackOffsetJd : 0.0),
        'dusk': setJd ?? (sunsetJd > 0.0 ? sunsetJd + fallbackOffsetJd : 0.0),
      };
    }

    final civil = getRiseSetWithFlag(JME_RISE_CIVIL_TWILIGHT, 6);
    final nautical = getRiseSetWithFlag(JME_RISE_NAUTICAL_TWILIGHT, 12);
    final astronomical = getRiseSetWithFlag(JME_RISE_ASTRONOMICAL_TWILIGHT, 18);

    calloc.free(geopos);
    calloc.free(tret);
    calloc.free(serr);

    return {
      'civil': civil,
      'nautical': nautical,
      'astronomical': astronomical,
    };
  }

  Map<String, double> getSolarTransitsJd(double jd, double lat, double lon,
      {double elevation = 0.0}) {
    final searchJd = jd - 0.5;
    final sunBounds = getSunriseSunsetJd(
      searchJd,
      lat,
      lon,
      elevation: elevation,
    );
    final sunriseJd = sunBounds['sunrise'] ?? 0.0;
    final sunsetJd = sunBounds['sunset'] ?? 0.0;
    final fallbackNoon = sunriseJd > 0.0 && sunsetJd > sunriseJd
        ? (sunriseJd + sunsetJd) / 2.0
        : 0.0;

    final geopos = calloc<Double>(3);
    geopos[0] = lon;
    geopos[1] = lat;
    geopos[2] = elevation;

    final tret = calloc<Double>(1);
    final serr = calloc<Char>(256);

    const riseTransFlags = JME_CALC_TRUE_POSITION;

    double? solarNoon;
    double? solarMidnight;

    var rc = jme.bindings.jme_rise_trans(
        searchJd,
        JME_BODY_SUN,
        nullptr,
        riseTransFlags,
        JME_RISE_MERIDIAN_TRANSIT,
        geopos,
        1013.25,
        15,
        tret,
        serr);
    if (rc == JME_OK) solarNoon = tret[0];

    rc = jme.bindings.jme_rise_trans(
        searchJd,
        JME_BODY_SUN,
        nullptr,
        riseTransFlags,
        JME_RISE_ANTI_MERIDIAN_TRANSIT,
        geopos,
        1013.25,
        15,
        tret,
        serr);
    if (rc == JME_OK) solarMidnight = tret[0];

    calloc.free(geopos);
    calloc.free(tret);
    calloc.free(serr);

    return {
      'solar_noon': solarNoon ?? fallbackNoon,
      'solar_midnight':
          solarMidnight ?? (fallbackNoon > 0.0 ? fallbackNoon + 0.5 : 0.0),
    };
  }

  Map<String, double?> getMoonriseMoonsetJd(double jd, double lat, double lon,
      {double elevation = 0.0}) {
    final geopos = calloc<Double>(3);
    geopos[0] = lon;
    geopos[1] = lat;
    geopos[2] = elevation;

    final tret = calloc<Double>(1);
    final serr = calloc<Char>(256);

    const riseTransFlags = JME_CALC_TRUE_POSITION;

    final dayEndJd = jd + 1.0;

    final rcRise = jme.bindings.jme_rise_trans(jd, JME_BODY_MOON, nullptr,
        riseTransFlags, JME_RISE_RISE, geopos, 1013.25, 15, tret, serr);
    var moonriseJd = (rcRise == JME_OK) ? tret[0] : null;
    // panchang-core: no moonrise, or a rise on/after the next local midnight,
    // yields neither moonrise nor moonset. Do not search moonset alone.
    if (moonriseJd != null && moonriseJd >= dayEndJd) moonriseJd = null;

    double? moonsetJd;
    if (moonriseJd != null) {
      final rcSet = jme.bindings.jme_rise_trans(
          moonriseJd + (1.0 / 86400.0),
          JME_BODY_MOON,
          nullptr,
          riseTransFlags,
          JME_RISE_SET,
          geopos,
          1013.25,
          15,
          tret,
          serr);
      if (rcSet == JME_OK) moonsetJd = tret[0];
    }

    calloc.free(geopos);
    calloc.free(tret);
    calloc.free(serr);

    return {'moonrise': moonriseJd, 'moonset': moonsetJd};
  }

  /// Get planet longitude (Ayanamsa-adjusted if needed).
  double getBodyLongitude(double jd, int planet,
      {int flags = JME_CALC_HIGH_PRECISION |
          JME_CALC_SIDEREAL |
          JME_CALC_NO_ABERRATION}) {
    setAyanamsa(jd);

    final cache = _longitudeCaches[jme] ??= <String, double>{};
    final cacheKey = '${jd.toStringAsPrecision(17)}|$planet|$flags';
    final cached = cache[cacheKey];
    if (cached != null) {
      return cached;
    }

    _bodyErrorBuffer[0] = 0;
    final rc = jme.bindings
        .jme_calc_ut(jd, planet, flags, _bodyResultsBuffer, _bodyErrorBuffer);

    if (rc != JME_OK) {
      final message = _cString(_bodyErrorBuffer);
      throw Exception('Body calc failed: $message');
    }

    final longitude = AstroMath.normalize(_bodyResultsBuffer[0]);
    if (cache.length >= _longitudeCacheMax) {
      final oldestKeys = cache.keys.take(
        _longitudeCacheMax - _longitudeCacheTrimTo,
      );
      for (final key in oldestKeys.toList()) {
        cache.remove(key);
      }
    }
    cache[cacheKey] = longitude;
    return longitude; // Normalize as per PHP
  }
}

String _cString(Pointer<Char> raw) {
  final bytes = <int>[];
  var i = 0;
  while (raw[i] != 0 && i < 255) {
    bytes.add(raw[i]);
    i++;
  }
  return String.fromCharCodes(bytes);
}
