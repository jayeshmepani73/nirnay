/// `astrology/panchanga/sankranti.py` (733e3fd): the Makara Sankranti
/// Purusha forecast of Muhurta Chintamani.
///
/// The ingress moment is Python's own day/hour/minute step search on the
/// sidereal Sun (so the reported minute is the first minute at or past
/// 270 degrees); the app's exact Sankranti times come from `lib/src`.
library;

import '../astronomy/ephemeris.dart' show getPlanets, getTzinfo;
import '../astronomy/sun_times.dart' show astimezone;
import '../core/constants.dart';
import '../core/py_compat.dart';
import 'panchanga.dart';

String getTithiCategory(int tithiNum) => switch (tithiNum % 5) {
      1 => 'Nanda',
      2 => 'Bhadra',
      3 => 'Jaya',
      4 => 'Rikta',
      _ => 'Purna',
    };

Map<String, Object?> findMakarSankrantiIngress(
    int year, String timezone, double lat, double lon) {
  var dt = PyDateTime(year, 1, 14);
  double sun(PyDateTime d) => getPlanets({
        'year': d.year,
        'month': d.month,
        'day': d.day,
        'hour': d.hour,
        'minute': d.minute,
        'second': d.second,
        'timezone': 'UTC',
        'latitude': lat,
        'longitude': lon,
      })['Sun']!;
  const day = 86400000000;
  const hour = 3600000000;
  const minute = 60000000;
  for (var i = 0; i < 10; i++) {
    final s = sun(dt);
    if (s >= 270.0 && s < 271.0) {
      break;
    }
    dt = dt.addMicros(s < 270.0 ? day : -day);
  }
  dt = dt.addMicros(-day);
  for (var i = 0; i < 48; i++) {
    if (sun(dt) >= 270.0) {
      break;
    }
    dt = dt.addMicros(hour);
  }
  dt = dt.addMicros(-hour);
  for (var i = 0; i < 120; i++) {
    if (sun(dt) >= 270.0) {
      break;
    }
    dt = dt.addMicros(minute);
  }
  final local =
      astimezone(dt.withOffset(0, 'UTC'), getTzinfo({'timezone': timezone}));
  return {'ingress_utc': dt, 'ingress_local': local, 'sun_lon': sun(dt)};
}

Map<String, String> _np(Map<String, String> d) =>
    {'name': d['name']!, 'prediction': d['prediction']!};

const _unknown = {'name': 'Unknown', 'prediction': 'Prediction unavailable.'};

const _nakCategory = {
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

const _karanaSeq = [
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

Map<String, Object?> calculateSankrantiPhala(
    int year, String timezone, double lat, double lon) {
  final ingress = findMakarSankrantiIngress(year, timezone, lat, lon);
  final loc = ingress['ingress_local']! as PyDateTime;
  final b = <String, Object>{
    'year': loc.year,
    'month': loc.month,
    'day': loc.day,
    'hour': loc.hour,
    'minute': loc.minute,
    'second': loc.second,
    'timezone': timezone,
    'latitude': lat,
    'longitude': lon,
  };
  final planets = getPlanets(b);
  final sunLon = planets['Sun']!;
  final moonLon = planets['Moon']!;
  final vara = calculateVara(b);
  final v = vara['index']! as int;
  final (karanaName, _) = getKarana(sunLon, moonLon);
  final tithi = calculateTithi(sunLon, moonLon);
  final cat = getTithiCategory(tithi['index']! as int);
  final (nak, pada, _) = getNakshatraInfo(moonLon);

  final avastha = sankrantiAvasthaTithi[cat] ??
      const {
        'name': 'Unknown',
        'prediction': 'Prediction unavailable due to boundary condition.',
      };
  final navSign = pyInt(pyMod(moonLon * 9, 360) / 30);
  final element = const ['Fire', 'Earth', 'Air', 'Water'][navSign % 4];
  final varna = sankrantiCasteNavamsha[element] ?? _unknown;
  final bhakshana = sankrantiBhakshanaNakCategory[_nakCategory[nak] ?? 5]!;
  final clean = karanaName.replaceAll(' (Bhadra)', '');
  final vehicle = sankrantiVehicleKarana[clean] ?? _unknown;
  String next;
  final ci = _karanaSeq.indexOf(clean);
  if (ci >= 0) {
    next = ci == 6 ? _karanaSeq[0] : _karanaSeq[ci + 1 > 10 ? 0 : ci + 1];
    if (ci >= 7) {
      next = ci == 10 ? 'Bava' : _karanaSeq[ci + 1];
    }
  } else {
    next = 'Bava';
  }
  final sub = sankrantiVehicleKarana[next] ?? _unknown;

  return {
    'year': year,
    'ingress_moment': loc.strftime('%d %B %Y, %I:%M %p'),
    'panchanga_at_ingress': {
      'vara': vara['name'],
      'tithi': tithi['name'],
      'tithi_category': cat,
      'nakshatra': '$nak (Pada $pada)',
      'karana': karanaName,
      'navamsha_element': element,
    },
    'sankranti_phala_comprehensive_forecast': {
      'general_name': _np(sankrantiNamesVara[v]!),
      'main_vehicle_vahana': _np(vehicle),
      'sub_vehicle_upavahana': _np(sub),
      'clothes_vastra': _np(sankrantiVastraVara[v]!),
      'weapon_ayudha': _np(sankrantiAyudhaVara[v]!),
      'food_bhakshana': _np(bhakshana),
      'drink_paana': _np(sankrantiPaanaVara[v]!),
      'caste_varna': _np(varna),
      'posture_avastha': _np(avastha),
      'umbrella_chatra': _np(sankrantiChatraVara[v]!),
      'gaze_drishti': _np(sankrantiDrishtiVara[v]!),
      'direction_gaman': _np(sankrantiGamanVara[v]!),
      'minor_attributes': {
        'ornaments_bhushana': sankrantiBhushanaVara[v]!['name'],
        'scent_lepana': sankrantiLepanaVara[v]!['name'],
        'flowers_pushpa': sankrantiPushpaVara[v]!['name'],
        'vessel_patra': sankrantiPatraVara[v]!['name'],
      },
    },
  };
}
