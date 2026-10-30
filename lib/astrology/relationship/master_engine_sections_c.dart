// Affair index, remedies, future transits, practical synthesis and the
// microscopic spouse profile.
part of 'master_engine.dart';

extension MasterSectionsC on MasterMarriageEngine {
  /// Affair propensity combining the classical rules with extra factors.
  Map<String, Object?> analyzeAffairIndex() {
    final affair = _calculateAffairIndex();
    var score = 0;
    final factors =
        _get(affair, 'Contributing_Factors', <Object?>[])! as List<Object?>;
    if (planets.containsKey('Venus') && planets.containsKey('Mars')) {
      if (getAngularDistance(planets['Venus']!, planets['Mars']!) < 10) {
        score += 30;
        factors.add('Venus-Mars close conjunction: High physical passion.');
      }
    }
    if (planets.containsKey('Venus') && planets.containsKey('Rahu')) {
      final rel = _calculateSambandha('Venus', 'Rahu');
      if (const ['Conjunction (1/1)', 'Kendra (4/10)', 'Saptama (1/7)']
          .contains(rel['Type'])) {
        score += 25;
        factors.add('Venus-Rahu major aspect: Unconventional pleasure.');
      }
    }
    final eighthLord = signLords[(ascSign + 7) % 12]!;
    if (planets.containsKey(seventhLord) && planets.containsKey(eighthLord)) {
      if (getAngularDistance(planets[seventhLord]!, planets[eighthLord]!) <
          12) {
        score += 20;
        factors.add(
          '7th Lord and 8th Lord Link: Secretive/transformative unions.',
        );
      }
    }
    if (getPlanetInHouse(7, ascSign, planets).contains('Mercury')) {
      score += 15;
      factors.add('Mercury in 7H: Tendency for dual interests.');
    }
    // int(score_str.replace("%", "").split("(")[-1].replace(")", ""))
    final parts = _s(_get(affair, 'Affair_Propensity_Score', '0%'))
        .replaceAll('%', '')
        .split('(');
    final base = pyIntAny(parts.last.replaceAll(')', ''));
    final combined = base + score < 100 ? base + score : 100;
    return {
      'Affair_Propensity_Score': '$combined%',
      'Contributing_Factors': _uniqObj(factors),
      'Rules_Triggered': _get(affair, 'Rules_Triggered', <Object?>[]),
      'Reference': 'BPHS Ch.18, Bhṛgu Nāḍī, Phaladeepika, Deva Keralam',
    };
  }

  /// Tantra, mantra, yantra and Buddhist/Jain context.
  Map<String, Object?> analyzeEsotericRemedial() {
    final result = <String, Object?>{};
    final afflictions = <Object?>[];
    if (planets.containsKey(seventhLord)) {
      if (getPlanetDignity(seventhLord, planets[seventhLord] ?? 0.0) ==
          'Debilitated') {
        afflictions.add('Debilitated 7th Lord $seventhLord');
      }
    }
    final occ7 = getPlanetInHouse(7, ascSign, planets);
    final occ8 = getPlanetInHouse(8, ascSign, planets);
    if (occ7.where(naturalMalefics.contains).length >= 2) {
      afflictions.add('Multiple malefics in 7th House');
    }
    if (occ7.contains('Mars') || occ8.contains('Mars')) {
      afflictions.add('Kuja Dosha equivalent (Mars in 7th/8th)');
    }
    if (afflictions.isNotEmpty) {
      result['Severe_Afflictions'] = afflictions;
      result['Tantric_Remedial_Measures'] = [
        'Vashikaran or specific Yantra remedies may be traditionally advised for binding the relationship.',
        'Mantra Sadhana: ${_getMantraForPlanet(seventhLord)} for 40 days.',
        'Shanti Pujas as per Atharva Veda/Tantric traditions to pacify destructive energies.',
      ];
    } else {
      result['Tantric_Remedial_Measures'] =
          'Chart is relatively balanced; no severe Tantric interventions required.';
    }
    result['Buddhist_Jain_Context'] =
        'Emphasis on Ahimsa and behavioral realignment (patience, charity) over mere rituals.';
    return result;
  }

