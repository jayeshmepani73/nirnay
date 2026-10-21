import 'dart:math' as math;

/// Nominal Ṣaṇṇavati category. [value] matches the PHP enum string.
enum ShannavatiCategory {
  amavasya('amavasya'),
  yugadi('yugadi'),
  manvadi('manvadi'),
  sankranti('sankranti'),
  vaidhriti('vaidhriti'),
  vyatipata('vyatipata'),
  mahalaya('mahalaya'),
  ashtaka('ashtaka'),
  anvashtaka('anvashtaka'),
  purvedyu('purvedyu');

  const ShannavatiCategory(this.value);

  final String value;
}

/// Dharma-sindhu is the default. Modern-named swaps the Manvadi tithi table.
enum ShannavatiTraditionProfile {
  dharmaSindhu('dharma_sindhu'),
  modernNamed('modern_named');

  const ShannavatiTraditionProfile(this.value);

  final String value;
}

/// Day snapshot loader used when Ashtaka anchoring steps outside today/tomorrow.
typedef HistoricalSnapshotFetcher = Map<String, dynamic>? Function(
    DateTime date);

/// Optional stand-in for `FestivalRuleEngine::resolveMajorFestival`.
///
/// The default matcher only covers the classical tithi path Shannavati calls
/// (strict karmakala, vriddhi first, kshaya merged host day, Darsha Aparahna).
typedef ShannavatiTithiResolver = Map<String, dynamic>? Function(
  String name,
  Map<String, dynamic> rule,
  DateTime date,
  Map<String, dynamic> today,
  Map<String, dynamic> tomorrow,
  HistoricalSnapshotFetcher? fetchHistoricalSnapshot,
);

/// Canonical 96-slot taxonomy. Runtime rows are not forced to 96 dates.
class ShannavatiCatalog {
  const ShannavatiCatalog._();

  static const Map<String, int> nominalCounts = <String, int>{
    'amavasya': 12,
    'yugadi': 4,
    'manvadi': 14,
    'sankranti': 12,
    'vaidhriti': 12,
    'vyatipata': 12,
    'mahalaya': 15,
    'ashtaka': 5,
    'anvashtaka': 5,
    'purvedyu': 5,
  };

