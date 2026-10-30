/// Port of `astrology/relationship/master_engine.py`.
///
/// The Python class reads loosely typed dict payloads; the port keeps them as
/// `Map<String, Object?>` / `List<Object?>` values and copies each lookup,
/// fallback and truthiness test. Planet longitudes are taken as doubles.
/// Methods the Python class defines twice (`_get_spouse_nakshatra_traits`,
/// `_get_mantra_for_planet`, `_get_gemstone_for_planet`,
/// `_get_metal_for_planet`, `_get_wearing_day`) are ported in their later
/// definition only, which is the one Python binds.
library;

import '../astronomy/jme_compat.dart' as jme;
import '../core/constants.dart';
import '../core/core.dart';
import '../core/py_compat.dart';
import '../core/py_tz.dart';
import '../core/runtime_clock.dart';
import '../horoscope/divisional.dart';
import '../jaimini/engine.dart' as jaimini_engine;
import '../knowledge/nakshatras.dart' as k_nak;
import '../knowledge/planets.dart' as k_planets;
import '../knowledge/signs.dart' as k_signs;
import '../strengths/combustion.dart';
import '../tajika/engine.dart' as tajika_engine;
import '../utils.dart';
import '../yogas/engine.dart';

part 'master_engine_dates.dart';
part 'master_engine_timing.dart';
part 'master_engine_sections_a.dart';
part 'master_engine_sections_b.dart';
part 'master_engine_sections_c.dart';
part 'master_engine_synthesis.dart';

/// Run [body] with the true-Citra sidereal mode (the Python `_true_citra`
/// decorator).
T _trueCitra<T>(T Function() body) =>
    jme.withSiderealMode(jme.sidmTrueCitra, body);

/// Python `dict.get(key, default)` on a value that must be a dict; anything
/// else raises AttributeError as the Python call does.
Object? _get(Object? m, Object? key, [Object? dflt]) {
  if (m is Map) {
    return m.containsKey(key) ? m[key] : dflt;
  }
  throw PyAttributeError(
    "'${pyTypeName(m)}' object has no attribute 'get'",
  );
}

bool _t(Object? v) => pyTruthy(v);

/// Python `x in ("", None)`.
bool _emptyOrNone(Object? v) => v == null || v == '';

/// Check if mid is between start and end on a circular 360 degree scale.
bool isBetween(double start, double end, double mid) {
  final s = pyMod(start, 360);
  final e = pyMod(end, 360);
  final m = pyMod(mid, 360);
  if (s < e) {
    return s <= m && m <= e;
  }
  return m >= s || m <= e;
}

/// Python `float(x)` for the numeric payload values this engine reads; a
/// bool counts as an int.
double _float(Object? v) => pyFloatOf(v);

