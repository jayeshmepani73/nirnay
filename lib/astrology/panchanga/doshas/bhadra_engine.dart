/// Port of `astrology/panchanga/doshas/bhadra_engine.py`.
library;

import '../../core/py_compat.dart';

/// Bhadra (Vishti Karana) Engine.
/// Ported 1:1 from PHP panchang-core.
class BhadraEngine {
  static const double mukhaGhatis = 5;
  static const double puchhaGhatis = 3;

  /// [tz] is accepted and unused, as in Python.
  Map<String, Object?> calculateBhadra(
    double sunriseJd,
    double vishtiStartJd,
    double vishtiEndJd,
    int moonRasiIndex,
    int tithiIndex,
    String paksha, {
    String? tz,
    String? Function(double)? jdToIso,
  }) {
    final durationJd = vishtiEndJd - vishtiStartJd;
    final durationGhatis = durationJd * 60.0;

    const ghatiToJd = 1.0 / 60.0;
    final mukhaEndJd =
        pyMin(vishtiStartJd + (mukhaGhatis * ghatiToJd), vishtiEndJd);
    final puchhaStartJd =
        pyMax(vishtiEndJd - (puchhaGhatis * ghatiToJd), vishtiStartJd);

    final hasPuchha = puchhaStartJd > mukhaEndJd;

    String two(int v) => v.toString().padLeft(2, '0');

    String jdToTime(double jd) {
      final seconds = (jd - sunriseJd) * 86400.0;
      final absSec = seconds.abs();
      return '${seconds < 0 ? '-' : ''}'
          '${two(pyInt(pyFloorDiv(absSec, 3600)))}:'
          '${two(pyInt(pyFloorDiv(pyMod(absSec, 3600), 60)))}:'
          '${two(pyInt(pyMod(absSec, 60)))}';
    }

    Object normalizeGhatis(double value) {
      final rounded = value;
      return rounded.isFinite && rounded == rounded.truncateToDouble()
          ? pyInt(rounded)
          : rounded;
    }

    String? iso(double jd) {
      if (jdToIso == null) {
        return null;
      }
      return jdToIso(jd);
    }

    final lok = _getBhadraLok(moonRasiIndex);
    final mukha = <String, Object?>{
      'start_time': jdToTime(vishtiStartJd),
      'end_time': jdToTime(mukhaEndJd),
      'ghatis': normalizeGhatis(pyMin(mukhaGhatis, durationGhatis)),
      'status': 'Extremely Inauspicious',
    };
    final parts = <String, Object?>{'mukha': mukha};
    final mukhaStartIso = iso(vishtiStartJd);
    final mukhaEndIso = iso(mukhaEndJd);
    if (pyTruthy(mukhaStartIso)) {
      mukha['start_time_iso'] = mukhaStartIso;
    }
    if (pyTruthy(mukhaEndIso)) {
      mukha['end_time_iso'] = mukhaEndIso;
    }
    if (hasPuchha) {
      final madhya = <String, Object?>{
        'start_time': jdToTime(mukhaEndJd),
        'end_time': jdToTime(puchhaStartJd),
        'ghatis': normalizeGhatis((puchhaStartJd - mukhaEndJd) * 60.0),
        'status': 'Inauspicious',
      };
      final puchha = <String, Object?>{
        'start_time': jdToTime(puchhaStartJd),
        'end_time': jdToTime(vishtiEndJd),
        'ghatis': normalizeGhatis(puchhaGhatis),
        'status': 'Auspicious/Safe',
      };
      parts['madhya'] = madhya;
      parts['puchha'] = puchha;
      if (pyTruthy(mukhaEndIso)) {
        madhya['start_time_iso'] = mukhaEndIso;
      }
      final madhyaEndIso = iso(puchhaStartJd);
      if (pyTruthy(madhyaEndIso)) {
        madhya['end_time_iso'] = madhyaEndIso;
        puchha['start_time_iso'] = madhyaEndIso;
      }
      final puchhaEndIso = iso(vishtiEndJd);
      if (pyTruthy(puchhaEndIso)) {
        puchha['end_time_iso'] = puchhaEndIso;
      }
    }

    final result = <String, Object?>{
      'has_bhadra': true,
      'lok': lok['name'],
      'lok_description': lok['description'],
      'impact_on_earth': lok['impact'],
      'start_jd': vishtiStartJd,
      'end_jd': vishtiEndJd,
      'start_time': jdToTime(vishtiStartJd),
      'end_time': jdToTime(vishtiEndJd),
      'duration_ghatis': normalizeGhatis(durationGhatis),
      'tithi': tithiIndex,
      'paksha': paksha,
      'parts': parts,
    };
    final startIso = iso(vishtiStartJd);
    final endIso = iso(vishtiEndJd);
    if (pyTruthy(startIso)) {
      result['start_time_iso'] = startIso;
    }
    if (pyTruthy(endIso)) {
      result['end_time_iso'] = endIso;
    }
    return result;
  }

  Map<String, String> _getBhadraLok(int rasi) {
    if (const [0, 1, 2, 7].contains(rasi)) {
      return {
        'name': 'Svargaloka',
        'description': 'Bhadra resides in Heaven',
        'impact': 'Neutral — no direct harm on Earth',
      };
    }
    if (const [5, 6, 8, 9].contains(rasi)) {
      return {
        'name': 'Patalaloka',
        'description': 'Bhadra resides in the Underworld',
        'impact': 'Positive for Earth',
      };
    }
    return {
      'name': 'Mrityuloka',
      'description': 'Bhadra resides on Earth',
      'impact': 'Strictly Inauspicious — avoid all auspicious work',
    };
  }
}
