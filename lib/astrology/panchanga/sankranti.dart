/// Port of astrology/panchanga/sankranti.py: Makara Sankranti ingress and the
/// Sankranti Purusha phala of Muhurta Chintamani.
library;

import '../astronomy/ephemeris.dart' show getPlanets;
import '../core/constants_data.dart'
    show
        sankrantiAvasthaTithi,
        sankrantiAyudhaVara,
        sankrantiBhakshanaNakCategory,
        sankrantiBhushanaVara,
        sankrantiCasteNavamsha,
        sankrantiChatraVara,
        sankrantiDrishtiVara,
        sankrantiGamanVara,
        sankrantiLepanaVara,
        sankrantiNamesVara,
        sankrantiPaanaVara,
        sankrantiPatraVara,
        sankrantiPushpaVara,
        sankrantiVastraVara,
        sankrantiVehicleKarana;
import '../core/py_compat.dart';
import '../core/py_tz.dart';
import 'panchanga.dart'
    show calculateTithi, calculateVara, getKarana, getNakshatraInfo;

/// Returns Nanda, Bhadra, Jaya, Rikta, or Purna.
String getTithiCategory(int tithiNum) {
  final remainder = pyIntMod(tithiNum, 5);
  if (remainder == 1) {
    return 'Nanda';
  } else if (remainder == 2) {
    return 'Bhadra';
  } else if (remainder == 3) {
    return 'Jaya';
  } else if (remainder == 4) {
    return 'Rikta';
  } else {
    return 'Purna';
  }
}

const int _dayMicros = 86400000000;
const int _hourMicros = 3600000000;
const int _minuteMicros = 60000000;

/// The UTC minute at which the sidereal Sun enters Capricorn (270°), searched
/// by days, then hours, then minutes from 14 January 00:00 UTC.
Map<String, Object?> findMakarSankrantiIngress(
  int year,
  String timezone,
  double lat,
  double lon,
) {
  var dtCurrent = PyDateTime(year, 1, 14);

  double getSunLon(PyDateTime dt) {
    final p = getPlanets({
      'year': dt.year,
      'month': dt.month,
      'day': dt.day,
      'hour': dt.hour,
      'minute': dt.minute,
      'second': dt.second,
      'timezone': 'UTC',
      'latitude': lat,
      'longitude': lon,
    });
    return pyMapGet(p, 'Sun');
  }

  // Step 1: Find the day
  const stepDays = 1;
  var safety = 0;
  while (safety < 10) {
    final sun = getSunLon(dtCurrent);
    if (sun >= 270.0 && sun < 271.0) {
      break;
    }
    if (sun < 270.0) {
      dtCurrent = dtCurrent.addMicros(stepDays * _dayMicros);
    } else if (sun >= 271.0) {
      dtCurrent = dtCurrent.addMicros(-stepDays * _dayMicros);
    }
    safety += 1;
  }

  // Step 2: Retreat to previous day and step by hours
  dtCurrent = dtCurrent.addMicros(-_dayMicros);
  safety = 0;
  while (safety < 48) {
    final sun = getSunLon(dtCurrent);
    if (sun >= 270.0) {
      break;
    }
    dtCurrent = dtCurrent.addMicros(_hourMicros);
    safety += 1;
  }

  // Step 3: Retreat 1 hour and step by minutes
  dtCurrent = dtCurrent.addMicros(-_hourMicros);
  safety = 0;
  while (safety < 120) {
    final sun = getSunLon(dtCurrent);
    if (sun >= 270.0) {
      break;
    }
    dtCurrent = dtCurrent.addMicros(_minuteMicros);
    safety += 1;
  }

  // dtCurrent is now the UTC minute of ingress; convert back to local time.
  final localZone = PyTzZone(timezone);
  final utcDt = dtCurrent.withWallOffset(0, 'UTC', 'UTC');
  final localDt = localZone.fromUtcMicros(utcDt.wallMicros);

  return {
    'ingress_utc': dtCurrent,
    'ingress_local': localDt,
    'sun_lon': getSunLon(dtCurrent),
  };
}

const Map<String, int> _nakCategoryMap = {
  'Rohini': 1,
  'Uttara Phalguni': 1,
  'Uttara Ashadha': 1,
  'Uttara Bhadrapada': 1,
  'Chitra': 2,
  'Anuradha': 2,
  'Mrigashira': 2,
  'Revati': 2,
  'Ashwini': 3,
  'Pushya': 3,
  'Hasta': 3,
  'Bharani': 4,
  'Magha': 4,
  'Purva Phalguni': 4,
  'Purva Ashadha': 4,
  'Purva Bhadrapada': 4,
  'Punarvasu': 5,
  'Swati': 5,
  'Shravana': 5,
  'Dhanishta': 5,
  'Shatabhisha': 5,
  'Ardra': 6,
  'Ashlesha': 6,
  'Jyeshtha': 6,
  'Mula': 6,
  'Krittika': 7,
  'Vishakha': 7,
};

const List<String> _karanaSeq = [
  'Bava',
  'Balava',
  'Kaulava',
  'Taitila',
  'Gara',
  'Vanija',
  'Vishti',
  'Shakuni',
  'Chatushpada',
  'Naga',
  'Kintughna',
];

const Map<String, String> _unknown = {
  'name': 'Unknown',
  'prediction': 'Prediction unavailable.',
};

Map<String, Object?> _np(Map<String, String> d) =>
    {'name': pyMapGet(d, 'name'), 'prediction': pyMapGet(d, 'prediction')};