  /// SECTION 15: Jupiter/Saturn overlap windows over the prediction window.
  /// The Python `years` argument (15) is never read, so it is omitted.
  List<Map<String, Object?>> analyzeFutureTransits() {
    final pw = predictionWindow;
    if (!pyTruthy(_get(pw, 'active', false))) {
      return [
        {
          'Status': 'Skipped',
          'Reason': _get(pw, 'reason', 'Outside configured age window.'),
          'Configured_Age_Window': '18-35',
        },
      ];
    }
    var (startDt, endDt) = _predictionWindowDates();
    if (startDt == null || endDt == null) {
      final a = analysisStartDt;
      startDt = ensureUtc(a is PyDateTime ? a : runNowUtc());
      endDt = startDt.addMicros(_tdDays(analysisWindowDays));
    }
    final axes = _prepareFutureAxes();
    final jWindows = _getPlanetSignWindows(jme.jupiter, startDt, endDt);
    final sWindows = _getPlanetSignWindows(jme.saturn, startDt, endDt);
    final out = <Map<String, Object?>>[];
    for (final jw in jWindows) {
      for (final sw in sWindows) {
        final ws =
            _maxDt(jw['start']! as PyDateTime, sw['start']! as PyDateTime);
        final we = _minDt(jw['end']! as PyDateTime, sw['end']! as PyDateTime);
        if (ws.compareTo(we) < 0) {
          out.add(
            _buildFutureWindow(
              ws,
              we,
              jw['sign']! as int,
              sw['sign']! as int,
              axes,
            ),
          );
        }
      }
    }
    return out;
  }

  /// Section 14: practical synthesis checklist.
  Map<String, Object?> analyzePracticalSynthesis() {
    final result = <String, Object?>{};
    var points = 0;
    if (planets.containsKey(seventhLord) &&
        _getPlanetDignityDetailed(
                seventhLord, planets[seventhLord]!)['status'] ==
            'Debilitated') {
      points += 1;
    }
    if (planets.containsKey('Venus') &&
        dualSigns.contains(getSign(planets['Venus']!))) {
      points += 1;
    }
    if (ascSign == 0 || ascSign == 4 || ascSign == 8) {
      points += 1;
    }
    final ulSign = getSign(_parseLon(_get(arudhaLagnas, 'UL', 0)));
    final ul2 = (ulSign + 1) % 12;
    if (_anyIn(getPlanetInHouse(1, ul2, planets), naturalMalefics)) {
      points += 1;
    }
    result['Plurality_Index'] = {
      'Indicators_Found': points,
      'Conclusion': points >= 2
          ? 'Potential for multiple significant karmic connections.'
          : 'Singular stable path indicated.',
    };
    final occ7 = getPlanetInHouse(7, ascSign, planets);
    final past = occ7.any((p) => p == 'Sun' || p == 'Mars' || p == 'Rahu');
    result['Past_Relationships_Audit'] = {
      'Found': past ? 'Yes' : 'No strong natal indicators',
      'Rule':
          'Sun/Mars/Rahu association with 7th house indicates pre-marital trials or significant past-life karmic bond.',
    };
    result['Next_Relationship_Manifestation'] = {
      'Optimal_Window':
          'Calculated in Future_Transit_Summary and Dasha_Timeline_Analysis.',
      'Core_Requirement':
          'MD/AD of 1L/7L/Venus OR Transit Jupiter aspecting Natal 7H.',
      'Love_vs_Arranged': _analyzeLoveVsArranged(),
    };
    result['Final_Synthesis_Verdict'] = {
      'Promise': points < 3 ? 'Confirmed' : 'Complex/Afflicted',
      'Quality': 'Determined by Navamsa Lord Dignity and Samudrika traits.',
      'Remedy_Required': points >= 2 ? 'Yes' : 'No',
    };
    return result;
  }

  /// Love (Gandharva) versus arranged (Brahma) indicators.
  Map<String, Object?> _analyzeLoveVsArranged() {
    var love = 0;
    var arranged = 0;
    final reasons = <Object?>[];
    final fiveL = getHouseLord(5, ascSign)!;
    final sevenL = getHouseLord(7, ascSign)!;
    if (fiveL == sevenL || isConjunct(fiveL, sevenL, planets)) {
      love += 2;
      reasons.add(
        'Connection between 5th (Emotion) and 7th (Partnership) lords.',
      );
    }
    if (isConjunct('Venus', 'Mars', planets, orbDeg: 8)) {
      love += 1;
      reasons.add('Venus-Mars conjunction: High passion and attraction.');
    }
    if (isConjunct('Rahu', sevenL, planets, orbDeg: 8) ||
        isConjunct('Rahu', 'Venus', planets, orbDeg: 8)) {
      love += 1;
      reasons.add(
        'Rahu influence on 7L/Venus: Unconventional or self-chosen alliance.',
      );
    }
    final twoL = getHouseLord(2, ascSign)!;
    if (isConjunct('Jupiter', sevenL, planets, orbDeg: 8) ||
        isConjunct('Jupiter', twoL, planets, orbDeg: 8)) {
      arranged += 2;
      reasons.add(
        'Jupiter influence on 7L/2L: Traditional family-backed (Brahma) alliance.',
      );
    }
    if (isConjunct(twoL, sevenL, planets)) {
      arranged += 1;
      reasons.add('Family (2L) and Marriage (7L) connection.');
    }
    // Python falls back to the key "12" here (not "A12" as elsewhere).
    final ul0 = _get(arudhaLagnas, 'UL');
    final ulLon = _t(ul0) ? ul0 : _get(arudhaLagnas, '12');
    if (ulLon != null) {
      final ulSign = getSign(_parseDegreeString(ulLon));
      final ulLord = signLords[ulSign]!;
      final ulDignity = getPlanetDignity(ulLord, planets[ulLord] ?? 0.0);
      if ((ulLord == 'Jupiter' || ulLord == 'Saturn') &&
          ulDignity != 'Debilitated' &&
          ulDignity != 'Enemy') {
        arranged += 2;
        reasons.add(
          'Strong Upapada Lagna lord (Jaimini Upadeśa): indicates family-backed union.',
        );
      } else if ((ulLord == 'Venus' || ulLord == 'Mercury') &&
          ulDignity != 'Debilitated') {
        arranged += 1;
        reasons.add(
          'Upapada Lagna lord benefic and dignified: traditional marriage indicator.',
        );
      }
    }
    var verdict = love > arranged
        ? 'Predominantly Love/Self-Chosen'
        : 'Predominantly Arranged/Family-Chosen';
    if ((love - arranged).abs() <= 1) {
      verdict = 'Hybrid/Arranged with Consent';
    }
    return {
      'Verdict': verdict,
      'Love_Score': love,
      'Arranged_Score': arranged,
      'Key_Indicators': reasons,
    };
  }