  static const List<String> amavasyaMonths = <String>[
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

  /// Public Yoga_Windows indices are 1-based.
  static const Map<String, int> nityaYogaWindowIndices = <String, int>{
    'vyatipata': 17,
    'vaidhriti': 27,
  };

  static const Map<int, Map<String, String>> sankrantis =
      <int, Map<String, String>>{
    0: <String, String>{'key': 'mesha', 'name': 'Mesha Sankranti'},
    1: <String, String>{'key': 'vrishabha', 'name': 'Vrishabha Sankranti'},
    2: <String, String>{'key': 'mithuna', 'name': 'Mithuna Sankranti'},
    3: <String, String>{'key': 'karka', 'name': 'Karka Sankranti'},
    4: <String, String>{'key': 'simha', 'name': 'Simha Sankranti'},
    5: <String, String>{'key': 'kanya', 'name': 'Kanya Sankranti'},
    6: <String, String>{'key': 'tula', 'name': 'Tula Sankranti'},
    7: <String, String>{'key': 'vrischika', 'name': 'Vrischika Sankranti'},
    8: <String, String>{'key': 'dhanu', 'name': 'Dhanu Sankranti'},
    9: <String, String>{'key': 'makara', 'name': 'Makara Sankranti'},
    10: <String, String>{'key': 'kumbha', 'name': 'Kumbha Sankranti'},
    11: <String, String>{'key': 'meena', 'name': 'Meena Sankranti'},
  };

  static const List<Map<String, Object>> yugadiDharmaSindhu =
      <Map<String, Object>>[
    <String, Object>{
      'id': 'shannavati.yugadi.kartika_shukla_navami',
      'label': 'Krita/Satya Yugadi Shraddha',
      'aliases': <String>[
        'Sata Yuga Diwas',
        'Satya Yuga Diwas',
        'Krita Yuga Diwas',
        'Akshaya Navami',
      ],
      'month_amanta': 'Kartika',
      'month_purnimanta': 'Kartika',
      'paksha': 'Shukla',
      'tithi': 9,
      'karmakala': 'purvahna',
    },
    <String, Object>{
      'id': 'shannavati.yugadi.vaishakha_shukla_tritiya',
      'label': 'Treta Yugadi Shraddha',
      'aliases': <String>['Treta Yuga Diwas', 'Akshaya Tritiya'],
      'month_amanta': 'Vaishakha',
      'month_purnimanta': 'Vaishakha',
      'paksha': 'Shukla',
      'tithi': 3,
      'karmakala': 'purvahna',
    },
    <String, Object>{
      'id': 'shannavati.yugadi.maghakrishna_amavasya',
      'label': 'Magha Krishna Amavasya Yugadi Shraddha',
      'aliases': <String>[
        'Dwapara Yuga Diwas',
        'Dvapara Yugadi',
        'Mauni Amavasya',
      ],
      'month_amanta': 'Magha',
      'month_purnimanta': 'Phalguna',
      'paksha': 'Krishna',
      'tithi': 15,
      'karmakala': 'aparahna',
    },
    <String, Object>{
      'id': 'shannavati.yugadi.bhadrapada_krishna_trayodashi',
      'label': 'Bhadrapada Krishna Trayodashi Yugadi Shraddha',
      'aliases': <String>['Kali Yuga Diwas', 'Kali Yugadi'],
      'month_amanta': 'Bhadrapada',
      'month_purnimanta': 'Ashvina',
      'paksha': 'Krishna',
      'tithi': 13,
      'karmakala': 'aparahna',
    },
  ];

  static const List<Map<String, Object>> manvadiDharmaSindhu =
      <Map<String, Object>>[
    <String, Object>{
      'id': 'shannavati.manvadi.01',
      'label': 'Manvadi Shraddha - Chaitra Shukla Tritiya',
      'aliases': <String>['Swayambhuva Manvadi'],
      'month_amanta': 'Chaitra',
      'month_purnimanta': 'Chaitra',
      'paksha': 'Shukla',
      'tithi': 3,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.02',
      'label': 'Manvadi Shraddha - Chaitra Purnima',
      'aliases': <String>['Swarochisha Manvadi'],
      'month_amanta': 'Chaitra',
      'month_purnimanta': 'Chaitra',
      'paksha': 'Shukla',
      'tithi': 15,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.03',
      'label': 'Manvadi Shraddha - Jyeshtha Purnima',
      'aliases': <String>['Vaivaswata Manvadi'],
      'month_amanta': 'Jyeshtha',
      'month_purnimanta': 'Jyeshtha',
      'paksha': 'Shukla',
      'tithi': 15,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.04',
      'label': 'Manvadi Shraddha - Ashadha Shukla Dashami',
      'aliases': <String>['Raivata Manvadi'],
      'month_amanta': 'Ashadha',
      'month_purnimanta': 'Ashadha',
      'paksha': 'Shukla',
      'tithi': 10,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.05',
      'label': 'Manvadi Shraddha - Ashadha Purnima',
      'aliases': <String>['Chakshusha Manvadi'],
      'month_amanta': 'Ashadha',
      'month_purnimanta': 'Ashadha',
      'paksha': 'Shukla',
      'tithi': 15,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.06',
      'label': 'Manvadi Shraddha - Shravana Krishna Ashtami',
      'aliases': <String>[
        'Indra Savarni Manvadi',
        'Bhadrapada Krishna Ashtami Manvadi',
      ],
      'month_amanta': 'Shravana',
      'month_purnimanta': 'Bhadrapada',
      'paksha': 'Krishna',
      'tithi': 8,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.07',
      'label': 'Manvadi Shraddha - Bhadrapada Shukla Tritiya',
      'aliases': <String>['Rudra Savarni Manvadi'],
      'month_amanta': 'Bhadrapada',
      'month_purnimanta': 'Bhadrapada',
      'paksha': 'Shukla',
      'tithi': 3,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.08',
      'label': 'Manvadi Shraddha - Ashvina Shukla Navami',
      'aliases': <String>['Daksha Savarni Manvadi'],
      'month_amanta': 'Ashvina',
      'month_purnimanta': 'Ashvina',
      'paksha': 'Shukla',
      'tithi': 9,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.09',
      'label': 'Manvadi Shraddha - Kartika Shukla Dwadashi',
      'aliases': <String>['Tamasa Manvadi'],
      'month_amanta': 'Kartika',
      'month_purnimanta': 'Kartika',
      'paksha': 'Shukla',
      'tithi': 12,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.10',
      'label': 'Manvadi Shraddha - Kartika Purnima',
      'aliases': <String>['Uttama Manvadi'],
      'month_amanta': 'Kartika',
      'month_purnimanta': 'Kartika',
      'paksha': 'Shukla',
      'tithi': 15,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.11',
      'label': 'Manvadi Shraddha - Pausha Shukla Ekadashi',
      'aliases': <String>['Dharma Savarni Manvadi'],
      'month_amanta': 'Pausha',
      'month_purnimanta': 'Pausha',
      'paksha': 'Shukla',
      'tithi': 11,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.12',
      'label': 'Manvadi Shraddha - Magha Shukla Saptami',
      'aliases': <String>['Brahma Savarni Manvadi'],
      'month_amanta': 'Magha',
      'month_purnimanta': 'Magha',
      'paksha': 'Shukla',
      'tithi': 7,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.13',
      'label': 'Manvadi Shraddha - Phalguna Purnima',
      'aliases': <String>['Savarni Manvadi'],
      'month_amanta': 'Phalguna',
      'month_purnimanta': 'Phalguna',
      'paksha': 'Shukla',
      'tithi': 15,
    },
    <String, Object>{
      'id': 'shannavati.manvadi.14',
      'label': 'Manvadi Shraddha - Phalguna Amavasya',
      'aliases': <String>['Phalguna Amavasya Manvadi'],
      'month_amanta': 'Phalguna',
      'month_purnimanta': 'Chaitra',
      'paksha': 'Krishna',
      'tithi': 15,
    },
  ];

  static const List<Map<String, String>> manvadiModernNamed =
      <Map<String, String>>[
    <String, String>{
      'name': 'Swayambhuva Manvadi',
      'month_amanta': 'Chaitra',
      'month_purnimanta': 'Chaitra',
      'paksha': 'Shukla',
      'tithi': '3',
    },
    <String, String>{
      'name': 'Swarochisha Manvadi',
      'month_amanta': 'Chaitra',
      'month_purnimanta': 'Chaitra',
      'paksha': 'Shukla',
      'tithi': '15',
    },
    <String, String>{
      'name': 'Vaivaswata Manvadi',
      'month_amanta': 'Jyeshtha',
      'month_purnimanta': 'Jyeshtha',
      'paksha': 'Shukla',
      'tithi': '15',
    },
    <String, String>{
      'name': 'Raivata Manvadi',
      'month_amanta': 'Ashadha',
      'month_purnimanta': 'Ashadha',
      'paksha': 'Shukla',
      'tithi': '10',
    },
    <String, String>{
      'name': 'Chakshusha Manvadi',
      'month_amanta': 'Ashadha',
      'month_purnimanta': 'Ashadha',
      'paksha': 'Shukla',
      'tithi': '15',
    },
    <String, String>{
      'name': 'Indra Savarni Manvadi',
      'month_amanta': 'Shravana',
      'month_purnimanta': 'Bhadrapada',
      'paksha': 'Krishna',
      'tithi': '8',
    },
    <String, String>{
      'name': 'Daiva Savarni Manvadi',
      'month_amanta': 'Shravana',
      'month_purnimanta': 'Bhadrapada',
      'paksha': 'Krishna',
      'tithi': '15',
    },
    <String, String>{
      'name': 'Rudra Savarni Manvadi',
      'month_amanta': 'Bhadrapada',
      'month_purnimanta': 'Bhadrapada',
      'paksha': 'Shukla',
      'tithi': '3',
    },
    <String, String>{
      'name': 'Daksha Savarni Manvadi',
      'month_amanta': 'Ashvina',
      'month_purnimanta': 'Ashvina',
      'paksha': 'Shukla',
      'tithi': '9',
    },
    <String, String>{
      'name': 'Tamasa Manvadi',
      'month_amanta': 'Kartika',
      'month_purnimanta': 'Kartika',
      'paksha': 'Shukla',
      'tithi': '12',
    },
    <String, String>{
      'name': 'Uttama Manvadi',
      'month_amanta': 'Kartika',
      'month_purnimanta': 'Kartika',
      'paksha': 'Shukla',
      'tithi': '15',
    },
    <String, String>{
      'name': 'Dharma Savarni Manvadi',
      'month_amanta': 'Pausha',
      'month_purnimanta': 'Pausha',
      'paksha': 'Shukla',
      'tithi': '11',
    },
    <String, String>{
      'name': 'Brahma Savarni Manvadi',
      'month_amanta': 'Magha',
      'month_purnimanta': 'Magha',
      'paksha': 'Shukla',
      'tithi': '7',
    },
    <String, String>{
      'name': 'Savarni Manvadi',
      'month_amanta': 'Phalguna',
      'month_purnimanta': 'Phalguna',
      'paksha': 'Shukla',
      'tithi': '15',
    },
  ];

  static const List<Map<String, String>> ashtakaMonths = <Map<String, String>>[
    <String, String>{
      'key': 'bhadrapada',
      'name': 'Bhadrapada',
      'month_amanta': 'Bhadrapada',
      'month_purnimanta': 'Ashvina',
    },
    <String, String>{
      'key': 'margashirsha',
      'name': 'Margashirsha',
      'month_amanta': 'Margashirsha',
      'month_purnimanta': 'Pausha',
    },
    <String, String>{
      'key': 'pausha',
      'name': 'Pausha',
      'month_amanta': 'Pausha',
      'month_purnimanta': 'Magha',
    },
    <String, String>{
      'key': 'magha',
      'name': 'Magha',
      'month_amanta': 'Magha',
      'month_purnimanta': 'Phalguna',
    },
    <String, String>{
      'key': 'phalguna',
      'name': 'Phalguna',
      'month_amanta': 'Phalguna',
      'month_purnimanta': 'Chaitra',
    },
  ];

  static int nominalCount() {
    var sum = 0;
    for (final value in nominalCounts.values) {
      sum += value;
    }
    return sum;
  }

  /// Stable catalogue IDs. Vyatipata/Vaidhriti slots are taxonomy only.
  static List<String> nominalCanonicalIds() {
    final ids = <String>[];
    for (final month in amavasyaMonths) {
      ids.add('shannavati.amavasya.${month.toLowerCase()}');
    }
    for (final rule in yugadiDharmaSindhu) {
      ids.add(rule['id']! as String);
    }
    for (final rule in manvadiDharmaSindhu) {
      ids.add(rule['id']! as String);
    }
    for (final rule in sankrantis.values) {
      ids.add('shannavati.sankranti.${rule['key']}');
    }
    for (var i = 1; i <= 12; i++) {
      final slot = i.toString().padLeft(2, '0');
      ids.add('shannavati.vaidhriti.nominal.$slot');
      ids.add('shannavati.vyatipata.nominal.$slot');
    }
    for (var i = 1; i <= 15; i++) {
      ids.add('shannavati.mahalaya.${i.toString().padLeft(2, '0')}');
    }
    for (final month in ashtakaMonths) {
      ids.add('shannavati.ashtaka.${month['key']}');
      ids.add('shannavati.anvashtaka.${month['key']}');
      ids.add('shannavati.purvedyu.${month['key']}');
    }
    return ids;
  }

  static List<Map<String, dynamic>> manvadiRules(
    ShannavatiTraditionProfile profile,
  ) {
    if (profile == ShannavatiTraditionProfile.dharmaSindhu) {
      return <Map<String, dynamic>>[
        for (final rule in manvadiDharmaSindhu) _objectMap(rule),
      ];
    }

    return <Map<String, dynamic>>[
      for (var index = 0; index < manvadiModernNamed.length; index++)
        <String, dynamic>{
          'id': 'shannavati.manvadi.${(index + 1).toString().padLeft(2, '0')}',
          'label': manvadiModernNamed[index]['name'],
          'aliases': <String>[manvadiModernNamed[index]['name']!],
          'name': manvadiModernNamed[index]['name'],
          'month_amanta': manvadiModernNamed[index]['month_amanta'],
          'month_purnimanta': manvadiModernNamed[index]['month_purnimanta'],
          'paksha': manvadiModernNamed[index]['paksha'],
          'tithi': int.parse(manvadiModernNamed[index]['tithi']!),
        },
    ];
  }
}

List<String> nominalCanonicalIds() => ShannavatiCatalog.nominalCanonicalIds();

int nominalShannavatiCount() => ShannavatiCatalog.nominalCount();

Map<String, int> nominalCategoryCounts() =>
    Map<String, int>.from(ShannavatiCatalog.nominalCounts);

/// Daylight split into fifteen equal muhurtas.
///
/// Kutapa is muhurta 8, Rauhina muhurta 9, fivefold Aparahna muhurtas 10–12,
/// and the shraddha panchaka is muhurtas 8–12.
class ShraddhaKalaCalculator {
  const ShraddhaKalaCalculator();

