// KP section of the relationship engine plus Python container helpers.
part of 'master_engine.dart';

/// Python `item in container`.
bool _in(Object? item, Object? container) {
  if (container is Map) {
    return container.containsKey(item);
  }
  if (container is String) {
    if (item is! String) {
      throw PyTypeError(
        "'in <string>' requires string as left operand, not ${pyTypeName(item)}",
      );
    }
    return container.contains(item);
  }
  if (container is Iterable) {
    return container.contains(item);
  }
  throw PyTypeError(
    "argument of type '${pyTypeName(container)}' is not iterable",
  );
}

/// Python `len(x)`.
int _len(Object? v) {
  if (v is String) {
    return v.runes.length;
  }
  if (v is Iterable) {
    return v.length;
  }
  if (v is Map) {
    return v.length;
  }
  throw PyTypeError("object of type '${pyTypeName(v)}' has no len()");
}

/// A numeric payload value used in arithmetic (a bool counts as an int);
/// anything else raises the TypeError Python's `/` would.
double _num(Object? v) {
  if (v is num || v is bool) {
    return pyFloatOf(v);
  }
  throw PyTypeError(
    "unsupported operand type(s) for /: '${pyTypeName(v)}' and 'int'",
  );
}

/// `x or default`.
Object? _or(Object? x, Object? dflt) => _t(x) ? x : dflt;

/// Python `seq[i]` for a list (or a dict keyed by int).
Object? _index(Object? seq, int i) {
  if (seq is List) {
    final j = i < 0 ? seq.length + i : i;
    if (j < 0 || j >= seq.length) {
      throw RangeError('list index out of range'); // IndexError
    }
    return seq[j];
  }
  if (seq is Map) {
    if (!seq.containsKey(i)) {
      throw PyKeyError(pyRepr(i));
    }
    return seq[i];
  }
  if (seq is String) {
    final r = seq.runes.toList();
    final j = i < 0 ? r.length + i : i;
    if (j < 0 || j >= r.length) {
      throw RangeError('string index out of range'); // IndexError
    }
    return String.fromCharCode(r[j]);
  }
  throw PyTypeError("'${pyTypeName(seq)}' object is not subscriptable");
}

/// `sorted(list({*a, *b, ...}))`; only strings and numbers are ordered here,
/// mixed types raise TypeError as Python does.
List<Object?> _sortedUnion(List<Object?> parts) {
  final seen = <Object?>[];
  for (final p in parts) {
    for (final x in _iter(p)) {
      if (!seen.contains(x)) {
        seen.add(x);
      }
    }
  }
  if (seen.every((x) => x is String)) {
    seen.sort((a, b) => _cmpStr(a! as String, b! as String));
  } else if (seen.every((x) => x is num || x is bool)) {
    seen.sort((a, b) => pyFloatOf(a).compareTo(pyFloatOf(b)));
  } else {
    throw PyTypeError("'<' not supported between instances");
  }
  return seen;
}

/// Python string ordering (by code point).
int _cmpStr(String a, String b) {
  final ra = a.runes.toList();
  final rb = b.runes.toList();
  for (var i = 0; i < ra.length && i < rb.length; i++) {
    if (ra[i] != rb[i]) {
      return ra[i] - rb[i];
    }
  }
  return ra.length - rb.length;
}

