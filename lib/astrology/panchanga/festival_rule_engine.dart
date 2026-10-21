/// Port of astrology/panchanga/festival_rule_engine.py: resolves Hindu
/// observance days by karmakala precedence, tithi continuity and nakshatra
/// constraints.
///
/// The Python works on JSON-like snapshot dicts; the helpers below give the
/// Python semantics of `dict.get`, `d[k]`, `int()`, `float()`, `str()`,
/// truthiness, `==` and `in` on those values, raising the same exception
/// types Python raises.
library;

import 'dart:math' as math;

import '../astronomy/chandra_yallop.dart' as cy;
import '../astronomy/jme_compat.dart' as jme;
import '../core/config.dart' as config;
import '../core/enums.dart';
import '../core/py_compat.dart';
import '../utils.dart' as utils;
import 'kala_nirnaya.dart';

/// Python `AttributeError`.
class PyAttributeError implements Exception {
  PyAttributeError(this.message);
  final String message;
  @override
  String toString() => 'AttributeError: $message';
}

/// `d.get(k, default)`; a non-dict raises AttributeError as Python does.
Object? _g(Object? d, Object? k, [Object? dflt]) {
  if (d is Map) {
    return d.containsKey(k) ? d[k] : dflt;
  }
  throw PyAttributeError("'${pyTypeName(d)}' object has no attribute 'get'");
}

/// `d[k]`: KeyError for a missing key, TypeError for a non-subscriptable.
Object? _k(Object? d, Object? k) {
  if (d is Map) {
    if (!d.containsKey(k)) {
      throw PyKeyError(k is String ? pyReprStr(k) : pyRepr(k));
    }
    return d[k];
  }
  if (d is List && k is int) {
    return pyListIndex(d, k);
  }
  throw PyTypeError("'${pyTypeName(d)}' object is not subscriptable");
}

double _f(Object? v) => pyFloatOf(v);
int _i(Object? v) => pyIntAny(v);
String _s(Object? v) => pyStr(v);
bool _b(Object? v) => pyTruthy(v);

/// `a or b`.
Object? _or(Object? a, Object? b) => pyTruthy(a) ? a : b;

/// `isinstance(v, (int, float))` (bool is an int in Python).
bool _isNum(Object? v) => v is num || v is bool;

/// `isinstance(v, dict)` as a typed map.
Map<String, Object?>? _asMap(Object? v) =>
    v is Map ? v.cast<String, Object?>() : null;

/// A dict value the Python reads with `.get` (anything else raises on use).
Map<String, Object?> _m(Object? v) {
  if (v is Map) {
    return v.cast<String, Object?>();
  }
  throw PyAttributeError("'${pyTypeName(v)}' object has no attribute 'get'");
}

/// Python `==` on JSON-like values.
bool _eq(Object? a, Object? b) {
  if (a is bool) {
    a = a ? 1 : 0;
  }
  if (b is bool) {
    b = b ? 1 : 0;
  }
  if (a is num && b is num) {
    return a == b;
  }
  if (a is List && b is List) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (!_eq(a[i], b[i])) {
        return false;
      }
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) {
      return false;
    }
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || !_eq(e.value, b[e.key])) {
        return false;
      }
    }
    return true;
  }
  return a == b;
}

/// Python iteration over a JSON-like value.
List<Object?> _iter(Object? v) {
  if (v is List) {
    return v;
  }
  if (v is String) {
    return [for (final r in v.runes) String.fromCharCode(r)];
  }
  if (v is Map) {
    return v.keys.toList();
  }
  throw PyTypeError("'${pyTypeName(v)}' object is not iterable");
}

/// Python `item in container`.
bool _in(Object? item, Object? container) {
  if (container is List) {
    return container.any((x) => identical(x, item) || _eq(x, item));
  }
  if (container is Map) {
    return container.keys.any((x) => _eq(x, item));
  }
  if (container is String) {
    if (item is! String) {
      throw PyTypeError(
        "'in <string>' requires string as left operand, not "
        '${pyTypeName(item)}',
      );
    }
    return container.contains(item);
  }
  throw PyTypeError(
    "argument of type '${pyTypeName(container)}' is not iterable",
  );
}

/// A number for Python ordering comparisons (bool compares as int).
num _n(Object? v) {
  if (v is bool) {
    return v ? 1 : 0;
  }
  if (v is num) {
    return v;
  }
  throw PyTypeError("'<' not supported for '${pyTypeName(v)}'");
}

/// Python `str.lower()`.
String _lower(String s) => s.toLowerCase();