/// The 15 characteristics of the Sankranti Purusha (Phala) per Muhurta
/// Chintamani.
Map<String, Object?> calculateSankrantiPhala(
  int year,
  String timezone,
  double lat,
  double lon,
) {
  final ingress = findMakarSankrantiIngress(year, timezone, lat, lon);
  final locDt = ingress['ingress_local']! as PyDateTime;

  final bData = <String, Object>{
    'year': locDt.year,
    'month': locDt.month,
    'day': locDt.day,
    'hour': locDt.hour,
    'minute': locDt.minute,
    'second': locDt.second,
    'timezone': timezone,
    'latitude': lat,
    'longitude': lon,
  };

  final planets = getPlanets(bData);
  final sunLon = pyMapGet(planets, 'Sun');
  final moonLon = pyMapGet(planets, 'Moon');

  // 1. Panchanga elements at ingress
  final vara = calculateVara(bData);
  final varaIdx = pyMapGet(vara, 'index')! as int;

  final (karanaName, _) = getKarana(sunLon, moonLon);

  final tithi = calculateTithi(sunLon, moonLon);
  final tithiNum = pyMapGet(tithi, 'index')! as int;
  final tithiCat = getTithiCategory(tithiNum);

  final (nakshatra, pada, _) = getNakshatraInfo(moonLon);

  // 2. Muhurta Chintamani rules keyed by vara
  final phalaNameData = pyMapGet(sankrantiNamesVara, varaIdx);
  final vastraData = pyMapGet(sankrantiVastraVara, varaIdx);
  final ayudhaData = pyMapGet(sankrantiAyudhaVara, varaIdx);

  final bhushana = pyMapGet(sankrantiBhushanaVara, varaIdx);
  final lepana = pyMapGet(sankrantiLepanaVara, varaIdx);
  final pushpa = pyMapGet(sankrantiPushpaVara, varaIdx);
  final patra = pyMapGet(sankrantiPatraVara, varaIdx);
  final gaman = pyMapGet(sankrantiGamanVara, varaIdx);
  final paana = pyMapGet(sankrantiPaanaVara, varaIdx);
  final chatra = pyMapGet(sankrantiChatraVara, varaIdx);
  final drishti = pyMapGet(sankrantiDrishtiVara, varaIdx);

  // Posture (Avastha) based on tithi category
  final avasthaData = sankrantiAvasthaTithi[tithiCat] ??
      const {
        'name': 'Unknown',
        'prediction': 'Prediction unavailable due to boundary condition.',
      };

  // Caste (Varna) based on the Moon's navamsha sign
  final navamshaSign = pyInt(pyMod(moonLon * 9, 360) / 30);
  const signElements = ['Fire', 'Earth', 'Air', 'Water'];
  final casteElement = pyListIndex(signElements, pyIntMod(navamshaSign, 4));
  final varnaData = sankrantiCasteNavamsha[casteElement] ?? _unknown;

  // Food (Bhakshana) based on nakshatra category
  final nakCat = _nakCategoryMap[nakshatra] ?? 5;
  final bhakshanaData = pyMapGet(sankrantiBhakshanaNakCategory, nakCat);

  // Vehicle and sub-vehicle from the karana sequence
  final karanaNameClean = karanaName.replaceAll(' (Bhadra)', '');
  final vehicleData = sankrantiVehicleKarana[karanaNameClean] ?? _unknown;

  String nextKarana;
  if (_karanaSeq.contains(karanaNameClean)) {
    final currentIdx = _karanaSeq.indexOf(karanaNameClean);
    nextKarana = currentIdx == 6 ? _karanaSeq[0] : _karanaSeq[currentIdx + 1];
    if (currentIdx >= 7) {
      if (currentIdx == 10) {
        nextKarana = 'Bava';
      } else {
        nextKarana = _karanaSeq[currentIdx + 1];
      }
    }
  } else {
    nextKarana = 'Bava';
  }

  final subVehicleData = sankrantiVehicleKarana[nextKarana] ?? _unknown;

  return {
    'year': year,
    'ingress_moment': locDt.strftime('%d %B %Y, %I:%M %p'),
    'panchanga_at_ingress': {
      'vara': pyMapGet(vara, 'name'),
      'tithi': pyMapGet(tithi, 'name'),
      'tithi_category': tithiCat,
      'nakshatra': '$nakshatra (Pada $pada)',
      'karana': karanaName,
      'navamsha_element': casteElement,
    },
    'sankranti_phala_comprehensive_forecast': {
      'general_name': _np(phalaNameData),
      'main_vehicle_vahana': _np(vehicleData),
      'sub_vehicle_upavahana': _np(subVehicleData),
      'clothes_vastra': _np(vastraData),
      'weapon_ayudha': _np(ayudhaData),
      'food_bhakshana': _np(bhakshanaData),
      'drink_paana': _np(paana),
      'caste_varna': _np(varnaData),
      'posture_avastha': _np(avasthaData),
      'umbrella_chatra': _np(chatra),
      'gaze_drishti': _np(drishti),
      'direction_gaman': _np(gaman),
      'minor_attributes': {
        'ornaments_bhushana': pyMapGet(bhushana, 'name'),
        'scent_lepana': pyMapGet(lepana, 'name'),
        'flowers_pushpa': pyMapGet(pushpa, 'name'),
        'vessel_patra': pyMapGet(patra, 'name'),
      },
    },
  };
}