extension MasterKp on MasterMarriageEngine {
  /// SECTION 5: KP (sub-lords, significators and timing).
  Map<String, Object?> analyzeKp() {
    final result = <String, Object?>{};
    if (!_t(kpSystem)) {
      return {
        'Error': 'KP data not provided. Calculate KP system in main.py first.',
      };
    }
    final cusps = _get(kpSystem, 'Cusps', <Object?>[]);
    final cuspsDetailed = _get(kpSystem, 'Cusps_Detailed', <Object?>[]);
    final houseSignificators =
        _get(kpSystem, 'House_Significators', <String, Object?>{});
    final rulingPlanets = _get(kpSystem, 'Ruling_Planets', <String, Object?>{});

    const cusp7Idx = 6;
    final cusp7Lon = cusp7Idx < _len(cusps) ? _index(cusps, cusp7Idx) : 0;
    final cusp7Sign = getSign(_num(cusp7Lon));
    final cusp7Nak = getNakshatra(_num(cusp7Lon));
    final cusp7NakLord = getNakshatraLord(_num(cusp7Lon));

    Object? cusp7Detail = <String, Object?>{};
    if (cuspsDetailed is List && cuspsDetailed.length > cusp7Idx) {
      cusp7Detail = _or(cuspsDetailed[cusp7Idx], <String, Object?>{});
    }
    final cusp7Sub = _get(cusp7Detail, 'sub_lord', 'Unknown');
    final cusp7Star = _get(
      cusp7Detail,
      'star_lord',
      _get(cusp7Detail, 'nakshatra_lord', 'Unknown'),
    );
    final cusp7Subsub = _get(cusp7Detail, 'sub_sub_lord', 'Unknown');

    Map<String, Object?> sigs(int hnum) {
      final hs = _get(
        houseSignificators,
        '$hnum',
        _get(houseSignificators, hnum, <String, Object?>{}),
      );
      if (hs is! Map) {
        return {'All': <Object?>[]};
      }
      final a = _or(_get(hs, 'A', _get(hs, 'I', <Object?>[])), <Object?>[]);
      final b = _or(_get(hs, 'B', _get(hs, 'II', <Object?>[])), <Object?>[]);
      final c = _or(_get(hs, 'C', _get(hs, 'III', <Object?>[])), <Object?>[]);
      final d = _or(_get(hs, 'D', _get(hs, 'IV', <Object?>[])), <Object?>[]);
      var allSigs = _get(hs, 'significators');
      if (allSigs is! List) {
        allSigs = _sortedUnion([a, b, c, d]);
      }
      return {
        'A_Star_Lord_Occupants': a,
        'B_Occupants': b,
        'C_Star_Lord_Owners': c,
        'D_Owners': d,
        'All': allSigs,
      };
    }

    final h2 = sigs(2);
    final h7 = sigs(7);
    final h11 = sigs(11);
    final h1 = sigs(1);
    final h6 = sigs(6);
    final h8 = sigs(8);
    final h12 = sigs(12);

    final h7Sub = cusp7Sub != 'Unknown' ? cusp7Sub : null;
    var promised = false;
    final reasons = <Object?>[];
    Object? h2All;
    Object? h11All;
    if (_t(h7Sub)) {
      final sub = _s(h7Sub);
      h2All = _get(h2, 'All', <Object?>[]);
      final h7All = _get(h7, 'All', <Object?>[]);
      h11All = _get(h11, 'All', <Object?>[]);
      // Python tests `"h5_sig" in locals()`; both branches are identical.
      final h5All = _get(sigs(5), 'All', <Object?>[]);
      if (_in(h7Sub, h7All)) {
        reasons.add('7th Sub-Lord $sub signifies 7th House (Marriage).');
        promised = true;
      }
      if (_in(h7Sub, h2All)) {
        reasons.add('7th Sub-Lord $sub signifies 2nd House (Family).');
        promised = true;
      }
      if (_in(h7Sub, h11All)) {
        reasons.add('7th Sub-Lord $sub signifies 11th House (Desires).');
        promised = true;
      }
      if (_in(h7Sub, h5All)) {
        reasons.add('7th Sub-Lord $sub signifies 5th House (Love/Romance).');
        if (!promised) {
          reasons.add(
            'Connection to 5H indicates relationship potential, likely self-chosen.',
          );
          promised = true;
        }
      }
      if (!promised) {
        reasons.add(
          '7th Sub-Lord $sub does not strongly signify 2, 7, 5, or 11.',
        );
      }
    } else {
      reasons.add('7th Cusp Sub-Lord could not be uniquely identified.');
    }

    final noMarriage = <Object?>[];
    final divorce = <Object?>[];
    if (_t(h7Sub)) {
      final sub = _s(h7Sub);
      final h1All = _get(h1, 'All', <Object?>[]);
      final h6All = _get(h6, 'All', <Object?>[]);
      final h10All = _get(sigs(10), 'All', <Object?>[]);
      if (_in(h7Sub, h1All)) {
        noMarriage.add(
          '7th Sub-Lord $sub signifies 1st House (Self over partnership).',
        );
      }
      if (_in(h7Sub, h6All)) {
        noMarriage.add(
          '7th Sub-Lord $sub signifies 6th House (Separation/Litigation).',
        );
      }
      if (_in(h7Sub, h10All)) {
        noMarriage.add(
          '7th Sub-Lord $sub signifies 10th House (Denial of 11th).',
        );
      }
      if (_in(h7Sub, h1All) ||
          _in(h7Sub, h6All) ||
          _in(h7Sub, _get(h12, 'All', <Object?>[]))) {
        if (!(_in(h7Sub, h2All) || _in(h7Sub, h11All))) {
          divorce.add(
            '7th Sub-Lord $sub signifies 1/6/12 without 2/11 backup.',
          );
        }
      }
    }

    final tp0 = <Object?>[];
    // The None placeholders are filtered out afterwards anyway.
    for (final x in [
      if (cusp7Sub != 'Unknown') cusp7Sub,
      if (cusp7Star != 'Unknown') cusp7Star,
      h7Sub,
    ]) {
      if (!tp0.contains(x)) {
        tp0.add(x);
      }
    }
    final timingPlanets = tp0.where(_t).toList();

    final timingPeriods = <Object?>[];
    if (timingPlanets.isNotEmpty && vimsottariDasha.isNotEmpty) {
      const levelNames = {
        1: 'Maha Dasha',
        2: 'Antar Dasha',
        3: 'Pratyantar Dasha',
        4: 'Sookshma Dasha',
        5: 'Prana Dasha',
      };
      void walk(Object? node, int level) {
        if (node is! Map) {
          return;
        }
        final lord = _get(node, 'lord');
        final s = _get(node, 'start');
        final e = _get(node, 'end');
        if (_t(s) && _t(e) && _isPeriodRelevant(s, e)) {
          if (timingPlanets.contains(lord)) {
            timingPeriods.add({
              'Level': levelNames[level] ?? 'Level_$level',
              'Planet': lord,
              'Start': _asDisplayDatetime(s),
              'End': _asDisplayDatetime(e),
            });
          }
          for (final sub in _iter(_get(node, 'sub_periods', <Object?>[]))) {
            walk(sub, level + 1);
          }
        }
      }

      for (final dasha in vimsottariDasha) {
        walk(dasha, 1);
      }
    }

    var rpMatch = false;
    Object? rpCandidates = <Object?>[];
    if (rulingPlanets is Map) {
      rpCandidates = _or(
          _get(rulingPlanets, 'ordered_candidates', <Object?>[]), <Object?>[]);
    } else if (rulingPlanets is List) {
      rpCandidates = rulingPlanets;
    }
    if (_t(h7Sub) && _t(rpCandidates)) {
      rpMatch = _in(h7Sub, rpCandidates);
    }

    result['7th_Cusp_Analysis'] = {
      'Longitude': cusp7Lon,
      'Sign': zodiacSigns[cusp7Sign],
      'Nakshatra': cusp7Nak < 27 ? nakshatraNames[cusp7Nak] : 'Unknown',
      'Nakshatra_Lord': cusp7NakLord,
      'Star_Lord': cusp7Star,
      'Sub_Lord': cusp7Sub,
      'Sub_Sub_Lord': cusp7Subsub,
    };
    result['Marriage_Promise'] = {
      'Promised': promised,
      'Reasons': reasons,
      '7th_Sub_Lord': h7Sub,
      'Signifies_2_7_11': promised,
    };
    result['House_Significators'] = {
      '2H_Family': h2,
      '7H_Marriage': h7,
      '11H_Fulfillment': h11,
      '1H_Self': h1,
      '6H_Obstacles': h6,
      '8H_Disturbance': h8,
      '12H_Loss': h12,
    };
    if (noMarriage.isNotEmpty) {
      result['No_Marriage_Indicators'] = {
        'Indicators': noMarriage,
        'Calculated_From': 'Actual KP sub-lord analysis',
      };
    }
    if (divorce.isNotEmpty) {
      result['Divorce_Indicators'] = {
        'Indicators': divorce,
        'Calculated_From': 'Actual KP sub-lord analysis',
      };
    }
    result['Marriage_Timing_Periods'] = {
      'Calculated_Periods': timingPeriods.isNotEmpty
          ? timingPeriods.take(50).toList()
          : <Object?>[],
      'Planets_Analyzed': timingPlanets,
    };
    result['Ruling_Planets_Verification'] = {
      'Ruling_Planets': rulingPlanets,
      '7th_Sub_In_RP': rpMatch,
    };
    result['KP_Summary'] = {
      'Marriage_Promised': promised,
      'Divorce_Risk': divorce.isNotEmpty,
      'Timing_Available': timingPeriods.isNotEmpty,
    };
    return result;
  }
}