class MasterMarriageEngine {
  /// Initializes with live data structures. Raises ValueError when required
  /// core data is missing. Keyword arguments become named parameters; an
  /// omitted argument takes the Python default.
  MasterMarriageEngine({
    Map<String, Object?>? birthData,
    Map<String, double>? planets,
    double? ascLon,
    double? moonLon,
    Map<String, double>? d9Planets,
    double? d9AscLon,
    List<Object?>? dashaData,
    Map<String, Object?>? jaiminiData,
    Map<String, Object?>? tajikaData,
    Map<String, Object?>? kpData,
    Map<String, Object?>? planetaryStates,
    Map<String, Object?>? currentMundanePlanets,
    num? currentYearAge,
    Object? analysisWindowDays,
    Object? analysisStartDt,
    Map<String, Object?>? additionalDashas,
    Map<String, Object?>? systemContext,
  }) {
    // 1. Load Core D1
    if (!_t(birthData) || !_t(planets) || ascLon == null) {
      throw PyValueError(
        'birth_data, planets, and asc_lon are required arguments.',
      );
    }
    this.birthData = birthData!;
    this.planets = planets!;
    this.ascLon = ascLon;
    ascSign = getSign(ascLon);
    this.moonLon = moonLon ?? (this.planets['Moon'] ?? 0.0);

    // D1 7H info
    seventhSign = (ascSign + 6) % 12;
    seventhLord = signLords[seventhSign]!;
    secondLord = signLords[(ascSign + 1) % 12]!;
    eleventhLord = signLords[(ascSign + 10) % 12]!;

    // 2. Load D9 Navamsa
    if (d9Planets == null || d9AscLon == null) {
      throw PyValueError('d9_planets and d9_asc_lon are required.');
    }
    this.d9Planets = d9Planets;
    this.d9AscLon = d9AscLon;
    d9AscSign = getSign(d9AscLon);
    d9SeventhSign = (d9AscSign + 6) % 12;
    d9SeventhLord = signLords[d9SeventhSign]!;

    // 3. Load Dasha Timing
    vimsottariDasha = dashaData ?? <Object?>[];
    if (vimsottariDasha.isEmpty) {
      throw PyValueError('dasha_data (Vimsottari) is required.');
    }

    // 4. Load Jaimini Data
    if (!_t(jaiminiData)) {
      throw PyValueError('jaimini_data is required.');
    }
    charaKarakas = _get(jaiminiData, 'Chara_Karakas', <String, Object?>{});
    arudhaLagnas = _get(jaiminiData, 'Arudha_Lagnas', <String, Object?>{});

    // Jaimini Sutra: UL is Arudha of 12th house. Python mutates the caller's
    // dict here; so does the port.
    final al = arudhaLagnas;
    if (al is Map && !al.containsKey('UL') && al.containsKey('12')) {
      al['UL'] = al['12'];
    }

    charaDasha = _get(jaiminiData, 'Chara_Dasha', <Object?>[]);

    // 5. Load Tajika Data
    final tj = tajikaData ?? <String, Object?>{};
    tajikaSahams = _get(tj, 'Sahams', tj);

    // 6. Load KP Data
    kpSystem = kpData ?? <String, Object?>{};
    if (!_t(kpSystem)) {
      throw PyValueError('kp_data is required.');
    }

    // 7. Planetary States
    this.planetaryStates = planetaryStates ?? <String, Object?>{};

    // 8. Live Transits & Current Age Context
    this.currentMundanePlanets = currentMundanePlanets ?? <String, Object?>{};
    this.currentYearAge = currentYearAge ?? 0;

    // Analysis Settings
    this.analysisWindowDays = analysisWindowDays ?? 365;
    this.analysisStartDt = analysisStartDt ?? runNowUtc();

    // 9. Additional Dashas
    this.additionalDashas = additionalDashas ?? <String, Object?>{};

    // 10. Cross-module precomputed context (`or {}`)
    this.systemContext =
        _t(systemContext) ? systemContext! : <String, Object?>{};
    birthDt = _resolveBirthDatetime();
    predictionWindow = _buildPredictionWindow();
  }

  late final Map<String, Object?> birthData;
  late final Map<String, double> planets;
  late final double ascLon;
  late final int ascSign;
  late final double moonLon;
  late final int seventhSign;
  late final String seventhLord;
  late final String secondLord;
  late final String eleventhLord;
  late final Map<String, double> d9Planets;
  late final double d9AscLon;
  late final int d9AscSign;
  late final int d9SeventhSign;
  late final String d9SeventhLord;
  late final List<Object?> vimsottariDasha;
  late final Object? charaKarakas;
  late final Object? arudhaLagnas;
  late final Object? charaDasha;
  late final Object? tajikaSahams;
  late final Map<String, Object?> kpSystem;
  late final Map<String, Object?> planetaryStates;
  late final Map<String, Object?> currentMundanePlanets;
  late final num currentYearAge;
  late final Object analysisWindowDays;
  late final Object analysisStartDt;
  late final Map<String, Object?> additionalDashas;
  late final Map<String, Object?> systemContext;
  late final PyDateTime? birthDt;

