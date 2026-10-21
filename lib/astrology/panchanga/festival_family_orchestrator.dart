/// Port of `astrology/panchanga/festival_family_orchestrator.py`.
///
/// Day and event maps carry Python values; numbers keep their int/float type.
library;

import '../astronomy/service.dart' show pyIntOf;
import '../core/py_compat.dart';
import 'festival_family_orchestrator_data.dart' as data;

/// `dict.get(key, default)`.
Object? _get(Map<String, Object?> m, String key, [Object? dflt]) =>
    m.containsKey(key) ? m[key] : dflt;

Map<String, Object?> _map(Object? v) => (v! as Map).cast<String, Object?>();

/// `d[key]`, raising KeyError for a missing key.
Object? _item(Map<String, Object?> m, String key) {
  if (!m.containsKey(key)) {
    throw PyKeyError(key);
  }
  return m[key];
}

/// Python `str` ordering (by code point).
int _strCmp(String a, String b) {
  final x = a.runes.toList();
  final y = b.runes.toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    if (x[i] != y[i]) {
      return x[i] - y[i];
    }
  }
  return x.length - y.length;
}

// Supplementary private-use stand-ins for non-ASCII decimal digits, so the
// strptime patterns can tell them from ASCII literals.
const int _ndBase = 0xF0000;
const int _ndOther = 0xF0010;
const String _sp =
    r'[\t-\r\x1c- \x85\xa0\u1680\u2000-\u200a\u2028\u2029\u202f\u205f\u3000]+';
const String _d = r'[0-9\u{F0000}-\u{F0009}]';
const String _sunriseFormat = '%d/%m/%Y %I:%M:%S %p';
final RegExp _sunriseRe = RegExp(
  '^(3[0-1]|[1-2]$_d|0[1-9]|[1-9]| [1-9])/(1[0-2]|0[1-9]|[1-9])/'
  '($_d$_d$_d$_d)$_sp(1[0-2]|0[1-9]|[1-9]| [1-9]):([0-5]$_d|$_d):'
  '(6[0-1]|[0-5]$_d|$_d)$_sp(am|pm)',
  caseSensitive: false,
  unicode: true,
);

/// `datetime.strptime(s, "%d/%m/%Y %I:%M:%S %p").date().isoformat()`.
String _sunriseDateIso(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= _ndBase && r <= _ndBase + 9) {
      b.writeCharCode(_ndOther);
    } else if (r >= 0x80 &&
        pyAsciiDigits(String.fromCharCode(r)) != String.fromCharCode(r)) {
      b.writeCharCode(
          _ndBase + pyAsciiDigits(String.fromCharCode(r)).codeUnitAt(0) - 0x30);
    } else {
      b.writeCharCode(r);
    }
  }
  final t = b.toString();
  final m = _sunriseRe.firstMatch(t);
  if (m == null) {
    throw PyValueError(
      'time data ${pyReprStr(s)} does not match format '
      '${pyReprStr(_sunriseFormat)}',
    );
  }
  if (m.end != t.length) {
    // The match covers whole code points, so the tail starts at the same
    // code point in [s].
    final used = t.substring(0, m.end).runes.length;
    throw PyValueError(
      'unconverted data remains: ${String.fromCharCodes(s.runes.skip(used))}',
    );
  }
  int field(int g) {
    final v = StringBuffer();
    for (final r in m.group(g)!.runes) {
      v.writeCharCode(r >= _ndBase ? 0x30 + r - _ndBase : r);
    }
    return int.parse(v.toString().trim());
  }

  final day = field(1);
  final month = field(2);
  final year = field(3);
  final second = field(6);
  if (year < 1) {
    throw PyValueError('year $year is out of range');
  }
  const mdays = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  final leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
  final dim = month == 2 && leap ? 29 : mdays[month - 1];
  if (day > dim) {
    throw PyValueError('day is out of range for month');
  }
  if (second > 59) {
    throw PyValueError('second must be in 0..59');
  }
  return '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

/// Festival Family Orchestrator - Handles multi-day festival families and
/// celebration logic. Ported 1:1 from PHP panchang-core.
class FestivalFamilyOrchestrator {
  static const Map<String, Map<String, Object>> festivalFamilies =
      data.festivalFamilies;

  static const Map<String, Map<String, String>> exceptionLogic =
      data.exceptionLogic;