extension MasterClassics on MasterMarriageEngine {
  /// Prasna/horary data computed elsewhere in the pipeline.
  Map<String, Object?> analyzeHoraryPrasna() {
    final pr = _or(
      _get(systemContext, 'prashna_report', <String, Object?>{}),
      <String, Object?>{},
    );
    return {
      'Prashna_Report': {
        'system_6_prashna_verdict':
            _get(pr, 'system_6_prashna_verdict', <String, Object?>{}),
        'system_4_mook_prashna':
            _get(pr, 'system_4_mook_prashna', <String, Object?>{}),
      },
    };
  }

  /// SECTION 6: core classical texts.
  Map<String, Object?> analyzeCoreClassics() {
    final result = <String, Object?>{};
    final occ7 = getPlanetInHouse(7, ascSign, planets);
    if (occ7.length > 1) {
      result['Brihat_Jataka'] = {
        'Planets_in_7H': occ7,
        'Effect':
            'Multiple significant relationships or marriages indicated due to mixed influences.',
        'Rule': 'Multiple planets in 7th house (Ch. 24)',
      };
    }
    if (planets.containsKey('Venus')) {
      final venSign = getSign(planets['Venus']!);
      if (dualSigns.contains(venSign)) {
        result['Saravali'] = {
          'Venus_Sign': zodiacSigns[venSign],
          'Effect': 'Tendency for multiple marriages or complex relationships.',
          'Rule': 'Venus in dual sign',
        };
      }
    }
    if (ascSign == 9) {
      result['Phaladipika'] = {
        'Ascendant': 'Capricorn',
        'Effect':
            'Special rules apply for Moon as 7th lord; emotional fluctuations in marriage.',
        'Rule': 'Capricorn Lagna specific analysis',
      };
    }
    if (occ7.contains('Rahu') || occ7.contains('Ketu')) {
      result['Jataka_Parijata'] = {
        'Planets_in_7H': [
          for (final p in occ7)
            if (p == 'Rahu' || p == 'Ketu') p,
        ],
        'Effect':
            "Severe afflictions to marriage like Dhuma, leading to 'no marriage' yogas or separation.",
        'Rule': 'Nodes/Malefics in 7th House',
      };
    }
    result['Uttara_Kalamrita'] = {
      'Rule':
          'Retrograde Jupiter delays marriage but gives stable eventual outcome.',
      'Effect': "Check Jupiter's progression for exact timing.",
    };
    if (ascSign == 0 || ascSign == 4 || ascSign == 8) {
      result['Chamatkara_Cintamani'] = {
        'Ascendant': zodiacSigns[ascSign],
        'Effect': 'Higher probability of two marriages deeply explored.',
        'Rule': 'Fire sign lagna marriage dynamics',
      };
    }
    return result;
  }

