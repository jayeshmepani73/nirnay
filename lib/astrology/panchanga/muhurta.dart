/// The `astrology/panchanga/muhurta/__init__.py` (733e3fd) wrappers the
/// report generator calls for the current moment: hora, choghadiya, Rahu
/// Kaal/Gulika/Yamaganda, Abhijit, Tarabala and Chandrabala, in the Python
/// output shape. The day tables of the app's panchang come from `lib/src`.
library;

import '../core/constants.dart';
import '../core/core.dart' show formatDateTime, formatDuration, formatTime;
import '../core/enums.dart';
import '../core/py_compat.dart';

int _ts(PyDateTime d) => d.timestamp().floor();

Object _intIfWhole(double v) => (v - pyRound(v)).abs() < 1e-9 ? pyRound(v) : v;

bool _inDay(PyDateTime sr, PyDateTime ss, PyDateTime cur) =>
    sr.compareTo(cur) <= 0 && cur.compareTo(ss) < 0;

Map<String, Object?> calculateHora(PyDateTime sunrise, PyDateTime sunset,
    PyDateTime nextSunrise, PyDateTime current, int varaIdx) {
  final seq = Hora.getSequence(Vara.of(varaIdx));
  final isDay = _inDay(sunrise, sunset, current);
  final from = isDay ? sunrise : sunset;
  final to = isDay ? sunset : nextSunrise;
  final horaDur = (_ts(to) - _ts(from)) / 12.0;
  final raw = ((_ts(current) - _ts(from)) / horaDur).floor();
  final idx = raw > 11 ? 11 : raw;
  final off = isDay ? 0 : 12;
  return {
    'hora_number': off + idx + 1,
    'is_day_hora': isDay,
    'ruler': seq[(off + idx) % 24].getName(),
    'hora_duration_seconds': _intIfWhole(horaDur),
    'hora_duration_minutes': formatDuration(horaDur / 60.0),
  };
}

Map<String, Object?> calculateChogadiya(PyDateTime sunrise, PyDateTime sunset,
    PyDateTime nextSunrise, PyDateTime current, int varaIdx) {
  final vara = Vara.of(varaIdx);
  final isDay = _inDay(sunrise, sunset, current);
  final from = isDay ? sunrise : sunset;
  final to = isDay ? sunset : nextSunrise;
  final div = (_ts(to) - _ts(from)) / 8.0;
  var i = ((_ts(current) - _ts(from)) / div).floor();
  i = i >= 8 ? 7 : (i < 0 ? 0 : i);
  final c = (isDay
      ? Choghadiya.getDaySequence(vara)
      : Choghadiya.getNightSequence(vara))[i];
  return {
    'mode': isDay ? 'Day' : 'Night',
    'division': i + 1,
    'name': c.name_,
    'is_auspicious': c.isAuspicious(),
    'division_duration_minutes': formatDuration(div / 60.0),
  };
}

PyDateTime _addFloatSeconds(PyDateTime dt, double seconds) {
  final whole = seconds.floor();
  final frac = seconds - whole;
  return dt.addMicros(pyTimedeltaMicros(
      seconds: whole, microseconds: (frac * 1000000).truncate()));
}

Map<String, Object?> calculateBadTimes(
    PyDateTime sunrise, PyDateTime sunset, int varaIdx) {
  final part = (_ts(sunset) - _ts(sunrise)) / 8.0;
  const rahu = {1: 2, 2: 7, 3: 5, 4: 6, 5: 4, 6: 3, 0: 8};
  const gulika = {1: 6, 2: 5, 3: 4, 4: 3, 5: 2, 6: 1, 0: 7};
  const yama = {1: 4, 2: 3, 3: 2, 4: 1, 5: 7, 6: 6, 0: 5};
  String displayIso(PyDateTime dt) {
    var d =
        sunrise.replace(hour: dt.hour, minute: dt.minute, second: dt.second);
    if (d.compareTo(sunrise.addMicros(-60000000)) < 0) {
      d = d.addMicros(86400000000);
    }
    return formatDateTime(d);
  }

  Map<String, Object?> build(int p) {
    final s = _addFloatSeconds(sunrise, (p - 1) * part);
    final e = _addFloatSeconds(s, part);
    return {
      'start': formatTime(s),
      'end': formatTime(e),
      'duration_min': formatDuration(part / 60.0),
      'start_iso': displayIso(s),
      'end_iso': displayIso(e),
    };
  }

  return {
    'Rahu Kaal': build(rahu[varaIdx]!),
    'Gulika': build(gulika[varaIdx]!),
    'Yamaganda': build(yama[varaIdx]!),
  };
}