  Map<String, double> kutapa(Map<String, dynamic> details) {
    final parts = _dayParts(details);
    final sunrise = parts[0];
    final dayMuhurta = parts[2];
    return <String, double>{
      'start_jd': sunrise + (7.0 * dayMuhurta),
      'end_jd': sunrise + (8.0 * dayMuhurta),
    };
  }

  Map<String, double> rauhina(Map<String, dynamic> details) {
    final parts = _dayParts(details);
    final sunrise = parts[0];
    final dayMuhurta = parts[2];
    return <String, double>{
      'start_jd': sunrise + (8.0 * dayMuhurta),
      'end_jd': sunrise + (9.0 * dayMuhurta),
    };
  }

  /// Fivefold-day Aparahna = muhurtas 10–12.
  Map<String, double> aparahna(Map<String, dynamic> details) {
    final parts = _dayParts(details);
    final sunrise = parts[0];
    final dayMuhurta = parts[2];
    return <String, double>{
      'start_jd': sunrise + (9.0 * dayMuhurta),
      'end_jd': sunrise + (12.0 * dayMuhurta),
    };
  }

  /// Kutapa through the end of Aparahna = muhurtas 8–12.
  Map<String, double> shraddhaMuhurtaPanchaka(Map<String, dynamic> details) {
    final parts = _dayParts(details);
    final sunrise = parts[0];
    final dayMuhurta = parts[2];
    return <String, double>{
      'start_jd': sunrise + (7.0 * dayMuhurta),
      'end_jd': sunrise + (12.0 * dayMuhurta),
    };
  }

  List<double> _dayParts(Map<String, dynamic> details) {
    final ctx = _asStringKeyMap(details['Resolution_Context']);
    final sunrise = _asDouble(ctx['sunrise_jd']);
    final sunset = _asDouble(ctx['sunset_jd']);
    if (sunrise == null || sunset == null || sunset <= sunrise) {
      throw ArgumentError(
        'Shraddha kala requires valid sunrise_jd and sunset_jd.',
      );
    }
    return <double>[sunrise, sunset, (sunset - sunrise) / 15.0];
  }
}

class _AshtakaRole {
  const _AshtakaRole(this.category, this.suffix, this.label);

  final ShannavatiCategory category;
  final String suffix;
  final String label;
}

/// Resolves one civil date. Decision order matches `ShannavatiResolver`.
class ShannavatiResolver {
  ShannavatiResolver({
    ShraddhaKalaCalculator? shraddhaKala,
    ShannavatiTithiResolver? resolveTithiRule,
  })  : shraddhaKala = shraddhaKala ?? const ShraddhaKalaCalculator(),
        resolveTithiRule = resolveTithiRule ?? _resolveClassicalTithi;

  final ShraddhaKalaCalculator shraddhaKala;
  final ShannavatiTithiResolver resolveTithiRule;

