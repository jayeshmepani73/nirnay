// Parashari, Jaimini and Nadi sections plus their helper tables.
part of 'master_engine.dart';

bool _anyIn(List<String> xs, List<String> group) => xs.any(group.contains);

/// A Python `UnboundLocalError` (a local read before any assignment).
class PyUnboundLocalError extends Error {
  PyUnboundLocalError(this.name);
  final String name;

  /// CPython 3.12 message text.
  String get message =>
      "cannot access local variable '$name' where it is not associated "
      'with a value';
  @override
  String toString() => 'UnboundLocalError: $message';
}

extension MasterSectionsA on MasterMarriageEngine {
  Map<String, Object?> _getSpouseAppearanceFrom7hSign() {
    final sign7h = seventhSign;
    return {
      '7th_House_Sign': zodiacSigns[sign7h],
      'Spouse_Appearance':
          _appearanceTable[sign7h] ?? 'Based on planetary influences.',
    };
  }

  /// Extra-marital affair propensity (BPHS, Bhrigu Nadi, Phaladeepika and
  /// Deva Keralam rules).
  Map<String, Object?> _calculateAffairIndex() {
    final factors = <Object?>[];
    final rules = <Object?>[];
    final result = <String, Object?>{
      'Affair_Propensity_Score': '0%',
      'Contributing_Factors': factors,
      'Rules_Triggered': rules,
    };
    var score = 0;
    final venLon = planets['Venus'] ?? 0.0;
    final venSign = getSign(venLon);
    final venDeg = pyMod(venLon, 30);

    if (planets.containsKey('Saturn')) {
      final satLon = planets['Saturn']!;
      if (getSign(satLon) == venSign &&
          getAngularDistance(venLon, satLon) <= 8) {
        score += 25;
        factors.add('Venus-Saturn conjunction (BPHS)');
        rules.add('BPHS: Venus + Saturn = extra-marital affairs');
      }
    }

    final occ7 = getPlanetInHouse(7, ascSign, planets);
    final maleficsIn7 = [
      for (final p in occ7)
        if (naturalMalefics.contains(p) && p != 'Venus') p,
    ];
    if (occ7.contains('Venus') && maleficsIn7.isNotEmpty) {
      score += 20;
      factors.add('Venus with malefics in 7H: ${pyRepr(maleficsIn7)}');
      rules.add('BPHS Ch.18: Venus + malefics in 7H = illicit relations');
    }

    if (planets.containsKey('Rahu')) {
      final rahuLon = planets['Rahu']!;
      if (getSign(rahuLon) == venSign && pyMod(rahuLon, 30) < venDeg) {
        score += 30;
        factors.add('Rahu behind Venus by degree');
        rules.add(
          "Bhṛgu Nadi: Rahu behind Venus = partner's past affair/cheating",
        );
      }
    }

    if (occ7.contains('Rahu') || occ7.contains('Ketu')) {
      score += 15;
      factors.add('Venus with Rahu/Ketu in 7H');
      rules.add('Nadi: Venus + Nodes = unconventional relationships');
    }

    final fifthLord = signLords[(ascSign + 4) % 12]!;
    if (planets.containsKey(fifthLord)) {
      final flDignity = getPlanetDignity(fifthLord, planets[fifthLord]!);
      if ((flDignity == 'Enemy' || flDignity == 'Debilitated') &&
          planets.containsKey('Venus')) {
        score += 15;
        factors.add('5th lord afflicted + Venus');
        rules.add('Phaladeepika: 5H affliction + Venus = secret love affairs');
      }
    }

    final eighthLord = signLords[(ascSign + 7) % 12]!;
    if (planets.containsKey(eighthLord) && planets.containsKey('Venus')) {
      final elDignity = getPlanetDignity(eighthLord, planets[eighthLord]!);
      if (elDignity == 'Enemy' || elDignity == 'Debilitated') {
        score += 10;
        factors.add('8th lord afflicted with Venus connection');
        rules.add('Deva Keralam: 8H + Venus = hidden relationships');
      }
    }

    if (score >= 50) {
      result['Affair_Propensity_Score'] =
          'High (${score < 100 ? score : 100}%)';
    } else if (score >= 25) {
      result['Affair_Propensity_Score'] = 'Moderate ($score%)';
    } else {
      result['Affair_Propensity_Score'] = 'Low ($score%)';
    }
    return result;
  }

  /// The UL value `arudha_lagnas.get("UL") or arudha_lagnas.get("A12")`.
  Object? _ulLon() {
    final ul = _get(arudhaLagnas, 'UL');
    return _t(ul) ? ul : _get(arudhaLagnas, 'A12');
  }

