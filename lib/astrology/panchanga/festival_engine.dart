/// Port of `astrology/panchanga/festival_engine.py`.
///
/// Dates are `datetime.date` values as (year, month, day) records. Rule and
/// day-detail maps carry Python values; numbers keep their int/float type.
library;

import '../astronomy/service.dart' show pyIntOf;
import '../astronomy/sun_times.dart' show pyDateAddDays;
import '../core/py_compat.dart';

/// `dict.get(key, default)`.
Object? _get(Map<String, Object?> m, String key, [Object? dflt]) =>
    m.containsKey(key) ? m[key] : dflt;

Map<String, Object?> _map(Object? v) => (v! as Map).cast<String, Object?>();

/// `date.isoformat()`.
String _iso((int, int, int) d) => '${d.$1.toString().padLeft(4, '0')}-'
    '${d.$2.toString().padLeft(2, '0')}-${d.$3.toString().padLeft(2, '0')}';

/// Python `a + b` on int/float operands.
num _add(Object? a, num b) => (a! as num) + b;

/// Festival Rule Engine - Implements the decision scoring for classical
/// festivals. Ported 1:1 from PHP panchang-core's FestivalRuleEngine.php.
class FestivalRuleEngine {
  Map<String, Object?>? resolveMajorFestival(
    String name,
    Map<String, Object?> rule,
    (int, int, int) date,
    Map<String, Object?> today,
    Map<String, Object?> tomorrow,
  ) {
    final targetTithi = _get(rule, 'tithi');
    if (targetTithi == null) {
      return null;
    }

    final todayInts = (_get(
            _map(_get(today, 'Resolution_Context', <String, Object?>{})),
            'tithi_intervals', <Object?>[])! as List)
        .cast<Object?>();
    final tomorrowInts = (_get(
            _map(_get(tomorrow, 'Resolution_Context', <String, Object?>{})),
            'tithi_intervals', <Object?>[])! as List)
        .cast<Object?>();

    final both = _get(rule, 'paksha') == 'Both';
    final targetInts = [
      for (final i in [...todayInts, ...tomorrowInts])
        if (pyMapGet(_map(i), 'index') == targetTithi ||
            (both && pyMapGet(_map(i), 'index') == _add(targetTithi, 15)))
          _map(i),
    ];
    if (targetInts.isEmpty) {
      return null;
    }

    // Filter to unique by start_jd (Python dict keys: equal numbers collide).
    final seen = <Object?>[];
    final uniqueTargets = <Map<String, Object?>>[];
    for (final i in targetInts) {
      final key = pyMapGet(i, 'start_jd');
      if (!seen.any((s) => s == key)) {
        uniqueTargets.add(i);
        seen.add(key);
      }
    }

    final targetInterval = uniqueTargets[0];
    final isVriddhi = uniqueTargets.length > 1;
    bool anyMatch(List<Object?> ints) => ints.any(
          (i) => pyMapGet(_map(i), 'index') == targetTithi && pyTruthy(i),
        );
    final isKshaya = !anyMatch(todayInts) && !anyMatch(tomorrowInts);

    final karmakalaType = _get(rule, 'karmakala_type', 'sunrise');
    final vriddhiPref = _get(rule, 'vriddhi_preference', 'first');
    final kshayaPref = _get(rule, 'kshaya_preference', 'first');
    final preferFirstKk = _get(rule, 'prefer_first_karmakala', false);

    final c1 =
        _buildCandidate(date, today, targetInterval, karmakalaType, 0, rule);
    final c2 = _buildCandidate(
      pyDateAddDays(date, 1),
      tomorrow,
      targetInterval,
      karmakalaType,
      1,
      rule,
    );

    final winner = _compareCandidates(
      c1,
      c2,
      isVriddhi,
      isKshaya,
      vriddhiPref,
      kshayaPref,
      preferFirstKk,
    );

    return _buildResolvedPayload(
      name,
      rule,
      winner,
      targetInterval,
      isVriddhi,
      isKshaya,
    );
  }

  Map<String, Object?>? resolveNakshatraBasedFestival(
    String name,
    Map<String, Object?> rule,
    (int, int, int) date,
    Map<String, Object?> today,
    Map<String, Object?> tomorrow,
  ) {
    // A simplified parity wrapper: nakshatra-based resolutions only match
    // today's Nakshatra name.
    final targetNak = _get(rule, 'nakshatra');
    if (!pyTruthy(targetNak)) {
      return null;
    }
    if (_get(_map(_get(today, 'Nakshatra', <String, Object?>{})), 'name') ==
        targetNak) {
      return {
        'observance_date': _iso(date),
        'decision': 'Simple Nakshatra Match',
      };
    }
    return null;
  }