  /// The ZoneInfo key attached to [birthDt], if any. ZoneInfo arithmetic is
  /// wall-clock arithmetic with the offset looked up again, unlike the fixed
  /// offsets PyDateTime carries.
  String? _birthZone;
  late final Map<String, Object?> predictionWindow;

  /// Robustly converts mixed inputs (DMS strings, dicts, floats) to degrees.
  double _parseLon(Object? lonVal) {
    if (lonVal is Map && lonVal.containsKey('Longitude')) {
      return _float(lonVal['Longitude']);
    }
    if (lonVal is String) {
      if (lonVal.contains('°')) {
        final parts = RegExp(r'(\d+\.?\d*)')
            .allMatches(lonVal)
            .map((m) => m.group(1)!)
            .toList();
        if (parts.isNotEmpty) {
          final d = _float(parts[0]);
          final m = parts.length > 1 ? _float(parts[1]) : 0;
          final s = parts.length > 2 ? _float(parts[2]) : 0;
          return d + m / 60.0 + s / 3600.0;
        }
      }
      return _float(lonVal);
    }
    // `float(lon_val or 0.0)`
    return _float(_t(lonVal) ? lonVal : 0.0);
  }

  /// Best-effort birth datetime parser from the birth_data payload.
  PyDateTime? _resolveBirthDatetime() {
    if (!_t(birthData)) {
      return null;
    }
    try {
      PyDateTime dt;
      if (birthData.containsKey('date')) {
        dt = dateutilParse(pyStr(birthData['date']));
      } else if (['year', 'month', 'day'].every(birthData.containsKey)) {
        final hh = pyIntAny(
          _get(birthData, 'hour', _get(birthData, 'hours', 0)),
        );
        final mm = pyIntAny(
          _get(birthData, 'minute', _get(birthData, 'minutes', 0)),
        );
        final ss = pyIntAny(
          _get(birthData, 'second', _get(birthData, 'seconds', 0)),
        );
        dt = PyDateTime(
          pyIntAny(birthData['year']),
          pyIntAny(birthData['month']),
          pyIntAny(birthData['day']),
          hh,
          mm,
          ss,
        );
      } else {
        return null;
      }
      if (!dt.isAware) {
        final tzName = birthData['timezone'];
        if (_t(tzName)) {
          dt = zoneInfoReplace(dt, pyStr(tzName));
          _birthZone = pyStr(tzName);
        } else {
          dt = ensureUtc(dt);
        }
      }
      return dt;
    } on PyValueError {
      return null;
    } on PyTypeError {
      return null;
    } on PyOverflowError {
      return null;
    }
  }

  /// Relationship timing window policy: age < 18 evaluates 18..35;
  /// 18 <= age <= 35 evaluates current_age..35; age > 35 is not evaluated.
  Map<String, Object?> _buildPredictionWindow() {
    // `int(self.current_year_age or 0)`
    final ageNow = currentYearAge is double
        ? pyInt(currentYearAge.toDouble())
        : currentYearAge.toInt();
    if (ageNow > 35) {
      return {
        'active': false,
        'age_start': null,
        'age_end': null,
        'start_dt': null,
        'end_dt': null,
        'reason':
            'Current age $ageNow is above marriage timing window (18-35).',
      };
    }
    final ageStart = ageNow < 18 ? 18 : ageNow;
    const ageEnd = 35;
    final nowUtc = runNowUtc();
    PyDateTime? startDt;
    PyDateTime? endDt;
    final b = birthDt;
    if (b != null) {
      final birthUtc = b.astimezoneUtc();
      startDt = addYears(birthUtc, ageStart);
      endDt = addYears(birthUtc, ageEnd);
      if (ageNow >= 18 && startDt.compareTo(nowUtc) < 0) {
        startDt = nowUtc;
      }
    } else {
      if (ageNow < 18) {
        startDt =
            nowUtc.addMicros(pyTimedeltaMicros(days: (18 - ageNow) * 365));
      } else {
        startDt = nowUtc;
      }
      final span = (ageEnd - (ageNow > 18 ? ageNow : 18)) * 365;
      endDt = nowUtc.addMicros(pyTimedeltaMicros(days: span > 1 ? span : 1));
    }
    return {
      'active': true,
      'age_start': ageStart,
      'age_end': ageEnd,
      'start_dt': startDt,
      'end_dt': endDt,
      'reason': 'Timing window constrained to age $ageStart-$ageEnd.',
    };
  }