  Map<String, dynamic> resolveForDate({
    required DateTime date,
    required Map<String, dynamic> today,
    required Map<String, dynamic> tomorrow,
    Map<String, dynamic>? yesterday,
    HistoricalSnapshotFetcher? fetchHistoricalSnapshot,
    Object profile = ShannavatiTraditionProfile.dharmaSindhu,
    List<dynamic> resolvedFestivals = const <dynamic>[],
    List<dynamic>? yogaWindows,
    Map<String, dynamic>? hinduCalendar,
  }) {
    final tradition = _parseProfile(profile);
    final workingToday = _overlayToday(
      today,
      yogaWindows: yogaWindows,
      hinduCalendar: hinduCalendar,
    );
    final memberships = <Map<String, dynamic>>[];
    final dateStr = _dateKey(date);

    final amavasyaResolution = _matchTithiRuleOnDate(
      date: date,
      today: workingToday,
      tomorrow: tomorrow,
      yesterday: yesterday,
      fetchHistoricalSnapshot: fetchHistoricalSnapshot,
      rule: <String, dynamic>{
        'paksha': 'Krishna',
        'tithi': 15,
        'karmakala': 'aparahna',
        'darsha_amavasya_aparahna_table': true,
      },
      name: 'Shannavati Amavasya',
      resolveTithi: resolveTithiRule,
    );
    if (amavasyaResolution != null) {
      final month = _activeMonthName(workingToday, preferAmanta: true);
      final monthKey = _normalizeMonthName(month);
      if (monthKey.isNotEmpty) {
        final calendar = _calendarOf(workingToday);
        memberships.add(
          _membership(
            id: 'shannavati.amavasya.$monthKey',
            category: ShannavatiCategory.amavasya,
            label: '$month Amavasya Shraddha',
            resolution: amavasyaResolution,
            today: workingToday,
            profile: tradition,
            extra: <String, dynamic>{
              'canonical_month': month,
              'month_kind': _phpBool(_calendarValue(calendar, const <String>[
                'Is_Adhika',
                'is_adhika',
              ]))
                  ? 'adhika'
                  : 'nija',
            },
          ),
        );
      }
    }

    for (final rawRule in ShannavatiCatalog.yugadiDharmaSindhu) {
      final rule = _objectMap(rawRule);
      final resolution = _matchTithiRuleOnDate(
        date: date,
        today: workingToday,
        tomorrow: tomorrow,
        yesterday: yesterday,
        fetchHistoricalSnapshot: fetchHistoricalSnapshot,
        rule: rule,
        name: (rule['label'] ?? '').toString(),
        resolveTithi: resolveTithiRule,
      );
      if (resolution != null) {
        memberships.add(
          _membership(
            id: (rule['id'] ?? '').toString(),
            category: ShannavatiCategory.yugadi,
            label: (rule['label'] ?? '').toString(),
            resolution: resolution,
            today: workingToday,
            profile: tradition,
            extra: <String, dynamic>{'aliases': _stringList(rule['aliases'])},
          ),
        );
      }
    }

    for (final rawRule in ShannavatiCatalog.manvadiRules(tradition)) {
      final rule = Map<String, dynamic>.from(rawRule);
      rule['karmakala'] =
          (rule['paksha'] ?? 'Shukla') == 'Krishna' ? 'aparahna' : 'purvahna';
      final resolution = _matchTithiRuleOnDate(
        date: date,
        today: workingToday,
        tomorrow: tomorrow,
        yesterday: yesterday,
        fetchHistoricalSnapshot: fetchHistoricalSnapshot,
        rule: rule,
        name: (rule['label'] ?? 'Manvadi Shraddha').toString(),
        resolveTithi: resolveTithiRule,
      );
      if (resolution != null) {
        memberships.add(
          _membership(
            id: (rule['id'] ?? '').toString(),
            category: ShannavatiCategory.manvadi,
            label: (rule['label'] ?? 'Manvadi Shraddha').toString(),
            resolution: resolution,
            today: workingToday,
            profile: tradition,
            extra: <String, dynamic>{'aliases': _stringList(rule['aliases'])},
          ),
        );
      }
    }

    final sankrantiRashi = _resolvedSankrantiRashi(resolvedFestivals);
    if (sankrantiRashi != null &&
        ShannavatiCatalog.sankrantis.containsKey(sankrantiRashi)) {
      final sankranti = ShannavatiCatalog.sankrantis[sankrantiRashi]!;
      final todayCtx = _asStringKeyMap(workingToday['Resolution_Context']);
      final yesterdayCtx = _asStringKeyMap(yesterday?['Resolution_Context']);
      final label = '${sankranti['name']} Shraddha';
      memberships.add(<String, dynamic>{
        'id': 'shannavati.sankranti.${sankranti['key']}',
        'category': ShannavatiCategory.sankranti.value,
        'name': label,
        'label': label,
        'date': dateStr,
        'source_profile': tradition.value,
        'nimitta': <String, dynamic>{
          'type': 'solar_sankranti',
          'rashi_index': sankrantiRashi,
          'sankranti_jd':
              todayCtx['sankranti_jd'] ?? yesterdayCtx['sankranti_jd'],
        },
        'shraddha_kala': _shraddhaKalaPayload(workingToday),
      });
    }

    for (final yogaRule in <Map<String, Object>>[
      <String, Object>{
        'index': ShannavatiCatalog.nityaYogaWindowIndices['vyatipata']!,
        'name': 'Vyatipata',
        'category': ShannavatiCategory.vyatipata,
      },
      <String, Object>{
        'index': ShannavatiCatalog.nityaYogaWindowIndices['vaidhriti']!,
        'name': 'Vaidhriti',
        'category': ShannavatiCategory.vaidhriti,
      },
    ]) {
      final yoga = _resolveYogaOnDate(
        targetIndex: yogaRule['index']! as int,
        today: workingToday,
        tomorrow: tomorrow,
        yesterday: yesterday,
      );
      if (yoga == null) {
        continue;
      }
      final category = yogaRule['category']! as ShannavatiCategory;
      final yogaName = yogaRule['name']! as String;
      final label = '$yogaName Shraddha';
      memberships.add(<String, dynamic>{
        'id': 'shannavati.${category.value}.${dateStr.replaceAll('-', '')}',
        'category': category.value,
        'name': label,
        'label': label,
        'date': dateStr,
        'source_profile': tradition.value,
        'nominal_category_count':
            ShannavatiCatalog.nominalCounts[category.value],
        'nimitta': <String, dynamic>{
          'type': 'nitya_yoga',
          'yoga_index': yogaRule['index'],
          'yoga_name': yogaName,
          'start_jd': yoga['start_jd'],
          'end_jd': yoga['end_jd'],
          'aparahna_overlap_seconds': yoga['today_overlap_seconds'],
        },
        'shraddha_kala': _shraddhaKalaPayload(workingToday),
      });
    }

    for (var tithi = 1; tithi <= 15; tithi++) {
      final rule = <String, dynamic>{
        'id': 'shannavati.mahalaya.${tithi.toString().padLeft(2, '0')}',
        'label': 'Mahalaya ${_tithiLabel(tithi)} Shraddha',
        'month_amanta': 'Bhadrapada',
        'month_purnimanta': 'Ashvina',
        'paksha': 'Krishna',
        'tithi': tithi,
        'karmakala': 'aparahna',
        if (tithi == 15) 'darsha_amavasya_aparahna_table': true,
      };
      final resolution = _matchTithiRuleOnDate(
        date: date,
        today: workingToday,
        tomorrow: tomorrow,
        yesterday: yesterday,
        fetchHistoricalSnapshot: fetchHistoricalSnapshot,
        rule: rule,
        name: rule['label'] as String,
        resolveTithi: resolveTithiRule,
      );
      if (resolution != null) {
        memberships.add(
          _membership(
            id: rule['id'] as String,
            category: ShannavatiCategory.mahalaya,
            label: rule['label'] as String,
            resolution: resolution,
            today: workingToday,
            profile: tradition,
            extra: <String, dynamic>{'tithi': tithi},
          ),
        );
      }
    }

    for (final monthRule in ShannavatiCatalog.ashtakaMonths) {
      final ashtakaRule = <String, dynamic>{
        ...monthRule,
        'paksha': 'Krishna',
        'tithi': 8,
        'karmakala': 'aparahna',
      };
      final ashtakaName = '${monthRule['name']} Ashtaka Shraddha';
      DateTime? ashtakaDate;
      for (final candidate in <DateTime>[
        _shiftDays(date, -1),
        date,
        _shiftDays(date, 1),
      ]) {
        final candidateToday = _snapshotForDate(
          candidate,
          date,
          workingToday,
          tomorrow,
          yesterday,
          fetchHistoricalSnapshot,
        );
        final candidateTomorrow = _snapshotForDate(
          _shiftDays(candidate, 1),
          date,
          workingToday,
          tomorrow,
          yesterday,
          fetchHistoricalSnapshot,
        );
        final candidateYesterday = _snapshotForDate(
          _shiftDays(candidate, -1),
          date,
          workingToday,
          tomorrow,
          yesterday,
          fetchHistoricalSnapshot,
        );
        if (candidateToday == null || candidateTomorrow == null) {
          continue;
        }
        final resolution = _matchTithiRuleOnDate(
          date: candidate,
          today: candidateToday,
          tomorrow: candidateTomorrow,
          yesterday: candidateYesterday,
          fetchHistoricalSnapshot: fetchHistoricalSnapshot,
          rule: ashtakaRule,
          name: ashtakaName,
          resolveTithi: resolveTithiRule,
        );
        if (resolution == null) {
          continue;
        }
        if (_hasEarlierAshtakaAnchor(
          candidateDate: candidate,
          candidateYesterday: candidateYesterday,
          candidateToday: candidateToday,
          fetchHistoricalSnapshot: fetchHistoricalSnapshot,
          rule: ashtakaRule,
          name: ashtakaName,
          resolveTithi: resolveTithiRule,
        )) {
          continue;
        }
        ashtakaDate = candidate;
        break;
      }
      if (ashtakaDate == null) {
        continue;
      }

      _AshtakaRole? role;
      var delta = 0;
      if (_isSameDay(ashtakaDate, _shiftDays(date, 1))) {
        delta = 1;
        role = const _AshtakaRole(
          ShannavatiCategory.purvedyu,
          'purvedyu',
          'Purvedyu',
        );
      } else if (_isSameDay(ashtakaDate, date)) {
        delta = 0;
        role = const _AshtakaRole(
          ShannavatiCategory.ashtaka,
          'ashtaka',
          'Ashtaka',
        );
      } else if (_isSameDay(ashtakaDate, _shiftDays(date, -1))) {
        delta = -1;
        role = const _AshtakaRole(
          ShannavatiCategory.anvashtaka,
          'anvashtaka',
          'Anvashtaka',
        );
      }
      if (role == null) {
        continue;
      }

      final label = '${monthRule['name']} ${role.label} Shraddha';
      memberships.add(<String, dynamic>{
        'id': 'shannavati.${role.suffix}.${monthRule['key']}',
        'category': role.category.value,
        'name': label,
        'label': label,
        'date': dateStr,
        'source_profile': tradition.value,
        'anchor_ashtaka_date': _dateKey(ashtakaDate),
        'nimitta': <String, dynamic>{
          'type': role.suffix == 'ashtaka'
              ? 'krishna_ashtami_aparahna'
              : 'relative_to_resolved_ashtaka',
          'month_amanta': monthRule['month_amanta'],
          'month_purnimanta': monthRule['month_purnimanta'],
          'relative_days': delta == 1 ? -1 : (delta == -1 ? 1 : 0),
        },
        'shraddha_kala': _shraddhaKalaPayload(workingToday),
      });
    }

    final categoryOrder = <String, int>{
      for (var i = 0; i < ShannavatiCatalog.nominalCounts.length; i++)
        ShannavatiCatalog.nominalCounts.keys.elementAt(i): i,
    };
    memberships.sort((left, right) {
      final leftCategory = left['category']?.toString() ?? '';
      final rightCategory = right['category']?.toString() ?? '';
      final cmp = (categoryOrder[leftCategory] ?? 999).compareTo(
        categoryOrder[rightCategory] ?? 999,
      );
      if (cmp != 0) {
        return cmp;
      }
      return (left['id']?.toString() ?? '').compareTo(
        right['id']?.toString() ?? '',
      );
    });

    return <String, dynamic>{
      'is_shannavati_day': memberships.isNotEmpty,
      'source_profile': tradition.value,
      'canonical_nominal_count': ShannavatiCatalog.nominalCount(),
      'canonical_category_counts': nominalCategoryCounts(),
      'membership_count_today': memberships.length,
      'memberships': memberships,
      'counting_note':
          '96 is the canonical nominal taxonomy; runtime manifestations are not truncated to 96 physical dates.',
    };
  }

  Map<String, dynamic> _membership({
    required String id,
    required ShannavatiCategory category,
    required String label,
    required Map<String, dynamic> resolution,
    required Map<String, dynamic> today,
    required ShannavatiTraditionProfile profile,
    Map<String, dynamic> extra = const <String, dynamic>{},
  }) {
    final decision = _asStringKeyMap(resolution['decision']);
    return <String, dynamic>{
      'id': id,
      'category': category.value,
      'name': label,
      'label': label,
      'date': (resolution['observance_date'] ?? '').toString(),
      'source_profile': profile.value,
      'nimitta': <String, dynamic>{
        'type': 'tithi',
        'paksha': resolution['paksha'],
        'tithi': resolution['required_tithi'],
        'target_start_jd': resolution['target_tithi_start_jd'],
        'target_end_jd': resolution['target_tithi_end_jd'],
        'karmakala_type': resolution['karmakala_type'],
        'winning_overlap_seconds': decision['winning_window_overlap_seconds'],
      },
      'shraddha_kala': _shraddhaKalaPayload(today),
      ...extra,
    };
  }