  /// Marriage yogas from the classical texts plus the YogaVerifier catalog.
  List<Map<String, Object?>> _checkClassicalMarriageYogas() {
    final yogas = <Map<String, Object?>>[];
    final occ7 = getPlanetInHouse(7, ascSign, planets);
    if (occ7.length > 1) {
      final benefics = occ7.where(naturalBenefics.contains).toList();
      final malefics = occ7.where(naturalMalefics.contains).toList();
      if (benefics.isNotEmpty && malefics.isNotEmpty) {
        yogas.add({
          'Text': 'Brihat Jataka Ch.24',
          'Name': 'Mixed 7th House',
          'Effect':
              'Multiple significant relationships or marriages due to mixed influences.',
          'Severity': 'Moderate',
        });
      }
    }
    if (planets.containsKey('Venus')) {
      if (dualSigns.contains(getSign(planets['Venus']!))) {
        yogas.add({
          'Text': 'Sārāvalī',
          'Name': 'Venus in Dual Sign',
          'Effect': 'Possibility of two marriages or multiple relationships.',
          'Severity': 'Moderate',
        });
      }
    }
    if (ascSign == 9) {
      yogas.add({
        'Text': 'Phaladīpikā Ch.9 Sloka 10',
        'Name': 'Capricorn Ascendant',
        'Effect':
            'May become involved with older partner or mature relationship.',
        'Severity': 'Informational',
      });
    }
    if (ascSign == 0 || ascSign == 4 || ascSign == 8) {
      yogas.add({
        'Text': 'Chamatkāra Cintāmaṇi',
        'Name': 'Fire Sign Ascendant',
        'Effect': 'Two marriages indicated for Aries/Leo/Sagittari ascendants.',
        'Severity': 'Moderate',
      });
    }
    final ulLon = _ulLon();
    if (ulLon != null) {
      final ulSign = getSign(_parseDegreeString(ulLon));
      final ulLord = signLords[ulSign]!;
      if (planets.containsKey(ulLord)) {
        // Python tests `ul_lord_sign in EXALTATION_SIGNS`, a dict keyed by
        // planet names, with a sign index: never true, so this yoga never
        // fires.
      }
    }
    final allYogas = YogaVerifier().verifyChart(planets, ascLon);
    for (final yoga in allYogas) {
      final name = pyLower(_s(_get(yoga, 'name', '')));
      if (['marriage', 'darapada', 'kalatra', 'vivaha'].any(name.contains)) {
        if (!yogas.any((y) => _get(y, 'Name') == yoga['name'])) {
          yogas.add({
            'Text': 'Classical',
            'Name': yoga['name'],
            'Effect': _get(yoga, 'description', ''),
            'Severity':
                _t(_get(yoga, 'is_auspicious', true)) ? 'Benefic' : 'Malefic',
          });
        }
      }
    }
    return yogas;
  }