  (PyDateTime?, PyDateTime?) _predictionWindowDates() => (
        predictionWindow['start_dt'] as PyDateTime?,
        predictionWindow['end_dt'] as PyDateTime?,
      );

  bool get _windowActive => _t(_get(predictionWindow, 'active', false));

  /// Whether a period overlaps the configured prediction window.
  bool _isPeriodRelevant(Object? startDate, Object? endDate) {
    if (!_windowActive) {
      return false;
    }
    final ageStart = predictionWindow['age_start'] as int?;
    final ageEnd = predictionWindow['age_end'] as int?;
    if (ageStart == null || ageEnd == null) {
      return false;
    }
    if (_isAgeLikeValue(startDate) && _isAgeLikeValue(endDate)) {
      final sAge = _float(startDate);
      final eAge = _float(endDate);
      return !(eAge < ageStart || sAge > ageEnd);
    }
    try {
      var sDt =
          startDate is PyDateTime ? startDate : dateutilParse(pyStr(startDate));
      var eDt = endDate is PyDateTime ? endDate : dateutilParse(pyStr(endDate));
      if (!sDt.isAware) {
        sDt = ensureUtc(sDt);
      }
      if (!eDt.isAware) {
        eDt = ensureUtc(eDt);
      }
      final (winStart, winEnd) = _predictionWindowDates();
      if (winStart != null && winEnd != null) {
        return !(eDt.compareTo(winStart) < 0 || sDt.compareTo(winEnd) > 0);
      }
      // Python falls back to relativedelta ages here; an active window always
      // carries both dates, so that branch cannot run.
      return true;
    } on PyValueError {
      return false;
    } on PyTypeError {
      return false;
    } on PyOverflowError {
      return false;
    }
  }

  /// Clips a period to the active prediction window. Returns
  /// (clipped_start, clipped_end) or null if there is no overlap.
  (Object?, Object?)? _clipPeriodToPredictionWindow(
    Object? startVal,
    Object? endVal,
  ) {
    if (!_windowActive) {
      return null;
    }
    final ageStart = predictionWindow['age_start'] as int?;
    final ageEnd = predictionWindow['age_end'] as int?;
    if (_isAgeLikeValue(startVal) && _isAgeLikeValue(endVal)) {
      final sAge = _float(startVal);
      final eAge = _float(endVal);
      if (ageStart == null || ageEnd == null) {
        return (startVal, endVal);
      }
      final a0 = ageStart.toDouble();
      final a1 = ageEnd.toDouble();
      final cs = a0 > sAge ? a0 : sAge;
      final ce = a1 < eAge ? a1 : eAge;
      if (ce <= cs) {
        return null;
      }
      return (cs, ce);
    }
    try {
      var sDt =
          startVal is PyDateTime ? startVal : dateutilParse(pyStr(startVal));
      var eDt = endVal is PyDateTime ? endVal : dateutilParse(pyStr(endVal));
      if (!sDt.isAware) {
        sDt = ensureUtc(sDt);
      }
      if (!eDt.isAware) {
        eDt = ensureUtc(eDt);
      }
      final (winStart, winEnd) = _predictionWindowDates();
      if (winStart != null && winEnd != null) {
        final cs = winStart.compareTo(sDt) > 0 ? winStart : sDt;
        final ce = winEnd.compareTo(eDt) < 0 ? winEnd : eDt;
        if (ce.compareTo(cs) <= 0) {
          return null;
        }
        return (cs.isoformat(), ce.isoformat());
      }
      return (startVal, endVal);
    } on PyValueError {
      return (startVal, endVal);
    } on PyTypeError {
      return (startVal, endVal);
    } on PyOverflowError {
      return (startVal, endVal);
    }
  }