  /// SECTION 7: Bhavartha Ratnakara, Deva Keralam, Jataka Tattva.
  Map<String, Object?> analyzeAdditionalClassics() {
    final result = <String, Object?>{};
    final ninthLord = signLords[(ascSign + 8) % 12]!;
    if (planets.containsKey(seventhLord) && planets.containsKey(ninthLord)) {
      if (getSign(planets[seventhLord]!) == getSign(planets[ninthLord]!)) {
        result['Bhavartha_Ratnakara'] =
            'Fortunate marriage, brings luck and prosperity (7L and 9L connection).';
      }
    }
    final occ8 = getPlanetInHouse(8, ascSign, planets);
    if (occ8.contains('Venus') && occ8.contains('Rahu')) {
      result['Deva_Keralam'] =
          'Venus + Rahu in 8H: Hidden relationships, intense transformations through affairs.';
    }
    if (planets.containsKey(seventhLord)) {
      if (getHouseNumFromLagna(getSign(planets[seventhLord]!), ascSign) == 6) {
        result['Jataka_Tattva'] =
            '7th Lord in 6th: Sickly spouse or chronic litigation in marriage.';
      }
    }
    return result;
  }

  /// SECTION 8: Agastya Nadi, Shiva Nadi, Garga Hora, Bhrigu Sutras.
  Map<String, Object?> analyzeSpecificNadis() {
    final result = <String, Object?>{};
    if (planets.containsKey('Venus') && planets.containsKey('Mars')) {
      if (getAngularDistance(planets['Venus']!, planets['Mars']!) <= 3.20) {
        result['Agastya_Nadi'] =
            'Venus-Mars within Navamsa orb (3deg 20m): High passion, potential for early marriage or sudden split.';
      }
    }
    if (getPlanetInHouse(12, ascSign, planets).contains('Saturn')) {
      result['Shiva_Nadi'] =
          'Saturn in 12H: Heavy karmic debts regarding bed pleasures and marriage; delayed gratification.';
    }
    if (getPlanetInHouse(5, ascSign, planets).contains('Saturn')) {
      result['Bhrigu_Sutras'] =
          'Saturn in 5H restricts to one marriage only, karmic restriction.';
    }
    return result;
  }

