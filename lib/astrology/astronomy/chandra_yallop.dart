/// Port of astronomy/chandra_yallop.py: the Yallop (1997) q-criterion of
/// HMNAO Technical Note 69.
library;

import 'dart:math' as math;

import '../core/py_compat.dart';
import 'jme_compat.dart' as jme;

const double chandraYallopWgs84AKm = 6378.137;
const double chandraYallopWgs84F = 1.0 / 298.257223563;
const double chandraYallopAuKm = 149597870.7;
const double chandraYallopMoonRadiusFactor = 0.27245;
const double chandraYallopDanjonArclDeg = 7;
const double chandraYallopPolyC0 = 11.8371;
const double chandraYallopPolyC1 = -6.3226;
const double chandraYallopPolyC2 = 0.7319;
const double chandraYallopPolyC3 = -0.1018;

const int _flgNoNutation = jme.flgNoNutation;

// CPython math functions: radians/degrees multiply by the folded constant;
// sin, cos, asin, acos, sqrt and fmod raise ValueError outside their domain.
double _radians(double x) => x * (math.pi / 180.0);
double _degrees(double x) => x * (180.0 / math.pi);

double _sin(double x) {
  if (x.isInfinite) {
    throw PyValueError('math domain error');
  }
  return math.sin(x);
}

double _cos(double x) {
  if (x.isInfinite) {
    throw PyValueError('math domain error');
  }
  return math.cos(x);
}

double _asin(double x) {
  if (x > 1.0 || x < -1.0) {
    throw PyValueError('math domain error');
  }
  return math.asin(x);
}

double _acos(double x) {
  if (x > 1.0 || x < -1.0) {
    throw PyValueError('math domain error');
  }
  return math.acos(x);
}

double _sqrt(double x) {
  if (x < 0.0) {
    throw PyValueError('math domain error');
  }
  return math.sqrt(x);
}

double _fmod(double x, double y) {
  if (x.isInfinite) {
    throw PyValueError('math domain error');
  }
  return pyFmod(x, y);
}

int chandraYallopBaseFlags() => jme.flgJme;

double chandraYallopNormDeg(double deg) {
  var d = _fmod(deg, 360);
  if (d < 0.0) {
    d += 360.0;
  }
  return d;
}

Map<String, Object?> chandraYallopEquatorial(double jd, int body) {
  final flags = chandraYallopBaseFlags() | jme.flgEquatorial | _flgNoNutation;
  final (xx, rc, err) = jme.calcUtRaw(jd, body, flags);
  final ok = rc == jme.ok && xx[0].isFinite && xx[1].isFinite;
  return {
    'ra_deg': ok ? chandraYallopNormDeg(xx[0]) : 0.0,
    'dec_deg': ok ? xx[1] : 0.0,
    'dist_au': ok ? xx[2] : 0.0,
    'ok': ok,
    'error': ok ? '' : err,
  };
}

Map<String, Object?> chandraYallopEcliptic(double jd, int body) {
  final flags = chandraYallopBaseFlags();
  final (xx, rc, err) = jme.calcUtRaw(jd, body, flags);
  final ok = rc == jme.ok && xx[0].isFinite;
  return {
    'lon_deg': ok ? chandraYallopNormDeg(xx[0]) : 0.0,
    'lat_deg': ok ? xx[1] : 0.0,
    'dist_au': ok ? xx[2] : 0.0,
    'ok': ok,
    'error': ok ? '' : err,
  };
}

double chandraYallopLstDeg(double jd, double lonEastDeg) {
  final siderealHours = jme.sidtime(jd);
  return chandraYallopNormDeg(siderealHours * 15.0 + lonEastDeg);
}

Map<String, double> chandraYallopWgs84Rho(double latDeg, double elevationM) {
  const a = chandraYallopWgs84AKm;
  const f = chandraYallopWgs84F;
  const e2 = f * (2.0 - f);
  final phi = _radians(latDeg);
  final sinPhi = _sin(phi);
  final cosPhi = _cos(phi);
  final n = a / _sqrt(1.0 - e2 * sinPhi * sinPhi);
  final hKm = elevationM / 1000.0;
  return {
    'rho_cos_phi_p': ((n + hKm) / a) * cosPhi,
    'rho_sin_phi_p': ((n * (1.0 - e2) + hKm) / a) * sinPhi,
  };
}

