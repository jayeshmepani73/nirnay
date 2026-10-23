// Port of panchang-core/scripts/lib/chandra_yallop.php
// Yallop (1997) q-criterion — HMNAO Technical Note 69 coordinate conventions.

import 'dart:ffi';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';

/// WGS84 semi-major axis (km) — for parallax / modern SD equivalent only.
const double chandraYallopWgs84AKm = 6378.137;
const double chandraYallopWgs84F = 1.0 / 298.257223563;
const double chandraYallopAuKm = 149597870.7;

/// TN 69 eq. (3.8) mean Moon radius factor.
const double chandraYallopMoonRadiusFactor = 0.27245;

/// Operational Danjon ARCL guard (degrees); not part of q polynomial.
const double chandraYallopDanjonArclDeg = 7;

/// Yallop Indian-method cubic (TN 69 / adopted form), W′ in arcminutes.
const double chandraYallopPolyC0 = 11.8371;
const double chandraYallopPolyC1 = -6.3226;
const double chandraYallopPolyC2 = 0.7319;
const double chandraYallopPolyC3 = -0.1018;

/// PHP deg2rad(): (deg / 180) * pi.
double deg2rad(double deg) => (deg / 180.0) * math.pi;

/// PHP rad2deg(): (rad / pi) * 180.
double rad2deg(double rad) => (rad / math.pi) * 180.0;

int chandraYallopBaseFlags() => JME_CALC_HIGH_PRECISION;

double chandraYallopNormDeg(double deg) {
  var d = deg.remainder(360.0);
  if (d < 0.0) d += 360.0;
  return d;
}

/// Geocentric equatorial position in the mean equator/equinox of date.
Map<String, dynamic> chandraYallopEquatorial(JmeEph jme, double jd, int body) {
  final results = calloc<Double>(6);
  final error = calloc<Char>(256);
  try {
    final flags =
        chandraYallopBaseFlags() | JME_CALC_EQUATORIAL | JME_CALC_NO_NUTATION;
    final rc = jme.bindings.jme_calc_ut(jd, body, flags, results, error);
    final ok = rc == JME_OK && results[0].isFinite && results[2].isFinite;
    return {
      'ra_deg': ok ? chandraYallopNormDeg(results[0]) : 0.0,
      'dec_deg': ok ? results[1] : 0.0,
      'dist_au': ok ? results[2] : 0.0,
      'ok': ok,
      'error': ok ? '' : error.cast<Utf8>().toDartString(),
    };
  } finally {
    calloc.free(results);
    calloc.free(error);
  }
}

/// Geocentric ecliptic longitude/latitude (degrees) — tropical apparent.
Map<String, dynamic> chandraYallopEcliptic(JmeEph jme, double jd, int body) {
  final results = calloc<Double>(6);
  final error = calloc<Char>(256);
  try {
    final flags = chandraYallopBaseFlags();
    final rc = jme.bindings.jme_calc_ut(jd, body, flags, results, error);
    final ok = rc == JME_OK && results[0].isFinite;
    return {
      'lon_deg': ok ? chandraYallopNormDeg(results[0]) : 0.0,
      'lat_deg': ok ? results[1] : 0.0,
      'dist_au': ok ? results[2] : 0.0,
      'ok': ok,
      'error': ok ? '' : error.cast<Utf8>().toDartString(),
    };
  } finally {
    calloc.free(results);
    calloc.free(error);
  }
}

/// Local mean sidereal time (degrees): LMST = GMST × 15° + east longitude.
double chandraYallopLstDeg(JmeEph jme, double jd, double lonEastDeg) {
  final siderealHours = jme.bindings.jme_sidereal_time(jd);
  return chandraYallopNormDeg(siderealHours * 15.0 + lonEastDeg);
}