  /// SECTION 9: sage texts (muhurta and timing rules).
  Map<String, Object?> analyzeSageTexts() {
    final result = <String, Object?>{};
    var nsActive = false;
    if (currentMundanePlanets.containsKey('Jupiter')) {
      final jt = getSign(_num(currentMundanePlanets['Jupiter']));
      final targets = <int>[];
      if (planets.containsKey('Venus')) {
        targets.add(getSign(planets['Venus']!));
      }
      if (planets.containsKey(seventhLord)) {
        targets.add(getSign(planets[seventhLord]!));
      }
      final asp = [(jt + 4) % 12, (jt + 6) % 12, (jt + 8) % 12];
      for (final t in targets) {
        if (asp.contains(t) || t == jt) {
          nsActive = true;
          break;
        }
      }
    }
    result['Narada_Samhita'] = {
      'Rule':
          'Marriage timing triggered when Transit Jupiter aspects Natal Venus or 7th Lord.',
      'Is_Currently_Active': nsActive,
    };
    result['Vashistha_Samhita'] = {
      'Rule':
          'Auspicious marriage requires strong Moon and Benefics in Kendra.',
      'Moon_Significance': 'Moon is in sign ${zodiacSigns[getSign(moonLon)]}.',
    };
    return result;
  }

  /// SECTION 10: Ayurveda and Ratna Sastra.
  Map<String, Object?> analyzeBiologicalMedical() {
    final result = <String, Object?>{};
    const doshaMap = {
      'Sun': 'Pitta (Fire/Bile)',
      'Moon': 'Vata/Kapha (Wind/Phlegm)',
      'Mars': 'Pitta (Fire)',
      'Mercury': 'Tridosha (Mixed)',
      'Jupiter': 'Kapha (Phlegm)',
      'Venus': 'Vata/Kapha',
      'Saturn': 'Vata (Wind/Dryness)',
      'Rahu': 'Vata',
      'Ketu': 'Pitta',
    };
    final slDosha = doshaMap[seventhLord] ?? 'Unknown';
    result['Ayurveda_Spouse_Dosha'] = {
      '7th_Lord': seventhLord,
      'Predominant_Dosha': slDosha,
      'Effect':
          "Spouse's constitution is primarily driven by $slDosha tendencies.",
    };
    final gems = <Object?>[];
    if (planets.containsKey(seventhLord)) {
      final d = getPlanetDignity(seventhLord, planets[seventhLord] ?? 0.0);
      if (d == 'Debilitated' || d == 'Enemy') {
        gems.add({
          'Planet': seventhLord,
          'Gem': _getGemstoneForPlanet(seventhLord),
          'Metal': _getMetalForPlanet(seventhLord),
          'Day': _getWearingDay(seventhLord),
          'Reason': 'Strengthen afflicted 7th Lord.',
        });
      }
    }
    if (planets.containsKey('Venus') &&
        getPlanetDignity('Venus', planets['Venus'] ?? 0.0) == 'Debilitated') {
      gems.add({
        'Planet': 'Venus',
        'Gem': _getGemstoneForPlanet('Venus'),
        'Metal': _getMetalForPlanet('Venus'),
        'Day': _getWearingDay('Venus'),
        'Reason': 'Strengthen debilitated Karaka Venus.',
      });
    }
    result['Ratna_Sastra_Gems'] = gems.isNotEmpty
        ? gems
        : 'No corrective gemstones required for marriage planets.';
    return result;
  }
}

