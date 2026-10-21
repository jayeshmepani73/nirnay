// Constants GENERATED from astrology `astrology/panchanga/kala_nirnaya.py` by tool/astrology_parity/gen_class_constants.
/// Port of `astrology/panchanga/kala_nirnaya.py`, in progress: only the class constants that
/// `astrology/utils.py` reads are ported so far. The rest of the class is
/// tracked in docs/PORTING_TRACKER.md.
library;

abstract final class KalaNirnayaEngine {
  static const double ghatiInMinutes = 24;

  static const double arunodayaGhatikas = 4;

  static const double dashamiVedhaThresholdGhatikasFromPreviousSunrise = 55;

  static const double dashamiVedhaThresholdMinutesFromPreviousSunrise = 1320;

  static const Map<String, Map<String, Object>> sankrantiPunyaKaal =
      <String, Map<String, Object>>{
    'Makara': <String, Object>{
      'before': 16,
      'after': 16,
      'type': 'Maha_Punya_Kaal',
    },
    'Karka': <String, Object>{
      'before': 16,
      'after': 16,
      'type': 'Maha_Punya_Kaal',
    },
    'Mesha': <String, Object>{
      'before': 10,
      'after': 10,
      'type': 'Punya_Kaal',
    },
    'Tula': <String, Object>{
      'before': 10,
      'after': 10,
      'type': 'Punya_Kaal',
    },
    'Vrishabha': <String, Object>{
      'before': 7,
      'after': 7,
      'type': 'Sadharana_Punya_Kaal',
    },
    'Mithuna': <String, Object>{
      'before': 7,
      'after': 7,
      'type': 'Sadharana_Punya_Kaal',
    },
    'Simha': <String, Object>{
      'before': 7,
      'after': 7,
      'type': 'Sadharana_Punya_Kaal',
    },
    'Kanya': <String, Object>{
      'before': 7,
      'after': 7,
      'type': 'Sadharana_Punya_Kaal',
    },
    'Vrischika': <String, Object>{
      'before': 7,
      'after': 7,
      'type': 'Sadharana_Punya_Kaal',
    },
    'Dhanu': <String, Object>{
      'before': 7,
      'after': 7,
      'type': 'Sadharana_Punya_Kaal',
    },
    'Kumbha': <String, Object>{
      'before': 7,
      'after': 7,
      'type': 'Sadharana_Punya_Kaal',
    },
    'Meena': <String, Object>{
      'before': 7,
      'after': 7,
      'type': 'Sadharana_Punya_Kaal',
    },
  };
}