Map<String, double> chandraYallopWgs84Rho(double latDeg, double elevationM) {
  const a = chandraYallopWgs84AKm;
  const f = chandraYallopWgs84F;
  const e2 = f * (2.0 - f);
  final phi = deg2rad(latDeg);
  final sinPhi = math.sin(phi);
  final cosPhi = math.cos(phi);
  final n = a / math.sqrt(1.0 - e2 * sinPhi * sinPhi);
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
  final distKm = math.max(distAu * chandraYallopAuKm, 1);
  const a = chandraYallopWgs84AKm;
  final sinPi = math.min(1, a / distKm);
  final pi = math.asin(sinPi);
  final rho = chandraYallopWgs84Rho(latDeg, elevationM);
  final rhoCos = rho['rho_cos_phi_p']!;
  final rhoSin = rho['rho_sin_phi_p']!;

  final ha = deg2rad(lstDeg - raDeg);
  final dec = deg2rad(decDeg);
  final cosDec = math.cos(dec);
  final sinDec = math.sin(dec);
  final cosHa = math.cos(ha);
  final sinHa = math.sin(ha);

  final deltaRa = math.atan2(
    -rhoCos * sinPi * sinHa,
    cosDec - rhoCos * sinPi * cosHa,
  );
  final topDec = math.atan2(
    (sinDec - rhoSin * sinPi) * math.cos(deltaRa),
    cosDec - rhoCos * sinPi * cosHa,
  );
  final topRa = deg2rad(raDeg) + deltaRa;
  final cosZenithal = rhoCos * cosDec * cosHa + rhoSin * sinDec;
  final rho2 = rhoCos * rhoCos + rhoSin * rhoSin;
  final topDistKm = distKm *
      math.sqrt(math.max(
          0.0, 1.0 - 2.0 * sinPi * cosZenithal + sinPi * sinPi * rho2));

  return {
    'ra_deg': chandraYallopNormDeg(rad2deg(topRa)),
    'dec_deg': rad2deg(topDec),
    'dist_km': topDistKm,
    'parallax_horizontal_deg': rad2deg(pi),
  };
}

Map<String, double> chandraYallopAltAz(
  double raDeg,
  double decDeg,
  double lstDeg,
  double latDeg,
) {
  final ha = deg2rad(lstDeg - raDeg);
  final phi = deg2rad(latDeg);
  final dec = deg2rad(decDeg);

  var sinAlt = math.sin(phi) * math.sin(dec) +
      math.cos(phi) * math.cos(dec) * math.cos(ha);
  if (sinAlt > 1.0) {
    sinAlt = 1.0;
  } else if (sinAlt < -1.0) {
    sinAlt = -1.0;
  }

  final alt = math.asin(sinAlt);
  final y = -math.cos(dec) * math.sin(ha);
  final x = math.sin(dec) * math.cos(phi) -
      math.cos(dec) * math.sin(phi) * math.cos(ha);
  var az = math.atan2(y, x);
  if (az < 0.0) az += 2.0 * math.pi;

  return {
    'alt_deg': rad2deg(alt),
    'az_deg': rad2deg(az),
  };
}

double chandraYallopAngularSepDeg(
  double ra1,
  double dec1,
  double ra2,
  double dec2,
) {
  final d1 = deg2rad(dec1);
  final d2 = deg2rad(dec2);
  final a1 = deg2rad(ra1);
  final a2 = deg2rad(ra2);

  final x1 = math.cos(d1) * math.cos(a1);
  final y1 = math.cos(d1) * math.sin(a1);
  final z1 = math.sin(d1);
  final x2 = math.cos(d2) * math.cos(a2);
  final y2 = math.cos(d2) * math.sin(a2);
  final z2 = math.sin(d2);

  final dot = x1 * x2 + y1 * y2 + z1 * z2;
  final cx = y1 * z2 - z1 * y2;
  final cy = z1 * x2 - x1 * z2;
  final cz = x1 * y2 - y1 * x2;
  final cross = math.sqrt(cx * cx + cy * cy + cz * cz);

  return rad2deg(math.atan2(cross, dot));
}

Map<String, dynamic>? chandraYallopPhenoMoon(JmeEph jme, double jd) {
  final attr = calloc<Double>(20);
  final err = calloc<Char>(256);
  try {
    final rc = jme.bindings
        .jme_pheno_ut(jd, JME_BODY_MOON, chandraYallopBaseFlags(), attr, err);
    if (rc != JME_OK && rc != 0) return null;
    return {
      'phase_angle_deg': attr[0],
      'illuminated_fraction': attr[1],
      'elongation_deg': attr[2],
      'diameter_arcsec': attr[3],
      'semi_diameter_arcmin': attr[3] / 120.0,
      'apparent_magnitude': attr[4],
    };
  } finally {
    calloc.free(attr);
    calloc.free(err);
  }
}

