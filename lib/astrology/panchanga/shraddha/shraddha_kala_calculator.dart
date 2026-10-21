/// Port of `astrology/panchanga/shraddha/shraddha_kala_calculator.py`.
library;

import '../../core/py_compat.dart';

/// Classical daylight windows used by pitru rites.
///
/// Daylight is divided into fifteen equal muhurtas. The eighth is Kutapa,
/// the ninth Rauhina, and the usual fivefold-day Aparahna is muhurtas 10-12.
/// The five-muhurta shraddha span is therefore Kutapa through the end of
/// Aparahna (muhurtas 8-12).
class ShraddhaKalaCalculator {
  Map<String, double> kutapa(Map<String, Object?> details) {
    final (sunrise, _, dayMuhurta) = _dayParts(details);
    return {
      'start_jd': sunrise + (7.0 * dayMuhurta),
      'end_jd': sunrise + (8.0 * dayMuhurta),
    };
  }

  Map<String, double> rauhina(Map<String, Object?> details) {
    final (sunrise, _, dayMuhurta) = _dayParts(details);
    return {
      'start_jd': sunrise + (8.0 * dayMuhurta),
      'end_jd': sunrise + (9.0 * dayMuhurta),
    };
  }

  /// Fivefold-day Aparahna = muhurtas 10-12.
  Map<String, double> aparahna(Map<String, Object?> details) {
    final (sunrise, _, dayMuhurta) = _dayParts(details);
    return {
      'start_jd': sunrise + (9.0 * dayMuhurta),
      'end_jd': sunrise + (12.0 * dayMuhurta),
    };
  }

  /// Kutapa through end of Aparahna = muhurtas 8-12.
  Map<String, double> shraddhaMuhurtaPanchaka(Map<String, Object?> details) {
    final (sunrise, _, dayMuhurta) = _dayParts(details);
    return {
      'start_jd': sunrise + (7.0 * dayMuhurta),
      'end_jd': sunrise + (12.0 * dayMuhurta),
    };
  }

  (double, double, double) _dayParts(Map<String, Object?> details) {
    final raw = details['Resolution_Context'];
    // `details.get("Resolution_Context") or {}`
    final ctx = pyTruthy(raw)
        ? raw! as Map<Object?, Object?>
        : const <Object?, Object?>{};
    final sunrise = ctx['sunrise_jd'];
    final sunset = ctx['sunset_jd'];
    double sunriseF;
    double sunsetF;
    try {
      sunriseF = pyFloatOf(sunrise);
      sunsetF = pyFloatOf(sunset);
    } on PyTypeError {
      throw PyValueError(
        'Shraddha kala requires valid sunrise_jd and sunset_jd.',
      );
    } on PyValueError {
      throw PyValueError(
        'Shraddha kala requires valid sunrise_jd and sunset_jd.',
      );
    }
    if (sunsetF <= sunriseF) {
      throw PyValueError(
        'Shraddha kala requires valid sunrise_jd and sunset_jd.',
      );
    }
    return (sunriseF, sunsetF, (sunsetF - sunriseF) / 15.0);
  }
}