  /// SECTION 1: Parashari (BPHS): 7th house, 7th lord and Venus.
  Map<String, Object?> analyzeParashari() {
    final result = <String, Object?>{};
    final sunLon = planets['Sun'] ?? 0.0;
    final slLon = planets[seventhLord] ?? 0.0;
    final slDignity = getPlanetDignity(seventhLord, slLon);
    final slCombust = checkCombustionSimple(seventhLord, slLon, sunLon);
    final slSign = getSign(slLon);
    final slHouse = getHouseNumFromLagna(slSign, ascSign);
    result['7th_Lord_Analysis'] = {
      'Lord': seventhLord,
      'Dignity': slDignity,
      'Is_Combust': slCombust,
      'House_Placement': slHouse,
      'Sign': zodiacSigns[slSign],
    };

    if (planets.containsKey('Venus')) {
      final venLon = planets['Venus']!;
      final venDignity = getPlanetDignity('Venus', venLon);
      final venCombust = checkCombustionSimple('Venus', venLon, sunLon);
      final venSign = getSign(venLon);
      result['Venus_Karaka'] = {
        'Dignity': venDignity,
        'Is_Combust': venCombust,
        'House_Placement': getHouseNumFromLagna(venSign, ascSign),
        'Sign': zodiacSigns[venSign],
        'Spouse_Beauty_Indicator':
            const ['Exalted', 'Moolatrikona', 'Own'].contains(venDignity)
                ? 'High'
                : const ['Friend', 'Neutral'].contains(venDignity)
                    ? 'Moderate'
                    : 'Low',
      };
    }

    final occ7 = getPlanetInHouse(7, ascSign, planets);
    result['Planets_in_7H_Analysis'] = [
      for (final p in occ7)
        {
          'Planet': p,
          'Effect': _planet7Effects[p] ?? 'General house influence.',
        },
    ];

    final yogas = <Map<String, Object?>>[];
    if (planets.containsKey(seventhLord)) {
      final eff = _slHouseEffects[slHouse];
      if (eff != null) {
        yogas.add({
          'Name': '7th Lord in ${slHouse}H',
          'Effect': eff,
          'Severity': const [6, 8, 12].contains(slHouse) ? 'High' : 'Benefic',
          'Reference': 'BPHS Ch.18',
        });
      }
    }

    final multiple = <Object?>[];
    if (slSign == 9 || slSign == 10) {
      multiple.add('7th Lord in Saturn/Venus sign');
    }
    if (slDignity == 'Debilitated') {
      final d9SlSign = getSign(d9Planets[seventhLord] ?? 0.0);
      if (const [3, 6, 9, 12].contains(d9SlSign)) {
        multiple.add('7L debilitated with eunuch Navamsa');
      }
    }
    if (occ7.isNotEmpty) {
      if (_anyIn(occ7, naturalBenefics) && _anyIn(occ7, naturalMalefics)) {
        multiple.add('Mixed planets in 7th house');
      }
    }
    if (multiple.isNotEmpty) {
      yogas.add({
        'Name': 'Multiple Marriage Indicators',
        'Effect': 'Possibility of two or more marriages.',
        'Indicators': multiple,
        'Reference': 'BPHS Ch.18, Brihat Jataka Ch.7',
      });
    }

    final pastLife = <Object?>[];
    if (occ7.contains('Rahu')) {
      pastLife.add('Rahu in 7H: Karmic relationship from past birth');
    }
    if (occ7.contains('Ketu')) {
      pastLife.add('Ketu in 7H: Detachment from spouse (past karma)');
    }
    final twelfthFrom7h = (seventhSign + 11) % 12;
    final eighthFrom7h = (seventhSign + 7) % 12;
    for (final MapEntry(key: p, value: lon) in planets.entries) {
      final s = getSign(lon);
      if (naturalMalefics.contains(p) &&
          (s == twelfthFrom7h || s == eighthFrom7h)) {
        pastLife.add('$p in 8th/12th from 7H: Past relationship karma');
      }
    }
    if (pastLife.isNotEmpty) {
      result['Past_Life_Karma_Indicators'] = {
        'Indicators': pastLife,
        'Reference': 'BPHS Ch.21-24, Ch.34-37, Ch.38-45',
      };
    }

    final widowhood = <Object?>[];
    for (final p in naturalMalefics) {
      if (planets.containsKey(p)) {
        final pSign = getSign(planets[p]!);
        if (pSign == seventhSign || pSign == slSign) {
          widowhood.add('$p aspecting/in 7th house/lord');
        }
      }
    }
    if (widowhood.isNotEmpty) {
      result['Widowhood_Indicators'] = {
        'Indicators': widowhood,
        'Reference': 'Brihat Jataka Ch.8, BPHS Ch.18',
      };
    }

    result['Combined_Yogas'] = [...yogas, ..._checkClassicalMarriageYogas()];
    result['Spouse_Appearance'] = _getSpouseAppearanceFrom7hSign();
    return result;
  }

