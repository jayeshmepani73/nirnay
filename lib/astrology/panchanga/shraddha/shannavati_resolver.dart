/// Port of `astrology/panchanga/shraddha/shannavati_resolver.py`.
library;

import '../../core/py_compat.dart';
import '../festival_rule_engine.dart';
import 'shannavati_catalog.dart';
import 'shannavati_category.dart';
import 'shannavati_tradition_profile.dart';
import 'shraddha_kala_calculator.dart';

typedef SnapshotFetcher = Map<String, Object?> Function(PyDateTime date);

/// `d.get(k, default)`; a non-dict raises AttributeError as Python does.
Object? _g(Object? d, String k, [Object? dflt]) {
  if (d is Map) {
    return d.containsKey(k) ? d[k] : dflt;
  }
  throw PyAttributeError("'${pyTypeName(d)}' object has no attribute 'get'");
}

/// `d[k]`: KeyError when missing.
Object? _k(Object? d, Object? k) {
  if (d is Map) {
    if (!d.containsKey(k)) {
      throw PyKeyError(k);
    }
    return d[k];
  }
  throw PyTypeError("'${pyTypeName(d)}' object is not subscriptable");
}

/// Python `a or b`.
Object? _or(Object? a, Object? b) => pyTruthy(a) ? a : b;