  Map<String, dynamic> _shraddhaKalaPayload(Map<String, dynamic> details) =>
      <String, dynamic>{
        'kutapa': <String, dynamic>{
          'name': 'Kutapa (muhurta 8)',
          ...shraddhaKala.kutapa(details),
        },
        'rauhina': <String, dynamic>{
          'name': 'Rauhina (muhurta 9)',
          ...shraddhaKala.rauhina(details),
        },
        'aparahna': <String, dynamic>{
          'name': 'Aparāhna (muhurtas 10–12)',
          ...shraddhaKala.aparahna(details),
        },
        'kutapa_to_aparahna_end': <String, dynamic>{
          'name': 'Shraddha span (muhurtas 8–12)',
          ...shraddhaKala.shraddhaMuhurtaPanchaka(details),
        },
      };

  Map<String, dynamic>? _resolveYogaOnDate({
    required int targetIndex,
    required Map<String, dynamic> today,
    required Map<String, dynamic> tomorrow,
    Map<String, dynamic>? yesterday,
  }) {
    final todayAparahna = shraddhaKala.aparahna(today);
    final yesterdayAparahna =
        yesterday == null ? null : shraddhaKala.aparahna(yesterday);
    final tomorrowAparahna = shraddhaKala.aparahna(tomorrow);

    for (final raw in _asList(today['Yoga_Windows'])) {
      if (raw is! Map) {
        continue;
      }
      final window = _asStringKeyMap(raw);
      if ((_asInt(window['index']) ?? -1) != targetIndex) {
        continue;
      }
      final start = _asDouble(window['start_jd']) ?? 0.0;
      final end = _asDouble(window['end_jd']) ?? 0.0;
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
      return <String, dynamic>{
        'start_jd': start,
        'end_jd': end,
        'today_overlap_seconds': todayOverlap,
      };
    }
    return null;
  }
}

Map<String, dynamic> resolveShannavatiForDate({
  required DateTime date,
  required Map<String, dynamic> today,
  required Map<String, dynamic> tomorrow,
  Map<String, dynamic>? yesterday,
  HistoricalSnapshotFetcher? fetchHistoricalSnapshot,
  Object profile = ShannavatiTraditionProfile.dharmaSindhu,
  List<dynamic> resolvedFestivals = const <dynamic>[],
  List<dynamic>? yogaWindows,
  Map<String, dynamic>? hinduCalendar,
  ShannavatiTithiResolver? resolveTithiRule,
  ShraddhaKalaCalculator? shraddhaKala,
}) =>
    ShannavatiResolver(
      shraddhaKala: shraddhaKala,
      resolveTithiRule: resolveTithiRule,
    ).resolveForDate(
      date: date,
      today: today,
      tomorrow: tomorrow,
      yesterday: yesterday,
      fetchHistoricalSnapshot: fetchHistoricalSnapshot,
      profile: profile,
      resolvedFestivals: resolvedFestivals,
      yogaWindows: yogaWindows,
      hinduCalendar: hinduCalendar,
    );

Map<String, dynamic> _overlayToday(
  Map<String, dynamic> today, {
  List<dynamic>? yogaWindows,
  Map<String, dynamic>? hinduCalendar,
}) {
  if (yogaWindows == null && hinduCalendar == null) {
    return today;
  }
  final copy = Map<String, dynamic>.from(today);
  if (yogaWindows != null) {
    copy['Yoga_Windows'] = yogaWindows;
  }
  if (hinduCalendar != null) {
    copy['Hindu_Calendar'] = hinduCalendar;
  }
  return copy;
}

Map<String, dynamic>? _matchTithiRuleOnDate({
  required DateTime date,
  required Map<String, dynamic> today,
  required Map<String, dynamic> tomorrow,
  required Map<String, dynamic> rule,
  required String name,
  required ShannavatiTithiResolver resolveTithi,
  Map<String, dynamic>? yesterday,
  HistoricalSnapshotFetcher? fetchHistoricalSnapshot,
}) {
  if (!_monthMatches(rule, today)) {
    return null;
  }
  final karmakala = (rule['karmakala'] ??
          ((rule['paksha'] ?? '') == 'Krishna' ? 'aparahna' : 'purvahna'))
      .toString();
  final engineRule = <String, dynamic>{
    'type': 'tithi',
    'resolver': 'classical',
    'paksha': (rule['paksha'] ?? 'Shukla').toString(),
    'tithi': _asInt(rule['tithi']) ?? 0,
    'karmakala_type': karmakala,
    'strict_karmakala': true,
    'vriddhi_preference': 'first',
    'kshaya_preference': 'merged_host_day',
  };
  if (_phpBool(rule['darsha_amavasya_aparahna_table'])) {
    engineRule['darsha_amavasya_aparahna_table'] = true;
  }

  final resolved = resolveTithi(
    name,
    engineRule,
    date,
    today,
    tomorrow,
    fetchHistoricalSnapshot,
  );
  if (resolved != null &&
      resolved['observance_date']?.toString() == _dateKey(date)) {
    return resolved;
  }
  if (yesterday == null) {
    return null;
  }
  final resolvedYesterday = resolveTithi(
    name,
    engineRule,
    _shiftDays(date, -1),
    yesterday,
    today,
    fetchHistoricalSnapshot,
  );
  if (resolvedYesterday != null &&
      resolvedYesterday['observance_date']?.toString() == _dateKey(date)) {
    return resolvedYesterday;
  }
  return null;
}

bool _monthMatches(Map<String, dynamic> rule, Map<String, dynamic> details) {
  if (!rule.containsKey('month_amanta') &&
      !rule.containsKey('month_purnimanta')) {
    return true;
  }
  final calendar = _calendarOf(details);
  final calendarType = _firstPresent(calendar, const <String>[
    'Calendar_Type',
    'calendar_type',
  ]).toLowerCase();
  final String actual;
  final String expected;
  if (calendarType == 'purnimanta') {
    actual = _firstPresent(calendar, const <String>[
      'Month_Purnimanta_En',
      'Month_Purnimanta',
      'month_purnimanta_en',
      'month_purnimanta',
    ]);
    expected = _firstPresent(rule, const <String>[
      'month_purnimanta',
      'month_amanta',
    ]);
  } else {
    actual = _firstPresent(calendar, const <String>[
      'Month_Amanta_En',
      'Month_Amanta',
      'month_amanta_en',
      'month_amanta',
    ]);
    expected = _firstPresent(rule, const <String>[
      'month_amanta',
      'month_purnimanta',
    ]);
  }
  return _normalizeMonthName(actual) == _normalizeMonthName(expected);
}

String _activeMonthName(
  Map<String, dynamic> details, {
  bool preferAmanta = false,
}) {
  final calendar = _calendarOf(details);
  if (preferAmanta) {
    return _firstPresent(calendar, const <String>[
      'Month_Amanta_En',
      'Month_Amanta',
      'month_amanta_en',
      'month_amanta',
    ]);
  }
  final calendarType = _firstPresent(calendar, const <String>[
    'Calendar_Type',
    'calendar_type',
  ]).toLowerCase();
  if (calendarType == 'purnimanta') {
    return _firstPresent(calendar, const <String>[
      'Month_Purnimanta_En',
      'Month_Purnimanta',
      'month_purnimanta_en',
      'month_purnimanta',
    ]);
  }
  return _firstPresent(calendar, const <String>[
    'Month_Amanta_En',
    'Month_Amanta',
    'month_amanta_en',
    'month_amanta',
  ]);
}

bool _hasEarlierAshtakaAnchor({
  required DateTime candidateDate,
  required Map<String, dynamic> candidateToday,
  required Map<String, dynamic> rule,
  required String name,
  required ShannavatiTithiResolver resolveTithi,
  Map<String, dynamic>? candidateYesterday,
  HistoricalSnapshotFetcher? fetchHistoricalSnapshot,
}) {
  if (candidateYesterday == null || fetchHistoricalSnapshot == null) {
    return false;
  }
  final previousDate = _shiftDays(candidateDate, -1);
  final previousPrevious =
      fetchHistoricalSnapshot(_shiftDays(previousDate, -1));
  if (previousPrevious == null || previousPrevious.isEmpty) {
    return false;
  }
  final previousResolution = _matchTithiRuleOnDate(
    date: previousDate,
    today: candidateYesterday,
    tomorrow: candidateToday,
    yesterday: previousPrevious,
    fetchHistoricalSnapshot: fetchHistoricalSnapshot,
    rule: rule,
    name: name,
    resolveTithi: resolveTithi,
  );
  return previousResolution != null &&
      previousResolution['observance_date']?.toString() ==
          _dateKey(previousDate);
}

Map<String, dynamic>? _snapshotForDate(
  DateTime target,
  DateTime date,
  Map<String, dynamic> today,
  Map<String, dynamic> tomorrow,
  Map<String, dynamic>? yesterday,
  HistoricalSnapshotFetcher? fetchHistoricalSnapshot,
) {
  if (_isSameDay(target, date)) {
    return today;
  }
  if (_isSameDay(target, _shiftDays(date, 1))) {
    return tomorrow;
  }
  if (_isSameDay(target, _shiftDays(date, -1))) {
    return yesterday;
  }
  if (fetchHistoricalSnapshot == null) {
    return null;
  }
  return fetchHistoricalSnapshot(target);
}

int? _resolvedSankrantiRashi(List<dynamic> festivals) {
  for (final festival in festivals) {
    if (festival is! Map) {
      continue;
    }
    final basis = _asStringKeyMap(festival['calculation_basis']);
    if (basis['type'] != 'solar_sankranti') {
      continue;
    }
    final rashi = _asStringKeyMap(basis['solar_rashi']);
    final index = _asInt(rashi['index']);
    if (index != null && ShannavatiCatalog.sankrantis.containsKey(index)) {
      return index;
    }
  }

  for (final festival in festivals) {
    if (festival is Map) {
      final basis = _asStringKeyMap(festival['calculation_basis']);
      if (basis['type'] == 'solar_sankranti') {
        continue;
      }
    }
    final name = _festivalName(festival);
    if (name == null) {
      continue;
    }
    final index = _sankrantiIndexFromName(name);
    if (index != null) {
      return index;
    }
  }
  return null;
}

String? _festivalName(Object? festival) {
  if (festival is String) {
    final trimmed = festival.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  if (festival is Map) {
    final map = _asStringKeyMap(festival);
    for (final key in const <String>['name', 'festival_name', 'label']) {
      final value = map[key];
      if (value == null) {
        continue;
      }
      final text = value.toString().trim();
      if (text.isNotEmpty) {
        return text;
      }
    }
  }
  return null;
}

int? _sankrantiIndexFromName(String festivalName) {
  final compact = _normalizeMonthName(festivalName);
  if (compact.isEmpty ||
      (!compact.contains('sankranti') && !compact.contains('sankraman'))) {
    return null;
  }
  for (final entry in ShannavatiCatalog.sankrantis.entries) {
    final key = entry.value['key'] ?? '';
    final name = _normalizeMonthName(entry.value['name'] ?? '');
    if (name.isNotEmpty && compact.contains(name)) {
      return entry.key;
    }
    if (key.isNotEmpty && compact.contains(key)) {
      return entry.key;
    }
    if (key.endsWith('a') &&
        key.length > 1 &&
        compact.contains(key.substring(0, key.length - 1))) {
      return entry.key;
    }
  }
  return null;
}

double _overlapSeconds(
  double start,
  double end,
  Map<String, double> window,
) {
  final overlap =
      math.min(end, window['end_jd']!) - math.max(start, window['start_jd']!);
  return overlap > 0 ? overlap * 86400.0 : 0.0;
}

String _tithiLabel(int tithi) {
  const labels = <int, String>{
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
  };
  return labels[tithi] ?? 'Tithi $tithi';
}

Map<String, dynamic>? _resolveClassicalTithi(
  String name,
  Map<String, dynamic> rule,
  DateTime date,
  Map<String, dynamic> today,
  Map<String, dynamic> tomorrow,
  HistoricalSnapshotFetcher? _,
) {
  final ctxToday = _normalizedContext(today, tomorrow);
  final ctxTomorrow = _normalizedContext(tomorrow, null);
  if (ctxToday == null || ctxTomorrow == null) {
    return null;
  }

  final paksha = (rule['paksha'] ?? 'Shukla').toString();
  final configuredTithi = _asInt(rule['tithi']) ?? 0;
  if (configuredTithi <= 0) {
    return null;
  }
  final intervals = _deriveTargetIntervals(
    <int>[configuredTithi],
    paksha,
    _asInt(ctxToday['tithi_index_abs']) ?? 0,
    _asInt(ctxTomorrow['tithi_index_abs']) ?? 0,
    ctxToday,
    ctxTomorrow,
  );
  if (intervals.isEmpty) {
    return null;
  }

  final karmakalaType = _normalizeKarmakala(
    (rule['karmakala_type'] ?? rule['karmakala'] ?? 'sunrise').toString(),
  );
  final vriddhiPreference = (rule['vriddhi_preference'] ??
          (karmakalaType == 'sunrise' ? 'first' : 'last'))
      .toString();
  final kshayaPreference = (rule['kshaya_preference'] ?? 'first').toString();
  final strict = rule.containsKey('strict_karmakala')
      ? _phpBool(rule['strict_karmakala'])
      : karmakalaType != 'sunrise';
  final requireSunrise = _phpBool(rule['require_sunrise_vyapini']);
  final darsha = _phpBool(rule['darsha_amavasya_aparahna_table']);
  final calendarType = _firstPresent(_calendarOf(today), const <String>[
    'Calendar_Type',
    'calendar_type',
  ]).toLowerCase();

  Map<String, dynamic>? best;
  for (final spec in intervals) {
    final interval = _asStringKeyMap(spec['interval']);
    final startJd = _asDouble(interval['start_jd']);
    final endJd = _asDouble(interval['end_jd']);
    if (startJd == null || endJd == null) {
      continue;
    }
    final bounds = <String, double>{'start_jd': startJd, 'end_jd': endJd};
    final sunriseToday = _asDouble(ctxToday['sunrise_jd'])!;
    final sunriseTomorrow = _asDouble(ctxTomorrow['sunrise_jd'])!;
    final atSunriseToday = _pointIn(sunriseToday, bounds);
    final atSunriseTomorrow = _pointIn(sunriseTomorrow, bounds);
    final vriddhi = atSunriseToday && atSunriseTomorrow;
    final kshaya = !atSunriseToday && !atSunriseTomorrow;
    final candidates = <Map<String, dynamic>>[
      _buildCandidate(
        day: date,
        dayOffset: 0,
        ctx: ctxToday,
        interval: bounds,
        karmakalaType: karmakalaType,
        requireSunriseVyapini: requireSunrise,
      ),
      _buildCandidate(
        day: _shiftDays(date, 1),
        dayOffset: 1,
        ctx: ctxTomorrow,
        interval: bounds,
        karmakalaType: karmakalaType,
        requireSunriseVyapini: requireSunrise,
      ),
    ];

    Map<String, dynamic>? winner;
    if (darsha) {
      winner = _resolveDarshaAmavasya(candidates);
      if (winner == null) {
        continue;
      }
    } else {
      final eligible = <Map<String, dynamic>>[
        for (final candidate in candidates)
          if (candidate['target_during_observance'] == true) candidate,
      ];
      if (eligible.isEmpty) {
        continue;
      }
      var filtered = eligible;
      if (strict) {
        final atKala = <Map<String, dynamic>>[
          for (final candidate in filtered)
            if (candidate['target_at_karmakala'] == true) candidate,
        ];
        if (atKala.isEmpty && _phpBool(rule['require_karmakala_match'])) {
          continue;
        }
        if (atKala.isNotEmpty) {
          filtered = atKala;
        }
      }
      if (filtered.isEmpty) {
        continue;
      }
      filtered.sort(
        (left, right) => _compareCandidates(
          left,
          right,
          vriddhi: vriddhi,
          kshaya: kshaya,
          vriddhiPreference: vriddhiPreference,
          kshayaPreference: kshayaPreference,
        ),
      );
      winner = filtered.first;
    }

    final resolution = <String, dynamic>{
      'festival_name': name,
      'required_tithi': spec['tithi'],
      'paksha': paksha,
      'calendar_type': calendarType.isEmpty ? 'amanta' : calendarType,
      'karmakala_type': karmakalaType,
      'target_tithi_start_jd': startJd,
      'target_tithi_end_jd': endJd,
      'observance_date': winner['date'],
      'score': winner['score'],
      'winner': winner,
      'decision': <String, dynamic>{
        'strict_karmakala': strict,
        'vriddhi_preference': vriddhiPreference,
        'kshaya_preference': kshayaPreference,
        'winning_reason': winner['reason'],
        'winning_score': winner['score'],
        'winning_window_overlap_seconds':
            winner['target_window_overlap_seconds'],
      },
    };
    if (best == null || _compareResolved(resolution, best) < 0) {
      best = resolution;
    }
  }
  return best;
}

Map<String, dynamic> _buildCandidate({
  required DateTime day,
  required int dayOffset,
  required Map<String, double> ctx,
  required Map<String, double> interval,
  required String karmakalaType,
  required bool requireSunriseVyapini,
}) {
  final window = _karmakalaWindow(karmakalaType, ctx);
  final overlap = _overlapSeconds(
    interval['start_jd']!,
    interval['end_jd']!,
    window,
  );
  final sunrise = ctx['sunrise_jd']!;
  final nextSunrise = ctx['next_sunrise_jd']!;
  final kalaJd = (window['start_jd']! + window['end_jd']!) / 2.0;
  final targetAtSunrise = _pointIn(sunrise, interval);
  final targetAtPoint =
      requireSunriseVyapini ? targetAtSunrise : _pointIn(kalaJd, interval);
  final targetAtKarmakala =
      targetAtPoint || (!requireSunriseVyapini && overlap > 0.0);
  final targetDuring =
      interval['start_jd']! < nextSunrise && interval['end_jd']! > sunrise;
  var score = 0;
  var reason = 'target_during_observance';
  if (targetAtKarmakala) {
    score += 1000;
    reason = 'target_at_karmakala';
    score += math.min(240, (overlap / 60.0).floor());
  } else if (targetAtSunrise) {
    score += 700;
    reason = 'target_at_sunrise';
  } else if (targetDuring) {
    score += 300;
  }
  final prevEnd = ctx['prev_tithi_end_jd'] ?? 0.0;
  if (prevEnd > kalaJd) {
    score -= 50;
  }
  return <String, dynamic>{
    'date': _dateKey(day),
    'day_offset': dayOffset,
    'target_at_karmakala': targetAtKarmakala,
    'target_at_sunrise': targetAtSunrise,
    'target_during_observance': targetDuring,
    'target_window_overlap_seconds': overlap,
    'score': score,
    'reason': reason,
    'rule_rejected': false,
  };
}

Map<String, double> _karmakalaWindow(String type, Map<String, double> ctx) {
  final sunrise = ctx['sunrise_jd']!;
  final sunset = ctx['sunset_jd']!;
  final day = sunset - sunrise;
  switch (_normalizeKarmakala(type)) {
    case 'sunrise':
      return <String, double>{'start_jd': sunrise, 'end_jd': sunrise};
    case 'purvahna':
      return <String, double>{
        'start_jd': sunrise,
        'end_jd': sunrise + (day / 2.0),
      };
    case 'aparahna':
      return <String, double>{
        'start_jd': sunrise + (day * 3.0 / 5.0),
        'end_jd': sunrise + (day * 4.0 / 5.0),
      };
    default:
      throw ArgumentError(
          "Unknown karmakala_type '$type' in shraddha resolver.");
  }
}

String _normalizeKarmakala(String type) {
  switch (type) {
    case 'nishita':
    case 'midnight':
      return 'nishitha';
    case 'sayahna':
      return 'sayankala';
    case 'pratah':
      return 'pratah_kal';
    case 'ratri_kal':
    case 'ratri_kala':
    case 'ratrikala':
      return 'ratri';
    case 'ushah':
    case 'ushakala':
    case 'usha_kala':
      return 'usha';
    default:
      return type;
  }
}

Map<String, dynamic>? _resolveDarshaAmavasya(
  List<Map<String, dynamic>> candidates,
) {
  if (candidates.length < 2) {
    return null;
  }
  final day1 = candidates[0];
  final day2 = candidates[1];
  final day1AtSunrise = day1['target_at_sunrise'] == true;
  final day2AtSunrise = day2['target_at_sunrise'] == true;
  final day1Overlap = _asDouble(day1['target_window_overlap_seconds']) ?? 0.0;
  final day2Overlap = _asDouble(day2['target_window_overlap_seconds']) ?? 0.0;

  if (day2AtSunrise &&
      !day1AtSunrise &&
      day1Overlap > 0.0 &&
      day1['target_during_observance'] == true) {
    return _markSpecial(day1, 'darsha_amavasya_day_before_sunrise_aparahna');
  }
  if (day1AtSunrise &&
      day2AtSunrise &&
      day1['target_during_observance'] == true) {
    return _markSpecial(day1, 'darsha_amavasya_vriddhi_first_day');
  }
  if (day1Overlap > 0.0 && day2Overlap > 0.0) {
    if ((day1Overlap - day2Overlap).abs() < 1.0) {
      return day2['target_during_observance'] == true
          ? _markSpecial(day2, 'darsha_amavasya_equal_aparahna_second_day')
          : null;
    }
    final winner = day1Overlap > day2Overlap ? day1 : day2;
    return winner['target_during_observance'] == true
        ? _markSpecial(winner, 'darsha_amavasya_longer_aparahna_overlap')
        : null;
  }
  if (day1Overlap > 0.0 && day1['target_during_observance'] == true) {
    return _markSpecial(day1, 'darsha_amavasya_only_first_aparahna');
  }
  if (day2Overlap > 0.0 && day2['target_during_observance'] == true) {
    return _markSpecial(day2, 'darsha_amavasya_only_second_aparahna');
  }
  if (!day1AtSunrise &&
      !day2AtSunrise &&
      day1['target_during_observance'] == true) {
    return _markSpecial(day1, 'darsha_amavasya_kshaya_first_day');
  }
  return day2['target_during_observance'] == true
      ? _markSpecial(day2, 'darsha_amavasya_no_aparahna_second_day')
      : null;
}

Map<String, dynamic> _markSpecial(
    Map<String, dynamic> candidate, String reason) {
  final score = _asInt(candidate['score']) ?? 0;
  return <String, dynamic>{
    ...candidate,
    'reason': reason,
    'score': math.max(score, 20000),
  };
}

int _compareCandidates(
  Map<String, dynamic> left,
  Map<String, dynamic> right, {
  required bool vriddhi,
  required bool kshaya,
  required String vriddhiPreference,
  required String kshayaPreference,
}) {
  final leftScore = _asInt(left['score']) ?? 0;
  final rightScore = _asInt(right['score']) ?? 0;
  if (leftScore != rightScore) {
    return rightScore.compareTo(leftScore);
  }
  if (vriddhi) {
    if (vriddhiPreference == 'last') {
      return (_asInt(right['day_offset']) ?? 0).compareTo(
        _asInt(left['day_offset']) ?? 0,
      );
    }
    return (_asInt(left['day_offset']) ?? 0).compareTo(
      _asInt(right['day_offset']) ?? 0,
    );
  }
  if (kshaya) {
    return _compareKshaya(left, right, kshayaPreference);
  }
  if (left['target_at_karmakala'] != right['target_at_karmakala']) {
    return _boolRank(right['target_at_karmakala']).compareTo(
      _boolRank(left['target_at_karmakala']),
    );
  }
  if (left['target_at_sunrise'] != right['target_at_sunrise']) {
    return _boolRank(right['target_at_sunrise']).compareTo(
      _boolRank(left['target_at_sunrise']),
    );
  }
  return (_asInt(left['day_offset']) ?? 0).compareTo(
    _asInt(right['day_offset']) ?? 0,
  );
}

int _compareKshaya(
  Map<String, dynamic> left,
  Map<String, dynamic> right,
  String kshayaPreference,
) {
  final preference = kshayaPreference.trim().toLowerCase();
  if (preference == 'merged_host_day' ||
      preference == 'merged_day' ||
      preference == 'host_day' ||
      preference == 'merged') {
    final leftDuring = left['target_during_observance'] == true;
    final rightDuring = right['target_during_observance'] == true;
    if (leftDuring != rightDuring) {
      return (rightDuring ? 1 : 0).compareTo(leftDuring ? 1 : 0);
    }
    final leftOverlap = _asDouble(left['target_window_overlap_seconds']) ?? 0.0;
    final rightOverlap =
        _asDouble(right['target_window_overlap_seconds']) ?? 0.0;
    if (leftOverlap != rightOverlap) {
      return rightOverlap.compareTo(leftOverlap);
    }
    return (_asInt(left['day_offset']) ?? 0).compareTo(
      _asInt(right['day_offset']) ?? 0,
    );
  }
  if (preference == 'last') {
    return (_asInt(right['day_offset']) ?? 0).compareTo(
      _asInt(left['day_offset']) ?? 0,
    );
  }
  return (_asInt(left['day_offset']) ?? 0).compareTo(
    _asInt(right['day_offset']) ?? 0,
  );
}

int _compareResolved(Map<String, dynamic> left, Map<String, dynamic> right) {
  final leftScore = _asInt(left['score']) ?? 0;
  final rightScore = _asInt(right['score']) ?? 0;
  if (leftScore != rightScore) {
    return rightScore.compareTo(leftScore);
  }
  final leftTithi = _asInt(left['required_tithi']) ?? 0;
  final rightTithi = _asInt(right['required_tithi']) ?? 0;
  if (leftTithi != rightTithi) {
    return leftTithi.compareTo(rightTithi);
  }
  final leftWinner = _asStringKeyMap(left['winner']);
  final rightWinner = _asStringKeyMap(right['winner']);
  return (_asInt(leftWinner['day_offset']) ?? 0).compareTo(
    _asInt(rightWinner['day_offset']) ?? 0,
  );
}

List<Map<String, dynamic>> _deriveTargetIntervals(
  List<int> requiredTithis,
  String paksha,
  int todayAbs,
  int tomorrowAbs,
  Map<String, double> ctxToday,
  Map<String, double> ctxTomorrow,
) {
  final intervals = <Map<String, dynamic>>[];
  for (final tithi in requiredTithis) {
    final targetAbs = paksha == 'Krishna' ? 15 + tithi : tithi;
    final interval = _deriveTargetInterval(
      targetAbs,
      todayAbs,
      tomorrowAbs,
      ctxToday,
      ctxTomorrow,
    );
    if (interval == null) {
      continue;
    }
    intervals.add(<String, dynamic>{'tithi': tithi, 'interval': interval});
  }
  return intervals;
}

Map<String, double>? _deriveTargetInterval(
  int targetAbs,
  int todayAbs,
  int tomorrowAbs,
  Map<String, double> ctxToday,
  Map<String, double> ctxTomorrow,
) {
  if (todayAbs == targetAbs) {
    return <String, double>{
      'start_jd': ctxToday['tithi_start_jd']!,
      'end_jd': ctxToday['tithi_end_jd']!,
    };
  }
  if (tomorrowAbs == targetAbs) {
    return <String, double>{
      'start_jd': ctxTomorrow['tithi_start_jd']!,
      'end_jd': ctxTomorrow['tithi_end_jd']!,
    };
  }
  // When both sunrises carry the same tithi the next tithi starts after
  // tomorrow's sunrise and belongs to the following day pair.
  if (todayAbs == tomorrowAbs) return null;

  final todayPlusOne = (todayAbs % 30) + 1;
  if (todayPlusOne == targetAbs) {
    final targetStart = ctxToday['tithi_end_jd']!;
    final targetEnd = _firstBoundaryAfter(targetStart, <double?>[
      ctxTomorrow['prev_tithi_end_jd'],
      ctxTomorrow['tithi_start_jd'],
      ctxTomorrow['tithi_end_jd'],
    ]);
    if (targetEnd == null) {
      return null;
    }
    return <String, double>{'start_jd': targetStart, 'end_jd': targetEnd};
  }
  return null;
}

double? _firstBoundaryAfter(double startJd, List<double?> boundaries) {
  double? best;
  for (final boundary in boundaries) {
    if (boundary == null || boundary <= startJd) {
      continue;
    }
    if (best == null || boundary < best) {
      best = boundary;
    }
  }
  return best;
}

bool _pointIn(double jd, Map<String, double> interval) =>
    interval['start_jd']! <= jd && interval['end_jd']! > jd;

Map<String, double>? _normalizedContext(
  Map<String, dynamic> details,
  Map<String, dynamic>? nextDay,
) {
  final ctx = _asStringKeyMap(details['Resolution_Context']);
  final tithi = _asStringKeyMap(details['Tithi']);
  if (ctx.isEmpty && tithi.isEmpty) {
    return null;
  }
  final sunrise = _presentDouble(ctx, 'sunrise_jd');
  final sunset = _presentDouble(ctx, 'sunset_jd');
  if (sunrise == null || sunset == null) {
    return null;
  }
  var nextSunrise = _presentDouble(ctx, 'next_sunrise_jd');
  if (nextSunrise == null && nextDay != null) {
    nextSunrise = _presentDouble(
      _asStringKeyMap(nextDay['Resolution_Context']),
      'sunrise_jd',
    );
  }
  // PHP casts a missing next_sunrise_jd to 0. Purvahna/Aparahna do not use it;
  // only civil-day vyapti does. Tomorrow's sunrise is the preferred fill-in.
  nextSunrise ??= 0.0;
  final tithiStart = _presentDouble(ctx, 'tithi_start_jd') ??
      _presentDouble(tithi, 'start_jd');
  final tithiEnd =
      _presentDouble(ctx, 'tithi_end_jd') ?? _presentDouble(tithi, 'end_jd');
  if (tithiStart == null || tithiEnd == null) {
    return null;
  }
  final abs = _absoluteTithiIndex(details);
  return <String, double>{
    'sunrise_jd': sunrise,
    'sunset_jd': sunset,
    'next_sunrise_jd': nextSunrise,
    'tithi_start_jd': tithiStart,
    'tithi_end_jd': tithiEnd,
    'tithi_index_abs': abs.toDouble(),
    'prev_tithi_end_jd': _presentDouble(ctx, 'prev_tithi_end_jd') ?? 0.0,
  };
}

int _absoluteTithiIndex(Map<String, dynamic> details) {
  final ctx = _asStringKeyMap(details['Resolution_Context']);
  if (ctx.containsKey('tithi_index_abs') && ctx['tithi_index_abs'] != null) {
    return _asInt(ctx['tithi_index_abs']) ?? 0;
  }
  final tithi = _asStringKeyMap(details['Tithi']);
  final raw = _asInt(
    tithi['tithi_index_abs'] ?? tithi['index'] ?? tithi['phase_index'],
  );
  if (raw == null || raw <= 0) {
    return 0;
  }
  if (raw > 15) {
    return raw;
  }
  if ((tithi['paksha'] ?? '').toString() == 'Krishna') {
    return 15 + raw;
  }
  return raw;
}

double? _presentDouble(Map<String, dynamic> map, String key) {
  if (!map.containsKey(key) || map[key] == null) {
    return null;
  }
  return _asDouble(map[key]);
}

Map<String, dynamic> _objectMap(Map<String, Object> rule) => <String, dynamic>{
      for (final entry in rule.entries) entry.key: entry.value,
    };

Map<String, dynamic> _calendarOf(Map<String, dynamic> details) =>
    _asStringKeyMap(details['Hindu_Calendar']);

Object? _calendarValue(Map<String, dynamic> calendar, List<String> keys) {
  for (final key in keys) {
    if (calendar.containsKey(key) && calendar[key] != null) {
      return calendar[key];
    }
  }
  return null;
}

String _firstPresent(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    if (!map.containsKey(key) || map[key] == null) {
      continue;
    }
    return map[key].toString();
  }
  return '';
}

Map<String, dynamic> _asStringKeyMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return <String, dynamic>{};
}