  /// SECTION 2: Jaimini (Darakaraka, Upapada, Chara Dasha).
  Map<String, Object?> analyzeJaimini() {
    final result = <String, Object?>{};
    final dk0 = _get(charaKarakas, 'DK');
    final dk = _t(dk0) ? dk0 : _get(charaKarakas, 'Darakaraka');
    int? dkSign;
    if (_t(dk) && planets.containsKey(dk)) {
      final dkInfo = jaimini_engine.getKarakamshaInfo(planets, d9Planets);
      dkSign = getSign(planets[dk]!);
      final patterns = <Object?>[];
      if (dkSign == 5 || dkSign == 9) {
        patterns.add('Strong soul connection from past life');
      }
      if (dkSign == 6 || dkSign == 8 || dkSign == 12) {
        patterns.add('Karmic debt/obstacles from past relationship');
      }
      final dka = <String, Object?>{
        'Planet': dk,
        'Sign': zodiacSigns[dkSign],
        'House_From_Lagna': getHouseNumFromLagna(dkSign, ascSign),
        'Karakamsha': _get(dkInfo, 'Karakamsha_Sign'),
        'Atmakaraka': _get(dkInfo, 'Atmakaraka'),
        'Traits':
            'Spouse nature aligned with ${_s(dk)} (Atmakaraka is ${_s(_get(dkInfo, 'Atmakaraka'))}).',
        'Past_Life_Patterns': patterns,
        'Reference': 'Jaimini Upadeśa Sūtras Chapter 1, Sutra 17-20',
      };
      result['Darakaraka_Analysis'] = dka;
      final ulLon = _ulLon();
      if (ulLon != null) {
        final ulSign = getSign(_parseDegreeString(ulLon));
        final ulDignity =
            getPlanetDignity(signLords[ulSign]!, _parseDegreeString(ulLon));
        if (ulDignity == 'Enemy' || ulDignity == 'Debilitated') {
          dka['Pre_Marriage_Relationship'] =
              'Indicated (DK active but UL afflicted)';
          dka['Reference'] =
              '${dka['Reference']}; Pre-marriage: DK active + UL afflicted';
        }
      }
    }

    final ulLon = _ulLon();
    if (ulLon != null) {
      final ulSign = getSign(_parseDegreeString(ulLon));
      final occUl = getPlanetInHouse(1, ulSign, planets);
      final ulLord = signLords[ulSign]!;
      final ulLordDignity = getPlanetDignity(ulLord, planets[ulLord] ?? 0.0);
      final traits = <Object?>[];
      for (final p in occUl) {
        final t = _ulTraits[p];
        if (t != null) {
          traits.add(t);
        }
      }
      var marriageType = 'Arranged';
      final h = getHouseNumFromLagna(ulSign, ascSign);
      if (occUl.contains('Venus') || h == 5 || h == 9) {
        marriageType = 'Love';
      }
      final ul = <String, Object?>{
        'Sign': zodiacSigns[ulSign],
        'Sign_Lord': ulLord,
        'Sign_Lord_Dignity': ulLordDignity,
        'Planets_In_UL': occUl,
        'Spouse_Traits_From_UL':
            traits.isNotEmpty ? traits : ['Based on UL lord and aspects'],
        'Summary': _anyIn(occUl, naturalBenefics)
            ? 'Happy marriage'
            : _anyIn(occUl, naturalMalefics)
                ? 'Challenges'
                : 'Neutral',
        'Marriage_Type_Indicator': marriageType,
        'Reference': 'Jaimini Upadeśa Sūtras',
      };
      result['Upapada_Lagna'] = ul;
      if (occUl.length > 1 || _anyIn(occUl, naturalMalefics)) {
        ul['Second_Marriage_Indicator'] = 'Present (UL afflicted)';
      }
      final ul2Sign = (ulSign + 1) % 12;
      final occUl2 = getPlanetInHouse(1, ul2Sign, planets);
      var manyWives = false;
      for (final p in occUl2) {
        if (planets.containsKey(p)) {
          if (getPlanetDignity(p, planets[p]!) == 'Exalted') {
            manyWives = true;
          }
        }
      }
      result['UL_2nd_House'] = {
        'Sign': zodiacSigns[ul2Sign],
        'Planets': occUl2,
        'Effect': _anyIn(occUl2, naturalBenefics)
            ? 'Marriage longevity preserved'
            : _anyIn(occUl2, naturalMalefics)
                ? 'Risk of break'
                : 'Stable',
        'Many_Wives_Yoga': manyWives,
        'Reference': 'Jaimini 1.4.6',
      };
      // Python reads `dk_sign`, bound only when the DK block ran.
      if (dkSign == null) {
        throw PyUnboundLocalError('dk_sign');
      }
      final dkFromUl = (dkSign - ulSign + 12) % 12 + 1;
      ul['Physical_Compatibility'] = const [3, 11, 5, 9].contains(dkFromUl)
          ? 'Good (DK in 3/11 or 5/9 from UL)'
          : 'Moderate';
    }

    result['Chara_Dasha_Timing'] = {
      'Marriage_Windows': [
        'Chara Dasha of UL sign',
        'Chara Dasha of Darakaraka sign',
        'Chara Dasha of 7th sign from Lagna',
      ],
      'Dasha_Systems': [
        'Chara Dasha: Sign-based, most important for marriage',
        'Navamsa Dasha: Confirms D9 promises',
        'Sthira Dasha: Fixed sign dasha for longevity of marriage',
      ],
      'Reference': 'Jaimini Upadeśa Sūtras',
    };

    final mm = <Object?>[];
    if (ulLon != null) {
      final ulSign = getSign(_parseDegreeString(ulLon));
      final occUl = getPlanetInHouse(1, ulSign, planets);
      if (_anyIn(occUl, naturalMalefics)) {
        mm.add(
          'Malefics in UL: End of first marriage (divorce, death, separation)',
        );
      }
      if (_t(dk) && planets.containsKey(dk)) {
        final d = getPlanetDignity(dk! as String, planets[dk]!);
        if (d == 'Enemy' || d == 'Debilitated') {
          mm.add('DK afflicted: Past-life carryover spouse issues');
        }
      }
      if (ulSign == 2) {
        mm.add('Gemini sign in UL: Multiple wives');
      }
    }
    if (mm.isNotEmpty) {
      result['Multiple_Marriages_Jaimini'] = {
        'Indicators': mm,
        'Reference': 'Jaimini Upadeśa Sūtras',
      };
    }
    return result;
  }