  Map<String, Object?>? resolveFestivalFamily(
    String familyName,
    Map<String, Object?> baseDate,
    List<Map<String, Object?>?> panchangData, {
    String? tradition,
    String? region,
  }) {
    final trad = pyTruthy(tradition) ? tradition! : 'Smarta';
    final reg = pyTruthy(region) ? region! : 'North';

    final family = festivalFamilies[familyName];
    if (family == null) {
      return null;
    }

    final logicKey = family['exception_logic']! as String;
    final logic = exceptionLogic[logicKey]!;
    var resolved = <Map<String, Object?>>[];

    for (final event in family['sequence']! as List<Map<String, Object>>) {
      final offset = pyIntOf(event['offset']!);
      final eventDate = getPanchangForOffset(panchangData, offset);
      if (eventDate == null) {
        continue;
      }

      final eventResolution =
          resolveSingleEvent(event, eventDate, panchangData, trad, reg);
      if (eventResolution != null) {
        resolved.add(eventResolution);
      }
    }

    resolved = applyExceptionLogic(resolved, logicKey, panchangData);

    return {
      'family_name': family['name'],
      'family_key': familyName,
      'tradition': trad,
      'region': reg,
      'exception_logic': logic,
      'events': resolved,
      'celebration_summary': buildCelebrationSummary(resolved),
    };
  }

  Map<String, Object?>? resolveSingleEvent(
    Map<String, Object?> event,
    Map<String, Object?> eventDate,
    List<Map<String, Object?>?> panchangData,
    String tradition,
    String region,
  ) {
    final ruleKey = _item(event, 'rule_key')! as String;
    final timeOfDay = _get(event, 'time_of_day', 'day');

    var rule = getEventRule(ruleKey, tradition, region);
    if (rule == null) {
      return null;
    }

    if (event.containsKey('tradition_variants') &&
        !(event['tradition_variants']! as List).contains(tradition)) {
      rule = getDefaultRuleForTradition(ruleKey, tradition);
    }

    if (rule == null) {
      return null;
    }

    final ctx =
        _map(_get(eventDate, 'Resolution_Context', <String, Object?>{}));
    final tithi = _map(_get(eventDate, 'Tithi', <String, Object?>{}));
    final tithiNum = pyIntOf(_get(tithi, 'index', 0)!);
    final paksha = pyStrOf(_get(tithi, 'paksha', 'Shukla')!);

    final tithiMatches = checkTithiMatch(rule, tithiNum, paksha);
    if (!tithiMatches) {
      return null;
    }

    // Resolve date
    // sunrise_iso is the panchanga display format "dd/mm/YYYY hh:mm:ss AM".
    final sunriseIso = pyStrOf(_item(ctx, 'sunrise_iso')!);
    final dateStr = _sunriseDateIso(sunriseIso);

    return {
      'event_name': _item(event, 'name'),
      'rule_key': ruleKey,
      'observance_date': dateStr,
      'observance_datetime': sunriseIso,
      'time_of_day': timeOfDay,
      'tithi': tithi,
      'paksha': paksha,
      'tradition': tradition,
      'celebration_logic': buildEventCelebrationLogic(event, rule, tithi, ctx),
    };
  }

  List<Map<String, Object?>> applyExceptionLogic(
    List<Map<String, Object?>> events,
    String exceptionLogic,
    List<Map<String, Object?>?> panchangData,
  ) {
    if (exceptionLogic == 'holika_dahan_night_priority') {
      return applyHolikaDahanException(events, panchangData);
    }
    if (exceptionLogic == 'janmashtami_tradition_split') {
      return applyJanmashtamiException(events, panchangData);
    }
    return events;
  }

  List<Map<String, Object?>> applyHolikaDahanException(
    List<Map<String, Object?>> events,
    List<Map<String, Object?>?> panchangData,
  ) {
    int? holikaIndex;

    for (var i = 0; i < events.length; i++) {
      final event = events[i];
      if (_item(event, 'event_name') == 'Holika Dahan') {
        holikaIndex = i;
      }
      // The Holi (Dhuleti) index is looked up too but never used.
    }

    if (holikaIndex == null || panchangData.length < 2) {
      return events;
    }

    final day1 = panchangData[0];
    final day2 = panchangData[1];

    if (day1 == null || day2 == null) {
      return events;
    }

    final ctx1 = _map(_get(day1, 'Resolution_Context', <String, Object?>{}));
    final ctx2 = _map(_get(day2, 'Resolution_Context', <String, Object?>{}));

    final tithi1 = pyIntOf(
        _get(_map(_get(day1, 'Tithi', <String, Object?>{})), 'index', 0)!);
    final tithi2 = pyIntOf(
        _get(_map(_get(day2, 'Tithi', <String, Object?>{})), 'index', 0)!);
    final paksha1 = pyStrOf(_get(
        _map(_get(day1, 'Tithi', <String, Object?>{})), 'paksha', 'Shukla')!);

    final purnimaNightDay1 =
        isPurnimaActiveDuringNight(tithi1, tithi2, paksha1, ctx1, ctx2);
    final purnimaNightDay2 = isPurnimaActiveDuringNight(
        tithi2, 1, paksha1, ctx2, <String, Object?>{});

    if (purnimaNightDay1 && !purnimaNightDay2) {
      final logic = _map(_item(events[holikaIndex], 'celebration_logic'));
      logic['exception_applied'] = true;
      logic['reason'] = 'Purnima active during night of day 1, not day 2';
      logic['logic'] = 'Holika Dahan forced to night when Purnima is active';
    }

    return events;
  }