  /// Converts age/date period bounds to display datetimes when possible.
  Object? _asDisplayDatetime(Object? val) {
    if (_emptyOrNone(val)) {
      return val;
    }
    final b = birthDt;
    if (_isAgeLikeValue(val) && b != null) {
      final age = _float(val);
      final bdt = b.isAware ? b : ensureUtc(b);
      final delta = pyTimedeltaMicros(days: age * 365.2425);
      final zone = _birthZone;
      if (zone != null) {
        final wall = PyDateTime.fromOrdinalMicros(bdt.wallMicros + delta);
        return zoneInfoReplace(wall, zone).isoformat();
      }
      return bdt.addMicros(delta).isoformat();
    }
    try {
      var dt = val is PyDateTime ? val : dateutilParse(pyStr(val));
      if (!dt.isAware) {
        dt = ensureUtc(dt);
      }
      return dt.isoformat();
    } on PyValueError {
      return val;
    } on PyTypeError {
      return val;
    } on PyOverflowError {
      return val;
    }
  }

  /// Relationship (Sambandha) between two planets from their relative signs.
  Map<String, Object?> _calculateSambandha(String lord1, String lord2) {
    if (!planets.containsKey(lord1) || !planets.containsKey(lord2)) {
      return {'Type': 'Unknown', 'Effect': 'Neutral'};
    }
    final s1 = getSign(planets[lord1]!);
    final s2 = getSign(planets[lord2]!);
    final dist = (s2 - s1 + 12) % 12 + 1;
    final r = _sambandhaMap[dist];
    return r == null
        ? {'Type': 'Neutral', 'Effect': 'General interaction.'}
        : {'Type': r.$1, 'Effect': r.$2};
  }

  /// Dasha Lagna: the Mahadasha lord as Ascendant, re-reading the 7th.
  /// Nothing calls it in Python either; kept for parity.
  // ignore: unused_element
  Map<String, Object?> _analyzeDashaLagna(String mdLord) {
    if (!planets.containsKey(mdLord)) {
      return {};
    }
    final mdSign = getSign(planets[mdLord]!);
    final dasha7Sign = (mdSign + 6) % 12;
    final dasha7Lord = signLords[dasha7Sign]!;
    final occD7 = <String>[
      for (final e in planets.entries)
        if (getSign(e.value) == dasha7Sign) e.key,
    ];
    final dslLon = planets[dasha7Lord] ?? 0.0;
    final dslStatus = getPlanetDignity(dasha7Lord, dslLon);
    final prob = dasha7Lord == mdLord || occD7.isNotEmpty ? 'High' : 'Moderate';
    return {
      'Dasha_Lagna_MD_Lord': mdLord,
      '7th_House_from_MD': zodiacSigns[dasha7Sign],
      '7th_Lord_from_MD': dasha7Lord,
      'Planets_in_MD_7H': occD7,
      'Status':
          'Dasha Lagna 7H is $dslStatus. Activation probability is $prob.',
    };
  }

  /// True for age-style period bounds like 19, 32.5, '96'.
  bool _isAgeLikeValue(Object? val) {
    if (val is bool || val is int || val is double) {
      final f = _float(val);
      return 0 <= f && f <= 130;
    }
    if (val is String) {
      final s = pyStrip(val);
      // Python's `\d` also matches non-ASCII decimal digits.
      if (RegExp(r'^\p{Nd}+(\.\p{Nd}+)?$', unicode: true).hasMatch(s)) {
        final n = _float(s);
        return 0 <= n && n <= 130;
      }
    }
    return false;
  }