  /// SECTION 3: Nadi (Bhrigu Nadi, Bhrigu Nandi Nadi).
  Map<String, Object?> analyzeNadi() {
    final result = <String, Object?>{};
    if (planets.containsKey('Venus')) {
      final venLon = planets['Venus']!;
      final venSign = getSign(venLon);
      final venDeg = pyMod(venLon, 30);
      final yogas = <Object?>[];
      for (final MapEntry(key: p, value: pLon) in planets.entries) {
        if (p == 'Venus') {
          continue;
        }
        if (checkNadiTrineConnection('Venus', p, planets)) {
          final rel = (getSign(pLon) - venSign + 12) % 12 + 1;
          yogas.add({
            'Planet': p,
            'Relation': 'Trine (1-5-9)',
            'House_From_Venus': rel,
            'Effect': '$p karmically influencing Venus (Kalatra).',
            'Reference': 'Bhṛgu Nāḍī',
          });
        }
      }
      result['Venus_Karmic_Interplay'] = yogas;
      final past = <Object?>[];
      final future = <Object?>[];
      for (final MapEntry(key: p, value: pLon) in planets.entries) {
        if (p == 'Venus' || p == 'Rahu' || p == 'Ketu') {
          continue;
        }
        final pSign = getSign(pLon);
        final pDeg = pyMod(pLon, 30);
        if (pSign == venSign && pDeg < venDeg) {
          past.add('$p behind Venus (same sign)');
        } else if (pSign == pyIntMod(venSign - 1, 12)) {
          past.add('$p behind Venus (previous sign)');
        } else if (pSign == venSign && pDeg > venDeg) {
          future.add('$p ahead of Venus (same sign)');
        } else if (pSign == (venSign + 1) % 12) {
          future.add('$p ahead of Venus (next sign)');
        }
      }
      if (past.isNotEmpty) {
        result['Past_Karma_Indicators'] = {
          'Planets_Behind_Venus': past,
          'Interpretation':
              'Past life relationship patterns affecting current marriage',
          'Reference': 'Bhṛgu Nāḍī, Bhṛgu Nandi Nāḍī',
        };
      }
      if (future.isNotEmpty) {
        result['Future_Karma_Indicators'] = {
          'Planets_Ahead_Venus': future,
          'Interpretation':
              'Upcoming relationship patterns and next life indicators',
          'Reference': 'Bhṛgu Nāḍī',
        };
      }
      final rules = <Object?>[];
      for (final (p, rule, effect, sev) in const [
        ('Rahu', 'Rahu behind Venus', "Partner's past affair/cheating", 'High'),
        (
          'Moon',
          'Moon behind Venus',
          'Native will not have happy married life',
          'Moderate',
        ),
        (
          'Saturn',
          'Saturn behind Venus',
          'Karmic debt, delayed marriage',
          'Moderate',
        ),
      ]) {
        if (planets.containsKey(p)) {
          final lon = planets[p]!;
          if (getSign(lon) == venSign && pyMod(lon, 30) < venDeg) {
            rules.add({'Rule': rule, 'Effect': effect, 'Severity': sev});
          }
        }
      }
      if (rules.isNotEmpty) {
        result['Bhrigu_Nadi_Specific_Rules'] = rules;
      }
    }

    if (planets.containsKey('Jupiter')) {
      final jupLon = planets['Jupiter']!;
      final jupSign = getSign(jupLon);
      final jupDeg = pyMod(jupLon, 30);
      final jupYogas = <Object?>[];
      // `... if self.birth_data else True`: birth_data was validated truthy.
      final isMale = birthData['gender'] == 'male';
      if (planets.containsKey('Venus')) {
        final venLon = planets['Venus']!;
        final rel = (getSign(venLon) - jupSign + 12) % 12 + 1;
        if (const [1, 5, 7, 9].contains(rel)) {
          jupYogas.add({
            'Combination': 'Jupiter-Venus Nadi Connection',
            'Role': isMale
                ? 'Strong marriage promise (Jiva-Karaka meets Kalatra-Karaka)'
                : 'Divine happiness (Karaka of Husband meets Karaka of Pleasure)',
            'House_Relation': 'Venus in ${rel}H from Jupiter',
            'Reference': 'Bhṛgu Nāḍī',
          });
        }
      }
      for (final MapEntry(key: p, value: pLon) in planets.entries) {
        if (p == 'Jupiter') {
          continue;
        }
        final pSign = getSign(pLon);
        final pDeg = pyMod(pLon, 30);
        String status;
        if (pSign == jupSign && pDeg < jupDeg) {
          status = 'Behind';
        } else if (pSign == pyIntMod(jupSign - 1, 12)) {
          status = 'Behind';
        } else if (pSign == jupSign && pDeg > jupDeg) {
          status = 'Ahead';
        } else if (pSign == (jupSign + 1) % 12) {
          status = 'Ahead';
        } else {
          status = 'Neutral';
        }
        if (status != 'Neutral') {
          jupYogas.add({
            'Planet': p,
            'Position': status,
            'Nadi_Effect':
                '$p $status Jupiter influences the quality of domestic stability.',
            'Reference': 'Bhṛgu Nāḍī',
          });
        }
      }
      result['Jupiter_Nadi_Synthesis'] = {
        'Signals_Count': jupYogas.length,
        'Highlights': jupYogas.take(3).toList(),
      };
    }

    if (planets.containsKey('Venus') && planets.containsKey('Jupiter')) {
      final rel =
          (getSign(planets['Venus']!) - getSign(planets['Jupiter']!) + 12) %
                  12 +
              1;
      if (const [1, 2, 3, 5, 7, 9, 11, 12].contains(rel)) {
        result['BNN_Marriage_Promise'] = {
          'Venus_From_Jupiter': '${rel}H',
          'Effect': 'Marriage promised',
          'Timing': 'Venus-Jupiter connection periods',
          'Reference': 'Bhṛgu Nandi Nāḍī',
        };
      } else if (const [4, 6, 8, 10].contains(rel)) {
        result['BNN_Marriage_Delay'] = {
          'Venus_From_Jupiter': '${rel}H',
          'Effect': 'Delay/separation indicated',
          'Remedy': 'Strengthen Venus-Jupiter connection',
          'Reference': 'Bhṛgu Nandi Nāḍī',
        };
      }
    }

    final timing = <Object?>[];
    if (planets.containsKey('Venus') && planets.containsKey('Jupiter')) {
      if (getAngularDistance(planets['Venus']!, planets['Jupiter']!) <= 60) {
        timing.add({
          'Combination': 'Venus-Jupiter close',
          'Timing': 'Early marriage',
          'Reference': 'Bhṛgu Nāḍī',
        });
      }
    }
    if (planets.containsKey('Venus') && planets.containsKey('Saturn')) {
      if (getAngularDistance(planets['Venus']!, planets['Saturn']!) <= 60) {
        timing.add({
          'Combination': 'Venus-Saturn close',
          'Timing': 'Delayed marriage',
          'Reference': 'Bhṛgu Nāḍī',
        });
      }
    }
    if (planets.containsKey('Venus') && planets.containsKey('Moon')) {
      final vfm =
          (getSign(planets['Venus']!) - getSign(planets['Moon']!) + 12) % 12 +
              1;
      if (vfm == 7) {
        timing.add({
          'Combination': 'Venus in 7H from Moon',
          'Timing': 'Love marriage indicator',
          'Reference': 'Bhṛgu Nāḍī',
        });
      }
    }
    if (planets.containsKey('Mars') && planets.containsKey('Venus')) {
      if (getSign(planets['Mars']!) == getSign(planets['Venus']!)) {
        timing.add({
          'Combination': 'Mars-Venus conjunction',
          'Timing': 'Possibility of second marriage',
          'Reference': 'Bhṛgu Nāḍī',
        });
      }
    }
    if (timing.isNotEmpty) {
      result['Nadi_Marriage_Timing'] = timing;
    }
    return result;
  }
}