Map<String, Object?> calculateAbhijitMuhurta(
    PyDateTime sunrise, PyDateTime sunset) {
  final day = _ts(sunset) - _ts(sunrise);
  final m = day / 15.0;
  final start = sunrise.addMicros(pyTimedeltaMicros(seconds: 7 * m));
  final end = start.addMicros(pyTimedeltaMicros(seconds: m));
  final mid = sunrise.addMicros(pyTimedeltaMicros(seconds: day / 2.0));
  return {
    'source': 'Muhūrta Chintāmaṇi / Nārada Saṁhitā',
    'abhijit_start': formatTime(start),
    'abhijit_end': formatTime(end),
    'solar_noon': formatTime(mid),
    'muhurta_duration_minutes': formatDuration(m / 60.0),
    'muhurta_number': '8th of 15 (Abhijit)',
    'nature': 'Sarva Dosha Nashaka — destroys all doshas',
    'suitable_for': 'ALL auspicious activities (except funerals/antya-karma)',
    'note': 'Universally auspicious regardless of Tithi, Nakshatra, or Yoga',
  };
}

Map<String, Object?> calculateTarabala(int birthNak, int transitNak) {
  final count = pyIntMod(transitNak - birthNak, 27) + 1;
  final rem = count % 9;
  final tara = rem != 0 ? rem : 9;
  final paryaya = (count - 1) ~/ 9 + 1;
  final info = navataraNames[tara]!;
  var rejected = false;
  var reason = '';
  if (tara == 7) {
    rejected = true;
    reason = 'Naidhana Tara is rejected in all three Paryayas';
  } else if (tara == 1 && paryaya == 1) {
    rejected = true;
    reason = 'Janma Tara in 1st Paryaya (Nakshatras 1-9) — reject';
  } else if (tara == 3 && paryaya == 2) {
    rejected = true;
    reason = 'Vipat Tara in 2nd Paryaya (Nakshatras 10-18) — reject';
  } else if (tara == 5 && paryaya == 3) {
    rejected = true;
    reason = 'Pratyak Tara in 3rd Paryaya (Nakshatras 19-27) — reject';
  }
  return {
    'source': 'Muhūrta Chintāmaṇi / Nārada Saṁhitā',
    'birth_nakshatra_idx': birthNak,
    'transit_nakshatra_idx': transitNak,
    'count': count,
    'tara_number': tara,
    'tara_name': info['name'],
    'tara_english': info['english'],
    'tara_nature': info['nature'],
    'is_tarabala_good': (info['auspicious']! as bool) && !rejected,
    'paryaya': paryaya,
    'paryaya_rejected': rejected,
    'rejection_reason': reason,
  };
}

Map<String, Object?> calculateChandrabala(int birthSign, int transitSign) {
  final house = pyIntMod(transitSign - birthSign, 12) + 1;
  final info = chandrabalaHouses[house]!;
  return {
    'source': 'Muhūrta Chintāmaṇi / Kālaprakāśikā',
    'birth_moon_sign_idx': birthSign,
    'transit_moon_sign_idx': transitSign,
    'house_from_moon': house,
    'nature': info['nature'],
    'effect': info['effect'],
    'is_chandrabala_good': info['good'],
    'is_ashtama_chandra': house == 8,
    'auspicious_houses': const [1, 3, 6, 7, 10, 11],
    'inauspicious_houses': const [2, 4, 5, 8, 9, 12],
  };
}