  Map<String, Object?> _buildCandidate(
    (int, int, int) date,
    Map<String, Object?> details,
    Map<String, Object?> targetInterval,
    Object? karmakalaType,
    int offset,
    Map<String, Object?> rule,
  ) {
    final ctx = _map(_get(details, 'Resolution_Context', <String, Object?>{}));
    final karmakalaJd = _getKarmakalaJd(karmakalaType, ctx);
    final sunriseJd = _get(ctx, 'sunrise_jd', 0.0)! as num;
    final nextSunriseJd = _get(ctx, 'next_sunrise_jd', 0.0)! as num;
    final prevTithiEndJd = _get(ctx, 'prev_tithi_end_jd', 0.0)! as num;

    final nakName =
        _get(_map(_get(details, 'Nakshatra', <String, Object?>{})), 'name', '')!
            as String;
    final reqNak = _get(rule, 'nakshatra', '');
    final reqWeekday = _get(rule, 'weekday');

    final start = pyMapGet(targetInterval, 'start_jd')! as num;
    final end = pyMapGet(targetInterval, 'end_jd')! as num;
    final atKk = start <= karmakalaJd && karmakalaJd < end;
    final atSr = start <= sunriseJd && sunriseJd < end;
    final duringObs = start < nextSunriseJd && end > sunriseJd;

    var score = 0;
    var reason = 'target_during_observance';

    if (atKk) {
      score += 1000;
      reason = 'target_at_karmakala';
    } else if (atSr) {
      score += 700;
      reason = 'target_at_sunrise';
    } else if (duringObs) {
      score += 300;
    }

    final weekday = PyDateTime(date.$1, date.$2, date.$3).weekday();
    if (reqWeekday != null && pyIntOf(reqWeekday) == pyIntMod(weekday + 1, 7)) {
      score += 150;
    }
    if (pyTruthy(reqNak) &&
        (reqNak! as String).toLowerCase() == nakName.toLowerCase()) {
      score += 125;
    }
    if (prevTithiEndJd > karmakalaJd) {
      score -= 50;
    }

    return {
      'date': _iso(date),
      'day_offset': offset,
      'target_at_karmakala': atKk,
      'target_at_sunrise': atSr,
      'target_during_observance': duringObs,
      'score': score,
      'reason': reason,
    };
  }

  Map<String, Object?> _compareCandidates(
    Map<String, Object?> c1,
    Map<String, Object?> c2,
    bool vriddhi,
    bool kshaya,
    Object? vPref,
    Object? kPref,
    Object? pFirstKk,
  ) {
    final s1 = c1['score']! as int;
    final s2 = c2['score']! as int;
    final o1 = c1['day_offset']! as int;
    final o2 = c2['day_offset']! as int;
    final kk1 = c1['target_at_karmakala']! as bool;
    final kk2 = c2['target_at_karmakala']! as bool;
    if (s1 != s2) {
      return s1 > s2 ? c1 : c2;
    }

    if (pyTruthy(pFirstKk) && kk1 && kk2) {
      return o1 < o2 ? c1 : c2;
    }

    if (vriddhi) {
      if (vPref == 'last') {
        return o2 > o1 ? c2 : c1;
      }
      return o1 < o2 ? c1 : c2;
    }

    if (kshaya) {
      if (kPref == 'last') {
        return o2 > o1 ? c2 : c1;
      }
      return o1 < o2 ? c1 : c2;
    }

    if (kk1 != kk2) {
      return kk1 ? c1 : c2;
    }

    return c1;
  }

  num _getKarmakalaJd(Object? typeStr, Map<String, Object?> ctx) {
    final sr = _get(ctx, 'sunrise_jd', 0.0)! as num;
    final ss = _get(ctx, 'sunset_jd', 0.0)! as num;
    final ns = _get(ctx, 'next_sunrise_jd', 0.0)! as num;
    final dayDur = ss - sr;

    if (typeStr == 'sunrise') {
      return sr;
    }
    if (typeStr == 'madhyahna') {
      return sr + (dayDur / 2.0);
    }
    if (typeStr == 'aparahna') {
      return sr + (dayDur * 0.75);
    }
    if (typeStr == 'pradosha') {
      return ss + (72.0 / 1440.0);
    }
    if (typeStr == 'nishitha' || typeStr == 'midnight') {
      return ss + ((ns - ss) / 2.0);
    }
    if (typeStr == 'moonrise') {
      return _get(ctx, 'moonrise_jd', ss)! as num;
    }
    return sr;
  }

  Map<String, Object?> _buildResolvedPayload(
    String name,
    Map<String, Object?> rule,
    Map<String, Object?> winner,
    Map<String, Object?> interval,
    bool vriddhi,
    bool kshaya,
  ) =>
      {
        'festival_name': name,
        'observance_date': winner['date'],
        'standard_date': winner['date'],
        'required_tithi': _get(rule, 'tithi'),
        'paksha': _get(rule, 'paksha', 'Shukla'),
        'karmakala_type': _get(rule, 'karmakala_type', 'sunrise'),
        'is_tithi_vriddhi': vriddhi,
        'is_tithi_kshaya': kshaya,
        'target_tithi_start_jd': pyMapGet(interval, 'start_jd'),
        'target_tithi_end_jd': pyMapGet(interval, 'end_jd'),
        'decision': winner,
      };
}