/// `datetime.date.isoformat()`.
String _iso(PyDateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// `date + datetime.timedelta(days=n)`.
PyDateTime _addDays(PyDateTime d, int n) => d.addMicros(n * 86400 * 1000000);

/// `max(a, b)` / `min(a, b)` on ints.
int _maxI(int a, int b) => b > a ? b : a;

final RegExp _parenSuffix = RegExp(r'\s*\(.*?\)\s*');
final RegExp _letter = RegExp(r'\p{L}', unicode: true);
final RegExp _bhadraRelative =
    RegExp(r'^-?\p{Nd}{2}:\p{Nd}{2}:\p{Nd}{2}\n?$', unicode: true);

/// Festival Rule Engine - Resolves Hindu/Sanatan observance days by karmakala
/// precedence, tithi continuity, and nakshatra constraints.
class FestivalRuleEngine {
  FestivalRuleEngine([this.transitEngine]);

  final Object? transitEngine;

  static const List<String> supportedKarmakalaTypes = [
    'abhijit',
    'aparahna',
    'arunodaya',
    'chandra_darshana_visibility',
    'daytime',
    'madhyahna',
    'moonrise',
    'nishitha',
    'pradosha',
    'prathama_ratri',
    'pratah_first_third',
    'pratah_kal',
    'purvahna',
    'sangava',
    'sayankala',
    'sunrise',
    'sunset',
    'tithi_boundary',
    'vijaya_kaal',
  ];

  static const Map<String, int> nakshatraNumbers = {
    'Ashwini': 1,
    'Bharani': 2,
    'Krittika': 3,
    'Rohini': 4,
    'Mrigashira': 5,
    'Ardra': 6,
    'Punarvasu': 7,
    'Pushya': 8,
    'Ashlesha': 9,
    'Magha': 10,
    'Purva Phalguni': 11,
    'Uttara Phalguni': 12,
    'Hasta': 13,
    'Chitra': 14,
    'Swati': 15,
    'Vishakha': 16,
    'Anuradha': 17,
    'Jyeshtha': 18,
    'Mula': 19,
    'Purva Ashadha': 20,
    'Uttara Ashadha': 21,
    'Shravana': 22,
    'Dhanishta': 23,
    'Shatabhisha': 24,
    'Purva Bhadrapada': 25,
    'Uttara Bhadrapada': 26,
    'Revati': 27,
  };
  static const double rakshaBandhanUdayaPurnimaThresholdMuhurtas = 3;
  static const double govardhanLaterPratipadaFullRitesMuhurtas = 10;
  static const double govardhanPreviousViddhaFallbackBelowMuhurtas = 9;
  static const double govardhanGrossDwitiyaEntryMuhurtas = 6;
  static const int chandraDarshanaMaxPostAmavasyaEvenings = 6;
  static const double chandraDarshanaSs101EclipticMinDeg = 12;
  static const double chandraDarshanaDharmaSindhuAparahnaMinMuhurtas = 3;
  static const double chandraDarshanaDharmaSindhuPradoshaMinMuhurtas = 6;
  static const String chandraDarshanaYallopMinCategory = 'B';
  static const bool chandraDarshanaApplyDanjonGuard = true;
  static const double nagPanchamiShashthiVedhaGhadi = 6;
  static const double durgashtamiParaviddhaMuhurtas = 3;
  static const double akshayaTritiyaPurvahnaMuhurtas = 3;
  static const double anantChaturdashiParaviddhaMuhurtas = 2;
  static const double navratriPratipadaMinMuhurtas = 1;
  static const double durvaAshtamiPurvaviddhaMuhurtas = 3;
  static const double purnimaVratChaturdashiThresholdGhadis = 18;

  Map<String, Object?>? resolveNakshatraBasedFestival(
    String festivalName,
    Map<String, Object?> rule,
    PyDateTime date,
    Map<String, Object?> today,
    Map<String, Object?> tomorrow,
  ) =>
      resolveNakshatraFestival(festivalName, rule, date, today, tomorrow);

  Map<String, Object?>? resolveNakshatraFestival(
    String festivalName,
    Map<String, Object?> rule,
    PyDateTime date,
    Map<String, Object?> today,
    Map<String, Object?> tomorrow,
  ) {
    final ctxToday = _g(today, 'Resolution_Context', <String, Object?>{});
    final ctxTomorrow = _g(tomorrow, 'Resolution_Context', <String, Object?>{});
    if (!_b(ctxToday) || !_b(ctxTomorrow)) {
      return null;
    }

    final requiredNakshatra = _s(_g(rule, 'nakshatra', ''));
    if (requiredNakshatra.isEmpty) {
      return null;
    }

    final requiredNakshatraNumber = resolveNakshatraNumber(requiredNakshatra);
    final karmakalaType = _s(_g(rule, 'karmakala_type', 'sunrise'));
    final todayNakshatraNumber = resolveSnapshotNakshatraNumber(
      _m(_g(today, 'Nakshatra', <String, Object?>{})),
    );
    final tomorrowNakshatraNumber = resolveSnapshotNakshatraNumber(
      _m(_g(tomorrow, 'Nakshatra', <String, Object?>{})),
    );
    final todayNakshatraWindow =
        nakshatraWindowOverlapSeconds(today, requiredNakshatra, karmakalaType);
    final tomorrowNakshatraWindow = nakshatraWindowOverlapSeconds(
      tomorrow,
      requiredNakshatra,
      karmakalaType,
    );
    final requireNakshatraWindow =
        _b(_g(rule, 'require_nakshatra_window', false));
    final observeEntryCivilDate =
        _b(_g(rule, 'observe_nakshatra_entry_civil_date', false));
    final observeStartCivilDay =
        _b(_g(rule, 'observe_nakshatra_start_civil_day', false));
    final observeKshayaEntryDay =
        _b(_g(rule, 'observe_kshaya_nakshatra_entry_day', false));
    final todayStartMatch = observeStartCivilDay &&
        nakshatraStartInFestivalDayJd(today, requiredNakshatra) != null;
    final tomorrowStartMatch = observeStartCivilDay &&
        nakshatraStartInFestivalDayJd(tomorrow, requiredNakshatra) != null;
    final todayEntryMatch = observeEntryCivilDate &&
        nakshatraStartInFestivalDayJd(today, requiredNakshatra) != null;
    final tomorrowEntryMatch = observeEntryCivilDate &&
        nakshatraStartInFestivalDayJd(tomorrow, requiredNakshatra) != null;
    final todayKshayaMatch = observeKshayaEntryDay &&
        nakshatraIsKshayaInFestivalDay(today, requiredNakshatra);
    final tomorrowKshayaMatch = observeKshayaEntryDay &&
        nakshatraIsKshayaInFestivalDay(tomorrow, requiredNakshatra);

    bool nakshatraTodayMatch;
    bool nakshatraTomorrowMatch;
    if (requiredNakshatraNumber != null &&
        todayNakshatraNumber != null &&
        tomorrowNakshatraNumber != null) {
      nakshatraTodayMatch = todayNakshatraNumber == requiredNakshatraNumber;
      nakshatraTomorrowMatch =
          tomorrowNakshatraNumber == requiredNakshatraNumber;
    } else {
      final nakshatraToday = _s(
        _g(_g(today, 'Nakshatra', <String, Object?>{}), 'name', ''),
      );
      final nakshatraTomorrow = _s(
        _g(_g(tomorrow, 'Nakshatra', <String, Object?>{}), 'name', ''),
      );
      nakshatraTodayMatch = _lower(requiredNakshatra) == _lower(nakshatraToday);
      nakshatraTomorrowMatch =
          _lower(requiredNakshatra) == _lower(nakshatraTomorrow);
    }

    if (requireNakshatraWindow) {
      nakshatraTodayMatch = todayNakshatraWindow > 0.0;
      nakshatraTomorrowMatch = tomorrowNakshatraWindow > 0.0;
    } else {
      nakshatraTodayMatch = nakshatraTodayMatch || todayNakshatraWindow > 0.0;
      nakshatraTomorrowMatch =
          nakshatraTomorrowMatch || tomorrowNakshatraWindow > 0.0;
    }

    nakshatraTodayMatch = nakshatraTodayMatch ||
        todayStartMatch ||
        todayEntryMatch ||
        todayKshayaMatch;
    nakshatraTomorrowMatch = nakshatraTomorrowMatch ||
        tomorrowStartMatch ||
        tomorrowEntryMatch ||
        tomorrowKshayaMatch;

    if (!nakshatraTodayMatch && !nakshatraTomorrowMatch) {
      return null;
    }

    // Check month constraint
    final allowedMonths =
        _iter(_g(rule, 'allowed_months_amanta', <Object?>[])).toList();
    if (allowedMonths.isNotEmpty) {
      final calendarToday = _g(today, 'Hindu_Calendar', <String, Object?>{});
      final calendarTomorrow =
          _g(tomorrow, 'Hindu_Calendar', <String, Object?>{});
      final monthToday = _s(
        _g(
          calendarToday,
          'Month_Amanta_En',
          _g(calendarToday, 'Month_Amanta', ''),
        ),
      );
      final monthTomorrow = _s(
        _g(
          calendarTomorrow,
          'Month_Amanta_En',
          _g(calendarTomorrow, 'Month_Amanta', ''),
        ),
      );

      final monthTodayNorm = normalizeMonthName(monthToday);
      final monthTomorrowNorm = normalizeMonthName(monthTomorrow);
      final allowedMonthsNorm = [
        for (final m in allowedMonths) normalizeMonthName(m! as String),
      ];

      final monthTodayMatch = allowedMonthsNorm.contains(monthTodayNorm);
      final monthTomorrowMatch = allowedMonthsNorm.contains(monthTomorrowNorm);

      if (nakshatraTodayMatch && !monthTodayMatch) {
        nakshatraTodayMatch = false;
      }
      if (nakshatraTomorrowMatch && !monthTomorrowMatch) {
        nakshatraTomorrowMatch = false;
      }

      if (!nakshatraTodayMatch && !nakshatraTomorrowMatch) {
        return null;
      }
    }

    final allowedSunSigns = rule.containsKey('sun_sign')
        ? [_i(rule['sun_sign'])]
        : [
            for (final s in _iter(_g(rule, 'allowed_sun_signs', <Object?>[])))
              _i(s),
          ];
    if (allowedSunSigns.isNotEmpty) {
      int? sunSignIndex(Map<String, Object?> snapshot) {
        final raw = _g(snapshot, 'Sun_Sign_Index');
        if (raw != null) {
          try {
            return _i(raw);
          } on PyTypeError {
            // fall through
          } on PyValueError {
            // fall through
          }
        }
        final lon = _g(snapshot, 'sun_sunrise_lon');
        if (_isNum(lon)) {
          var normalized = pyMod(_f(lon), 360);
          if (normalized < 0.0) {
            normalized += 360.0;
          }
          return pyInt(pyFloorDiv(normalized, 30));
        }
        return null;
      }

      final sunSignToday = sunSignIndex(today);
      final sunSignTomorrow = sunSignIndex(tomorrow);
      final sunTodayMatch =
          sunSignToday != null && allowedSunSigns.contains(sunSignToday);
      final sunTomorrowMatch =
          sunSignTomorrow != null && allowedSunSigns.contains(sunSignTomorrow);

      if (nakshatraTodayMatch && !sunTodayMatch) {
        nakshatraTodayMatch = false;
      }
      if (nakshatraTomorrowMatch && !sunTomorrowMatch) {
        nakshatraTomorrowMatch = false;
      }

      if (!nakshatraTodayMatch && !nakshatraTomorrowMatch) {
        return null;
      }
    }

    if (observeStartCivilDay) {
      if (nakshatraTodayMatch && todayStartMatch) {
        return buildNakshatraResult(
          festivalName,
          rule,
          date,
          karmakalaType,
          requiredNakshatra,
          'nakshatra_start_civil_day',
        );
      }
      if (nakshatraTomorrowMatch && tomorrowStartMatch) {
        return buildNakshatraResult(
          festivalName,
          rule,
          _addDays(date, 1),
          karmakalaType,
          requiredNakshatra,
          'nakshatra_start_civil_day',
        );
      }
      return null;
    }

    if (observeEntryCivilDate) {
      final todayEntryDate =
          nakshatraEntryCivilDate(today, requiredNakshatra, date, rule);
      if (nakshatraTodayMatch && todayEntryDate != null) {
        return buildNakshatraResult(
          festivalName,
          rule,
          todayEntryDate,
          karmakalaType,
          requiredNakshatra,
          'nakshatra_entry_civil_date',
        );
      }
      final tomorrowEntryDate = nakshatraEntryCivilDate(
        tomorrow,
        requiredNakshatra,
        _addDays(date, 1),
        rule,
      );
      if (nakshatraTomorrowMatch && tomorrowEntryDate != null) {
        return buildNakshatraResult(
          festivalName,
          rule,
          tomorrowEntryDate,
          karmakalaType,
          requiredNakshatra,
          'nakshatra_entry_civil_date',
        );
      }
      return null;
    }

    if (observeKshayaEntryDay) {
      if (todayKshayaMatch) {
        return buildNakshatraResult(
          festivalName,
          rule,
          date,
          karmakalaType,
          requiredNakshatra,
          'kshaya_nakshatra_entry_day',
        );
      }
      if (tomorrowKshayaMatch) {
        return buildNakshatraResult(
          festivalName,
          rule,
          _addDays(date, 1),
          karmakalaType,
          requiredNakshatra,
          'kshaya_nakshatra_entry_day',
        );
      }
    }

    final requiredPakshas = requiredPakshasForNakshatraRule(rule);
    if (requiredPakshas.isNotEmpty) {
      final pakshaToday =
          _s(_g(_g(today, 'Tithi', <String, Object?>{}), 'paksha', ''));
      final pakshaTomorrow =
          _s(_g(_g(tomorrow, 'Tithi', <String, Object?>{}), 'paksha', ''));
      if (nakshatraTodayMatch && !requiredPakshas.contains(pakshaToday)) {
        nakshatraTodayMatch = false;
      }
      if (nakshatraTomorrowMatch && !requiredPakshas.contains(pakshaTomorrow)) {
        nakshatraTomorrowMatch = false;
      }
      if (!nakshatraTodayMatch && !nakshatraTomorrowMatch) {
        return null;
      }
    }

    var requiresPurnima = _b(_g(rule, 'requires_purnima', false));
    final purnimaRequiredMonths = [
      for (final m in _iter(
        _or(_g(rule, 'purnima_required_months_amanta'), <Object?>[]),
      ))
        if (pyStrip(_s(m)).isNotEmpty) normalizeMonthName(_s(m)),
    ];
    final todayCal = _or(_g(today, 'Hindu_Calendar'), <String, Object?>{});
    final amantaMonth = normalizeMonthName(
      _s(
        _or(
          _or(_g(todayCal, 'Month_Amanta_En'), _g(todayCal, 'Month_Amanta')),
          '',
        ),
      ),
    );
    if (purnimaRequiredMonths.isNotEmpty &&
        amantaMonth.isNotEmpty &&
        purnimaRequiredMonths.contains(amantaMonth)) {
      requiresPurnima = true;
    }

    if (requiresPurnima) {
      final tithiToday = _g(today, 'Tithi', <String, Object?>{});
      final tithiTomorrow = _g(tomorrow, 'Tithi', <String, Object?>{});
      final pakshaToday = _s(_g(tithiToday, 'paksha', ''));
      final tithiIndexToday = _i(_g(tithiToday, 'index', 0));
      final pakshaTomorrow = _s(_g(tithiTomorrow, 'paksha', ''));
      final tithiIndexTomorrow = _i(_g(tithiTomorrow, 'index', 0));
      final allowPurnimaEve =
          _b(_g(rule, 'allow_shukla_chaturdashi_purnima_eve', false));

      final isPurnimaToday = (pakshaToday == 'Shukla' &&
              tithiIndexToday == 15) ||
          (allowPurnimaEve && pakshaToday == 'Shukla' && tithiIndexToday == 14);
      final isPurnimaTomorrow =
          (pakshaTomorrow == 'Shukla' && tithiIndexTomorrow == 15) ||
              (allowPurnimaEve &&
                  pakshaTomorrow == 'Shukla' &&
                  tithiIndexTomorrow == 14);

      if (nakshatraTodayMatch && isPurnimaToday) {
        return buildNakshatraResult(
          festivalName,
          rule,
          date,
          karmakalaType,
          requiredNakshatra,
          'nakshatra_and_purnima_match',
          todayNakshatraWindow,
        );
      }
      if (nakshatraTomorrowMatch && isPurnimaTomorrow) {
        return buildNakshatraResult(
          festivalName,
          rule,
          _addDays(date, 1),
          karmakalaType,
          requiredNakshatra,
          'nakshatra_and_purnima_match',
          tomorrowNakshatraWindow,
        );
      }
      return null;
    }

    // Vriddhi (two sunrises): prefer last day when rule asks for it.
    final vriddhiPreference = _s(_or(_g(rule, 'vriddhi_preference'), ''));
    if (nakshatraTodayMatch &&
        nakshatraTomorrowMatch &&
        vriddhiPreference == 'last') {
      nakshatraTodayMatch = false;
    }

    if (nakshatraTodayMatch) {
      return buildNakshatraResult(
        festivalName,
        rule,
        date,
        karmakalaType,
        requiredNakshatra,
        todayNakshatraWindow > 0.0
            ? 'nakshatra_overlaps_karmakala_window'
            : 'nakshatra_match',
        todayNakshatraWindow,
      );
    }
    return buildNakshatraResult(
      festivalName,
      rule,
      _addDays(date, 1),
      karmakalaType,
      requiredNakshatra,
      tomorrowNakshatraWindow > 0.0
          ? 'nakshatra_overlaps_karmakala_window'
          : 'nakshatra_match',
      tomorrowNakshatraWindow,
    );
  }

  Map<String, Object?> buildNakshatraResult(
    String festivalName,
    Map<String, Object?> rule,
    PyDateTime observanceDate,
    String karmakalaType,
    String nakshatraName,
    String reason, [
    double nakshatraWindowOverlapSeconds = 0.0,
  ]) =>
      {
        'festival_name': festivalName,
        'required_nakshatra': nakshatraName,
        'karmakala_type': karmakalaType,
        'standard_date': _iso(observanceDate),
        'observance_date': _iso(observanceDate),
        'observance_note': null,
        'decision': {
          'nakshatra_based': true,
          'nakshatra_name': nakshatraName,
          'winning_reason': reason,
          'winning_nakshatra_window_overlap_seconds':
              nakshatraWindowOverlapSeconds,
        },
      };

  PyDateTime? nakshatraEntryCivilDate(
    Map<String, Object?> details,
    String requiredNakshatra,
    PyDateTime festivalDay,
    Map<String, Object?> rule,
  ) {
    final ctx = _or(_g(details, 'Resolution_Context', <String, Object?>{}),
        <String, Object?>{});
    if (!_in('sunrise_jd', ctx) || !_in('sunset_jd', ctx)) {
      return null;
    }
    final start = nakshatraStartInFestivalDayJd(details, requiredNakshatra);
    if (start == null) {
      return null;
    }
    final sunrise = _f(_k(ctx, 'sunrise_jd'));
    final sunset = _f(_k(ctx, 'sunset_jd'));
    final minBeforeSunsetMuhurtas = pyMax(
      0,
      _f(_g(rule, 'nakshatra_entry_min_before_sunset_muhurtas', 0.0)),
    );
    final dayMuhurtaJd = (sunset - sunrise) / 15.0;
    final sameDayCutoff = sunset - (dayMuhurtaJd * minBeforeSunsetMuhurtas);
    return start < sameDayCutoff - 1e-9
        ? festivalDay
        : _addDays(festivalDay, 1);
  }

  /// The interval's start or end JD, read from `start_jd` when present, else
  /// from `start["jd"]`.
  double? _windowEdge(Map<String, Object?> interval, String edge) => extractJd(
        interval.containsKey('${edge}_jd')
            ? _g(interval, '${edge}_jd')
            : _g(_or(_g(interval, edge), <String, Object?>{}), 'jd'),
      );

  bool nakshatraIsKshayaInFestivalDay(
    Map<String, Object?> details,
    String requiredNakshatra,
  ) {
    final ctx = _or(_g(details, 'Resolution_Context', <String, Object?>{}),
        <String, Object?>{});
    if (!_in('sunrise_jd', ctx) || !_in('next_sunrise_jd', ctx)) {
      return false;
    }
    final sunrise = _f(_k(ctx, 'sunrise_jd'));
    final nextSunrise = _f(_k(ctx, 'next_sunrise_jd'));
    final requiredNumber = resolveNakshatraNumber(requiredNakshatra);
    for (final raw in _iter(
      _or(_g(details, 'Nakshatra_Windows', <Object?>[]), <Object?>[]),
    )) {
      final interval = _asMap(raw);
      if (interval == null) {
        continue;
      }
      final name = _s(
        _or(_or(_g(interval, 'name'), _g(interval, 'nakshatra')), ''),
      );
      final intervalNumber = resolveNakshatraNumber(name);
      if (!nakshatraLabelMatches(
        name,
        intervalNumber,
        requiredNakshatra,
        requiredNumber,
      )) {
        continue;
      }
      final start = _windowEdge(interval, 'start');
      final end = _windowEdge(interval, 'end');
      if (start != null &&
          end != null &&
          start >= sunrise - 1e-9 &&
          end < nextSunrise - 1e-9) {
        return true;
      }
    }
    return false;
  }

  double? nakshatraStartInFestivalDayJd(
    Map<String, Object?> details,
    String requiredNakshatra,
  ) {
    final ctx = _or(_g(details, 'Resolution_Context', <String, Object?>{}),
        <String, Object?>{});
    if (!_in('sunrise_jd', ctx) || !_in('next_sunrise_jd', ctx)) {
      return null;
    }
    final sunrise = _f(_k(ctx, 'sunrise_jd'));
    final nextSunrise = _f(_k(ctx, 'next_sunrise_jd'));
    final requiredNumber = resolveNakshatraNumber(requiredNakshatra);
    for (final raw in _iter(
      _or(_g(details, 'Nakshatra_Windows', <Object?>[]), <Object?>[]),
    )) {
      final interval = _asMap(raw);
      if (interval == null) {
        continue;
      }
      final name = _s(
        _or(_or(_g(interval, 'name'), _g(interval, 'nakshatra')), ''),
      );
      final intervalNumber = resolveNakshatraNumber(name);
      if (!nakshatraLabelMatches(
        name,
        intervalNumber,
        requiredNakshatra,
        requiredNumber,
      )) {
        continue;
      }
      final start = _windowEdge(interval, 'start');
      if (start != null &&
          start >= sunrise - 1e-9 &&
          start < nextSunrise - 1e-9) {
        return start;
      }
    }
    return null;
  }

  bool nakshatraLabelMatches(
    String name,
    int? actualNumber,
    String requiredNakshatra,
    int? requiredNumber,
  ) {
    if (name.isEmpty) {
      return false;
    }
    if (requiredNumber != null && actualNumber != null) {
      return requiredNumber == actualNumber;
    }
    return _lower(name) == _lower(requiredNakshatra);
  }

  double nakshatraWindowOverlapSeconds(
    Map<String, Object?> details,
    String requiredNakshatra,
    String karmakalaType,
  ) {
    final ctx = _g(details, 'Resolution_Context', <String, Object?>{});
    if (!_b(ctx)) {
      return 0;
    }
    final window = karmakalaWindowJd(karmakalaType, _m(ctx));
    var maxOverlap = 0.0;
    for (final raw in _iter(
      _or(_g(details, 'Nakshatra_Windows', <Object?>[]), <Object?>[]),
    )) {
      final interval = _asMap(raw);
      if (interval == null) {
        continue;
      }
      final name = _s(
        _or(_or(_g(interval, 'name'), _g(interval, 'nakshatra')), ''),
      );
      if (name.isEmpty || _lower(name) != _lower(requiredNakshatra)) {
        continue;
      }
      final start = extractJd(
        interval.containsKey('start_jd')
            ? _g(interval, 'start_jd')
            : _or(_g(interval, 'start'), <String, Object?>{}),
      );
      final end = extractJd(
        interval.containsKey('end_jd')
            ? _g(interval, 'end_jd')
            : _or(_g(interval, 'end'), <String, Object?>{}),
      );
      if (start == null || end == null || end <= start) {
        continue;
      }
      maxOverlap = pyMax(
        maxOverlap,
        intervalOverlapSeconds({'start_jd': start, 'end_jd': end}, window),
      );
    }
    return maxOverlap;
  }

  Map<String, Object?>? deriveTargetInterval(
    int targetAbs,
    int todayAbs,
    int tomorrowAbs,
    Map<String, Object?> ctxToday,
    Map<String, Object?> ctxTomorrow,
  ) {
    if (todayAbs == targetAbs) {
      return {
        'start_jd': _f(_g(ctxToday, 'tithi_start_jd', 0.0)),
        'end_jd': _f(_g(ctxToday, 'tithi_end_jd', 0.0)),
      };
    }
    if (tomorrowAbs == targetAbs) {
      return {
        'start_jd': _f(_g(ctxTomorrow, 'tithi_start_jd', 0.0)),
        'end_jd': _f(_g(ctxTomorrow, 'tithi_end_jd', 0.0)),
      };
    }

    // When both sunrises carry the same tithi the next tithi starts after
    // tomorrow's sunrise and belongs to the following day pair.
    if (todayAbs == tomorrowAbs) {
      return null;
    }

    // Transition e.g., 30 -> 1
    final todayPlusOne = pyIntMod(todayAbs, 30) + 1;
    if (todayPlusOne == targetAbs) {
      final targetStart = _f(_g(ctxToday, 'tithi_end_jd', 0.0));
      final targetEnd = firstBoundaryAfter(targetStart, [
        _g(ctxTomorrow, 'prev_tithi_end_jd'),
        _g(ctxTomorrow, 'tithi_start_jd'),
        _g(ctxTomorrow, 'tithi_end_jd'),
      ]);
      if (targetEnd == null) {
        return null;
      }
      return {'start_jd': targetStart, 'end_jd': targetEnd};
    }
    return null;
  }

  double? firstBoundaryAfter(double startJd, List<Object?> boundaries) {
    final valid = <double>[];
    for (final boundary in boundaries) {
      if (boundary == null) {
        continue;
      }
      double boundaryJd;
      try {
        boundaryJd = _f(boundary);
      } on PyTypeError {
        continue;
      } on PyValueError {
        continue;
      }
      if (boundaryJd > startJd) {
        valid.add(boundaryJd);
      }
    }
    if (valid.isEmpty) {
      return null;
    }
    return valid.reduce(pyMin);
  }

  List<String> requiredPakshasForNakshatraRule(Map<String, Object?> rule) {
    final pakshas = <String>[];
    for (final key in const ['paksha', 'paksha_amanta', 'paksha_purnimanta']) {
      if (!rule.containsKey(key)) {
        continue;
      }
      final raw = rule[key];
      final values = raw is List ? raw : [raw];
      for (final value in values) {
        final valueS = _s(_or(value, ''));
        if (valueS.isNotEmpty && valueS != 'Both') {
          pakshas.add(valueS);
        }
      }
    }
    for (final value in _iter(_or(_g(rule, 'allowed_pakshas'), <Object?>[]))) {
      final valueS = _s(_or(value, ''));
      if (valueS.isNotEmpty && valueS != 'Both') {
        pakshas.add(valueS);
      }
    }
    final seen = <String>{};
    final out = <String>[];
    for (final p in pakshas) {
      if (seen.add(p)) {
        out.add(p);
      }
    }
    return out;
  }

  List<Map<String, Object?>> deriveTargetIntervals(
    List<int> requiredTithis,
    String paksha,
    int todayAbs,
    int tomorrowAbs,
    Map<String, Object?> ctxToday,
    Map<String, Object?> ctxTomorrow,
  ) {
    final intervals = <Map<String, Object?>>[];
    for (final tithi in requiredTithis) {
      final targetAbs = paksha == 'Krishna' ? (15 + tithi) : tithi;
      final interval = deriveTargetInterval(
        targetAbs,
        todayAbs,
        tomorrowAbs,
        ctxToday,
        ctxTomorrow,
      );
      if (interval == null) {
        continue;
      }
      intervals.add({'tithi': tithi, 'interval': interval});
    }
    return intervals;
  }

  void assertValidFestivalRule(String name, Map<String, Object?> rule) {
    final kala =
        normalizeKarmakalaType(_s(_g(rule, 'karmakala_type', 'sunrise')));
    if (!supportedKarmakalaTypes.contains(kala)) {
      throw PyValueError("Unknown karmakala_type '$kala' for $name");
    }

    if (rule.containsKey('vriddhi_preference') &&
        !_in(rule['vriddhi_preference'], const ['first', 'last'])) {
      throw PyValueError('Invalid vriddhi_preference for $name');
    }

    const allowedKshaya = [
      'first',
      'last',
      'merged_host_day',
      'merged_day',
      'host_day',
      'merged',
    ];
    if (rule.containsKey('kshaya_preference') &&
        !_in(rule['kshaya_preference'], allowedKshaya)) {
      throw PyValueError('Invalid kshaya_preference for $name');
    }
  }

  bool isExecutableResolverProfile(Map<String, Object?> rule) {
    final resolverCompatibility =
        _s(_g(rule, 'resolver_compatibility', 'full'));
    if (resolverCompatibility == '' || resolverCompatibility == 'full') {
      return true;
    }
    return _b(_g(rule, 'allow_partial_resolver_execution', false));
  }

  String normalizeKarmakalaType(String typeStr) {
    if (typeStr == 'nishita' || typeStr == 'midnight') {
      return 'nishitha';
    }
    if (typeStr == 'sayahna') {
      return 'sayankala';
    }
    if (typeStr == 'pratah') {
      return 'pratah_kal';
    }
    return typeStr;
  }

  int compareResolvedFestivalOutcome(
    Map<String, Object?> left,
    Map<String, Object?> right, [
    bool preferHigherTithi = false,
  ]) {
    if (!_eq(_k(left, 'score'), _k(right, 'score'))) {
      return _n(left['score']) > _n(right['score']) ? -1 : 1;
    }
    if (!_eq(_k(left, 'required_tithi'), _k(right, 'required_tithi'))) {
      if (preferHigherTithi) {
        return _n(left['required_tithi']) > _n(right['required_tithi'])
            ? -1
            : 1;
      }
      return _n(left['required_tithi']) < _n(right['required_tithi']) ? -1 : 1;
    }
    return _n(_k(_k(left, 'winner'), 'day_offset')) <
            _n(_k(_k(right, 'winner'), 'day_offset'))
        ? -1
        : 1;
  }

  Object? resolveRulePaksha(
    Map<String, Object?> rule,
    Object? calendar, [
    Object? fallbackPaksha = 'Shukla',
  ]) {
    const calVal = config.panchangaCalendarType;

    final calendarType = _lower(_s(_g(calendar, 'Calendar_Type', calVal)));
    if (calendarType == 'purnimanta' && rule.containsKey('paksha_purnimanta')) {
      return rule['paksha_purnimanta'];
    }

    if (calendarType != 'purnimanta' && rule.containsKey('paksha_amanta')) {
      return rule['paksha_amanta'];
    }

    return _g(rule, 'paksha', fallbackPaksha);
  }

  Map<String, Object?>? resolveChandraDarshanaFestival(
    String festivalName,
    Map<String, Object?> rule,
    PyDateTime date,
    Map<String, Object?> today,
    Map<String, Object?> tomorrow, [
    Map<String, Object?> Function(PyDateTime)? fetchHistoricalSnapshot,
  ]) {
    if (transitEngine == null || fetchHistoricalSnapshot == null) {
      return null;
    }

    final season =
        chandraDarshanaSeasonForDate(date, today, fetchHistoricalSnapshot);
    if (season == null) {
      return null;
    }

    final selected = selectOperationalChandraDarshanaCandidate(
      season,
      date,
      fetchHistoricalSnapshot,
    );
    if (selected == null || _s(_k(selected, 'date')) != _iso(date)) {
      return null;
    }

    return buildChandraDarshanaResult(festivalName, rule, selected);
  }

  Map<String, Object?>? chandraDarshanaSeasonForDate(
    PyDateTime date,
    Map<String, Object?> today,
    Map<String, Object?> Function(PyDateTime) fetchHistoricalSnapshot,
  ) {
    final todayCtx = _or(_g(today, 'Resolution_Context', <String, Object?>{}),
        <String, Object?>{});
    final todaySunset = _f(_g(todayCtx, 'sunset_jd', 0.0));
    if (todaySunset <= 0.0) {
      return null;
    }

    final seasons = <String, Map<String, Object?>>{};
    for (var i = chandraDarshanaMaxPostAmavasyaEvenings; i > -1; i--) {
      final d = _addDays(date, -i);
      final details = d == date ? today : fetchHistoricalSnapshot(d);
      final day = chandraDarshanaDayBundle(d, details);
      if (day == null) {
        continue;
      }

      final absTithi = _i(day['tithi_index_abs']);
      if (absTithi == 30) {
        final endJd = _f(day['tithi_end_jd']);
        if (endJd > 0.0 && endJd <= todaySunset + 1e-9) {
          seasons[pyFormatF(endJd, 5)] = {
            'amavasya_end_jd': endJd,
            'anchor_date': _iso(d),
          };
        }
      }

      if (absTithi == 1) {
        final startJd = _f(day['tithi_start_jd']);
        final sunriseJd = _f(day['sunrise_jd']);
        if (startJd > 0.0 && startJd <= todaySunset + 1e-9) {
          final anchor =
              sunriseJd > 0.0 && startJd < sunriseJd ? _addDays(d, -1) : d;
          seasons[pyFormatF(startJd, 5)] = {
            'amavasya_end_jd': startJd,
            'anchor_date': _iso(anchor),
          };
        }
      }
    }

    if (seasons.isEmpty) {
      return null;
    }
    final keys = seasons.keys.toList()..sort(pyStrCompare);
    return seasons[keys.last];
  }

  /// `datetime.date.fromisoformat` for the `YYYY-MM-DD` text `isoformat()`
  /// writes; other shapes Python accepts are not ported.
  static PyDateTime _dateFromIso(String s) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(s);
    if (m == null) {
      throw UnsupportedError('date.fromisoformat input not ported: $s');
    }
    return PyDateTime(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
  }

  Map<String, Object?>? selectOperationalChandraDarshanaCandidate(
    Map<String, Object?> season,
    PyDateTime currentDate,
    Map<String, Object?> Function(PyDateTime) fetchHistoricalSnapshot,
  ) {
    final anchor = _dateFromIso(_s(_k(season, 'anchor_date')));
    for (var i = 0; i < chandraDarshanaMaxPostAmavasyaEvenings; i++) {
      final date = _addDays(anchor, i);
      if (date.compareTo(currentDate) > 0) {
        return null;
      }

      final details = fetchHistoricalSnapshot(date);
      final day = chandraDarshanaDayBundle(date, details);
      if (day == null) {
        continue;
      }

      final prevDate = _addDays(date, -1);
      final nextDate = _addDays(date, 1);
      final nextNextDate = _addDays(date, 2);
      final prevDay =
          chandraDarshanaDayBundle(prevDate, fetchHistoricalSnapshot(prevDate));
      final nextDay =
          chandraDarshanaDayBundle(nextDate, fetchHistoricalSnapshot(nextDate));
      final nextNextDay = chandraDarshanaDayBundle(
        nextNextDate,
        fetchHistoricalSnapshot(nextNextDate),
      );
      if (prevDay == null || nextDay == null || nextNextDay == null) {
        continue;
      }

      final candidate = evaluateChandraDarshanaEvening(
        date,
        day,
        prevDay,
        nextDay,
        nextNextDay,
        _f(_k(season, 'amavasya_end_jd')),
        details,
      );
      if (_b(_g(candidate, 'operational_candidate', false))) {
        return candidate;
      }
    }
    return null;
  }

  Map<String, Object?>? chandraDarshanaDayBundle(
    PyDateTime date,
    Map<String, Object?> details,
  ) {
    final ctx = _or(_g(details, 'Resolution_Context', <String, Object?>{}),
        <String, Object?>{});
    if (!_b(ctx)) {
      return null;
    }
    final observer =
        _or(_g(details, 'Observer', <String, Object?>{}), <String, Object?>{});
    return {
      'date': _iso(date),
      'details': details,
      'tithi_index_abs': _i(_g(ctx, 'tithi_index_abs', 0)),
      'tithi_start_jd': _f(_g(ctx, 'tithi_start_jd', 0.0)),
      'tithi_end_jd': _f(_g(ctx, 'tithi_end_jd', 0.0)),
      'sunrise_jd': _f(_g(ctx, 'sunrise_jd', 0.0)),
      'sunset_jd': _f(_g(ctx, 'sunset_jd', 0.0)),
      'next_sunrise_jd': _f(_g(ctx, 'next_sunrise_jd', 0.0)),
      'moonrise_jd': extractJd(
        _g(details, 'Moonrise_JD', _g(details, 'Moonrise')),
      ),
      'moonset_jd': extractJd(
        _g(details, 'Moonset_JD', _g(details, 'Moonset')),
      ),
      'snapshot_elong_deg': normalizeDegrees(
        _f(_g(ctx, 'moon_sun_elongation_at_sunset_degrees', 0.0)),
      ),
      'illumination_percent':
          _f(_g(ctx, 'moon_illumination_at_sunset_percent', 0.0)),
      'observer_latitude': _f(
        _g(ctx, 'observer_latitude', _g(observer, 'latitude', 0.0)),
      ),
      'observer_longitude': _f(
        _g(ctx, 'observer_longitude', _g(observer, 'longitude', 0.0)),
      ),
      'observer_elevation_m': _f(
        _g(
          ctx,
          'observer_elevation_m',
          _g(observer, 'elevation_m', _g(observer, 'elevation', 0.0)),
        ),
      ),
    };
  }

  Map<String, Object?> evaluateChandraDarshanaEvening(
    PyDateTime date,
    Map<String, Object?> day,
    Map<String, Object?> prevDay,
    Map<String, Object?> nextDay,
    Map<String, Object?> nextNextDay,
    double amavasyaEndJd,
    Map<String, Object?> details,
  ) {
    final sunrise = _f(_k(day, 'sunrise_jd'));
    final sunset = _f(_k(day, 'sunset_jd'));
    final nextSunrise = _f(_k(day, 'next_sunrise_jd'));
    final moonset = _k(day, 'moonset_jd');

    if (sunrise <= 0.0 || sunset <= sunrise || nextSunrise <= sunset) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_MALFORMED_CANDIDATE',
        'Required sunrise/sunset context is malformed.',
        null,
      );
    }

    if (sunset <= amavasyaEndJd) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_BEFORE_CONJUNCTION',
        'Sunset occurred before Amavasya end.',
        null,
      );
    }

    if (moonset == null || !_f(moonset).isFinite) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_MOONSET_UNAVAILABLE',
        'Moonset JD unavailable.',
        null,
      );
    }

    final moonsetF = _f(moonset);
    final lagDays = moonsetF - sunset;
    if (lagDays <= 0.0) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_NO_POSITIVE_LAG',
        'Moon sets before or simultaneously with sunset.',
        null,
      );
    }

    final yallop = chandraDarshanaYallopMetrics(
      details,
      sunset,
      moonsetF,
      _f(_k(day, 'observer_latitude')),
      _f(_k(day, 'observer_longitude')),
      _f(_k(day, 'observer_elevation_m')),
    );
    if (!_b(_g(yallop, 'ok', false))) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_MODERN_YALLOP_COMPUTE_FAILED',
        _s(_g(yallop, 'status', 'Yallop calculation failed')),
        yallop,
      );
    }

    final rawQ = _g(yallop, 'q');
    if (rawQ == null || !_f(rawQ).isFinite) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_MODERN_YALLOP_NO_Q',
        'Modern Yallop calculation did not return a finite q value.',
        yallop,
      );
    }

    final q = _f(rawQ);
    final belowDanjon = _b(_g(yallop, 'danjon_guard_condition_met', false));
    const applyDanjon = chandraDarshanaApplyDanjonGuard;
    final rejectDanjon = applyDanjon && belowDanjon;
    final passesModernYallop = chandraDarshanaYallopPasses(
          q,
          chandraDarshanaYallopMinCategory,
          rejectDanjon,
        ) &&
        identical(_g(yallop, 'is_waxing'), true);

    final sunsetWaxing = chandraDarshanaDirectedWaxingAtSunset(sunset);
    if (!_b(_g(sunsetWaxing, 'ok', false))) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_SS10_1_ECLIPTIC_COMPUTE_FAILED',
        'Unable to compute directed Moon-minus-Sun ecliptic separation at '
            'local sunset.',
        yallop,
      );
    }

    final waxingSepDeg = _f(_k(sunsetWaxing, 'directed_sep_deg'));
    final ss10Passed = _b(_g(sunsetWaxing, 'is_waxing')) &&
        (waxingSepDeg >= chandraDarshanaSs101EclipticMinDeg);

    final classicalGates = evaluateChandraDarshanaClassicalHybridGates(
      date,
      day,
      prevDay,
      nextDay,
      nextNextDay,
    );
    final ds3AparahnaPassed = _b(
      _k(classicalGates['dharma_sindhu'], 'ds_3_muhurta_aparahna_passed'),
    );
    final ds6PradoshaPassed = _b(
      _k(classicalGates['dharma_sindhu'], 'ds_6_muhurta_pradosha_passed'),
    );
    final isKsayaPratipada =
        _b(_k(classicalGates['nirnayamrita'], 'is_ksaya_pratipada'));
    final tithiAtSunrise = _i(_k(day, 'tithi_index_abs'));

    final metrics = <String, Object?>{
      'date': _s(_k(day, 'date')),
      'tithi_index_abs': tithiAtSunrise,
      'modern_yallop': yallop,
      'ss10_1': {
        'waxing_ecliptic_separation_deg': waxingSepDeg,
        'threshold_deg': chandraDarshanaSs101EclipticMinDeg,
        'passed': ss10Passed,
        'is_waxing_at_sunset': _b(_g(sunsetWaxing, 'is_waxing')),
        'sun_ecliptic_longitude_deg': _f(_g(sunsetWaxing, 'sun_lon_deg', 0.0)),
        'moon_ecliptic_longitude_deg':
            _f(_g(sunsetWaxing, 'moon_lon_deg', 0.0)),
        'calculation_time_jd': sunset,
        'calculation_basis':
            'directed_moon_minus_sun_ecliptic_longitude_at_local_sunset',
      },
      'dharma_sindhu': classicalGates['dharma_sindhu'],
      'nirnayamrita': classicalGates['nirnayamrita'],
      ...yallop,
    };

    final qText = pyFormatF(q, 4);
    final qCategory = _s(_g(yallop, 'q_category', '?'));
    if (!passesModernYallop) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        rejectDanjon
            ? 'REJECTED_DANJON_GUARD'
            : 'REJECTED_MODERN_YALLOP_Q_BELOW_THRESHOLD',
        'Modern Yallop q=$qText (cat $qCategory) failed threshold or Danjon '
        'guard.',
        metrics,
      );
    }

    final sepText = pyFormatF(waxingSepDeg, 2);
    if (!ss10Passed) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_SS10_1_BELOW_12_DEG',
        'SS 10.1 failed: Waxing ecliptic separation $sepText deg < 12.0 deg '
            'floor.',
        metrics,
      );
    }

    if (isKsayaPratipada) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'DEFERRED_NIRNAYAMRITA_KSAYA_PRATIPADA',
        'Nirnayamrita mandate: Kshaya Pratipada detected on Day 1; '
            'observation deferred to Day 2.',
        metrics,
      );
    }

    if (tithiAtSunrise != 1 && tithiAtSunrise != 2) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_OUTSIDE_PRATIPADA_DVITIYA_FIELD',
        'Candidate sunrise tithi $tithiAtSunrise is outside the '
            'permitted Shukla Pratipada/Dvitiya observance field.',
        metrics,
      );
    }

    final pratipadaEarlyExceptionPassed =
        ds3AparahnaPassed || ds6PradoshaPassed;
    if (tithiAtSunrise == 1 && !pratipadaEarlyExceptionPassed) {
      return chandraDarshanaRejectedCandidate(
        date,
        day,
        'DEFERRED_PRATIPADA_EARLY_EXCEPTION_NOT_MET',
        'Pratipada early Chandra Darshana exception not met; continue to the '
            'Dvitiya civil-day default path.',
        metrics,
      );
    }

    final String statusCode;
    if (tithiAtSunrise == 1) {
      statusCode = 'SUCCESS_PRATIPADA_EARLY_EXCEPTION';
    } else {
      statusCode = pratipadaEarlyExceptionPassed
          ? 'SUCCESS_DVITIYA_DEFAULT_WITH_DHARMA_SINDHU_CORROBORATION'
          : 'SUCCESS_DVITIYA_DEFAULT_MODERN_SS10_ONLY';
    }

    return chandraDarshanaAcceptedCandidate(
      date,
      day,
      statusCode,
      'Hybrid Engine Success: Modern Yallop q=$qText '
      '(cat $qCategory) + SS 10.1 '
      '($sepText deg >= 12 deg). Tithi at sunrise=$tithiAtSunrise. '
      'Pratipada early-exception/Dvitiya corroboration: '
      'Aparahna=${ds3AparahnaPassed ? 'YES' : 'NO'}, '
      'Pradosha=${ds6PradoshaPassed ? 'YES' : 'NO'}.',
      metrics,
    );
  }

  Map<String, Object?> chandraDarshanaYallopMetrics(
    Map<String, Object?> details,
    double sunsetJd,
    double moonsetJd,
    double lat,
    double lon,
    double elevationM,
  ) {
    final ctx = _or(_g(details, 'Resolution_Context', <String, Object?>{}),
        <String, Object?>{});
    final cached = _g(ctx, 'chandra_yallop');
    if (cached is Map) {
      return cached.cast<String, Object?>();
    }
    return cy.chandraYallopEvaluateEvening(
      sunsetJd,
      moonsetJd,
      lat,
      lon,
      elevationM,
    );
  }

  bool chandraDarshanaYallopPasses(
    double q,
    String minCategory,
    bool danjonRejected,
  ) =>
      cy.chandraYallopPasses(q, minCategory, danjonRejected);

  Map<String, Object?> chandraDarshanaDirectedWaxingAtSunset(double sunsetJd) =>
      cy.chandraYallopDirectedWaxing(sunsetJd);

  Map<String, double> chandraDarshanaDvitiyaInterval(
    Map<String, Object?> day,
    Map<String, Object?> nextDay,
    Map<String, Object?> nextNextDay,
  ) {
    final absTithi = _i(_k(day, 'tithi_index_abs'));

    if (absTithi == 2) {
      return {
        'start_jd': _f(_k(day, 'tithi_start_jd')),
        'end_jd': _f(_k(day, 'tithi_end_jd')),
      };
    }

    if (absTithi == 1) {
      final dvitiyaStartJd = _f(_k(day, 'tithi_end_jd'));
      final nextAbs = _i(_k(nextDay, 'tithi_index_abs'));
      if (nextAbs == 2) {
        return {
          'start_jd': dvitiyaStartJd,
          'end_jd': _f(_k(nextDay, 'tithi_end_jd')),
        };
      }
      if (nextAbs == 1 && _i(_k(nextNextDay, 'tithi_index_abs')) == 2) {
        return {
          'start_jd': _f(_k(nextDay, 'tithi_end_jd')),
          'end_jd': _f(_k(nextNextDay, 'tithi_end_jd')),
        };
      }
      return {'start_jd': 0.0, 'end_jd': 0.0};
    }

    if (absTithi == 30) {
      final nextAbs = _i(_k(nextDay, 'tithi_index_abs'));
      if (nextAbs == 2) {
        return {
          'start_jd': _f(_k(nextDay, 'tithi_start_jd')),
          'end_jd': _f(_k(nextDay, 'tithi_end_jd')),
        };
      }
      if (nextAbs == 1 && _i(_k(nextNextDay, 'tithi_index_abs')) == 2) {
        return {
          'start_jd': _f(_k(nextDay, 'tithi_end_jd')),
          'end_jd': _f(_k(nextNextDay, 'tithi_end_jd')),
        };
      }
    }

    return {'start_jd': 0.0, 'end_jd': 0.0};
  }

  Map<String, Map<String, Object?>> evaluateChandraDarshanaClassicalHybridGates(
    PyDateTime date,
    Map<String, Object?> day,
    Map<String, Object?> prevDay,
    Map<String, Object?> nextDay,
    Map<String, Object?> nextNextDay,
  ) {
    final sunrise = _f(_k(day, 'sunrise_jd'));
    final sunset = _f(_k(day, 'sunset_jd'));
    final nextSunrise = _f(_k(day, 'next_sunrise_jd'));

    final daylightDuration = sunset - sunrise;
    final dayMuhurta = daylightDuration > 0.0 ? daylightDuration / 15.0 : 0.0;
    final nightDuration = nextSunrise - sunset;
    final nightMuhurta = nightDuration > 0.0 ? nightDuration / 15.0 : 0.0;

    final aparahnaStart = sunrise + (9.0 * dayMuhurta);
    final aparahnaEnd = sunrise + (12.0 * dayMuhurta);

    final dvitiya = chandraDarshanaDvitiyaInterval(day, nextDay, nextNextDay);
    final dvitiyaStartJd = dvitiya['start_jd']!;
    final dvitiyaEndJd = dvitiya['end_jd']!;

    var aparahnaOverlapJd = 0.0;
    if (dvitiyaStartJd > 0.0 && dvitiyaEndJd > dvitiyaStartJd) {
      aparahnaOverlapJd = pyMax(
        0,
        pyMin(aparahnaEnd, dvitiyaEndJd) - pyMax(aparahnaStart, dvitiyaStartJd),
      );
    }

    final aparahnaMuhurtas =
        dayMuhurta > 0.0 ? aparahnaOverlapJd / dayMuhurta : 0.0;
    final ds3MuhurtaAparahnaPassed = aparahnaMuhurtas >=
        chandraDarshanaDharmaSindhuAparahnaMinMuhurtas - 1e-6;

    final pradoshaStart = sunset;
    final pradoshaEnd = sunset + (6.0 * nightMuhurta);
    var pradoshaOverlapJd = 0.0;
    if (dvitiyaStartJd > 0.0 && dvitiyaEndJd > dvitiyaStartJd) {
      pradoshaOverlapJd = pyMax(
        0,
        pyMin(pradoshaEnd, dvitiyaEndJd) - pyMax(pradoshaStart, dvitiyaStartJd),
      );
    }

    final pradoshaMuhurtas =
        nightMuhurta > 0.0 ? pradoshaOverlapJd / nightMuhurta : 0.0;
    final ds6MuhurtaPradoshaPassed = pradoshaMuhurtas >=
        chandraDarshanaDharmaSindhuPradoshaMinMuhurtas - 1e-6;

    final absTithi = _i(_k(day, 'tithi_index_abs'));
    final nextAbsTithi = _i(_k(nextDay, 'tithi_index_abs'));
    final isKsayaPratipada = absTithi == 30 &&
        nextAbsTithi == 2 &&
        _f(_k(day, 'tithi_end_jd')) > sunrise &&
        _f(_k(day, 'tithi_end_jd')) < nextSunrise;

    return {
      'dharma_sindhu': {
        'dvitiya_start_jd': dvitiyaStartJd,
        'dvitiya_end_jd': dvitiyaEndJd,
        'dvitiya_interval_available':
            dvitiyaStartJd > 0.0 && dvitiyaEndJd > dvitiyaStartJd,
        'aparahna_start_jd': aparahnaStart,
        'aparahna_end_jd': aparahnaEnd,
        'aparahna_dvitiya_muhurtas': aparahnaMuhurtas,
        'ds_3_muhurta_aparahna_passed': ds3MuhurtaAparahnaPassed,
        'pradosha_start_jd': pradoshaStart,
        'pradosha_end_jd': pradoshaEnd,
        'pradosha_dvitiya_muhurtas': pradoshaMuhurtas,
        'ds_6_muhurta_pradosha_passed': ds6MuhurtaPradoshaPassed,
      },
      'nirnayamrita': {
        'is_ksaya_pratipada': isKsayaPratipada,
        'day1_sunrise_tithi_abs': absTithi,
        'day2_sunrise_tithi_abs': nextAbsTithi,
        'day2_deferral_enforced': isKsayaPratipada,
      },
    };
  }

  Map<String, Object?> chandraDarshanaRejectedCandidate(
    PyDateTime date,
    Map<String, Object?> day,
    String statusCode,
    String reason,
    Map<String, Object?>? metrics,
  ) =>
      chandraDarshanaCandidate(date, day, false, statusCode, reason, metrics);

  Map<String, Object?> chandraDarshanaAcceptedCandidate(
    PyDateTime date,
    Map<String, Object?> day,
    String statusCode,
    String reason,
    Map<String, Object?> metrics,
  ) =>
      chandraDarshanaCandidate(date, day, true, statusCode, reason, metrics);

  Map<String, Object?> chandraDarshanaCandidate(
    PyDateTime date,
    Map<String, Object?> day,
    bool accepted,
    String statusCode,
    String reason,
    Map<String, Object?>? metrics,
  ) {
    final sunrise = _f(_k(day, 'sunrise_jd'));
    final sunset = _f(_k(day, 'sunset_jd'));
    final moonset =
        _isNum(_k(day, 'moonset_jd')) ? _f(day['moonset_jd']) : sunset;
    final metricsArray =
        (metrics == null || metrics.isEmpty) ? <String, Object?>{} : metrics;
    final dharmaSindhu = metricsArray['dharma_sindhu'] is Map
        ? _m(metricsArray['dharma_sindhu'])
        : <String, Object?>{};
    final dvitiyaStartJd = _f(_g(dharmaSindhu, 'dvitiya_start_jd', 0.0));
    final dvitiyaEndJd = _f(_g(dharmaSindhu, 'dvitiya_end_jd', 0.0));
    final hasExactDvitiyaInterval =
        dvitiyaStartJd > 0.0 && dvitiyaEndJd > dvitiyaStartJd;
    final targetTithi = accepted && hasExactDvitiyaInterval
        ? 2
        : _i(_k(day, 'tithi_index_abs'));
    final targetInterval = accepted && hasExactDvitiyaInterval
        ? <String, Object?>{'start_jd': dvitiyaStartJd, 'end_jd': dvitiyaEndJd}
        : <String, Object?>{
            'start_jd': _f(_k(day, 'tithi_start_jd')),
            'end_jd': _f(_k(day, 'tithi_end_jd')),
          };
    final visibilityWindow = <String, Object?>{
      'start_jd': sunset,
      'end_jd': pyMax(sunset, moonset),
    };
    final moonVisibilitySeconds = pyMax(
      0,
      (_f(visibilityWindow['end_jd']) - _f(visibilityWindow['start_jd'])) *
          86400.0,
    );
    final targetWindowOverlapSeconds =
        intervalOverlapSeconds(targetInterval, visibilityWindow);
    final daylightOverlapSeconds = intervalOverlapSeconds(
      targetInterval,
      {'start_jd': sunrise, 'end_jd': sunset},
    );
    final reasonKey = chandraDarshanaReasonForStatus(statusCode);

    return {
      'date': _iso(date),
      'day_offset': 0,
      'required_tithi': targetTithi,
      'target_interval': targetInterval,
      'visibility_window': visibilityWindow,
      'target_at_sunrise': isTargetAtPoint(sunrise, targetInterval),
      'target_at_karmakala': targetWindowOverlapSeconds > 0.0,
      'target_window_overlap_seconds': targetWindowOverlapSeconds,
      'target_daylight_overlap_seconds': daylightOverlapSeconds,
      'moon_visibility_seconds': moonVisibilitySeconds,
      'classification': statusCode,
      'operational_candidate': accepted,
      'reason': reasonKey,
      'visibility_assessment': {
        'model': 'chandra_darshana_hybrid_engine',
        'description': 'chandra_darshana_hybrid_engine_description',
        'operational_candidate': accepted,
        'actual_observation': 'UNKNOWN',
        'classification': statusCode,
        'summary_classification': statusCode,
        'status_code': statusCode,
        'reason': reasonKey,
        'reason_detail': reason,
        'selection_mode': accepted ? 'HYBRID_MODERN_PLUS_CLASSICAL' : null,
        'strict_source_only_result': 'MONTHLY_DATE_TEXTUALLY_UNDETERMINED',
        'date_selection_basis': 'hybrid_scripture_modern_first_crescent',
        'date_selection_is_explicit_monthly_scriptural_rule': false,
        'gates_included': {
          'modern_layer': 'chandra_darshana_gate_modern_yallop_tn69',
          'danjon_guard': chandraDarshanaApplyDanjonGuard,
          'ss10_1': 'chandra_darshana_gate_ss10_1',
          'dharma_sindhu_aparahna':
              'chandra_darshana_gate_dharma_sindhu_aparahna',
          'dharma_sindhu_pradosha':
              'chandra_darshana_gate_dharma_sindhu_pradosha',
          'nirnayamrita': 'chandra_darshana_gate_nirnayamrita_kshaya',
        },
        'metrics': metricsArray,
        'modern_yallop': metricsArray['modern_yallop'] is Map
            ? metricsArray['modern_yallop']
            : metricsArray,
        'ss10_1': metricsArray['ss10_1'],
        'dharma_sindhu': metricsArray['dharma_sindhu'],
        'nirnayamrita': metricsArray['nirnayamrita'],
        'moonset_lag_seconds': moonVisibilitySeconds,
        'moonset_lag_minutes': moonVisibilitySeconds / 60.0,
        'illumination_percent': _f(_k(day, 'illumination_percent')),
        'observer': {
          'latitude': _f(_k(day, 'observer_latitude')),
          'longitude': _f(_k(day, 'observer_longitude')),
          'elevation_m': _f(_k(day, 'observer_elevation_m')),
        },
      },
    };
  }

  Map<String, Object?> buildChandraDarshanaResult(
    String festivalName,
    Map<String, Object?> rule,
    Map<String, Object?> winner,
  ) {
    final targetInterval =
        Map<String, Object?>.of(_m(_k(winner, 'target_interval')));
    final visibilityWindow =
        Map<String, Object?>.of(_m(_k(winner, 'visibility_window')));
    final overlapSeconds = _f(_k(winner, 'target_window_overlap_seconds'));
    final daylightOverlapSeconds =
        _f(_g(winner, 'target_daylight_overlap_seconds', 0.0));
    final moonVisibilitySeconds = _f(_k(winner, 'moon_visibility_seconds'));

    return {
      'festival_name': festivalName,
      'required_tithi': _i(_k(winner, 'required_tithi')),
      'paksha': 'Shukla',
      'karmakala_type':
          _s(_g(rule, 'karmakala_type', 'chandra_darshana_visibility')),
      'tithi_at_karmakala_today': overlapSeconds > 0.0,
      'tithi_at_karmakala_tomorrow': false,
      'tithi_coverage_seconds_today': overlapSeconds,
      'tithi_coverage_seconds_tomorrow': 0.0,
      'tithi_at_sunrise_today': _b(_k(winner, 'target_at_sunrise')),
      'tithi_at_sunrise_tomorrow': false,
      'is_tithi_vriddhi': false,
      'is_tithi_kshaya': false,
      'target_tithi_start_jd': _f(_k(targetInterval, 'start_jd')),
      'target_tithi_end_jd': _f(_k(targetInterval, 'end_jd')),
      'standard_date': _s(_k(winner, 'date')),
      'observance_date': _s(_k(winner, 'date')),
      'observance_note': null,
      'decision': {
        'strict_karmakala': true,
        'require_karmakala_match': true,
        'vriddhi_preference': null,
        'kshaya_preference': null,
        'preferred_nakshatra': null,
        'winning_reason': _s(_k(winner, 'reason')),
        'winning_score':
            1500 + math.min(240, pyInt(pyFloorDiv(moonVisibilitySeconds, 60))),
        'winning_window_overlap_seconds': overlapSeconds,
        'winning_window_coverage_ratio': moonVisibilitySeconds > 0.0
            ? pyMin(1, overlapSeconds / moonVisibilitySeconds)
            : 0.0,
        'target_tithi_daylight_overlap_seconds': daylightOverlapSeconds,
        'moon_visibility_start_jd': _f(_k(visibilityWindow, 'start_jd')),
        'moon_visibility_end_jd': _f(_k(visibilityWindow, 'end_jd')),
        'moon_visibility_seconds': moonVisibilitySeconds,
        'visibility_assessment':
            _g(winner, 'visibility_assessment', <String, Object?>{}),
        'bhadra_decision': {
          'applicable': false,
          'rejected': false,
          'preferred': false,
          'reason': null,
        },
        'rule_rejection_reason': null,
      },
    };
  }

  String chandraDarshanaReasonForStatus(String statusCode) =>
      const {
        'SUCCESS_PRATIPADA_EARLY_EXCEPTION':
            'chandra_darshana_success_pratipada_early_exception',
        'SUCCESS_DVITIYA_DEFAULT_WITH_DHARMA_SINDHU_CORROBORATION':
            'chandra_darshana_success_dvitiya_with_dharma_sindhu_corroboration',
        'SUCCESS_DVITIYA_DEFAULT_MODERN_SS10_ONLY':
            'chandra_darshana_success_dvitiya_modern_ss10_only',
        'SUCCESS_HYBRID_RESOLVED_MODERN_SS10_ONLY':
            'chandra_darshana_success_hybrid_modern_ss10_only',
      }[statusCode] ??
      'chandra_darshana_hybrid_candidate_rejected';

  double normalizeDegrees(double degrees) {
    if (degrees.isInfinite) {
      throw PyValueError('math domain error');
    }
    var normalized = pyFmod(degrees, 360);
    if (normalized < 0.0) {
      normalized += 360.0;
    }
    return normalized;
  }

  Map<String, double>? deriveSnapshotTithiInterval(
    int targetTithi,
    String paksha,
    Map<String, Object?> details,
    Object? nextDetails,
  ) {
    final targetAbs = paksha == 'Krishna' ? 15 + targetTithi : targetTithi;
    final ctx = _g(details, 'Resolution_Context', <String, Object?>{});
    if (!_b(ctx)) {
      return null;
    }

    final currentAbs = _i(_g(ctx, 'tithi_index_abs', 0));
    if (currentAbs == targetAbs) {
      return {
        'start_jd': _f(_g(ctx, 'tithi_start_jd', 0.0)),
        'end_jd': _f(_g(ctx, 'tithi_end_jd', 0.0)),
      };
    }

    final nextAbs = pyIntMod(currentAbs, 30) + 1;
    if (nextAbs != targetAbs) {
      return null;
    }

    final startJd = _f(_g(ctx, 'tithi_end_jd', 0.0));
    if (startJd <= 0.0) {
      return null;
    }

    final nextCtx = nextDetails is Map
        ? _g(nextDetails, 'Resolution_Context', <String, Object?>{})
        : <String, Object?>{};
    final endJd =
        _b(nextCtx) && _i(_g(nextCtx, 'tithi_index_abs', 0)) == targetAbs
            ? _f(_g(nextCtx, 'tithi_end_jd', 0.0))
            : _f(_g(ctx, 'next_sunrise_jd', 0.0));
    if (endJd <= startJd) {
      return null;
    }
    return {'start_jd': startJd, 'end_jd': endJd};
  }

  Map<String, Object?> buildCandidate(
    PyDateTime date,
    Map<String, Object?> details,
    Map<String, Object?> targetInterval,
    String karmakalaType,
    int dayOffset,
    Map<String, Object?> rule,
  ) {
    final ctx = _g(details, 'Resolution_Context', <String, Object?>{});
    // Prefer explicit JD fields. String "Moonrise" times are not Julian days.
    var moonriseJd = extractJd(
      _g(details, 'Moonrise_JD') ?? _g(ctx, 'moonrise_jd'),
    );
    moonriseJd ??= extractJd(
      _g(_or(_g(details, 'Panchanga'), <String, Object?>{}), 'Moonrise_JD'),
    );
    final c = moonriseJd != null
        ? <String, Object?>{..._m(ctx), 'moonrise_jd': moonriseJd}
        : _m(ctx);
    final karmakalaAvailable =
        karmakalaType != 'moonrise' || moonriseJd != null;
    final double karmakalaJd;
    final Map<String, Object?> karmakalaWindow;
    if (karmakalaAvailable) {
      karmakalaJd = this.karmakalaJd(karmakalaType, c);
      karmakalaWindow = karmakalaWindowJd(karmakalaType, c);
    } else {
      karmakalaJd = -1.0;
      karmakalaWindow = {'start_jd': -1.0, 'end_jd': -1.0};
    }
    final sunriseJd = _f(_g(c, 'sunrise_jd', 0.0));
    final sunsetJd = _f(_g(c, 'sunset_jd', 0.0));
    final nextSunriseJd = _f(_g(c, 'next_sunrise_jd', 0.0));
    final dinamanaSeconds =
        sunsetJd > sunriseJd ? pyMax(0, (sunsetJd - sunriseJd) * 86400.0) : 0.0;
    final ratrimanaSeconds = nextSunriseJd > sunsetJd
        ? pyMax(0, (nextSunriseJd - sunsetJd) * 86400.0)
        : 0.0;
    final prevTithiEndJd = _f(_g(c, 'prev_tithi_end_jd', 0.0));
    final nakshatraName =
        _s(_g(_g(details, 'Nakshatra', <String, Object?>{}), 'name', ''));
    final requiredNakshatra = _s(_g(rule, 'nakshatra', ''));
    final requiredWeekday = _g(rule, 'weekday');

    final targetWindowOverlapSeconds =
        intervalOverlapSeconds(targetInterval, karmakalaWindow);
    final targetAtSunrise = isTargetAtPoint(sunriseJd, targetInterval);
    final targetAtKarmakalaPoint =
        _b(_g(rule, 'require_sunrise_vyapini', false))
            ? targetAtSunrise
            : (karmakalaAvailable &&
                isTargetAtPoint(karmakalaJd, targetInterval));
    final targetAtKarmakala = targetAtKarmakalaPoint ||
        (karmakalaAvailable &&
            targetWindowOverlapSeconds > 0.0 &&
            !_b(_g(rule, 'require_sunrise_vyapini', false)));
    final targetDuringObservance = karmakalaAvailable &&
        (_n(_k(targetInterval, 'start_jd')) < nextSunriseJd) &&
        (_n(_k(targetInterval, 'end_jd')) > sunriseJd);
    final forbiddenPrevTithiAt = _g(rule, 'forbid_previous_tithi_at');
    final forbiddenPrevTithiJd =
        forbiddenPrevTithiAt is String && forbiddenPrevTithiAt.isNotEmpty
            ? this.karmakalaJd(forbiddenPrevTithiAt, c)
            : null;
    final prevTithiAtForbiddenPoint =
        forbiddenPrevTithiJd != null && prevTithiEndJd > forbiddenPrevTithiJd;
    final requiredPrevTithiAt = _g(rule, 'require_previous_tithi_at');
    final requiredPrevTithiJd =
        requiredPrevTithiAt is String && requiredPrevTithiAt.isNotEmpty
            ? this.karmakalaJd(requiredPrevTithiAt, c)
            : null;
    final prevTithiAtRequiredPoint =
        requiredPrevTithiJd != null && prevTithiEndJd > requiredPrevTithiJd;

    var score = 0;
    var reason = 'target_during_observance';

    if (targetAtKarmakala) {
      score += 1000;
      reason = 'target_at_karmakala';
      score += math.min(240, pyFloor(targetWindowOverlapSeconds / 60.0));
    } else if (targetAtSunrise) {
      score += 700;
      reason = 'target_at_sunrise';
    } else if (targetDuringObservance) {
      score += 300;
    }

    if (_b(_g(rule, 'prefer_growth_before_score', false))) {
      if (_eq(_g(rule, 'vriddhi_preference'), 'last')) {
        score += dayOffset * 500;
      } else if (_eq(_g(rule, 'vriddhi_preference'), 'first')) {
        score -= dayOffset * 500;
      }
    }

    final karmakalaWindowDurationSeconds = pyMax(
      0,
      (_f(karmakalaWindow['end_jd']) - _f(karmakalaWindow['start_jd'])) *
          86400.0,
    );
    final targetWindowCoverageRatio = karmakalaWindowDurationSeconds > 0.0
        ? pyMin(1, targetWindowOverlapSeconds / karmakalaWindowDurationSeconds)
        : 0.0;
    if (_b(_g(rule, 'prefer_full_karmakala_coverage', false)) &&
        targetWindowCoverageRatio >= 0.999) {
      score += 300;
      reason = 'target_covers_full_karmakala';
    }

    final bhadra = bhadraDecision(details, karmakalaWindow, rule);
    if (_b(bhadra['rejected'])) {
      score -= 10000;
    } else if (_b(bhadra['preferred'])) {
      score += 180;
      reason = 'bhadra_puchha_or_clear_pradosha';
    }

    // Rule weekday uses 0 (Sun) -> 6 (Sat); Python weekday 0 (Mon) -> 6 (Sun).
    final pyWeekday = date.weekday();
    final carbonWeekday = pyIntMod(pyWeekday + 1, 7);

    if (requiredWeekday != null && _i(requiredWeekday) == carbonWeekday) {
      score += 150;
    }

    final preferWeekdays = [
      for (final w in _iter(_g(rule, 'prefer_weekdays', <Object?>[]))) _i(w),
    ];
    final preferredWeekdayMatches =
        preferWeekdays.isNotEmpty && preferWeekdays.contains(carbonWeekday);
    if (preferredWeekdayMatches) {
      score += 100;
    }

    if (requiredNakshatra.isNotEmpty &&
        _lower(requiredNakshatra) == _lower(nakshatraName)) {
      score += 125;
    }

    final rejection = ruleRejectionReason(date, details, rule);
    final ruleRejection =
        rejection ?? (_b(bhadra['rejected']) ? bhadra['reason'] : null);
    if (ruleRejection != null) {
      score -= 10000;
    }

    if (prevTithiEndJd > karmakalaJd) {
      score -= 50;
    }

    return {
      'date': _iso(date),
      'day_offset': dayOffset,
      'target_at_karmakala': targetAtKarmakala,
      'target_at_sunrise': targetAtSunrise,
      'target_during_observance': targetDuringObservance,
      'weekday_matches':
          requiredWeekday == null || _i(requiredWeekday) == carbonWeekday,
      'preferred_weekday_matches': preferredWeekdayMatches,
      'nakshatra_matches': requiredNakshatra != '' &&
          _lower(requiredNakshatra) == _lower(nakshatraName),
      'prev_tithi_at_karmakala': prevTithiEndJd > karmakalaJd,
      'prev_tithi_at_sunrise': prevTithiEndJd > sunriseJd,
      'prev_tithi_at_forbidden_karmakala': prevTithiAtForbiddenPoint,
      'prev_tithi_at_required_point': prevTithiAtRequiredPoint,
      'target_window_start_jd': karmakalaWindow['start_jd'],
      'target_window_end_jd': karmakalaWindow['end_jd'],
      'sunrise_jd': sunriseJd,
      'sunset_jd': sunsetJd,
      'next_sunrise_jd': nextSunriseJd,
      'previous_sunrise_jd': _f(
        _g(
          c,
          'previous_sunrise_jd',
          sunriseJd - pyMax(0, nextSunriseJd - sunriseJd),
        ),
      ),
      'dinamana_seconds': dinamanaSeconds,
      'ratrimana_seconds': ratrimanaSeconds,
      'day_muhurta_seconds': dinamanaSeconds / 15.0,
      'night_muhurta_seconds': ratrimanaSeconds / 15.0,
      'day_normalized_division_seconds': dinamanaSeconds / 30.0,
      'night_normalized_division_seconds': ratrimanaSeconds / 30.0,
      'target_interval_start_jd': targetInterval['start_jd'],
      'target_interval_end_jd': targetInterval['end_jd'],
      'target_window_overlap_seconds': targetWindowOverlapSeconds,
      'target_window_duration_seconds': karmakalaWindowDurationSeconds,
      'target_window_coverage_ratio': targetWindowCoverageRatio,
      'bhadra_decision': bhadra,
      'rule_rejected': ruleRejection != null,
      'rule_rejection_reason': ruleRejection,
      'score': score,
      'reason': reason,
    };
  }

  bool isTargetAtPoint(double jd, Map<String, Object?> targetInterval) =>
      _n(_k(targetInterval, 'start_jd')) <= jd &&
      jd < _n(_k(targetInterval, 'end_jd'));

  double karmakalaJd(String typeStr, Map<String, Object?> ctx) {
    final window = karmakalaWindowJd(typeStr, ctx);
    return (_f(window['start_jd']) + _f(window['end_jd'])) / 2.0;
  }

  Map<String, Object?> karmakalaWindowJd(
    String typeStr,
    Map<String, Object?> ctx,
  ) {
    final t = normalizeKarmakalaType(typeStr);
    final sunrise = _f(_g(ctx, 'sunrise_jd', 0.0));
    final sunset = _f(_g(ctx, 'sunset_jd', 0.0));
    final nextSunrise = _f(_g(ctx, 'next_sunrise_jd', 0.0));
    final moonrise =
        _g(ctx, 'moonrise_jd') != null ? _f(_g(ctx, 'moonrise_jd')) : null;
    final dayDuration = sunset - sunrise;
    final nightDuration = nextSunrise - sunset;
    final dayMuhurta = dayDuration / 15.0;
    final nightMuhurta = nightDuration / 15.0;
    const fixedGhati = 24.0 / 1440.0;

    Map<String, Object?> w(double a, double b) => {'start_jd': a, 'end_jd': b};

    switch (t) {
      case 'sunrise':
        return w(sunrise, sunrise);
      case 'arunodaya':
        return w(sunrise - (4.0 * fixedGhati), sunrise);
      case 'purvahna':
        return w(sunrise, sunrise + (dayDuration / 2.0));
      case 'pratah_kal':
        return w(sunrise, sunrise + (dayDuration / 5.0));
      case 'pratah_first_third':
        return w(sunrise, sunrise + (dayDuration / 15.0));
      case 'sangava':
        return w(
          sunrise + (dayDuration / 5.0),
          sunrise + (dayDuration * 2.0 / 5.0),
        );
      case 'madhyahna':
        return w(
          sunrise + (dayDuration * 2.0 / 5.0),
          sunrise + (dayDuration * 3.0 / 5.0),
        );
      case 'daytime':
        return w(sunrise, sunset);
      case 'abhijit':
        return w(sunrise + (7.0 * dayMuhurta), sunrise + (8.0 * dayMuhurta));
      case 'aparahna':
        return w(
          sunrise + (dayDuration * 3.0 / 5.0),
          sunrise + (dayDuration * 4.0 / 5.0),
        );
      case 'vijaya_kaal':
        return w(sunrise + (10.0 * dayMuhurta), sunrise + (11.0 * dayMuhurta));
      case 'sayankala':
        return w(sunrise + (dayDuration * 4.0 / 5.0), sunset);
      case 'sunset':
        return w(sunset - (1.0 * fixedGhati), sunset + (2.0 * fixedGhati));
      case 'prathama_ratri':
        return w(sunset, sunset + (nightDuration / 2.0));
      case 'nishitha':
        return w(
          sunset + (nightDuration / 2.0) - (nightMuhurta / 2.0),
          sunset + (nightDuration / 2.0) + (nightMuhurta / 2.0),
        );
      case 'moonrise':
        if (moonrise != null) {
          return w(moonrise, moonrise);
        }
        throw PyValueError(
          'Moonrise karmakala requested but moonrise_jd is unavailable in '
          'festival context.',
        );
      case 'pradosha':
        return w(sunset, sunset + (6.0 * fixedGhati));
      case 'tithi_boundary':
        return w(sunrise, nextSunrise);
      case 'chandra_darshana_visibility':
        return w(sunset, sunset + (6.0 * fixedGhati));
    }
    throw PyValueError("Unknown karmakala_type '$t' in festival resolver.");
  }

  double intervalOverlapSeconds(
    Map<String, Object?> targetInterval,
    Map<String, Object?> window,
  ) {
    final start =
        pyMax(_f(_k(targetInterval, 'start_jd')), _f(_k(window, 'start_jd')));
    final end =
        pyMin(_f(_k(targetInterval, 'end_jd')), _f(_k(window, 'end_jd')));
    return pyMax(0, (end - start) * 86400.0);
  }

  int _cmpDay(Object? a, Object? b) =>
      _n(a) < _n(b) ? -1 : (_n(a) > _n(b) ? 1 : 0);

  /// Kshaya tithi touches neither sunrise. Prefer merged/host day, the later
  /// day (`last`) or the earlier day (`first`, the default).
  int compareKshayaPreference(
    Map<String, Object?> left,
    Map<String, Object?> right,
    Object? kshayaPreference,
  ) {
    final preference = _lower(pyStrip(_s(kshayaPreference)));
    if (const ['merged_host_day', 'merged_day', 'host_day', 'merged']
        .contains(preference)) {
      final leftHost = _b(_g(left, 'target_during_observance', false));
      final rightHost = _b(_g(right, 'target_during_observance', false));
      if (leftHost != rightHost) {
        return leftHost ? -1 : 1;
      }

      final leftOverlap = _f(
        _or(
          _g(
            left,
            'target_window_overlap_seconds',
            _g(left, 'winning_window_overlap_seconds', 0.0),
          ),
          0.0,
        ),
      );
      final rightOverlap = _f(
        _or(
          _g(
            right,
            'target_window_overlap_seconds',
            _g(right, 'winning_window_overlap_seconds', 0.0),
          ),
          0.0,
        ),
      );
      if (leftOverlap != rightOverlap) {
        return leftOverlap > rightOverlap ? -1 : 1;
      }

      return _cmpDay(_k(left, 'day_offset'), _k(right, 'day_offset'));
    }

    if (preference == 'last') {
      final r = _n(_k(right, 'day_offset'));
      final l = _n(_k(left, 'day_offset'));
      return r > l ? -1 : (r < l ? 1 : 0);
    }
    return _cmpDay(_k(left, 'day_offset'), _k(right, 'day_offset'));
  }

  int compareGrowthPreference(
    Map<String, Object?> left,
    Map<String, Object?> right,
    bool vriddhi,
    bool kshaya,
    String vriddhiPreference,
    String kshayaPreference,
  ) {
    if (vriddhi) {
      if (vriddhiPreference == 'last') {
        final r = _n(_k(right, 'day_offset'));
        final l = _n(_k(left, 'day_offset'));
        return r > l ? -1 : (r < l ? 1 : 0);
      }
      return _cmpDay(_k(left, 'day_offset'), _k(right, 'day_offset'));
    }
    if (kshaya) {
      return compareKshayaPreference(left, right, kshayaPreference);
    }
    return 0;
  }

  Map<String, Object?> markSpecialWinner(
    Map<String, Object?> candidate,
    String reason,
  ) {
    final winner = Map<String, Object?>.of(candidate);
    winner['reason'] = reason;
    winner['score'] = _maxI(_i(_g(winner, 'score', 0)), 20000);
    return winner;
  }

  bool previousTithiActiveAtPoint(
    Map<String, Object?> details,
    Map<String, Object?> targetInterval,
    String pointType,
  ) {
    final ctx = _g(details, 'Resolution_Context', <String, Object?>{});
    if (!_b(ctx)) {
      return false;
    }
    final pointJd = karmakalaPointJd(pointType, _m(ctx));
    return _f(_k(targetInterval, 'start_jd')) > pointJd;
  }

  double karmakalaPointJd(String typeStr, Map<String, Object?> ctx) {
    if (typeStr == 'sunrise') {
      return _f(_g(ctx, 'sunrise_jd', 0.0));
    }
    if (typeStr == 'sunset') {
      return _f(_g(ctx, 'sunset_jd', 0.0));
    }
    return karmakalaJd(typeStr, ctx);
  }

  String? ruleRejectionReason(
    PyDateTime date,
    Map<String, Object?> details,
    Map<String, Object?> rule,
  ) {
    if (rule.containsKey('sun_sign')) {
      final sunSign = _g(details, 'Sun_Sign_Index');
      try {
        if (_i(sunSign) != _i(rule['sun_sign'])) {
          return 'rejected_by_sun_sign_constraint';
        }
      } on PyTypeError {
        return 'rejected_by_sun_sign_constraint';
      } on PyValueError {
        return 'rejected_by_sun_sign_constraint';
      }
    }

    final requiredSayanaRitu = _s(_g(rule, 'require_sayana_ritu', ''));
    if (requiredSayanaRitu.isNotEmpty) {
      final calendar = _or(_g(details, 'Hindu_Calendar'), <String, Object?>{});
      final key = _s(_g(calendar, 'Sayana_Ritu', ''));
      final ritu = const {
            'Spring': 'Vasanta',
            'Summer': 'Grishma',
            'Monsoon': 'Varsha',
            'Autumn': 'Sharad',
            'Pre-winter': 'Hemanta',
            'Winter': 'Shishira',
          }[key] ??
          key;
      if (ritu != requiredSayanaRitu) {
        return 'rejected_by_sayana_ritu_constraint';
      }
    }

    final reject =
        _or(_g(rule, 'reject_weekday_nakshatra'), <String, Object?>{});
    if (reject is Map && reject.isNotEmpty) {
      final weekday = _g(reject, 'weekday');
      final nakshatra = _s(_g(reject, 'nakshatra', ''));
      final current = _s(
        _g(_g(details, 'Nakshatra', <String, Object?>{}), 'name', ''),
      );
      if (weekday != null &&
          _i(weekday) == pyIntMod(date.weekday() + 1, 7) &&
          _lower(nakshatra) == _lower(current)) {
        return 'rejected_by_weekday_nakshatra_exception';
      }
    }

    if (_b(_g(rule, 'chandradarshan_nishedh', false)) &&
        _s(_g(rule, 'chandradarshan_nishedh_mode', 'strict')) == 'strict') {
      if (moonVisibleAfterSunset(details)) {
        return 'rejected_by_chandradarshan_nishedh';
      }
    }
    return null;
  }

  Map<String, Object?> bhadraDecision(
    Map<String, Object?> details,
    Map<String, Object?> karmakalaWindow,
    Map<String, Object?> rule,
  ) {
    if (!_b(_g(rule, 'avoid_bhadra_mukha', false))) {
      return {
        'applicable': false,
        'rejected': false,
        'preferred': false,
        'reason': null,
      };
    }
    final bhadraPeriods = [
      for (final p in _iter(_g(details, 'Bhadra', <Object?>[])))
        if (p is Map) p.cast<String, Object?>(),
    ];
    if (bhadraPeriods.isEmpty) {
      return {
        'applicable': true,
        'rejected': false,
        'preferred': true,
        'reason': 'no_bhadra_in_window',
      };
    }
    var puchhaOverlap = false;
    for (final period in bhadraPeriods) {
      final parts = _or(_g(period, 'parts'), <String, Object?>{});
      for (final blocked in const ['mukha', 'madhya']) {
        if (bhadraPartOverlapsWindow(
          _m(_or(_g(parts, blocked), <String, Object?>{})),
          period,
          karmakalaWindow,
        )) {
          return {
            'applicable': true,
            'rejected': true,
            'preferred': false,
            'reason': 'rejected_by_bhadra_$blocked',
          };
        }
      }
      if (bhadraPartOverlapsWindow(
        _m(_or(_g(parts, 'puchha'), <String, Object?>{})),
        period,
        karmakalaWindow,
      )) {
        puchhaOverlap = true;
      }
    }
    return {
      'applicable': true,
      'rejected': false,
      'preferred': puchhaOverlap || _b(_g(rule, 'prefer_bhadra_puchha', false)),
      'reason': puchhaOverlap
          ? 'preferred_bhadra_puchha'
          : (_b(_g(rule, 'prefer_bhadra_puchha', false))
              ? 'no_bhadra_in_window'
              : 'bhadra_clear_for_karmakala'),
    };
  }

  bool bhadraPartOverlapsWindow(
    Map<String, Object?> part,
    Map<String, Object?> period,
    Map<String, Object?> karmakalaWindow,
  ) {
    final periodStart = _f(_g(period, 'start_jd', 0.0));
    final partStart = extractBhadraPartBoundary(
      _g(part, 'start_jd'),
      _g(part, 'start_time'),
      periodStart,
    );
    final partEnd = extractBhadraPartBoundary(
      _g(part, 'end_jd'),
      _g(part, 'end_time'),
      periodStart,
    );
    if (partStart == null || partEnd == null || partEnd <= partStart) {
      return false;
    }
    return pyMin(partEnd, _f(_k(karmakalaWindow, 'end_jd'))) >
        pyMax(partStart, _f(_k(karmakalaWindow, 'start_jd')));
  }

  double? extractBhadraPartBoundary(
    Object? jd,
    Object? relativeTime,
    double periodStartJd,
  ) {
    if (_isNum(jd)) {
      return _f(jd);
    }
    final seconds = bhadraRelativeSeconds(relativeTime);
    if (seconds == null) {
      return null;
    }
    return periodStartJd + seconds / 86400.0;
  }

  double? bhadraRelativeSeconds(Object? relativeTime) {
    if (relativeTime is! String || !_bhadraRelative.hasMatch(relativeTime)) {
      return null;
    }
    final sign = relativeTime.startsWith('-') ? -1.0 : 1.0;
    var body = relativeTime;
    while (body.startsWith('-')) {
      body = body.substring(1);
    }
    final hms = [for (final x in body.split(':')) pyIntAny(x)];
    final h = hms[0];
    final m = hms[1];
    final s = hms[2];
    return sign * ((h * 3600) + (m * 60) + s);
  }

  /// Deepavali/Chopda/Lakshmi must always use amanta Ashwina aparahna civil
  /// day.
  bool isDeepavaliCivilDayLocked(
    String festivalName,
    Map<String, Object?> rule,
  ) {
    if (_b(_g(rule, 'lock_deepavali_civil_day', false))) {
      return true;
    }
    const lockedNames = {
      'Chopda Pujan',
      'Lakshmi Puja (Deepavali)',
      'Lakshmi Puja',
      'Diwali',
      'Deepavali',
    };
    if (lockedNames.contains(festivalName)) {
      return true;
    }
    for (final alias in _iter(_or(_g(rule, 'aliases'), <Object?>[]))) {
      if (lockedNames.contains(_s(alias))) {
        return true;
      }
    }
    return false;
  }

  bool moonVisibleAfterSunset(Map<String, Object?> details) {
    final ctx = _or(_g(details, 'Resolution_Context', <String, Object?>{}),
        <String, Object?>{});
    final sunsetJd = _f(_g(ctx, 'sunset_jd', 0.0));
    final panchanga =
        _or(_g(details, 'Panchanga', <String, Object?>{}), <String, Object?>{});
    final moonsetJd = extractJd(
      _g(
        details,
        'Moonset_JD',
        _g(details, 'Moonset', _g(panchanga, 'Moonset')),
      ),
    );
    return sunsetJd > 0.0 && moonsetJd != null && sunsetJd < moonsetJd;
  }

  bool lunarEclipseOnDay(Map<String, Object?> details) {
    if (_b(
      _g(details, 'Lunar_Eclipse', _g(details, 'lunar_eclipse', false)),
    )) {
      return true;
    }
    for (final key in const ['Eclipse', 'Eclipses', 'eclipse', 'eclipses']) {
      for (final event
          in _iter(_or(_g(details, key, <Object?>[]), <Object?>[])).toList()) {
        if (event is! Map) {
          continue;
        }
        final typ = _lower(
          _s(
            _g(
              event,
              'type',
              _g(event, 'grahan_type', _g(event, 'eclipse_type', '')),
            ),
          ),
        );
        final visible = _b(
          _g(
            event,
            'visible',
            _g(event, 'meets_ritual_minimum', _g(event, 'sutak', true)),
          ),
        );
        if (typ.contains('lunar') && visible) {
          return true;
        }
      }
    }
    return false;
  }

  double? extractJd(Object? value) {
    var v = value;
    if (v is Map) {
      v = v['jd'];
    }
    if (_isNum(v)) {
      return _f(v);
    }
    return null;
  }

  /// Python's private `_truncate_jd_to_second`, unused there; public here so
  /// it is exercised by the parity test.
  double? truncateJdToSecond(double? jd) {
    if (jd == null) {
      return null;
    }
    return pyFloor((jd * 86400.0) + 1e-9) / 86400.0;
  }

  static const Map<String, String> _translit = {
    'Ā': 'A',
    'ā': 'a',
    'Ī': 'I',
    'ī': 'i',
    'Ū': 'U',
    'ū': 'u',
    'Ṛ': 'Ri',
    'ṛ': 'ri',
    'Ṝ': 'Ri',
    'ṝ': 'ri',
    'Ḷ': 'Li',
    'ḷ': 'li',
    'Ḍ': 'D',
    'ḍ': 'd',
    'Ṭ': 'T',
    'ṭ': 't',
    'Ṅ': 'N',
    'ṅ': 'n',
    'Ñ': 'N',
    'ñ': 'n',
    'Ṇ': 'N',
    'ṇ': 'n',
    'Ś': 'Sh',
    'ś': 'sh',
    'Ṣ': 'Sh',
    'ṣ': 'sh',
    'Ḥ': 'H',
    'ḥ': 'h',
    'ṁ': 'm',
    'ṃ': 'm',
  };

  /// `month.strip()` and on: [month] must be a str (Python raises
  /// AttributeError otherwise).
  String normalizeMonthName(Object? month) {
    if (month is! String) {
      throw PyAttributeError(
        "'${pyTypeName(month)}' object has no attribute 'strip'",
      );
    }
    var m = pyStrip(month);
    if (m.isEmpty) {
      return '';
    }
    m = m.replaceAll(_parenSuffix, '');
    final res = StringBuffer();
    for (final r in m.runes) {
      final ch = String.fromCharCode(r);
      res.write(_translit[ch] ?? ch);
    }
    final asciiOnly = res.toString().replaceAll(RegExp('[^A-Za-z]'), '');
    final normalized = asciiOnly.toLowerCase();
    return const {'ashwin': 'ashvina', 'ashwina': 'ashvina'}[normalized] ??
        normalized;
  }

  int? resolveNakshatraNumber(String label) {
    final labelNorm = normalizeLabel(label);
    if (labelNorm.isEmpty) {
      return null;
    }
    for (final e in nakshatraNumbers.entries) {
      if (normalizeLabel(e.key) == labelNorm) {
        return e.value;
      }
    }
    for (final c in Nakshatra.values) {
      if (normalizeLabel(c.name_) == labelNorm) {
        return c.value + 1;
      }
    }
    return null;
  }

  int? resolveSnapshotNakshatraNumber(Map<String, Object?> nakshatra) {
    final explicitNumber = _i(_g(nakshatra, 'number', 0));
    if (1 <= explicitNumber && explicitNumber <= 27) {
      return explicitNumber;
    }

    final explicitIndex = _i(_g(nakshatra, 'index', -1));
    if (0 <= explicitIndex && explicitIndex <= 26) {
      return explicitIndex + 1;
    }

    final name = _s(_g(nakshatra, 'name', ''));
    return resolveNakshatraNumber(name);
  }

  String normalizeLabel(String label) {
    var l = pyStrip(label);
    if (l.isEmpty) {
      return '';
    }
    l = l.replaceAll(_parenSuffix, '');
    l = _lower(l);
    final res = StringBuffer();
    for (final r in l.runes) {
      final ch = String.fromCharCode(r);
      if (_letter.hasMatch(ch)) {
        res.write(ch);
      }
    }
    return res.toString();
  }

  String localizedPaksha(Object? paksha) {
    if (_lower(_s(paksha)) == 'krishna') {
      return 'Dark Half (waning)';
    }
    if (_lower(_s(paksha)) == 'shukla') {
      return 'Bright Half (waxing)';
    }
    return _s(paksha);
  }

  String localizedKarmakala(Object? karmakalaType) {
    final k = _s(karmakalaType);
    return const {
          'madhyahna': 'noon',
          'aparahna': 'afternoon',
          'pradosha': 'pradosha',
          'nishitha': 'nishitha',
          'midnight': 'nishitha',
          'sunset': 'sunset',
          'vijaya_kaal': 'Vijaya Kaal',
        }[k] ??
        k;
  }

  Map<String, Object?> annotateMonthAnomalies(
    Map<String, Object?> dateToDetails,
  ) {
    final dates = dateToDetails.keys.toList()..sort(pyStrCompare);
    final monthStartDates = <Map<String, String>>[];
    for (final dStr in dates) {
      final details = dateToDetails[dStr];
      final tithi = _g(details, 'Tithi', <String, Object?>{});
      final idx = _i(_g(tithi, 'index', 0));
      final paksha = _s(_g(tithi, 'paksha', ''));
      if (idx == 1 && paksha == 'Shukla') {
        final month = _s(
          _g(_g(details, 'Hindu_Calendar', <String, Object?>{}), 'Month_Amanta',
              ''),
        );
        if (month.isNotEmpty) {
          monthStartDates.add({'date': dStr, 'month': month});
        }
      }
    }

    final tagsByDate = <String, Object?>{};
    const monthOrder = [
      'Chaitra',
      'Vaishakha',
      'Jyeshtha',
      'Ashadha',
      'Shravana',
      'Bhadrapada',
      'Ashvina',
      'Kartika',
      'Margashirsha',
      'Pausha',
      'Magha',
      'Phalguna',
    ];
    final monthIndex = {for (final (i, m) in monthOrder.indexed) m: i};
    final counter = monthStartDates.length;

    for (var i = 1; i < counter; i++) {
      final prev = monthStartDates[i - 1];
      final cur = monthStartDates[i];
      final prevIdx = monthIndex[prev['month']];
      final curIdx = monthIndex[cur['month']];
      if (prevIdx == null || curIdx == null) {
        continue;
      }

      if (prev['month'] == cur['month']) {
        tagsByDate[cur['date']!] = {
          'month_status': 'Adhik Maas',
          'month_name': cur['month'],
        };
        continue;
      }

      final expected = pyIntMod(prevIdx + 1, 12);
      if (curIdx != expected) {
        final missing = monthOrder[expected];
        tagsByDate[cur['date']!] = {
          'month_status': 'Kshaya Maas Transition',
          'missing_month': missing,
        };
      }
    }

    return tagsByDate;
  }
}