  /// Resolves the UL sign index from mixed UL payload formats.
  int? _ulSignIndex() {
    final ulRaw = _get(arudhaLagnas, 'UL', _get(arudhaLagnas, '12'));
    if (ulRaw == null) {
      return null;
    }
    // `isinstance(ul_raw, int)` is also true for a bool.
    if (ulRaw is int) {
      return pyIntMod(ulRaw, 12);
    }
    if (ulRaw is bool) {
      return ulRaw ? 1 : 0;
    }
    return getSign(_parseLon(ulRaw));
  }

  /// Per-level significator sets from AD to Prana.
  Map<int, Set<String>> _vimsottariLevelTargets() {
    String? moon7Lord;
    if (planets.containsKey('Moon')) {
      final moonSign = getSign(planets['Moon']!);
      moon7Lord = signLords[(moonSign + 6) % 12];
    }
    final lvl2 = {
      'venus',
      pyLower(seventhLord),
      pyLower(secondLord),
      pyLower(eleventhLord),
      pyLower(d9SeventhLord),
    };
    if (moon7Lord != null && moon7Lord.isNotEmpty) {
      lvl2.add(pyLower(moon7Lord));
    }
    final lvl3 = {'venus', pyLower(seventhLord), pyLower(d9SeventhLord)};
    if (moon7Lord != null && moon7Lord.isNotEmpty) {
      lvl3.add(pyLower(moon7Lord));
    }
    final lvl4 = {'venus', pyLower(seventhLord), pyLower(d9SeventhLord)};
    final lvl5 = {'venus', pyLower(seventhLord)};
    return {2: lvl2, 3: lvl3, 4: lvl4, 5: lvl5};
  }

  /// Marriage-relevant sign set for Jaimini sign dashas.
  Set<int> _coreJaiminiSignTargets() {
    final signTargets = <int>{seventhSign % 12};
    final ulSign = _ulSignIndex();
    if (ulSign != null) {
      signTargets.add(pyIntMod(ulSign, 12));
    }
    final dk = _get(charaKarakas, 'DK');
    if (_t(dk) && planets.containsKey(dk)) {
      signTargets.add(getSign(planets[dk]!));
    }
    return signTargets;
  }

  /// Parses DMS strings like `264° 31' 8.33"` into a float.
  double _parseDegreeString(Object? val) {
    if (val is int || val is double || val is bool) {
      return _float(val);
    }
    final valStr = pyStrip(pyStr(val));
    try {
      return _float(valStr);
    } on PyValueError {
      // fall through to the regex reading
    }
    final matches = RegExp(r'[-+]?\d*\.\d+|\d+')
        .allMatches(valStr)
        .map((m) => m.group(0)!)
        .toList();
    if (matches.length >= 3) {
      return _float(matches[0]) +
          _float(matches[1]) / 60.0 +
          _float(matches[2]) / 3600.0;
    } else if (matches.isNotEmpty) {
      return _float(matches[0]);
    }
    return 0;
  }

  Map<String, Object?> _getPlanetDignityDetailed(String planet, double lon) {
    final isRetro = _get(_get(planetaryStates, planet, <String, Object?>{}),
        'is_retrograde', false);
    final status = getPlanetDignity(planet, lon, isRetro: _t(isRetro));
    return {'status': status, 'sign': zodiacSigns[getSign(lon)]};
  }

  /// Nakshatra psychographics for the spouse (the later Python definition).
  Map<String, Object?> _getSpouseNakshatraTraits(String planet) {
    if (!planets.containsKey(planet)) {
      return {};
    }
    final nakIdx = getNakshatra(planets[planet]!);
    final nakData = k_nak.nakshatras[nakIdx + 1];
    if (nakData != null) {
      return {
        'Nakshatra': nakData['name'],
        'Lord': nakData['lord'],
        'Descriptions': nakData['descriptions'] ?? <String, Object?>{},
        'Attributes': nakData['attributes'] ?? <String, Object?>{},
        'Deity': nakData['deity'] ?? <String, Object?>{},
        'Shakti': nakData['shakti'] ?? <String, Object?>{},
        'Padas': nakData['padas'] ?? <String, Object?>{},
        'Remedies': nakData['remedies'] ?? <String, Object?>{},
        'Destiny_Path': nakData['destiny_path'] ?? '',
        'Spouse_Quality':
            'Based on 100% loss-less deep KB mapping (Section 1026-1058 master.md).',
      };
    }
    return {
      'Nakshatra_Index': nakIdx + 1,
      'Data': 'Knowledge base entry found but mapping requires expansion.',
    };
  }