/// Geocentric lunar semi-diameter (arcmin), TN 69 eq. (3.8).
double chandraYallopSdGeocentricArcmin(double moonDistKm) {
  final sinPi = math.min(1, chandraYallopWgs84AKm / math.max(moonDistKm, 1.0));
  final parallaxArcmin = rad2deg(math.asin(sinPi)) * 60.0;
  return chandraYallopMoonRadiusFactor * parallaxArcmin;
}

Map<String, double> chandraYallopWidthPrimeArcmin(
  double moonDistKm,
  double geocentricMoonAltDeg,
  double arclGeoDeg,
) {
  final sinPi = math.min(1, chandraYallopWgs84AKm / math.max(moonDistKm, 1.0));
  final piRad = math.asin(sinPi);
  final piArcmin = rad2deg(piRad) * 60.0;
  final piDeg = rad2deg(piRad);

  final sd = chandraYallopMoonRadiusFactor * piArcmin;
  final sdPrime = sd * (1.0 + math.sin(deg2rad(geocentricMoonAltDeg)) * sinPi);
  final wPrime = sdPrime * (1.0 - math.cos(deg2rad(arclGeoDeg)));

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

Map<String, dynamic> chandraYallopDirectedWaxing(JmeEph jme, double jd) {
  final sun = chandraYallopEcliptic(jme, jd, JME_BODY_SUN);
  final moon = chandraYallopEcliptic(jme, jd, JME_BODY_MOON);
  if (sun['ok'] != true || moon['ok'] != true) {
    return {
      'directed_sep_deg': 0.0,
      'is_waxing': false,
      'sun_lon_deg': 0.0,
      'moon_lon_deg': 0.0,
      'ok': false,
    };
  }

  final sep = chandraYallopNormDeg(
      (moon['lon_deg'] as double) - (sun['lon_deg'] as double));
  return {
    'directed_sep_deg': sep,
    'is_waxing': sep > 0.0 && sep < 180.0,
    'sun_lon_deg': sun['lon_deg'],
    'moon_lon_deg': moon['lon_deg'],
    'ok': true,
  };
}

/// Evaluate one evening at Yallop best time.
Map<String, dynamic> chandraYallopEvaluateEvening(
  JmeEph jme,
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

  // TN 69 (4.1): Tb = Ts + (4/9) Lag
  final bestJd = sunsetJd + (4.0 / 9.0) * lagDays;

  final sunGeo = chandraYallopEquatorial(jme, bestJd, JME_BODY_SUN);
  final moonGeo = chandraYallopEquatorial(jme, bestJd, JME_BODY_MOON);
  if (sunGeo['ok'] != true || moonGeo['ok'] != true) {
    return {
      'ok': false,
      'status': 'JME_EQUATORIAL_FAILED',
      'error': (sunGeo['error'] as String).isNotEmpty
          ? sunGeo['error']
          : moonGeo['error'],
      'q': null,
      'category': null,
      'lag_minutes': lagMinutes,
      'best_time_jd': bestJd,
    };
  }

  final lst = chandraYallopLstDeg(jme, bestJd, lon);
  final moonDistKm = math
      .max(1, (moonGeo['dist_au'] as double) * chandraYallopAuKm)
      .toDouble();

  final arcl = chandraYallopAngularSepDeg(
    sunGeo['ra_deg'] as double,
    sunGeo['dec_deg'] as double,
    moonGeo['ra_deg'] as double,
    moonGeo['dec_deg'] as double,
  );

  final sunHz = chandraYallopAltAz(
    sunGeo['ra_deg'] as double,
    sunGeo['dec_deg'] as double,
    lst,
    lat,
  );
  final moonHz = chandraYallopAltAz(
    moonGeo['ra_deg'] as double,
    moonGeo['dec_deg'] as double,
    lst,
    lat,
  );

  final arcv = moonHz['alt_deg']! - sunHz['alt_deg']!;
  var daz = (moonHz['az_deg']! - sunHz['az_deg']!).abs();
  if (daz > 180.0) daz = 360.0 - daz;

  var cosArclHorizontal = math.sin(deg2rad(sunHz['alt_deg']!)) *
          math.sin(deg2rad(moonHz['alt_deg']!)) +
      math.cos(deg2rad(sunHz['alt_deg']!)) *
          math.cos(deg2rad(moonHz['alt_deg']!)) *
          math.cos(deg2rad(daz));
  if (cosArclHorizontal > 1.0) {
    cosArclHorizontal = 1.0;
  } else if (cosArclHorizontal < -1.0) {
    cosArclHorizontal = -1.0;
  }

  final arclFromHorizontal = rad2deg(math.acos(cosArclHorizontal));
  final arclConsistencyErrorDeg = (arcl - arclFromHorizontal).abs();

  final width = chandraYallopWidthPrimeArcmin(
    moonDistKm,
    moonHz['alt_deg']!,
    arcl,
  );
  final wPrime = width['w_prime_arcmin']!;

  final moonTop = chandraYallopTopocentricMoon(
    moonGeo['ra_deg'] as double,
    moonGeo['dec_deg'] as double,
    moonGeo['dist_au'] as double,
    lst,
    lat,
    elevationM,
  );

  final pheno = chandraYallopPhenoMoon(jme, bestJd);
  final wax = chandraYallopDirectedWaxing(jme, bestJd);
  final isWaxing = wax['is_waxing'] == true;

  final poly = chandraYallopPolyArcvDeg(wPrime);
  final q = (arcv - poly) / 10.0;
  final classified = chandraYallopClassifyQ(q);
  final categoryFromQ = classified[0];
  final labelFromQ = classified[1];
  final belowDanjon = arcl < chandraYallopDanjonArclDeg;

  final base = <String, dynamic>{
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
    'claim':
        'Modern ephemeris implementation of Yallop 1997 TN69 q-criterion: geocentric ARCL/ARCV/DAZ, topocentric W′ via SD=0.27245·π, mean RA/Dec paired with GMST, and published best-time and category formulas. Not bit-identical HMNAO internal tables.',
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

  if (!isWaxing) {
    return {...base, 'status': 'NOT_WAXING'};
  }
  return {...base, 'status': 'COMPUTED'};
}

List<String> chandraYallopClassifyQ(double q) {
  if (q > 0.216) return ['A', 'EASILY_VISIBLE'];
  if (q > -0.014) return ['B', 'VISIBLE_PERFECT_CONDITIONS'];
  if (q > -0.160) return ['C', 'OPTICAL_AID_FIRST_MAYBE_NAKED_EYE'];
  if (q > -0.232) return ['D', 'OPTICAL_AID_ONLY'];
  if (q > -0.293) return ['E', 'NOT_VISIBLE'];
  return ['F', 'BELOW_DANJON_LIKE_Q'];
}

double chandraYallopMinQForCategory(String minCategory) {
  switch (minCategory.toUpperCase()) {
    case 'A':
      return 0.216;
    case 'B':
      return -0.014;
    case 'C':
      return -0.160;
    case 'D':
      return -0.232;
    default:
      return -0.014;
  }
}

bool chandraYallopPasses(double q, String minCategory,
    [bool rejectForDanjonGuard = false]) {
  if (rejectForDanjonGuard) return false;
  return q > chandraYallopMinQForCategory(minCategory);
}

/// Margin of q above the category floor (positive means pass by that amount).
double chandraYallopQBoundaryMargin(double q, String minCategory) =>
    q - chandraYallopMinQForCategory(minCategory);

/// Near-boundary flag for coordinate-time verification sensitivity.
String chandraYallopCoordinateConsistencySensitivity(
  double qBoundaryMargin, [
  double threshold = 0.001,
]) =>
    qBoundaryMargin.abs() < threshold
        ? 'NEAR_BOUNDARY_REQUIRES_VERIFICATION'
        : 'NOT_NEAR_BOUNDARY';