Map<String, double> chandraYallopTopocentricMoon(
  double raDeg,
  double decDeg,
  double distAu,
  double lstDeg,
  double latDeg,
  double elevationM,
) {
  final distKm = pyMax(distAu * chandraYallopAuKm, 1);
  const a = chandraYallopWgs84AKm;
  final sinPi = pyMin(1, a / distKm);
  final pi = _asin(sinPi);
  final rho = chandraYallopWgs84Rho(latDeg, elevationM);
  final rhoCos = rho['rho_cos_phi_p']!;
  final rhoSin = rho['rho_sin_phi_p']!;
  final ha = _radians(lstDeg - raDeg);
  final dec = _radians(decDeg);
  final cosDec = _cos(dec);
  final sinDec = _sin(dec);
  final cosHa = _cos(ha);
  final sinHa = _sin(ha);
  final deltaRa = math.atan2(
    -rhoCos * sinPi * sinHa,
    cosDec - rhoCos * sinPi * cosHa,
  );
  final topDec = math.atan2(
    (sinDec - rhoSin * sinPi) * _cos(deltaRa),
    cosDec - rhoCos * sinPi * cosHa,
  );
  final topRa = _radians(raDeg) + deltaRa;
  final cosZenithal = rhoCos * cosDec * cosHa + rhoSin * sinDec;
  final rho2 = rhoCos * rhoCos + rhoSin * rhoSin;
  final topDistKm = distKm *
      _sqrt(
        pyMax(0, 1.0 - 2.0 * sinPi * cosZenithal + sinPi * sinPi * rho2),
      );
  return {
    'ra_deg': chandraYallopNormDeg(_degrees(topRa)),
    'dec_deg': _degrees(topDec),
    'dist_km': topDistKm,
    'parallax_horizontal_deg': _degrees(pi),
  };
}

Map<String, double> chandraYallopAltAz(
  double raDeg,
  double decDeg,
  double lstDeg,
  double latDeg,
) {
  final ha = _radians(lstDeg - raDeg);
  final phi = _radians(latDeg);
  final dec = _radians(decDeg);
  var sinAlt = _sin(phi) * _sin(dec) + _cos(phi) * _cos(dec) * _cos(ha);
  sinAlt = pyMax(-1, pyMin(1, sinAlt));
  final alt = _asin(sinAlt);
  final y = -_cos(dec) * _sin(ha);
  final x = _sin(dec) * _cos(phi) - _cos(dec) * _sin(phi) * _cos(ha);
  var az = math.atan2(y, x);
  if (az < 0.0) {
    az += 2.0 * math.pi;
  }
  return {'alt_deg': _degrees(alt), 'az_deg': _degrees(az)};
}

double chandraYallopAngularSepDeg(
  double ra1,
  double dec1,
  double ra2,
  double dec2,
) {
  final d1 = _radians(dec1);
  final d2 = _radians(dec2);
  final a1 = _radians(ra1);
  final a2 = _radians(ra2);
  final x1 = _cos(d1) * _cos(a1);
  final y1 = _cos(d1) * _sin(a1);
  final z1 = _sin(d1);
  final x2 = _cos(d2) * _cos(a2);
  final y2 = _cos(d2) * _sin(a2);
  final z2 = _sin(d2);
  final dot = x1 * x2 + y1 * y2 + z1 * z2;
  final cx = y1 * z2 - z1 * y2;
  final cy = z1 * x2 - x1 * z2;
  final cz = x1 * y2 - y1 * x2;
  final cross = _sqrt(cx * cx + cy * cy + cz * cz);
  return _degrees(math.atan2(cross, dot));
}

Map<String, double>? chandraYallopPhenoMoon(double jd) {
  final attr =
      jme.phenoUtRaw(jd, jme.moon, chandraYallopBaseFlags(), 'pheno_ut(Moon)');
  return {
    'phase_angle_deg': attr[0],
    'illuminated_fraction': attr[1],
    'elongation_deg': attr[2],
    'diameter_arcsec': attr[3],
    'semi_diameter_arcmin': attr[3] / 120.0,
    'apparent_magnitude': attr[4],
  };
}

double chandraYallopSdGeocentricArcmin(double moonDistKm) {
  final sinPi = pyMin(1, chandraYallopWgs84AKm / pyMax(moonDistKm, 1));
  final parallaxArcmin = _degrees(_asin(sinPi)) * 60.0;
  return chandraYallopMoonRadiusFactor * parallaxArcmin;
}