  /// Section 16: scholarly notes.
  Map<String, Object?> analyzeScholarlyNotes() => {
        'Ayanamsa_Integrity':
            'Lahiri/Chitra Paksha (Standard Modern Vāmācāra) - Matches Global standard.',
        'Formula_Audit': {
          'Tajika_Vivah_Saham':
              'Verified Day/Night specific calculation with 30-deg correction.',
          'KP_Significators':
              'Verified 2nd, 7th, 11th house sub-lord signification path.',
          'Double_Transit':
              'Scholarly Parashari union of Jupiter (5,7,9) and Saturn (3,7,10) aspects.',
          'Age_Filter':
              'Chronological age: ${pyStr(currentYearAge)}. Focusing on immediate transit manifests.',
        },
        'Bibliography': [
          'Bṛhat Parāśara Horā Śāstra',
          'Jaimini Upadeśa Sūtras',
          'Bhṛgu Nandi Nāḍī',
          'Prasna Marga',
          'Tājika Nīlakaṇṭhī',
          'Deva Keralam',
          'Phaladīpikā',
        ],
        'Research_Integrity':
            '100% loss-less union of researched information across scholarly Jyotisha synthesis.',
      };

  /// Jaimini Darakaraka decoding.
  Map<String, Object?> _decodeDarakaraka(Object? dk) {
    final base = _dkProfiles[dk];
    final prof = <String, Object?>{
      ...?base,
      if (base == null) 'Note': 'General Darakaraka impact.',
    };
    if (d9Planets.isNotEmpty && d9Planets.containsKey(dk)) {
      final navSign = getSign(d9Planets[dk]!);
      final isOwn = signLords[navSign] == dk;
      prof['D9_Placement'] = {
        'Sign': zodiacSigns[navSign],
        'Quality': isOwn
            ? 'Strengthens the soul-level bond'
            : 'Karmic adjustments required',
      };
    }
    return prof;
  }

  /// Spouse career: 10th from 7th, 10th from Venus, D9 7th lord.
  Map<String, Object?> _analyzeSpouseProfession() {
    final res = <String, Object?>{};
    res['10th_from_7th_House'] = {
      'Sign': zodiacSigns[(ascSign + 3) % 12],
      'Occupants': getPlanetInHouse(4, ascSign, planets),
      'Lord': signLords[(ascSign + 3) % 12],
      'Indication': "Primary indicator of spouse's status and career focus.",
    };
    if (planets.containsKey('Venus')) {
      final v10 = (getSign(planets['Venus']!) + 9) % 12;
      res['10th_from_Venus'] = {
        'Sign': zodiacSigns[v10],
        'Lord': signLords[v10],
        'Indication': "Internal motivation and quality of spouse's work.",
      };
    }
    if (d9Planets.containsKey(d9SeventhLord)) {
      res['D9_7th_Lord_Context'] =
          "Spouse's career success likely connected to $d9SeventhLord significations.";
    }
    return res;
  }