const Map<int, String> _signDirection = {
  0: 'East',
  4: 'East',
  8: 'East',
  1: 'South',
  5: 'South',
  9: 'South',
  2: 'West',
  6: 'West',
  10: 'West',
  3: 'North',
  7: 'North',
  11: 'North',
};

const Map<String, String> _planetDirection = {
  'Sun': 'East',
  'Venus': 'Southeast',
  'Mars': 'South',
  'Rahu': 'Southwest',
  'Saturn': 'West',
  'Moon': 'Northwest',
  'Mercury': 'North',
  'Jupiter': 'Northeast',
};

extension MasterSocial on MasterMarriageEngine {
  int get _slSignOr0 =>
      planets.containsKey(seventhLord) ? getSign(planets[seventhLord] ?? 0) : 0;

  /// SECTION 11: Vastu directions.
  Map<String, Object?> analyzeSpatialArchitectural() {
    final result = <String, Object?>{};
    if (planets.containsKey('Venus')) {
      result['Spouse_Direction_Venus'] =
          _signDirection[getSign(planets['Venus']!)] ?? 'Unknown';
    }
    result['Spouse_Direction_7th_Lord'] =
        _signDirection[_slSignOr0] ?? 'Unknown';
    final occ4 = getPlanetInHouse(4, ascSign, planets);
    final malefics4 = occ4.where(naturalMalefics.contains).toList();
    if (malefics4.isNotEmpty) {
      final dirs = [
        for (final m in malefics4) _planetDirection[m] ?? 'Unknown'
      ];
      result['Vastu_Domestic_Peace'] = {
        'Defect_Indicator': 'Malefics in 4th house (${malefics4.join(', ')})',
        'Vastu_Directions_Affected': _uniq(dirs),
        'Effect':
            'Domestic disputes possibly linked to Vastu defects in these directions of the home.',
      };
    }
    return result;
  }

  /// SECTION 12: Dharma Sastras and Smritis.
  Map<String, Object?> analyzeDharmaSmriti() {
    final result = <String, Object?>{};
    final occ7 = getPlanetInHouse(7, ascSign, planets);
    if (occ7.contains('Saturn') || seventhLord == 'Saturn') {
      result['Marriage_Age_Expectation'] =
          'Delayed marriage (Saturnine influence), requiring maturity.';
    } else if (occ7.contains('Venus') ||
        occ7.contains('Mercury') ||
        occ7.contains('Moon')) {
      result['Marriage_Age_Expectation'] =
          'Early or timely marriage (Benefic influence).';
    }
    if (occ7.contains('Jupiter')) {
      result['Ethical_Framework'] =
          'Smriti expectation: Highly dharmic, traditional, and ritual-bound marriage.';
    } else if (occ7.contains('Rahu')) {
      result['Ethical_Framework'] =
          'Smriti exception: Non-traditional, breaking cultural norms, inter-community.';
    }
    if (dualSigns.contains(_slSignOr0) && occ7.length > 1) {
      result['Parashara_Smriti'] =
          'Conditions for remarriage or complex arrangements present in chart.';
    }
    return result;
  }

