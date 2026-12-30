/// AUTO sky facts the texts read, computed from the existing engine.
///
/// Port of `auto_sky.py`. Not mixed into `ruleFacts` (RULES goldens stay
/// unchanged). The panditji path and `autoFacts(..., sky:, s:)` add these
/// to ctx. Vishnu's sleep (`hari`) and adhika masa already live on ruleFacts.
/// Jupiter in Leo is `facts['jup'] == 'Leo'`.
library;

import '../../../../astronomy/ephemeris.dart' show setAyanamsaForJd;
import '../../../../astronomy/jme_compat.dart' as jme;
import '../../../../astronomy/retro_combust.dart'
    show computeRetrogradeAndCombust;
import '../../../../core/core.dart' show normalize;
import 'sky.dart';

const double _jupMean = 360.0 / 4332.589;
const double _balaDays = 5;
const Set<int> _ashtakaMasa = {8, 9, 10, 11};
const Set<String> _venusOwnFriendExalt = {
  'Taurus',
  'Libra',
  'Pisces',
  'Gemini',
  'Virgo',
  'Capricorn',
  'Aquarius',
};
const List<String> _signs = [
  'Aries',
  'Taurus',
  'Gemini',
  'Cancer',
  'Leo',
  'Virgo',
  'Libra',
  'Scorpio',
  'Sagittarius',
  'Capricorn',
  'Aquarius',
  'Pisces',
];
const Map<String, String> _varaLord = {
  'Sunday': 'Sun',
  'Monday': 'Moon',
  'Tuesday': 'Mars',
  'Wednesday': 'Mercury',
  'Thursday': 'Jupiter',
  'Friday': 'Venus',
  'Saturday': 'Saturn',
};
const Set<String> _benefic = {'Jupiter', 'Venus', 'Mercury', 'Moon'};

int _tithiAt(Sky sky, double jd) => Sky.at(sky.tithi, jd);

(double, double?) _tithiSpan(Sky sky, double s) {
  final tl = sky.tithi;
  var lo = 0;
  var hi = tl.length;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (tl[mid].$1 <= s) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  final i = lo - 1;
  final start = tl[i].$1;
  final end = i + 1 < tl.length ? tl[i + 1].$1 : null;
  return (start, end);
}

(double, double?) _monthBounds(Sky sky, double s) {
  final starts = [
    for (final e in sky.tithi)
      if (e.$2 == 1) e.$1
  ];
  var start = starts.isEmpty ? sky.pad.$1 : starts.first;
  double? end;
  for (final jd in starts) {
    if (jd <= s) {
      start = jd;
    } else {
      end = jd;
      break;
    }
  }
  return (start, end);
}

(double, double?) _pakshaBounds(Sky sky, double s) {
  final starts = [
    for (final e in sky.tithi)
      if (e.$2 == 1 || e.$2 == 16) e.$1
  ];
  var start = starts.isEmpty ? sky.pad.$1 : starts.first;
  double? end;
  for (final jd in starts) {
    if (jd <= s) {
      start = jd;
    } else {
      end = jd;
      break;
    }
  }
  return (start, end);
}

int _countRises(Sky sky, double a, double? b) {
  final end = b ?? sky.pad.$2;
  var n = 0;
  for (final e in sky.events) {
    if (e.$2 != 'rise') continue;
    if (a <= e.$1 && e.$1 < end) n++;
  }
  return n;
}

bool _boundaryIn(List<(double, int)> tl, double a, double? b) {
  final end = b ?? a + 1;
  for (var i = 1; i < tl.length; i++) {
    final jd = tl[i].$1;
    if (a < jd && jd <= end) return true;
    if (jd > end) break;
  }
  return false;
}

double? _sankrantiJd(Sky sky, double s) {
  final (rise, _, nxt, _) = sky.dayOf(s);
  final end = nxt ?? rise + 1;
  int? prev;
  for (final e in sky.sunSign) {
    if (prev != null && rise <= e.$1 && e.$1 < end) return e.$1;
    if (e.$1 <= s) prev = e.$2;
    if (e.$1 >= end) break;
  }
  return null;
}

/// Next-eclipse searches, keyed by the exact search start. Every activity scan
/// over the same days asks the same questions.
final Map<(String, double), (int, List<double>)> _eclipseCache = {};
final Map<String, List<(double, double)>> _eclipseSpans = {};
int _eclipseEngine = -1;

(int, List<double>) _nextEclipse(String kind, double start) {
  final key = (kind, start);
  final hit = _eclipseCache[key];
  if (hit != null) return hit;
  var ret = -1;
  var tret = <double>[0];
  try {
    if (kind == 'solar') {
      final r = jme.solEclipseWhenGlob(start, jme.flgJme, 0, false);
      ret = r.$1;
      tret = r.$2;
    } else {
      final r = jme.lunEclipseWhen(start, jme.flgJme, false);
      ret = r.$1;
      tret = r.$2;
    }
  } on Object catch (_) {
    ret = -1;
    tret = <double>[0];
  }
  final res = (ret, tret);
  _eclipseCache[key] = res;
  return res;
}