  bool isPurnimaActiveDuringNight(
    int todayTithi,
    int tomorrowTithi,
    String paksha,
    Map<String, Object?> ctxToday,
    Map<String, Object?> ctxTomorrow,
  ) {
    if (paksha != 'Shukla') {
      return false;
    }

    final isPurnimaToday = todayTithi == 15;
    final isPurnimaTomorrow = tomorrowTithi == 15;

    final tithiEndJd = pyFloatOf(_get(ctxToday, 'tithi_end_jd', 0.0));
    final sunsetJd = pyFloatOf(_get(ctxToday, 'sunset_jd', 0.0));

    if (isPurnimaToday && tithiEndJd > sunsetJd) {
      return true;
    }

    if (isPurnimaTomorrow) {
      final tithiStartJd = pyFloatOf(_get(ctxTomorrow, 'tithi_start_jd', 0.0));
      final nextSunsetJd = pyFloatOf(_get(ctxTomorrow, 'sunset_jd', 0.0));
      if (tithiStartJd < nextSunsetJd) {
        return true;
      }
    }

    return false;
  }

  List<Map<String, Object?>> applyJanmashtamiException(
    List<Map<String, Object?>> events,
    List<Map<String, Object?>?> panchangData,
  ) {
    for (var i = 0; i < events.length; i++) {
      final event = events[i];
      if (_item(event, 'event_name') != 'Krishna Janmashtami') {
        continue;
      }

      final tradition = _get(event, 'tradition', 'Smarta');
      final logic = _map(_item(events[i], 'celebration_logic'));
      if (tradition == 'Vaishnava') {
        logic['tradition_note'] =
            'Vaishnava/ISKCON observes with Rohini preference';
        logic['timing'] = 'Nishita during Ashtami with Rohini';
      } else {
        logic['tradition_note'] = 'Smarta observes on Ashtami sunrise';
        logic['timing'] = 'Ashtami during sunrise';
      }
    }

    return events;
  }

  Map<String, Object?> buildEventCelebrationLogic(
    Map<String, Object?> event,
    Map<String, Object?> rule,
    Map<String, Object?> tithi,
    Map<String, Object?> ctx,
  ) {
    final timeOfDay = _get(event, 'time_of_day', 'day');
    return {
      'time_of_day': timeOfDay,
      'tithi_requirement': _get(rule, 'tithi'),
      'paksha_requirement': _get(rule, 'paksha'),
      'karmakala_type': _get(rule, 'karmakala_type', timeOfDay),
      'exception_applied': false,
      'reason': null,
    };
  }

  Map<String, Object?> buildCelebrationSummary(
    List<Map<String, Object?>> events,
  ) {
    final dates = [
      for (final e in events) _item(e, 'observance_date')! as String
    ];
    final names = [for (final e in events) _item(e, 'event_name')];
    String? lo;
    String? hi;
    for (final d in dates) {
      if (lo == null || _strCmp(d, lo) < 0) {
        lo = d;
      }
      if (hi == null || _strCmp(d, hi) > 0) {
        hi = d;
      }
    }
    return {
      'total_events': events.length,
      'start_date': lo,
      'end_date': hi,
      'event_names': names,
      'duration_days': dates.toSet().length,
    };
  }

  Map<String, Object?>? getPanchangForOffset(
    List<Map<String, Object?>?> panchangData,
    int offset,
  ) {
    final index = offset >= 0 ? offset : panchangData.length + offset;
    if (0 <= index && index < panchangData.length) {
      return panchangData[index];
    }
    return null;
  }

  Map<String, Object?>? getEventRule(
    String ruleKey,
    String tradition,
    String region,
  ) =>
      // Mapped to match PHP behavior
      null;

  Map<String, Object?>? getDefaultRuleForTradition(
    String ruleKey,
    String tradition,
  ) =>
      null;

  bool checkTithiMatch(
    Map<String, Object?> rule,
    int tithiNum,
    String paksha,
  ) {
    final ruleTithi = _get(rule, 'tithi');
    final rulePaksha = _get(rule, 'paksha');

    if (ruleTithi != null && pyIntOf(ruleTithi) != tithiNum) {
      return false;
    }

    if (rulePaksha != null && pyStrOf(rulePaksha) != paksha) {
      return false;
    }

    return true;
  }
}