  String _getMantraForPlanet(String planet) =>
      _mantras[planet] ?? 'Om Namah Shivaya';

  String _getGemstoneForPlanet(String planet) =>
      _gems[planet] ?? 'Clear Quartz';

  String _getMetalForPlanet(String planet) => _metals[planet] ?? 'Panchadhatu';

  String _getWearingDay(String planet) => _days[planet] ?? 'Thursday';
}

const Map<int, (String, String)> _sambandhaMap = {
  1: ('Conjunction (1/1)', 'Strong energy merge, intensified results.'),
  2: ('Dwirdwadasha (2/12)', 'Loss, transition, or expenditure (Unfavorable).'),
  3: ('3/11', 'Growth, realization of gains, effort required.'),
  4: (
    'Kendra (4/10)',
    'Foundation and action, professional or domestic shifts.',
  ),
  5: ('Trikona (5/9)', 'Fortunate, past merit activation, smooth events.'),
  6: (
    'Shad-Ashtaka (6/8)',
    'Conflict, obstacles, chronic issues, or sudden upheaval (Inauspicious).',
  ),
  7: (
    'Saptama (1/7)',
    'Direct opposition/fulfillment, reciprocity required (Strong).',
  ),
  8: (
    'Shad-Ashtaka (8/6)',
    'Sudden transformation, hidden issues, struggles (Inauspicious).',
  ),
  9: ('Trikona (9/5)', 'Divine grace, support from elders/guru, smooth flow.'),
  10: ('Kendra (10/4)', 'Public standing, career focus, decisive actions.'),
  11: ('11/3', 'Fulfillment of desires, group support, social gains.'),
  12: (
    'Dwirdwadasha (12/2)',
    'Isolation, mental stress, or dissolution of ego (Unfavorable).',
  ),
};

const Map<String, String> _mantras = {
  'Sun': 'Om Grinih Suryaya Namah',
  'Moon': 'Om Som Somaya Namah',
  'Mars': 'Om Ang Angarkaya Namah',
  'Mercury': 'Om Bum Budhaya Namah',
  'Jupiter': 'Om Gram Grim Graum Sah Gurave Namah',
  'Venus': 'Om Dram Drim Draum Sah Shukraya Namah',
  'Saturn': 'Om Sham Shanaishcharaya Namah',
  'Rahu': 'Om Ram Rahave Namah',
  'Ketu': 'Om Kem Ketave Namah',
};

const Map<String, String> _gems = {
  'Sun': 'Ruby',
  'Moon': 'Pearl',
  'Mars': 'Red Coral',
  'Mercury': 'Emerald',
  'Jupiter': 'Yellow Sapphire',
  'Venus': 'Diamond / White Sapphire',
  'Saturn': 'Blue Sapphire',
  'Rahu': 'Hessonite',
  'Ketu': "Cat's Eye",
};

const Map<String, String> _metals = {
  'Sun': 'Gold / Copper',
  'Moon': 'Silver',
  'Mars': 'Copper',
  'Mercury': 'Gold / Alloy',
  'Jupiter': 'Gold',
  'Venus': 'Silver / Platinum',
  'Saturn': 'Iron / Lead',
  'Rahu': 'Mixed Metals',
  'Ketu': 'Mixed Metals',
};

const Map<String, String> _days = {
  'Sun': 'Sunday',
  'Moon': 'Monday',
  'Mars': 'Tuesday',
  'Mercury': 'Wednesday',
  'Jupiter': 'Thursday',
  'Venus': 'Friday',
  'Saturn': 'Saturday',
  'Rahu': 'Saturday',
  'Ketu': 'Tuesday',
};