Map<String, double> chandraYallopWidthPrimeArcmin(
  double moonDistKm,
  double geocentricMoonAltDeg,
  double arclGeoDeg,
) {
  final sinPi = pyMin(1, chandraYallopWgs84AKm / pyMax(moonDistKm, 1));
  final piRad = _asin(sinPi);
  final piArcmin = _degrees(piRad) * 60.0;
  final piDeg = _degrees(piRad);
  final sd = chandraYallopMoonRadiusFactor * piArcmin;
  final sdPrime = sd * (1.0 + _sin(_radians(geocentricMoonAltDeg)) * sinPi);
  final wPrime = sdPrime * (1.0 - _cos(_radians(arclGeoDeg)));
  return {
    'sd_geo_arcmin': sd,
    'sd_prime_arcmin': sdPrime,
    'w_prime_arcmin': wPrime,
    'parallax_deg': piDeg,
    'parallax_rad': piRad,
    'parallax_arcmin': piArcmin,
  };
}

double chandraYallopPolyArcvDeg(double wPrimeArcmin) {
  final w = wPrimeArcmin;
  final w2 = w * w;
  final w3 = w2 * w;
  return chandraYallopPolyC0 +
      chandraYallopPolyC1 * w +
      chandraYallopPolyC2 * w2 +
      chandraYallopPolyC3 * w3;
}

Map<String, Object?> chandraYallopDirectedWaxing(double jd) {
  final sunE = chandraYallopEcliptic(jd, jme.sun);
  final moonE = chandraYallopEcliptic(jd, jme.moon);
  if (!(sunE['ok']! as bool) || !(moonE['ok']! as bool)) {
    return {
      'directed_sep_deg': 0.0,
      'is_waxing': false,
      'sun_lon_deg': 0.0,
      'moon_lon_deg': 0.0,
      'ok': false,
    };
  }
  final sunLon = sunE['lon_deg']! as double;
  final moonLon = moonE['lon_deg']! as double;
  final sep = chandraYallopNormDeg(moonLon - sunLon);
  return {
    'directed_sep_deg': sep,
    'is_waxing': 0.0 < sep && sep < 180.0,
    'sun_lon_deg': sunLon,
    'moon_lon_deg': moonLon,
    'ok': true,
  };
}

(String, String) chandraYallopClassifyQ(double q) {
  if (q > 0.216) {
    return ('A', 'EASILY_VISIBLE');
  }
  if (q > -0.014) {
    return ('B', 'VISIBLE_PERFECT_CONDITIONS');
  }
  if (q > -0.160) {
    return ('C', 'OPTICAL_AID_FIRST_MAYBE_NAKED_EYE');
  }
  if (q > -0.232) {
    return ('D', 'OPTICAL_AID_ONLY');
  }
  if (q > -0.293) {
    return ('E', 'NOT_VISIBLE');
  }
  return ('F', 'BELOW_DANJON_LIKE_Q');
}

double chandraYallopMinQForCategory(Object? minCategory) =>
    const {
      'A': 0.216,
      'B': -0.014,
      'C': -0.160,
      'D': -0.232,
    }[(minCategory == null ? 'None' : pyStrOf(minCategory)).toUpperCase()] ??
    -0.014;

bool chandraYallopPasses(
  double q,
  Object? minCategory, [
  bool rejectForDanjonGuard = false,
]) {
  if (rejectForDanjonGuard) {
    return false;
  }
  return q > chandraYallopMinQForCategory(minCategory);
}

double chandraYallopQBoundaryMargin(double q, Object? minCategory) =>
    q - chandraYallopMinQForCategory(minCategory);

String chandraYallopCoordinateConsistencySensitivity(
  double qBoundaryMargin, [
  double threshold = 0.001,
]) =>
    qBoundaryMargin.abs() < threshold
        ? 'NEAR_BOUNDARY_REQUIRES_VERIFICATION'
        : 'NOT_NEAR_BOUNDARY';