  /// SECTION 13: Samudrika and Nimitta (physical marks and omens).
  Map<String, Object?> analyzeSamudrikaNimitta() {
    final result = <String, Object?>{};
    final occ7 = getPlanetInHouse(7, ascSign, planets);
    if (planets.containsKey(seventhLord)) {
      final slNavSign = d9Navamsa(planets[seventhLord]!).$1;
      result['Spouse_Physical_Traits'] =
          _navFeatures[slNavSign] ?? 'Average build';
      final pData = k_planets.planets[seventhLord] ?? const <String, Object>{};
      final sData = k_signs.zodiacSigns[slNavSign] ?? const <String, Object>{};
      if (pData.isNotEmpty) {
        result['Planetary_Core'] = {
          'Description': _get(pData, 'description', ''),
          'Synonyms': _get(pData, 'synonyms', <Object?>[]),
          'Nature': _get(pData, 'nature', <String, Object?>{}),
          'Karakas': _get(pData, 'karakas', <String, Object?>{}),
          'Sage_Views': _get(pData, 'sage_perspectives', <String, Object?>{}),
          'Psychological_Profile':
              _get(pData, 'psychological_profile', <String, Object?>{}),
          'House_Sign_Effects':
              _get(pData, 'house_sign_effects', <String, Object?>{}),
          'Karmic_Patterns': _get(pData, 'karmic_patterns', ''),
          'Remedial_Measures':
              _get(pData, 'remedial_measures', <String, Object?>{}),
        };
      }
      result['Planet_Relationship_Context'] =
          _planetLogic[seventhLord] ?? <String, Object?>{};
      // Python passes (asc_sign, lord_sign): the arguments are swapped
      // relative to get_house_num_from_lagna(sign, asc); kept as is.
      final lordHouse =
          getHouseNumFromLagna(ascSign, getSign(planets[seventhLord]!));
      result['Seventh_Lord_Placement_House_Logic'] =
          _houseLogic[lordHouse] ?? '';
      if (sData.isNotEmpty) {
        result['Sign_Core'] = {
          'Name': _get(sData, 'name', ''),
          'Aliases': _get(sData, 'aliases', <Object?>[]),
          'Classifications':
              _get(sData, 'classifications', <String, Object?>{}),
          'Attributes': _get(sData, 'attributes', <String, Object?>{}),
          'Significations': _get(sData, 'significations', <String, Object?>{}),
          'Classical_Perspectives':
              _get(sData, 'classical_perspectives', <String, Object?>{}),
          'Destiny_Patterns': _get(sData, 'destiny_patterns', ''),
          'Symbolic_Associations':
              _get(sData, 'symbolic_associations', <String, Object?>{}),
          'Master_MD_Interpret': _signRules[slNavSign] ?? '',
        };
      }
      final marks = <Object?>[];
      if (const [1, 5, 10].contains(slNavSign)) {
        marks.add('Thick fleshy soles - indications of a prosperous marriage.');
      }
      if (const [0, 4, 8].contains(slNavSign)) {
        marks.add(
          'Strong calf muscles - indications of a good-looking or athletic spouse.',
        );
      }
      if (occ7.contains('Venus')) {
        marks
            .add('Voice quality: Su-bhāgyavatī (Brings wealth and long life).');
      }
      result['Samudrika_Body_Markings'] = marks.isNotEmpty
          ? marks
          : ['Average markers based on planetary dignity.'];
    }
    return result;
  }
}