String _iso(PyDateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

PyDateTime _addDays(PyDateTime d, int n) => d.addMicros(n * 86400 * 1000000);

final RegExp _parenSuffix = RegExp(r'\s*\(.*?\)\s*');
final RegExp _nonAsciiLetter = RegExp('[^A-Za-z]');

/// Resolve Ṣaṇṇavati Śrāddha memberships for one civil date.
///
/// The resolver intentionally separates the canonical 96-count taxonomy from
/// physical yearly manifestations. It does not truncate repeated Vyatipata,
/// Vaidhriti, or adhika-masa manifestations to make a Gregorian/lunisolar
/// year contain exactly 96 emitted rows.
class ShannavatiResolver {
  ShannavatiResolver(this.festivalRuleEngine, [ShraddhaKalaCalculator? kala])
      : shraddhaKala = kala ?? ShraddhaKalaCalculator();

  final FestivalRuleEngine festivalRuleEngine;
  final ShraddhaKalaCalculator shraddhaKala;

  Map<String, Object?> resolveForDate(
    PyDateTime date,
    Map<String, Object?> today,
    Map<String, Object?> tomorrow, {
    Map<String, Object?>? yesterday,
    SnapshotFetcher? fetchHistoricalSnapshot,
    ShannavatiTraditionProfile profile =
        ShannavatiTraditionProfile.dharmaSindhu,
    List<Object?>? resolvedFestivals,
  }) {
    final festivals =
        pyTruthy(resolvedFestivals) ? resolvedFestivals! : const <Object?>[];
    final memberships = <Map<String, Object?>>[];

    final amavasyaResolution = _matchTithiRuleOnDate(
      date,
      today,
      tomorrow,
      yesterday,
      fetchHistoricalSnapshot,
      {
        'paksha': 'Krishna',
        'tithi': 15,
        'karmakala': 'aparahna',
        'darsha_amavasya_aparahna_table': true,
      },
      'Shannavati Amavasya',
    );
    if (amavasyaResolution != null) {
      final month = _activeMonthName(today, preferAmanta: true);
      final monthKey = normalizeMonthName(month);
      if (monthKey.isNotEmpty) {
        memberships.add(
          _membership(
            'shannavati.amavasya.$monthKey',
            ShannavatiCategory.amavasya,
            '$month Amavasya Shraddha',
            amavasyaResolution,
            today,
            profile,
            {
              'canonical_month': month,
              'month_kind': pyTruthy(
                _g(
                  _or(_g(today, 'Hindu_Calendar'), <String, Object?>{}),
                  'Is_Adhika',
                  false,
                ),
              )
                  ? 'adhika'
                  : 'nija',
            },
          ),
        );
      }
    }

    for (final rule in ShannavatiCatalog.yugadiDharmaSindhu) {
      final resolution = _matchTithiRuleOnDate(
        date,
        today,
        tomorrow,
        yesterday,
        fetchHistoricalSnapshot,
        rule,
        pyStr(_k(rule, 'label')),
      );
      if (resolution != null) {
        memberships.add(
          _membership(
            pyStr(_k(rule, 'id')),
            ShannavatiCategory.yugadi,
            pyStr(_k(rule, 'label')),
            resolution,
            today,
            profile,
            {'aliases': _list(_or(_g(rule, 'aliases'), <Object?>[]))},
          ),
        );
      }
    }

    for (final base in ShannavatiCatalog.manvadiRules(profile)) {
      final rule = <String, Object?>{
        ...base,
        'karmakala': _or(_g(base, 'paksha'), 'Shukla') == 'Krishna'
            ? 'aparahna'
            : 'purvahna',
      };
      final label = pyStr(_or(_g(rule, 'label'), 'Manvadi Shraddha'));
      final resolution = _matchTithiRuleOnDate(
        date,
        today,
        tomorrow,
        yesterday,
        fetchHistoricalSnapshot,
        rule,
        label,
      );
      if (resolution != null) {
        memberships.add(
          _membership(
            pyStr(_k(rule, 'id')),
            ShannavatiCategory.manvadi,
            label,
            resolution,
            today,
            profile,
            {'aliases': _list(_or(_g(rule, 'aliases'), <Object?>[]))},
          ),
        );
      }
    }

    final sankrantiRashi = _resolvedSankrantiRashi(festivals);
    if (sankrantiRashi != null &&
        ShannavatiCatalog.sankrantis.containsKey(sankrantiRashi)) {
      final sankranti = ShannavatiCatalog.sankrantis[sankrantiRashi]!;
      final yesterdayCtx = _or(
        _g(_or(yesterday, <String, Object?>{}), 'Resolution_Context'),
        <String, Object?>{},
      );
      memberships.add({
        'id': 'shannavati.sankranti.${_k(sankranti, 'key')}',
        'category': ShannavatiCategory.sankranti.value,
        'label': '${_k(sankranti, 'name')} Shraddha',
        'date': _iso(date),
        'source_profile': profile.value,
        'nimitta': <String, Object?>{
          'type': 'solar_sankranti',
          'rashi_index': sankrantiRashi,
          'sankranti_jd': _g(
            _or(_g(today, 'Resolution_Context'), <String, Object?>{}),
            'sankranti_jd',
            _g(yesterdayCtx, 'sankranti_jd'),
          ),
        },
        'shraddha_kala': _shraddhaKalaPayload(today),
      });
    }

    for (final yogaRule in [
      (
        index: ShannavatiCatalog.nityaYogaWindowIndices['vyatipata']!,
        name: 'Vyatipata',
        category: ShannavatiCategory.vyatipata,
      ),
      (
        index: ShannavatiCatalog.nityaYogaWindowIndices['vaidhriti']!,
        name: 'Vaidhriti',
        category: ShannavatiCategory.vaidhriti,
      ),
    ]) {
      final yoga =
          _resolveYogaOnDate(yogaRule.index, date, today, tomorrow, yesterday);
      if (yoga != null) {
        final category = yogaRule.category;
        memberships.add({
          'id': 'shannavati.${category.value}.'
              '${_iso(date).replaceAll('-', '')}',
          'category': category.value,
          'label': '${yogaRule.name} Shraddha',
          'date': _iso(date),
          'source_profile': profile.value,
          'nominal_category_count':
              ShannavatiCatalog.nominalCounts[category.value],
          'nimitta': <String, Object?>{
            'type': 'nitya_yoga',
            'yoga_index': yogaRule.index,
            'yoga_name': yogaRule.name,
            'start_jd': yoga['start_jd'],
            'end_jd': yoga['end_jd'],
            'aparahna_overlap_seconds': yoga['today_overlap_seconds'],
          },
          'shraddha_kala': _shraddhaKalaPayload(today),
        });
      }
    }

    for (var tithi = 1; tithi < 16; tithi++) {
      final rule = <String, Object?>{
        'id': 'shannavati.mahalaya.${tithi.toString().padLeft(2, '0')}',
        'label': 'Mahalaya ${_tithiLabel(tithi)} Shraddha',
        'month_amanta': 'Bhadrapada',
        'month_purnimanta': 'Ashvina',
        'paksha': 'Krishna',
        'tithi': tithi,
        'karmakala': 'aparahna',
      };
      if (tithi == 15) {
        rule['darsha_amavasya_aparahna_table'] = true;
      }
      final resolution = _matchTithiRuleOnDate(
        date,
        today,
        tomorrow,
        yesterday,
        fetchHistoricalSnapshot,
        rule,
        pyStr(rule['label']),
      );
      if (resolution != null) {
        memberships.add(
          _membership(
            pyStr(rule['id']),
            ShannavatiCategory.mahalaya,
            pyStr(rule['label']),
            resolution,
            today,
            profile,
            {'tithi': tithi},
          ),
        );
      }
    }

    for (final monthRule in ShannavatiCatalog.ashtakaMonths) {
      final ashtakaRule = <String, Object?>{
        ...monthRule,
        'paksha': 'Krishna',
        'tithi': 8,
        'karmakala': 'aparahna',
      };
      final ashtakaName = '${_k(monthRule, 'name')} Ashtaka Shraddha';
      PyDateTime? ashtakaDate;
      for (final candidateAshtakaDate in [
        _addDays(date, -1),
        date,
        _addDays(date, 1),
      ]) {
        final candidateToday = _snapshotForDate(
          candidateAshtakaDate,
          date,
          today,
          tomorrow,
          yesterday,
          fetchHistoricalSnapshot,
        );
        final candidateTomorrow = _snapshotForDate(
          _addDays(candidateAshtakaDate, 1),
          date,
          today,
          tomorrow,
          yesterday,
          fetchHistoricalSnapshot,
        );
        final candidateYesterday = _snapshotForDate(
          _addDays(candidateAshtakaDate, -1),
          date,
          today,
          tomorrow,
          yesterday,
          fetchHistoricalSnapshot,
        );
        if (candidateToday == null || candidateTomorrow == null) {
          continue;
        }
        final resolution = _matchTithiRuleOnDate(
          candidateAshtakaDate,
          candidateToday,
          candidateTomorrow,
          candidateYesterday,
          fetchHistoricalSnapshot,
          ashtakaRule,
          ashtakaName,
        );
        if (resolution != null) {
          if (_hasEarlierAshtakaAnchor(
            candidateAshtakaDate,
            candidateYesterday,
            candidateToday,
            fetchHistoricalSnapshot,
            ashtakaRule,
            ashtakaName,
          )) {
            continue;
          }
          ashtakaDate = candidateAshtakaDate;
          break;
        }
      }
      if (ashtakaDate == null) {
        continue;
      }

      int? delta;
      ({ShannavatiCategory category, String suffix, String label})? role;
      if (ashtakaDate == _addDays(date, 1)) {
        delta = 1;
        role = (
          category: ShannavatiCategory.purvedyu,
          suffix: 'purvedyu',
          label: 'Purvedyu',
        );
      } else if (ashtakaDate == date) {
        delta = 0;
        role = (
          category: ShannavatiCategory.ashtaka,
          suffix: 'ashtaka',
          label: 'Ashtaka',
        );
      } else if (ashtakaDate == _addDays(date, -1)) {
        delta = -1;
        role = (
          category: ShannavatiCategory.anvashtaka,
          suffix: 'anvashtaka',
          label: 'Anvashtaka',
        );
      }
      if (role == null) {
        continue;
      }
      memberships.add({
        'id': 'shannavati.${role.suffix}.${_k(monthRule, 'key')}',
        'category': role.category.value,
        'label': '${_k(monthRule, 'name')} ${role.label} Shraddha',
        'date': _iso(date),
        'source_profile': profile.value,
        'anchor_ashtaka_date': _iso(ashtakaDate),
        'nimitta': <String, Object?>{
          'type': role.suffix == 'ashtaka'
              ? 'krishna_ashtami_aparahna'
              : 'relative_to_resolved_ashtaka',
          'month_amanta': _k(monthRule, 'month_amanta'),
          'month_purnimanta': _k(monthRule, 'month_purnimanta'),
          'relative_days': delta == 1 ? -1 : (delta == -1 ? 1 : 0),
        },
        'shraddha_kala': _shraddhaKalaPayload(today),
      });
    }

    final categoryOrder = {
      for (final (index, key) in ShannavatiCatalog.nominalCounts.keys.indexed)
        key: index,
    };
    final sorted = pySortedBy<Map<String, Object?>, (int, String)>(
      memberships,
      (item) => (
        categoryOrder[pyStr(_or(_g(item, 'category'), ''))] ?? 999,
        pyStr(_or(_g(item, 'id'), '')),
      ),
      (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : pyStrCompare(a.$2, b.$2),
    );
    return {
      'is_shannavati_day': sorted.isNotEmpty,
      'source_profile': profile.value,
      'canonical_nominal_count': ShannavatiCatalog.nominalCount(),
      'canonical_category_counts':
          Map<String, int>.of(ShannavatiCatalog.nominalCounts),
      'membership_count_today': sorted.length,
      'memberships': sorted,
      'counting_note':
          '96 is the canonical nominal taxonomy; runtime manifestations '
              'are not truncated to 96 physical dates.',
    };
  }

  static List<Object?> _list(Object? v) {
    if (v is List) {
      return List<Object?>.of(v);
    }
    if (v is String) {
      return [for (final r in v.runes) String.fromCharCode(r)];
    }
    if (v is Map) {
      return List<Object?>.of(v.keys);
    }
    throw PyTypeError("'${pyTypeName(v)}' object is not iterable");
  }

  Map<String, Object?>? _matchTithiRuleOnDate(
    PyDateTime date,
    Map<String, Object?> today,
    Map<String, Object?> tomorrow,
    Map<String, Object?>? yesterday,
    SnapshotFetcher? fetchHistoricalSnapshot,
    Map<String, Object?> rule,
    String name,
  ) {
    if (!_monthMatches(rule, today)) {
      return null;
    }
    final karmakala = pyStr(
      _or(
        _g(rule, 'karmakala'),
        _g(rule, 'paksha') == 'Krishna' ? 'aparahna' : 'purvahna',
      ),
    );
    final engineRule = <String, Object?>{
      'type': 'tithi',
      'resolver': 'classical',
      'paksha': pyStr(_or(_g(rule, 'paksha'), 'Shukla')),
      'tithi': pyIntAny(_or(_g(rule, 'tithi'), 0)),
      'karmakala_type': karmakala,
      'strict_karmakala': true,
      'vriddhi_preference': 'first',
      'kshaya_preference': 'merged_host_day',
    };
    if (pyTruthy(_g(rule, 'darsha_amavasya_aparahna_table', false))) {
      engineRule['darsha_amavasya_aparahna_table'] = true;
    }
    final resolved = festivalRuleEngine.resolveMajorFestival(
      name,
      engineRule,
      date,
      today,
      tomorrow,
      fetchHistoricalSnapshot,
    );
    if (resolved != null && _g(resolved, 'observance_date') == _iso(date)) {
      return resolved;
    }
    if (yesterday == null) {
      return null;
    }
    final resolvedYesterday = festivalRuleEngine.resolveMajorFestival(
      name,
      engineRule,
      _addDays(date, -1),
      yesterday,
      today,
      fetchHistoricalSnapshot,
    );
    if (resolvedYesterday != null &&
        _g(resolvedYesterday, 'observance_date') == _iso(date)) {
      return resolvedYesterday;
    }
    return null;
  }

  bool _monthMatches(Map<String, Object?> rule, Map<String, Object?> details) {
    if (!rule.containsKey('month_amanta') &&
        !rule.containsKey('month_purnimanta')) {
      return true;
    }
    final calendar = _or(_g(details, 'Hindu_Calendar'), <String, Object?>{});
    final calendarType =
        pyStr(_or(_g(calendar, 'Calendar_Type'), 'amanta')).toLowerCase();
    final String actual;
    final String expected;
    if (calendarType == 'purnimanta') {
      actual = pyStr(
        _or(
          _or(
            _g(calendar, 'Month_Purnimanta_En'),
            _g(calendar, 'Month_Purnimanta'),
          ),
          '',
        ),
      );
      expected = pyStr(
        _or(_or(_g(rule, 'month_purnimanta'), _g(rule, 'month_amanta')), ''),
      );
    } else {
      actual = pyStr(
        _or(
          _or(_g(calendar, 'Month_Amanta_En'), _g(calendar, 'Month_Amanta')),
          '',
        ),
      );
      expected = pyStr(
        _or(_or(_g(rule, 'month_amanta'), _g(rule, 'month_purnimanta')), ''),
      );
    }
    return normalizeMonthName(actual) == normalizeMonthName(expected);
  }

  String _activeMonthName(
    Map<String, Object?> details, {
    bool preferAmanta = false,
  }) {
    final calendar = _or(_g(details, 'Hindu_Calendar'), <String, Object?>{});
    String amanta() => pyStr(
          _or(
            _or(_g(calendar, 'Month_Amanta_En'), _g(calendar, 'Month_Amanta')),
            '',
          ),
        );
    if (preferAmanta) {
      return amanta();
    }
    if (pyStr(_or(_g(calendar, 'Calendar_Type'), 'amanta')).toLowerCase() ==
        'purnimanta') {
      return pyStr(
        _or(
          _or(
            _g(calendar, 'Month_Purnimanta_En'),
            _g(calendar, 'Month_Purnimanta'),
          ),
          '',
        ),
      );
    }
    return amanta();
  }

  Map<String, Object?> _membership(
    String membershipId,
    ShannavatiCategory category,
    String label,
    Map<String, Object?> resolution,
    Map<String, Object?> today,
    ShannavatiTraditionProfile profile, [
    Map<String, Object?>? extra,
  ]) {
    final payload = <String, Object?>{
      'id': membershipId,
      'category': category.value,
      'label': label,
      'date': pyStr(_or(_g(resolution, 'observance_date'), '')),
      'source_profile': profile.value,
      'nimitta': <String, Object?>{
        'type': 'tithi',
        'paksha': _g(resolution, 'paksha'),
        'tithi': _g(resolution, 'required_tithi'),
        'target_start_jd': _g(resolution, 'target_tithi_start_jd'),
        'target_end_jd': _g(resolution, 'target_tithi_end_jd'),
        'karmakala_type': _g(resolution, 'karmakala_type'),
        'winning_overlap_seconds': _g(
          _or(_g(resolution, 'decision'), <String, Object?>{}),
          'winning_window_overlap_seconds',
        ),
      },
      'shraddha_kala': _shraddhaKalaPayload(today),
    };
    payload.addAll(extra ?? const {});
    return payload;
  }

  Map<String, Object?> _shraddhaKalaPayload(Map<String, Object?> details) => {
        'kutapa': <String, Object?>{
          'name': 'Kutapa (muhurta 8)',
          ...shraddhaKala.kutapa(details),
        },
        'rauhina': <String, Object?>{
          'name': 'Rauhina (muhurta 9)',
          ...shraddhaKala.rauhina(details),
        },
        'aparahna': <String, Object?>{
          'name': 'Aparāhna (muhurtas 10–12)',
          ...shraddhaKala.aparahna(details),
        },
        'kutapa_to_aparahna_end': <String, Object?>{
          'name': 'Shraddha span (muhurtas 8–12)',
          ...shraddhaKala.shraddhaMuhurtaPanchaka(details),
        },
      };

  Map<String, double>? _resolveYogaOnDate(
    int targetIndex,
    PyDateTime date,
    Map<String, Object?> today,
    Map<String, Object?> tomorrow,
    Map<String, Object?>? yesterday,
  ) {
    final todayAparahna = shraddhaKala.aparahna(today);
    final yesterdayAparahna =
        yesterday != null ? shraddhaKala.aparahna(yesterday) : null;
    final tomorrowAparahna = shraddhaKala.aparahna(tomorrow);
    for (final window in _list(_or(_g(today, 'Yoga_Windows'), <Object?>[]))) {
      if (pyIntAny(_g(window, 'index', -1)) != targetIndex) {
        continue;
      }
      final start = pyFloatOf(_or(_g(window, 'start_jd'), 0.0));
      final end = pyFloatOf(_or(_g(window, 'end_jd'), 0.0));
      if (end <= start) {
        continue;
      }
      final todayOverlap = _overlapSeconds(start, end, todayAparahna);
      if (todayOverlap <= 0.0) {
        continue;
      }
      final yesterdayOverlap = yesterdayAparahna == null
          ? 0.0
          : _overlapSeconds(start, end, yesterdayAparahna);
      final tomorrowOverlap = _overlapSeconds(start, end, tomorrowAparahna);
      if (yesterdayOverlap >= todayOverlap - 1e-6) {
        continue;
      }
      if (tomorrowOverlap > todayOverlap + 1e-6) {
        continue;
      }
      return {
        'start_jd': start,
        'end_jd': end,
        'today_overlap_seconds': todayOverlap,
      };
    }
    return null;
  }

  bool _hasEarlierAshtakaAnchor(
    PyDateTime candidateDate,
    Map<String, Object?>? candidateYesterday,
    Map<String, Object?> candidateToday,
    SnapshotFetcher? fetchHistoricalSnapshot,
    Map<String, Object?> rule,
    String name,
  ) {
    if (candidateYesterday == null || fetchHistoricalSnapshot == null) {
      return false;
    }
    final previousDate = _addDays(candidateDate, -1);
    final previousPrevious =
        fetchHistoricalSnapshot(_addDays(previousDate, -1));
    if (previousPrevious.isEmpty) {
      return false;
    }
    final previousResolution = _matchTithiRuleOnDate(
      previousDate,
      candidateYesterday,
      candidateToday,
      previousPrevious,
      fetchHistoricalSnapshot,
      rule,
      name,
    );
    return previousResolution != null &&
        _g(previousResolution, 'observance_date') == _iso(previousDate);
  }

  static double _overlapSeconds(
    double start,
    double end,
    Map<String, double> window,
  ) =>
      pyMax(
        0,
        (pyMin(end, _k(window, 'end_jd')! as double) -
                pyMax(start, _k(window, 'start_jd')! as double)) *
            86400.0,
      );

  static int? _resolvedSankrantiRashi(List<Object?> festivals) {
    for (final festival in festivals) {
      final basis = _or(_g(festival, 'calculation_basis'), <String, Object?>{});
      if (_g(basis, 'type') == 'solar_sankranti') {
        final rashi = _or(_g(basis, 'solar_rashi'), <String, Object?>{});
        if (rashi is String || rashi is List) {
          // `"index" in rashi` holds only for a matching member/substring, and
          // then `rashi["index"]` raises the TypeError the loop skips.
          continue;
        }
        if (rashi is! Map) {
          throw PyTypeError(
            "argument of type '${pyTypeName(rashi)}' is not iterable",
          );
        }
        if (rashi.containsKey('index')) {
          final int index;
          try {
            index = pyIntAny(rashi['index']);
          } on PyTypeError {
            continue;
          } on PyValueError {
            continue;
          }
          if (ShannavatiCatalog.sankrantis.containsKey(index)) {
            return index;
          }
        }
      }
    }
    return null;
  }

  Map<String, Object?>? _snapshotForDate(
    PyDateTime target,
    PyDateTime date,
    Map<String, Object?> today,
    Map<String, Object?> tomorrow,
    Map<String, Object?>? yesterday,
    SnapshotFetcher? fetchHistoricalSnapshot,
  ) {
    if (target == date) {
      return today;
    }
    if (target == _addDays(date, 1)) {
      return tomorrow;
    }
    if (target == _addDays(date, -1)) {
      return yesterday;
    }
    if (fetchHistoricalSnapshot == null) {
      return null;
    }
    return fetchHistoricalSnapshot(target);
  }

  static String _tithiLabel(int tithi) =>
      const {
        1: 'Pratipada',
        2: 'Dwitiya',
        3: 'Tritiya',
        4: 'Chaturthi',
        5: 'Panchami',
        6: 'Shashthi',
        7: 'Saptami',
        8: 'Ashtami',
        9: 'Navami',
        10: 'Dashami',
        11: 'Ekadashi',
        12: 'Dwadashi',
        13: 'Trayodashi',
        14: 'Chaturdashi',
        15: 'Amavasya',
      }[tithi] ??
      'Tithi $tithi';

  static const Map<String, String> _replacements = {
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

  /// `_normalize_month_name`, exposed for parity tests.
  static String normalizeMonthName(String month) {
    var m = pyStrip(month);
    if (m.isEmpty) {
      return '';
    }
    m = m.replaceAll(_parenSuffix, '');
    for (final e in _replacements.entries) {
      m = m.replaceAll(e.key, e.value);
    }
    final normalized = m.replaceAll(_nonAsciiLetter, '').toLowerCase();
    return const {'ashwin': 'ashvina', 'ashwina': 'ashvina'}[normalized] ??
        normalized;
  }
}