Map<String, Object?> chandraYallopEvaluateEvening(
  double sunsetJd,
  double moonsetJd,
  double lat,
  double lon, [
  double elevationM = 0.0,
]) {
  final lagDays = moonsetJd - sunsetJd;
  final lagMinutes = lagDays * 1440.0;
  if (lagMinutes <= 0.0) {
    return {
      'ok': false,
      'status': 'NO_POSITIVE_LAG',
      'q': null,
      'category': null,
      'lag_minutes': lagMinutes,
      'lag_days': lagDays,
    };
  }

  final bestJd = sunsetJd + (4.0 / 9.0) * lagDays;
  final sunGeo = chandraYallopEquatorial(bestJd, jme.sun);
  final moonGeo = chandraYallopEquatorial(bestJd, jme.moon);
  if (!(sunGeo['ok']! as bool) || !(moonGeo['ok']! as bool)) {
    final sunErr = sunGeo['error']! as String;
    return {
      'ok': false,
      'status': 'JME_EQUATORIAL_FAILED',
      'error': sunErr.isNotEmpty ? sunErr : moonGeo['error'],
      'q': null,
      'category': null,
      'lag_minutes': lagMinutes,
      'best_time_jd': bestJd,
    };
  }

  final sunRa = sunGeo['ra_deg']! as double;
  final sunDec = sunGeo['dec_deg']! as double;
  final moonRa = moonGeo['ra_deg']! as double;
  final moonDec = moonGeo['dec_deg']! as double;
  final moonDistAu = moonGeo['dist_au']! as double;
  final lst = chandraYallopLstDeg(bestJd, lon);
  final moonDistKm = pyMax(1, moonDistAu * chandraYallopAuKm);
  final arcl = chandraYallopAngularSepDeg(sunRa, sunDec, moonRa, moonDec);
  final sunHz = chandraYallopAltAz(sunRa, sunDec, lst, lat);
  final moonHz = chandraYallopAltAz(moonRa, moonDec, lst, lat);
  final arcv = moonHz['alt_deg']! - sunHz['alt_deg']!;
  var daz = (moonHz['az_deg']! - sunHz['az_deg']!).abs();
  if (daz > 180.0) {
    daz = 360.0 - daz;
  }

  var cosArclHorizontal =
      _sin(_radians(sunHz['alt_deg']!)) * _sin(_radians(moonHz['alt_deg']!)) +
          _cos(_radians(sunHz['alt_deg']!)) *
              _cos(_radians(moonHz['alt_deg']!)) *
              _cos(_radians(daz));
  cosArclHorizontal = pyMax(-1, pyMin(1, cosArclHorizontal));
  final arclFromHorizontal = _degrees(_acos(cosArclHorizontal));
  final arclConsistencyErrorDeg = (arcl - arclFromHorizontal).abs();

  final width =
      chandraYallopWidthPrimeArcmin(moonDistKm, moonHz['alt_deg']!, arcl);
  final wPrime = width['w_prime_arcmin']!;
  final moonTop = chandraYallopTopocentricMoon(
    moonRa,
    moonDec,
    moonDistAu,
    lst,
    lat,
    elevationM,
  );
  final pheno = chandraYallopPhenoMoon(bestJd);
  final wax = chandraYallopDirectedWaxing(bestJd);
  final isWaxing = wax['is_waxing']! as bool;
  final poly = chandraYallopPolyArcvDeg(wPrime);
  final q = (arcv - poly) / 10.0;
  final (categoryFromQ, labelFromQ) = chandraYallopClassifyQ(q);
  final belowDanjon = arcl < chandraYallopDanjonArclDeg;

  final base = <String, Object?>{
    'ok': true,
    'best_time_jd': bestJd,
    'sunset_jd': sunsetJd,
    'moonset_jd': moonsetJd,
    'lag_days': lagDays,
    'lag_minutes': lagMinutes,
    'lst_deg': lst,
    'lst_source': 'jme_sidereal_time_GMST_x15_plus_east_longitude',
    'jme_sidereal_time_convention': 'GMST',
    'equatorial_coordinate_frame': 'mean_equator_equinox_of_date',
    'equatorial_nutation_applied': false,
    'coordinate_pair': 'mean_RA_Dec_plus_GMST',
    'coordinate_time_consistency_verified': true,
    'observer': {
      'latitude_deg': lat,
      'longitude_deg': lon,
      'elevation_m': elevationM,
      'observer_model_for_q': 'geocentric_horizon_at_geodetic_latitude',
      'elevation_used_in_yallop_q': false,
      'elevation_used_in_optional_topocentric_audit': true,
      'wgs84_topocentric_moon_audit_only': true,
    },
    'sun_geocentric': sunGeo,
    'moon_geocentric': moonGeo,
    'moon_topocentric_audit_only': moonTop,
    'sun_alt_geocentric_deg': sunHz['alt_deg'],
    'sun_az_geocentric_deg': sunHz['az_deg'],
    'moon_alt_geocentric_deg': moonHz['alt_deg'],
    'moon_az_geocentric_deg': moonHz['az_deg'],
    'sun_alt_deg': sunHz['alt_deg'],
    'moon_alt_deg': moonHz['alt_deg'],
    'arcl_deg': arcl,
    'arcl_coordinate_frame': 'geocentric',
    'arcv_deg': arcv,
    'arcv_coordinate_frame': 'geocentric_airless',
    'daz_deg': daz,
    'daz_coordinate_frame': 'geocentric',
    'arcl_from_horizontal_altaz_deg': arclFromHorizontal,
    'arcl_consistency_error_deg': arclConsistencyErrorDeg,
    'arcl_consistency_method': 'spherical_altaz_separation_vs_equatorial_arcl',
    'arcl_consistency_is_tn69_eq_2_1': false,
    'width_arcmin': wPrime,
    'w_prime_arcmin': wPrime,
    'sd_geocentric_arcmin': width['sd_geo_arcmin'],
    'sd_prime_arcmin': width['sd_prime_arcmin'],
    'parallax_horizontal_deg': width['parallax_deg'],
    'parallax_horizontal_arcmin': width['parallax_arcmin'],
    'width_method': 'yallop_tn69_eq_3_8_to_3_10_sd_equals_k_times_parallax',
    'sd_formula': 'SD = 0.27245 * arcsin(a/Δ)  [same unit as π]',
    'is_waxing': isWaxing,
    'directed_ecliptic_sep_deg': wax['directed_sep_deg'],
    'directed_waxing_ok': wax['ok'],
    'sun_ecliptic_lon_deg': wax['sun_lon_deg'],
    'moon_ecliptic_lon_deg': wax['moon_lon_deg'],
    'pheno': pheno,
    'q': q,
    'computed_q': q,
    'yallop_poly_arcv_threshold_deg': poly,
    'yallop_poly_coeffs': {
      'c0': chandraYallopPolyC0,
      'c1': chandraYallopPolyC1,
      'c2': chandraYallopPolyC2,
      'c3': chandraYallopPolyC3,
      'W_unit': 'arcmin_topocentric_W_prime',
    },
    'q_category': categoryFromQ,
    'q_label': labelFromQ,
    'category_from_q': categoryFromQ,
    'label_from_q': labelFromQ,
    'category': categoryFromQ,
    'label': labelFromQ,
    'danjon_guard_condition_met': belowDanjon,
    'danjon': {
      'condition_met': belowDanjon,
      'threshold_deg': chandraYallopDanjonArclDeg,
      'enabled_by_resolver': null,
      'rejected_this_evening': null,
      'part_of_q_polynomial': false,
      'is_application_policy': true,
    },
    'danjon_guard_applied': belowDanjon,
    'danjon_guard_degrees': chandraYallopDanjonArclDeg,
    'danjon_guard_threshold_deg': chandraYallopDanjonArclDeg,
    'danjon_guard_is_application_policy': true,
    'danjon_guard_is_part_of_q_polynomial': false,
    'model': 'yallop_1997_q_tn69_geocentric_arcl_arcv_topocentric_w_prime',
    'reference': 'Yallop_HMNAO_TN_69_1997',
    'claim': 'Modern ephemeris implementation of Yallop 1997 TN69 q-criterion: '
        'geocentric ARCL/ARCV/DAZ, topocentric W′ via SD=0.27245·π, mean RA/Dec '
        'paired with GMST, and published best-time and category formulas. Not '
        'bit-identical HMNAO internal tables.',
    'precision_notes': {
      'binary64_throughout': true,
      'no_decision_rounding': true,
      'arcl_geocentric': true,
      'arcv_geocentric_airless': true,
      'w_prime_topocentric_sd_only': true,
      'sd_equals_k_times_horizontal_parallax_tn69_3_8': true,
      'not_arcsin_of_k_a_over_delta': true,
      'best_time_exact_4_over_9_lag': true,
      'ephemeris_recomputed_at_best_time': true,
      'yallop_poly_coefficients_published': true,
      'q_never_replaced_by_sentinel': true,
      'q_category_never_overwritten_by_danjon': true,
      'danjon_is_application_policy_not_q_polynomial': true,
      'elevation_not_in_yallop_q': true,
      'not_claiming_nao_internal_bit_identical_tables': true,
      'jme_sidereal_time_convention_verified_as_GMST': true,
      'equatorial_no_nutation_for_mean_frame': true,
      'coordinate_time_consistency_verified': true,
      'arcl_consistency_uses_exact_horizontal_sphere': true,
      'arcl_consistency_does_not_affect_q': true,
    },
  };
  base['status'] = !isWaxing ? 'NOT_WAXING' : 'COMPUTED';
  return base;
}