List<dynamic> _asList(Object? value) {
  if (value is List<dynamic>) {
    return value;
  }
  if (value is List) {
    return List<dynamic>.from(value);
  }
  return const <dynamic>[];
}

List<String> _stringList(Object? value) => <String>[
      for (final item in _asList(value)) item.toString(),
    ];

int? _asInt(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    final trimmed = value.trim();
    return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.toInt();
  }
  return null;
}

double? _asDouble(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value.trim());
  }
  return null;
}

bool _phpBool(Object? value) {
  if (value == null) {
    return false;
  }
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    return value.isNotEmpty && value != '0';
  }
  return true;
}

int _boolRank(Object? value) => value == true ? 1 : 0;

ShannavatiTraditionProfile _parseProfile(Object profile) {
  if (profile is ShannavatiTraditionProfile) {
    return profile;
  }
  final raw = profile.toString();
  if (raw == ShannavatiTraditionProfile.modernNamed.value ||
      raw == 'modernNamed') {
    return ShannavatiTraditionProfile.modernNamed;
  }
  if (raw == ShannavatiTraditionProfile.dharmaSindhu.value ||
      raw == 'dharmaSindhu') {
    return ShannavatiTraditionProfile.dharmaSindhu;
  }
  throw ArgumentError('Unknown Shannavati tradition profile: $raw');
}

const Map<String, String> _monthReplacements = <String, String>{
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

String _normalizeMonthName(String month) {
  var value = month.trim();
  if (value.isEmpty) {
    return '';
  }
  value = value.replaceAll(RegExp(r'\s*\(.*?\)\s*'), '');
  _monthReplacements.forEach((from, to) {
    value = value.replaceAll(from, to);
  });
  final normalized = value.replaceAll(RegExp('[^A-Za-z]'), '').toLowerCase();
  if (normalized == 'ashwin' || normalized == 'ashwina') {
    return 'ashvina';
  }
  return normalized;
}

String _dateKey(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime _shiftDays(DateTime date, int days) {
  if (date.isUtc) {
    return DateTime.utc(date.year, date.month, date.day + days);
  }
  return DateTime(date.year, date.month, date.day + days);
}

bool _isSameDay(DateTime left, DateTime right) =>
    left.year == right.year &&
    left.month == right.month &&
    left.day == right.day;