/// `datetime.timedelta(days=x)` in microseconds.
int _tdDays(Object? x) {
  if (x is bool) {
    return pyTimedeltaMicros(days: x ? 1 : 0);
  }
  if (x is num) {
    return pyTimedeltaMicros(days: x);
  }
  throw PyTypeError(
    'unsupported type for timedelta days component: ${pyTypeName(x)}',
  );
}

extension MasterTajika on MasterMarriageEngine {
  /// SECTION 4: Tajika (annual), Vivaha Saham and transit rules.
  Map<String, Object?> analyzeTajika() {
    final result = <String, Object?>{};
    final sunHouse =
        getHouseNumFromLagna(getSign(planets['Sun'] ?? 0.0), ascSign);
    final isDay = 7 <= sunHouse && sunHouse <= 12;
    final venLon = planets['Venus'] ?? 0.0;
    final satLon = planets['Saturn'] ?? 0.0;
    double vivahSaham;
    double punyaSaham;
    if (isDay) {
      vivahSaham = normalize(venLon - satLon + ascLon);
      punyaSaham = normalize(moonLon - (planets['Sun'] ?? 0.0) + ascLon);
    } else {
      vivahSaham = normalize(satLon - venLon + ascLon);
      punyaSaham = normalize((planets['Sun'] ?? 0.0) - moonLon + ascLon);
    }
    final vivahSign = getSign(vivahSaham);
    result['Vivaha_Saham'] = {
      'Longitude': vivahSaham,
      'Sign': zodiacSigns[vivahSign],
      'Sign_Lord': signLords[vivahSign],
      'Birth_Type': isDay ? 'Day' : 'Night',
      'Formula_Used':
          isDay ? 'Venus - Saturn + Asc (Day)' : 'Saturn - Venus + Asc (Night)',
      'Interpretation':
          'Primary Tajika point for marriage timing. Activation by Jupiter/Venus triggers event.',
      'Reference': 'Tājika Nīlakaṇṭhī (1587 CE)',
    };
    result['Punya_Saham'] = {
      'Longitude': punyaSaham,
      'Sign': zodiacSigns[getSign(punyaSaham)],
      'Interpretation':
          'Fortuna/Luck point. Strong Punya Saham indicates auspicious marital outcomes.',
    };
    result['Vivaha_Saham_Transit_Windows'] =
        _computeVivahaSahamTransitWindows(vivahSaham);
    result['Tajika_Transit_Rules'] = {
      'Marriage_Triggers': [
        'Transit Jupiter to Vivah Saham = Marriage year (PRIMARY)',
        'Transit Venus to Vivah Saham = Marriage year (SECONDARY)',
      ],
      'Delay_Indicators': [
        'Transit Saturn to Vivah Saham = Delays/obstacles (Saturn is MALEFIC in Tajika for marriage)',
      ],
      'Blocking_Indicators': [
        'Vivah Saham afflicted by malefics = No marriage that year',
      ],
      'Critical_Note':
          'DO NOT MIX Tajika and Parashari rules - they are completely different systems with different yogas, dashas, and transit rules.',
      'Tajika_vs_Parashari': {
        'Tajika':
            'Jupiter OR Venus triggers marriage; Saturn = delays (malefic)',
        'Parashari':
            'Saturn+Jupiter DOUBLE TRANSIT required for marriage confirmation',
      },
      'Reference': 'Tājika Nīlakaṇṭhī',
    };
    final tajikaYogas = <Object?>[];
    if (planets.containsKey('Moon') && planets.containsKey('Venus')) {
      final moonFromVen =
          (getSign(planets['Moon']!) - getSign(planets['Venus']!) + 12) % 12 +
              1;
      if (const [1, 5, 7, 9, 11].contains(moonFromVen)) {
        tajikaYogas.add({
          'Name': 'Kamboola Yoga',
          'Effect': 'Old matters revive, past relationships may return',
          'Moon_Position': '${moonFromVen}H from Venus',
          'Reference': 'Tājika Nīlakaṇṭhī',
        });
      }
    }
    final ithasala = checkIthasala('Venus', 'Jupiter', planets);
    if (ithasala.$1) {
      tajikaYogas.add({
        'Name': 'Ithasala Yoga',
        'Effect': 'Applying aspect between Venus-Jupiter = marriage promise',
        'Details': ithasala.$2,
        'Reference': 'Tājika Nīlakaṇṭhī',
      });
    }
    if (tajikaYogas.isNotEmpty) {
      result['Tajika_Yogas'] = tajikaYogas;
    }
    result['Varshaphal_Method'] = {
      'Steps': [
        '1. Cast annual chart for birthday each year',
        '2. Check if year-lord activates marriage promises',
        '3. Transits to Vivah Saham confirm year',
      ],
      'Note': 'Varshaphal requires separate annual chart calculation',
      'Reference': 'Tājika Nīlakaṇṭhī',
    };
    result['Tajika_Summary'] =
        'Integrated Tajika metrics for marriage timing (Vivah Saham). Use Tajika rules separately from Parashari - do not mix systems.';
    return result;
  }