Map<String, Object?> _eclipseOnDay(double rise, double? nxt) {
  final end = nxt ?? rise + 1;
  final start = rise - 0.1;
  final engine = jme.engineGeneration;
  if (engine != _eclipseEngine) {
    _eclipseSpans.clear();
    _eclipseEngine = engine;
  }

  bool onDay(String kind) {
    // An earlier search found the next eclipse. Reuse it while this day
    // is before that eclipse or the eclipse clearly falls on this day.
    // Ambiguous cases near a boundary search again from this day's start.
    final known = _eclipseSpans[kind];
    if (known != null) {
      for (var i = known.length - 1; i >= 0; i--) {
        final (s0, eclipse) = known[i];
        if (s0 <= start) {
          if (end < eclipse - 0.01) {
            return false;
          }
          if (rise + 0.01 < eclipse && eclipse < end - 0.01) {
            return true;
          }
        }
      }
    }
    final (ret, tret) = _nextEclipse(kind, start);
    if (ret >= 0 && tret[0].isFinite && tret[0] > start) {
      final spans = _eclipseSpans.putIfAbsent(kind, () => <(double, double)>[]);
      spans.add((start, tret[0]));
      if (spans.length > 64) {
        spans.removeAt(0);
      }
    }
    return ret >= 0 && rise <= tret[0] && tret[0] < end;
  }

  final solar = onDay('solar');
  final lunar = onDay('lunar');
  return {
    'day.has_eclipse': solar || lunar,
    'day.has_solar_eclipse': solar,
  };
}

double _sunLon(double jd) {
  setAyanamsaForJd(jd);
  return normalize(jme.calcUt(jd, jme.sun, jme.flgJme | jme.flgSidereal).$1[0]);
}

Map<String, Object?> _planetStates(double s) {
  final now = computeRetrogradeAndCombust(s);
  final past = computeRetrogradeAndCombust(s - _balaDays);
  final future = computeRetrogradeAndCombust(s + _balaDays);

  bool combust(String name, [Map<String, Map<String, Object?>>? at]) =>
      (at ?? now)[name]?['is_combust'] == true;
  bool retro(String name) => now[name]?['is_retrograde'] == true;
  double speed(String name) =>
      ((now[name]?['speed_deg_per_day'] as num?) ?? 0).toDouble();
  double? lon(String name) {
    final v = now[name]?['lon'];
    return v == null ? null : (v as num).toDouble();
  }

  final jAsta = combust('Jupiter');
  final vAsta = combust('Venus');
  final mAsta = combust('Mars');
  final meAsta = combust('Mercury');
  final moAsta = combust('Moon');
  final jVakra = retro('Jupiter');
  final jAticara = speed('Jupiter') > _jupMean;
  final jVrddha = !jAsta && combust('Jupiter', future);
  final vBala = !vAsta && (combust('Venus', past) || combust('Venus', future));
  final jBala = !jAsta && (combust('Jupiter', past) || jVrddha);
  final vRises = combust('Venus', past) && !vAsta;
  final lons = <String, double?>{
    for (final n in const [
      'Moon',
      'Mars',
      'Mercury',
      'Jupiter',
      'Venus',
      'Saturn',
    ])
      n: lon(n),
  };
  return {
    'planet.jupiter_asta': jAsta,
    'planet.venus_asta': vAsta,
    'planet.mars_asta': mAsta,
    'planet.mercury_asta': meAsta,
    'planet.moon_or_venus_asta': moAsta || vAsta,
    'planet.jupiter_or_venus_asta': jAsta || vAsta,
    'planet.jupiter_vakra_or_aticara': jVakra || jAticara,
    'planet.jupiter_vrddha': jVrddha,
    'planet.venus_bala_vrddha': vBala,
    'planet.jupiter_or_venus_bala_vrddha': jBala || vBala,
    'planet.jupiter_or_venus_asta_bala_vrddha':
        jAsta || vAsta || jBala || vBala,
    'planet.venus_bala_vrddha_or_asta': vAsta || vBala,
    'planet.venus_rises_this_day': vRises,
    'planet.mars_venus_or_mercury_vakra_or_asta': retro('Mars') ||
        combust('Mars') ||
        retro('Venus') ||
        vAsta ||
        retro('Mercury') ||
        meAsta,
    '_venus_lon': lon('Venus'),
    '_planet_lons': lons,
  };
}