const Map<int, String> _navFeatures = {
  0: 'Athletic, prominent brow',
  1: 'Beautiful face, solid build',
  2: 'Expressive eyes, active hands',
  3: 'Round face, emotional eyes',
  4: 'Broad chest/shoulders, regal posture',
  5: 'Youthful look, clean complexion',
  6: 'Symmetric features, attractive',
  7: 'Intense gaze, secretive aura',
  8: 'Tall, broad forehead',
  9: 'Lean, prominent bones/teeth',
  10: 'Tall, unique features',
  11: 'Soft body, dreamy eyes',
};

const Map<String, Map<String, String>> _planetLogic = {
  'Sun': {
    'Karmic': 'Soul purpose, father karma, ego lessons.',
    'Next': 'Vitality, loyalty but ego clashes.',
  },
  'Moon': {
    'Karmic': 'Past emotional bonds, mother karma.',
    'Next': 'Emotional connection, beauty, public dealing.',
  },
  'Mars': {
    'Karmic': 'Past aggression, protection of dharma.',
    'Next': 'Passionate, potential Kuja Dosha friction.',
  },
  'Mercury': {
    'Karmic': 'Past communication, trade karma.',
    'Next': 'Intelligent, witty spouse. Dual-natured.',
  },
  'Jupiter': {
    'Karmic': 'Past life wisdom, dharma, teachers.',
    'Next': 'Husband in female chart. Brings grace/stability.',
  },
  'Venus': {
    'Karmic': 'Past love karma, divine feminine debt.',
    'Next': 'Wife in male chart. Beauty, luxury, passion.',
  },
  'Saturn': {
    'Karmic': 'Karmakaraka, past life debts, neglect.',
    'Next': 'Delayed marriage, older/mature spouse, duty.',
  },
  'Rahu': {
    'Karmic': 'Sudden bonds, unconventional desires.',
    'Next': 'Sudden relationships, foreign/unconventional.',
  },
  'Ketu': {
    'Karmic': 'Detachment, spiritual connections.',
    'Next': 'Spiritual bonds, past-life spouse returning.',
  },
};

const Map<int, String> _houseLogic = {
  1: "1st (Tanu): Self's karmic readiness. Spouse through social circle.",
  2: '2nd (Dhana): Family karma, inherited values, shared wealth.',
  3: '3rd (Sahaja): Communication karma, shared hobbies, romance initiation.',
  4: '4th (Sukha): Emotional foundation, domestic peace, comfort.',
  5: '5th (Putra): Past romance, love affairs, Purva Punya, children.',
  6: '6th (Shatru): Unpaid debts, obstacles, daily routines shared.',
  7: '7th (Kalatra): Legal union, physical passion, mirror of self.',
  8: '8th (Randhra): Hidden relations, secrets, sudden events, sexual union.',
  9: '9th (Dharma): Righteousness, spiritual lineage, shared beliefs.',
  10: '10th (Karma): Social appearance of marriage, shared status.',
  11: '11th (Labha): Fulfillment of desires, social network involvement.',
  12: '12th (Moksha): Bed pleasures, foreign marriage, spiritual union.',
};

const Map<int, String> _signRules = {
  0: 'Aries: Bold, impulsive, pioneering. Kuja Dosha potential.',
  1: 'Taurus: Sensual, stubborn, loyal. Focused on wealth/stability.',
  2: 'Gemini: Intellectual, dual-natured. Prone to multiple links.',
  3: 'Cancer: Emotional, nurturing. Deeply attached to family.',
  4: 'Leo: Proud, loyal but demanding. Needs admiration.',
  5: 'Virgo: Practical, critical, service-oriented. Routine focus.',
  6: 'Libra: Diplomatic, seeking perfect balance and equality.',
  7: 'Scorpio: Intense, transformative, possessive. Occult bond.',
  8: 'Sagittarius: Philosophical, adventurous. Absolute freedom.',
  9: 'Capricorn: Ambitious, traditional. Rock-solid and dutiful.',
  10: 'Aquarius: Unconventional, humanitarian. Friendship first.',
  11: 'Pisces: Compassionate, dreamy, spiritual. Self-sacrificing.',
};