  /// Windows when Jupiter, Venus and Saturn come within 1 degree of the
  /// Vivaha Saham, sampled every 6 hours.
  Map<String, Object?> _computeVivahaSahamTransitWindows(double vivahLon) =>
      _trueCitra(() {
        const orbDeg = 1.0;
        const stepHours = 6;
        final pw = predictionWindow;
        if (!pyTruthy(_get(pw, 'active', false))) {
          return <String, Object?>{
            'Status': 'Skipped',
            'Reason': _get(pw, 'reason', 'Outside configured age window.'),
            'Config': {
              'Reference_Point': 'Vivaha_Saham',
              'Reference_Longitude_Deg': vivahLon,
            },
          };
        }
        var (startDt, endDt) = _predictionWindowDates();
        if (startDt == null || endDt == null) {
          final a = analysisStartDt;
          startDt = ensureUtc(a is PyDateTime ? a : runNowUtc());
          endDt = startDt.addMicros(_tdDays(analysisWindowDays));
        }
        const flags = jme.flgJme | jme.flgSidereal;
        const planetMap = {
          'Jupiter': jme.jupiter,
          'Venus': jme.venus,
          'Saturn': jme.saturn,
        };
        final transitWindows = <String, List<Map<String, Object?>>>{
          for (final p in planetMap.keys) p: [],
        };
        for (final MapEntry(key: pName, value: pId) in planetMap.entries) {
          var currentDt = startDt;
          var inWindow = false;
          PyDateTime? winStart;
          var bestOrb = 999.0;
          PyDateTime? bestDt;
          while (currentDt.compareTo(endDt) <= 0) {
            // Python passes the wall-clock fields (seconds, no microseconds).
            final jd = jme.julday(
              currentDt.year,
              currentDt.month,
              currentDt.day,
              currentDt.hour +
                  currentDt.minute / 60.0 +
                  currentDt.second / 3600.0,
            );
            final pLon = _calcLon(jd, pId, flags);
            final orbNow = getAngularDistance(pLon, vivahLon);
            final isActive = orbNow <= orbDeg;
            if (isActive && !inWindow) {
              inWindow = true;
              winStart = currentDt;
              bestOrb = orbNow;
              bestDt = currentDt;
            } else if (isActive && inWindow) {
              if (orbNow < bestOrb) {
                bestOrb = orbNow;
                bestDt = currentDt;
              }
            } else if (!isActive && inWindow) {
              inWindow = false;
              transitWindows[pName]!.add({
                'From': winStart!.isoformat(),
                'To': currentDt.isoformat(),
                'Peak_Exact_UTC': bestDt?.isoformat(),
                'Minimum_Orb_Deg': bestOrb,
              });
              winStart = null;
              bestOrb = 999.0;
              bestDt = null;
            }
            currentDt =
                currentDt.addMicros(pyTimedeltaMicros(hours: stepHours));
          }
          if (inWindow && winStart != null) {
            transitWindows[pName]!.add({
              'From': winStart.isoformat(),
              'To': endDt.isoformat(),
              'Peak_Exact_UTC': bestDt?.isoformat(),
              'Minimum_Orb_Deg': bestOrb,
            });
          }
        }
        return <String, Object?>{
          'Config': {
            'Reference_Point': 'Vivaha_Saham',
            'Reference_Longitude_Deg': vivahLon,
            'Sidereal_Mode': 'Lahiri',
            'Orb_Deg': orbDeg,
            'Sampling_Step_Hours': stepHours,
            'Window_Start': startDt.isoformat(),
            'Window_End': endDt.isoformat(),
          },
          'Planet_Windows': transitWindows,
          'Interpretation_Guide': {
            'Jupiter':
                'Primary marriage trigger in Tajika when activating Vivaha Saham.',
            'Venus':
                'Secondary marriage trigger in Tajika when activating Vivaha Saham.',
            'Saturn':
                'Delay/obstacle indicator in Tajika when activating Vivaha Saham.',
          },
        };
      });
}