/// Caller-field AUTO sky facts at instant [s] (Julian day UT).
Map<String, Object?> skyAutoFacts(
  Sky sky,
  double s,
  Map<String, Object?>? facts, {
  String? direction,
}) {
  final f = facts ?? const <String, Object?>{};
  final out = <String, Object?>{};
  final (rise, sset, nxt, _) = sky.dayOf(s);
  final tnum = (f['tnum'] as num?)?.toInt() ?? _tithiAt(sky, s);
  final tord = (tnum - 1) % 15 + 1;
  final paksha =
      (f['paksha'] as String?) ?? (tnum <= 15 ? 'Shukla' : 'Krishna');
  final (am, _, adhika) = Sky.at(sky.months, s);

  if (f['sankranti'] != null) {
    out['day.is_surya_sankranti'] = f['sankranti'] == true;
  }
  if (f['day'] != null) {
    out['sun.has_risen'] = f['day'] == true;
  }

  final tRise = _tithiAt(sky, rise);
  final tNxt = nxt != null ? _tithiAt(sky, nxt) : tRise;
  out['day.tithi_kshaya'] = (tNxt - tRise) % 30 >= 2;
  final (tStart, tEnd) = _tithiSpan(sky, s);
  out['tithi.is_kshaya'] = _countRises(sky, tStart, tEnd) == 0;

  final (p0, p1) = _pakshaBounds(sky, s);
  if (p1 != null && p0 > sky.pad.$1 + 1e-6) {
    out['paksha_days'] = _countRises(sky, p0, p1);
  }
  final (m0, m1) = _monthBounds(sky, s);
  final endM = m1 ?? sky.pad.$2;
  var nSank = 0;
  int? prevSign;
  for (final e in sky.sunSign) {
    if (e.$1 < m0) {
      prevSign = e.$2;
      continue;
    }
    if (e.$1 >= endM) break;
    if (prevSign != null && e.$2 != prevSign) nSank++;
    prevSign = e.$2;
  }
  if (m1 != null && m0 > sky.pad.$1 + 1e-6) {
    out['masa.is_kshaya'] = nSank >= 2;
  }

  out['day.touched_by_two_tithis'] = _boundaryIn(sky.tithi, rise, nxt);
  out['day.touched_by_two_nakshatras'] = _boundaryIn(
    [for (final e in sky.pada) (e.$1, e.$2 ~/ 4)],
    rise,
    nxt,
  );

  final sk = _sankrantiJd(sky, s);
  if (sk != null) {
    out['day.is_surya_sankranti'] = true;
    final nadis = (s - sk).abs() * 60;
    out['sankranti.nadis_distance'] = nadis.round().clamp(0, 60);
  } else {
    out.putIfAbsent('day.is_surya_sankranti', () => false);
  }

  out['day.pradosha'] = tord == 13 && (sset == null || s >= sset);
  out['day.is_ashtaka'] =
      paksha == 'Krishna' && tord == 8 && _ashtakaMasa.contains(am);
  out['day.is_vrata_day'] = tord == 11;
  out['day.is_shraddha_day'] = f['ama'] == true ||
      out['day.is_ashtaka'] == true ||
      (paksha == 'Krishna' && (tord == 8 || tord == 13 || tord == 14)) ||
      tnum == 30;
  out['period.holashtaka'] =
      am == 11 && !adhika && paksha == 'Shukla' && tord >= 8 && tord <= 15;

  var fest = f['ama'] == true ||
      f['pur'] == true ||
      out['day.is_surya_sankranti'] == true;
  if (!fest && nxt != null) {
    var ahead = rise;
    for (var i = 0; i < 10; i++) {
      final (r2, _, n2, _) = sky.dayOf(ahead + 0.6);
      if (n2 == null || n2 <= r2) break;
      final t2 = _tithiAt(sky, r2);
      if (t2 == 15 || t2 == 30 || _sankrantiJd(sky, r2) != null) {
        fest = true;
        break;
      }
      ahead = n2;
    }
  }
  out['event.festival_within_ten_days'] = fest;
  out.addAll(_eclipseOnDay(rise, nxt));

  final st = _planetStates(s);
  final venusLon = st.remove('_venus_lon') as double?;
  final lons = (st.remove('_planet_lons') as Map<String, double?>?) ?? {};
  out.addAll(st);

  final sunLon = _sunLon(s);
  final vLon = venusLon ?? lons['Venus'];
  if (vLon != null) {
    final elong = (vLon - sunLon) % 360;
    out['venus.visible_side'] = elong < 180 ? 'west' : 'east';
    final sign = _signs[(vLon % 360 ~/ 30)];
    out['venus.in_own_friend_or_exaltation_sign'] =
        _venusOwnFriendExalt.contains(sign);
  }

  if (f['lagna'] != null && f['vara'] != null) {
    final lord = _varaLord['${f['vara']}'];
    final lordLon = lord == null ? null : lons[lord];
    final lagna = f['lagna'];
    if (lordLon != null) {
      out['planet.vara_lord_in_lagna'] = _signs[(lordLon % 360 ~/ 30)] == lagna;
    }
    var occupied = false;
    for (final name in _benefic) {
      final ln = lons[name];
      if (ln == null) continue;
      if (_signs[(ln % 360 ~/ 30)] == lagna) occupied = true;
    }
    out['lagna.occupied_by_benefic'] = occupied;
    out['lagna.joined_by_benefic'] = occupied;
  }
  // Venus relative to the journey is filled when a travel direction is known.
  final _ = direction;
  return out;
}