  /// Meeting venues from the 7th lord's house in the Rashi and Moon charts.
  Map<String, Object?> _analyzeMeetingCircumstances() {
    final slH =
        getHouseNumFromLagna(getSign(planets[seventhLord] ?? 0), ascSign);
    final rashi = _venueMap[slH] ?? 'General social encounter.';
    var moon = 'Unknown';
    if (planets.containsKey('Moon')) {
      final mSign = getSign(planets['Moon']!);
      final m7l = signLords[(mSign + 6) % 12];
      final mH = getHouseNumFromLagna(getSign(planets[m7l] ?? 0), mSign);
      moon = _venueMap[mH] ??
          'Moon chart indicates internal alignment for meeting.';
    }
    return {
      'D1_Meeting_Venue': rashi,
      'Moon_Chart_Meeting_Venue': moon,
      'Permutation_Synthesis': rashi == moon
          ? 'Alignment exists'
          : 'Multiple potential meeting venues indicated.',
    };
  }
}

/// `list(dict.fromkeys(xs))` for arbitrary values.
List<Object?> _uniqObj(Iterable<Object?> xs) {
  final out = <Object?>[];
  for (final x in xs) {
    if (!out.contains(x)) {
      out.add(x);
    }
  }
  return out;
}

const Map<int, String> _venueMap = {
  1: 'Through self-effort, personal initiatives, or a direct proposal.',
  2: 'Through family gatherings, financial institutions, or shared resources.',
  3: 'Through social media, online platforms, short travel, or siblings.',
  4: "Near home, through property matters, domestic events, or mother's side.",
  5: 'At colleges, romantic settings, creative hobbies, or sports events.',
  6: 'In workplace, health settings, hospitals, or through service deeds.',
  7: 'Direct fated encounter, public event, or business dealings.',
  8: 'Unexpected crisis, occult meets, insurance/tax matters, or hidden places.',
  9: 'Long-distance travel, university, temples, or through spiritual mentors.',
  10: 'High-visibility professional environment, career networks, or leadership boards.',
  11: 'Through social circles, large networks, gainful events, or common friends.',
  12: 'In foreign lands, hospitals, retreats, or through distant connections.',
};

const Map<String, Map<String, String>> _dkProfiles = {
  'Sun': {
    'Nature': 'Authoritative, confident, natural leader.',
    'Appearance': 'Elegant, good-looking, regal posture.',
    'Behavior':
        'Ego-conscious, influential. May seek dominance in relationship.',
    'Profession': 'Government, politics, leadership roles, administration.',
  },
  'Moon': {
    'Nature': 'Nurturing, emotional, sensitive, family-oriented.',
    'Appearance': 'Fair complexion, attractive face, round features.',
    'Behavior': 'Caring, adaptable, but prone to moodiness or fluctuations.',
    'Profession': 'Healthcare, education, culinary arts, social service.',
  },
  'Mars': {
    'Nature': 'Energetic, courageous, assertive, competitive.',
    'Appearance': 'Well-built, athletic, sharp features.',
    'Behavior':
        'Impulsive, headstrong, protective. Prone to anger if provoked.',
    'Profession': 'Engineering, military, police, technical fields, sports.',
  },
  'Mercury': {
    'Nature': 'Intellectual, witty, communicative, fun-loving.',
    'Appearance': 'Youthful, expressive eyes, slender build.',
    'Behavior':
        'Curious, youthful outlook, skillful in speech. Prone to fickleness.',
    'Profession': 'Business, trade, mathematics, communication, teaching.',
  },
  'Jupiter': {
    'Nature': 'Wise, spiritual, generous, morally upright.',
    'Appearance': 'Tall/Medium height, dignified look, healthy body.',
    'Behavior': 'Supportive, traditional, deeply philosophical and guiding.',
    'Profession': 'Law, judiciary, banking, advisory, religious roles.',
  },
  'Venus': {
    'Nature': 'Romantic, artistic, charming, refined tastes.',
    'Appearance': 'Very attractive, beautiful eyes/hair, stylish.',
    'Behavior': 'Appreciative of luxury, harmonious, excellent social skills.',
    'Profession': 'Art, fashion, luxury, hospitality, finance.',
  },
  'Saturn': {
    'Nature': 'Disciplined, mature, responsible, practical.',
    'Appearance': 'Lean features, serious look, often looks older/mature.',
    'Behavior': 'Grounded, loyal, hard-working, emotionally reserved.',
    'Profession':
        'Research, management, engineering, administration, agriculture.',
  },
  'Rahu': {
    'Nature': 'Ambitious, unconventional, intense, magnetic.',
    'Appearance': 'Unique/Exotic look, penetrating gaze.',
    'Behavior':
        'Sharp intellect, potentially manipulative or deeply obsessive.',
    'Profession': 'Technology, media, politics, foreign trade, chemicals.',
  },
  'Ketu': {
    'Nature': 'Introverted, spiritual, detached, mystical.',
    'Appearance': 'Subtle features, simple or non-ostentatious look.',
    'Behavior': 'Intuitive, non-materialistic, prone to periods of isolation.',
    'Profession':
        'Astrology, research, computer programming, occult, medicine.',
  },
};