const Map<String, String> _ulTraits = {
  'Mercury': 'Intelligent, communicative',
  'Mars': 'Bold, quarrelsome',
  'Jupiter': 'Wise, spiritual',
  'Venus': 'Beautiful, passionate',
  'Saturn': 'Mature, disciplined',
};

const Map<String, String> _planet7Effects = {
  'Sun': 'Marriage long after marriageable age, late marriage (Garga Hora).',
  'Moon': 'Emotional, nurturing partner, changeable moods (BPHS).',
  'Mars': 'Quarrelsome, bold, aggressive spouse (Jaimini).',
  'Mercury': 'Intelligent, communicative spouse (Jaimini).',
  'Jupiter': 'Ideal, wise, spiritual spouse (Garga Hora).',
  'Venus': 'Exceedingly libidinous, passionate partner (BPHS Ch.18).',
  'Saturn': 'One marriage only, delayed but stable (Garga Hora).',
  'Rahu':
      'Unconventional/foreign connection, karmic relationship (BPHS Ch.34-37).',
  'Ketu': 'Detachment from spouse, spiritual bond, past karma (BPHS).',
};

const Map<int, String> _slHouseEffects = {
  1: 'Spouse comes through self / social circle.',
  4: 'Domestic peace focus, spouse brings comforts.',
  5: 'New romance, joyful union, creative partnership.',
  6: 'Marital troubles, obstacles, sickly wife (BPHS Ch 18).',
  7: 'Full happiness through spouse.',
  8: 'Sickly spouse, sudden events, widowhood potential.',
  9: 'Righteousness, lucky/prosperous marriage.',
  12: 'Sickly wife, distance, foreign connection (BPHS Ch 18).',
};

const Map<int, String> _appearanceTable = {
  0: 'Athletic build, sharp features, energetic appearance, red complexion, dynamic presence.',
  1: 'Stable build, attractive face, sensual appearance, love for beauty and luxury.',
  2: 'Youthful appearance, dual nature, communicative expression, versatile look.',
  3: 'Nurturing appearance, round face, emotional eyes, caring demeanor, fair complexion.',
  4: 'Proud appearance, regal bearing, commanding presence, golden/bright complexion.',
  5: 'Analytical appearance, refined features, youthful look, neat and tidy.',
  6: 'Balanced appearance, diplomatic look, charming smile, harmonious features.',
  7: 'Intense appearance, penetrating eyes, mysterious aura, transformative look.',
  8: 'Philosophical appearance, tall or broad build, optimistic expression, dignified.',
  9: 'Serious appearance, lean build, disciplined look, mature demeanor.',
  10: 'Unique appearance, unconventional features, detached look, intellectual expression.',
  11: 'Compassionate appearance, dreamy eyes, soft features, spiritual demeanor.',
};
