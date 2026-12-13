/// Port of `astrology/horoscope/horoscope.py`: Avkahada Chakra, Ghatak,
/// favourable points, Panchanga predictions and Prasna mathematics.
library;

import '../core/constants_data.dart'
    show
        chaldeanCharmap,
        fingerMapping,
        functionalBeneficsMapping,
        gemstoneMapping,
        ghatakTable,
        luckyNumbersMapping,
        metalMapping,
        nakshatraAttrs,
        nakshatraSounds,
        payaNakshatraMapping,
        planetsList,
        pythagoreanCharmap,
        signLords,
        tatvaMapping,
        varnaMapping,
        vashyaMapping,
        vedicNumerologyRelationships,
        yogakarakaMapping;
import '../core/py_compat.dart';
import '../utils.dart' show getFunctionalNature;

Map<String, Object?> calculateAvkahadaChakra(
  num moonLon,
  int moonSig,
  int nakIdx,
  int nakPada,
) {
  final at = nakshatraAttrs[nakIdx] ?? const <String, String>{};
  var actualVashya = vashyaMapping[moonSig] ?? '?';
  if (moonSig == 9) {
    final degInSign =
        moonLon is int ? pyIntMod(moonLon, 30) : pyMod(moonLon.toDouble(), 30);
    actualVashya = degInSign < 15 ? 'Chatushpad' : 'Jalchar';
  }
  final y = nakIdx >= 17 ? 'Parbhaag' : (nakIdx >= 5 ? 'Madhya' : 'Poorva');
  final s = 1 <= nakPada && nakPada <= 4
      ? pyListIndex(pyListIndex(nakshatraSounds, nakIdx), nakPada - 1)
      : '?';
  final payaNak = getPaya(nakIdx);
  return {
    'Varna': varnaMapping[moonSig] ?? '?',
    'Vashya': actualVashya,
    'Yoni': at['yoni'] ?? '-',
    'Gana': at['gana'] ?? '-',
    'Nadi': at['nadi'] ?? '-',
    'Symbol': at['symbol'] ?? '-',
    'Name_Alphabet': s,
    'Tatva': tatvaMapping[moonSig] ?? '?',
    'Yunja': y,
    'Paya': payaNak,
  };
}

String getPaya(int idx, [String method = 'nakshatra']) {
  if (method == 'nakshatra') {
    final m = payaNakshatraMapping[idx];
    if (m != null) {
      return m;
    }
    return 17 <= idx && idx <= 25 ? 'Copper' : 'Silver';
  }
  return const {
        1: 'Gold',
        6: 'Gold',
        11: 'Gold',
        2: 'Silver',
        5: 'Silver',
        9: 'Silver',
        3: 'Copper',
        7: 'Copper',
        10: 'Copper',
      }[idx] ??
      'Iron';
}

Map<String, Object?> getGhatakDetails(int moonSig) {
  final d = Map<String, Object?>.of(ghatakTable[moonSig] ?? const {});
  final bp = [
    for (final p in planetsList)
      if (p != 'Rahu' &&
          p != 'Ketu' &&
          getFunctionalNature(p, moonSig).contains('Malefic'))
        p,
  ];
  if (bp.isNotEmpty) {
    d['Bad_Planets'] = '${bp.join(', ')} (Calc)';
  }
  return d;
}

/// Python `s[:3]`.
String _first3(String s) {
  final r = s.runes.toList();
  return String.fromCharCodes(r.length > 3 ? r.sublist(0, 3) : r);
}

int _red(int n) {
  if (n <= 9) {
    return n;
  }
  var sum = 0;
  for (final c in '$n'.codeUnits) {
    sum += c - 0x30;
  }
  return _red(sum);
}

const Map<String, int> _nameValues = {
  'A': 1, 'I': 1, 'J': 1, 'Q': 1, 'Y': 1, //
  'B': 2, 'K': 2, 'R': 2,
  'C': 3, 'G': 3, 'L': 3, 'S': 3,
  'D': 4, 'M': 4, 'T': 4,
  'E': 5, 'H': 5, 'N': 5, 'X': 5,
  'U': 6, 'V': 6, 'W': 6,
  'O': 7, 'Z': 7,
  'F': 8, 'P': 8,
};

/// [birthDate] is Python's `(day, month, year)` tuple, or null.
Map<String, Object?> getFavourablePoints(
  int lagnaSig,
  int moonSig, {
  String nameStr = 'User',
  List<int>? birthDate,
}) {
  final ll = pyMapGet(signLords, lagnaSig);
  pyMapGet(signLords, moonSig);
  final ykRaw =
      yogakarakaMapping[lagnaSig] ?? functionalBeneficsMapping[lagnaSig] ?? ll;
  if (ykRaw is! String) {
    pyListIndex(ykRaw as List<Object?>, 0);
  }
  Map<String, Object?> stone(String pl, String t) => {
        'Type': t,
        'Stone': gemstoneMapping[pl] ?? '?',
        'Planet': pl,
        'Metal': metalMapping[pl] ?? '?',
        'Finger': fingerMapping[pl] ?? 'Ring',
        'Mantra': 'Om ${_first3(pl)} Namah',
      };
  final gs = <String, Map<String, Object?>>{
    'Life_Stone': stone(ll, 'Life Stone'),
    'Lucky_Stone':
        stone(pyMapGet(signLords, pyIntMod(lagnaSig + 8, 12)), 'Lucky Stone'),
    'Benefic_Stone':
        stone(pyMapGet(signLords, pyIntMod(lagnaSig + 4, 12)), 'Benefic Stone'),
  };
  final ln = luckyNumbersMapping[lagnaSig] ?? '';
  final gp = [
    for (final p in planetsList)
      if (p != 'Rahu' &&
          p != 'Ketu' &&
          (getFunctionalNature(p, lagnaSig).contains('Benefic') ||
              getFunctionalNature(p, lagnaSig).contains('Yogakaraka')))
        p,
  ].join(', ');

  var numerology = <String, Object?>{};
  if (birthDate != null && birthDate.isNotEmpty) {
    if (birthDate.length != 3) {
      throw PyValueError(
          'expected 3 values to unpack, got ${birthDate.length}');
    }
    final d = birthDate[0];
    final m = birthDate[1];
    final y = birthDate[2];
    final name = pyUpper(nameStr).replaceAll(' ', '');
    final rd = _red(d);
    final dst = _red(d + m + y);
    var nmv = 0;
    for (final c in name.runes) {
      nmv += _nameValues[String.fromCharCode(c)] ?? 0;
    }
    int nameNum(Map<String, int> charmap) {
      var sum = 0;
      for (final c in name.runes) {
        sum += charmap[String.fromCharCode(c)] ?? 0;
      }
      return _red(sum);
    }

    final rels = vedicNumerologyRelationships[rd] ??
        const {'Friends': '', 'Neutral': '', 'Enemy': ''};
    numerology = {
      'Name_Number': _red(nmv),
      'Name_Number_Chaldean': nameNum(chaldeanCharmap),
      'Name_Number_Pythagorean': nameNum(pythagoreanCharmap),
      'Radical_Number': rd,
      'Radical_Ruler': const {
            1: 'Sun',
            2: 'Moon',
            3: 'Jupiter',
            4: 'Rahu',
            5: 'Mercury',
            6: 'Venus',
            7: 'Ketu',
            8: 'Saturn',
            9: 'Mars',
          }[rd] ??
          '?',
      'Destiny_Number': dst,
      'Friendly_Numbers': pyMapGet(rels, 'Friends'),
      'Evil_Numbers': pyMapGet(rels, 'Enemy'),
      'Neutral_Numbers': pyMapGet(rels, 'Neutral'),
    };
  }

  return {
    'Numerology': numerology,
    'Gemstones': {
      for (final e in gs.entries)
        e.key: {
          ...e.value,
          'Mantra': 'Om ${_first3(e.value['Planet']! as String)} Namah',
        },
    },
    'Astrological_Points': {
      'Yogakaraka': pyStr(ykRaw),
      'Lucky_Numbers': ln,
      'Lucky_Days': const {
            0: 'Tue, Sun, Mon',
            1: 'Wed, Fri, Sat',
            2: 'Wed, Fri, Mon',
            3: 'Tue, Mon',
            4: 'Sun, Tue, Mon',
            5: 'Wed, Fri, Sat',
            6: 'Fri, Wed, Sat',
            7: 'Tue, Thu, Mon',
            8: 'Sun, Tue, Thu',
            9: 'Wed, Fri, Sat',
            10: 'Sat, Fri, Wed',
            11: 'Thu, Mon, Tue',
          }[lagnaSig] ??
          '',
      'Lucky_Stone': gs['Lucky_Stone']!['Stone'],
      'Lucky_Metal': gs['Lucky_Stone']!['Metal'],
      'Friendly_Signs': const {
            0: 'Aries, Scorpio, Leo, Sagittarius, Pisces, Capricorn, Aquarius',
            1: 'Capricorn, Aquarius, Taurus, Libra, Gemini, Virgo, Cancer, Leo',
            2: 'Gemini, Virgo, Taurus, Libra, Sagittarius, Pisces, Capricorn, '
                'Aquarius',
            3: 'Aries, Scorpio, Sagittarius, Pisces',
            4: 'Aries, Scorpio, Leo, Sagittarius, Pisces',
            5: 'Gemini, Virgo, Taurus, Libra',
            6: 'Capricorn, Aquarius, Taurus, Libra, Gemini, Virgo',
            7: 'Sagittarius, Pisces, Leo, Cancer',
            8: 'Aries, Scorpio, Leo, Gemini, Virgo',
            9: 'Taurus, Libra, Capricorn, Aquarius, Gemini, Virgo',
            10: 'Taurus, Libra, Capricorn, Aquarius, Sagittarius, Pisces, '
                'Cancer',
            11: 'Sagittarius, Pisces, Aries, Scorpio, Cancer',
          }[lagnaSig] ??
          '',
      'Good_Planets': gp,
    },
  };
}

Object? _get(Object? m, String k, Object? dflt) {
  final map = m! as Map<String, Object?>;
  return map.containsKey(k) ? map[k] : dflt;
}

Map<String, Object?> getPanchangaPredictions(Map<String, Object?> data) {
  final preds = <String, Object?>{};

  final tithi = _get(data, 'Tithi', <String, Object?>{});
  final tName = _get(tithi, 'name', '');
  _get(tithi, 'index', 1);
  bool inList(Object? v, List<String> l) => v is String && l.contains(v);
  if (inList(tName, ['Nanda', 'Pratipada', 'Shashti', 'Ekadashi'])) {
    preds['Tithi'] =
        'Born in Nanda Tithi: Joyful, seeks pleasures, generally happy.';
  } else if (inList(tName, ['Bhadra', 'Dwitiya', 'Saptami', 'Dwadashi'])) {
    preds['Tithi'] =
        'Born in Bhadra Tithi: Good for growth, health, and general well-being.';
  } else if (inList(tName, ['Jaya', 'Tritiya', 'Ashtami', 'Trayodashi'])) {
    preds['Tithi'] =
        'Born in Jaya Tithi: Victorious, successful in undertakings, skilled.';
  } else if (inList(tName, ['Rikta', 'Chaturthi', 'Navami', 'Chaturdashi'])) {
    preds['Tithi'] = 'Born in Rikta Tithi: Strong-willed, may face struggles '
        'but capable of hard work.';
  } else if (inList(tName, ['Purna', 'Panchami', 'Dashami', 'Purnima'])) {
    preds['Tithi'] =
        'Born in Purna Tithi: Complete, wealthy, fond of food and comforts.';
  } else if (tName == 'Amavasya') {
    preds['Tithi'] =
        'Born in Amavasya: Deep thinker, secretive, connection to ancestors.';
  } else {
    preds['Tithi'] = 'Born in ${pyStr(tName)}: Generally auspicious.';
  }

  final vara = _get(_get(data, 'Vara', <String, Object?>{}), 'name', '');
  const varaPreds = {
    'Ravivara': 'Sunday: Energetic, leadership qualities, enthusiastic, '
        'slightly hot-tempered.',
    'Somavara': 'Monday: Gentle, emotional, fond of liquids/milk, adaptable, '
        'peace-loving.',
    'Mangalvara': 'Tuesday: Courageous, adventurous, technical skills, prone '
        'to anger.',
    'Budhavara':
        'Wednesday: Intelligent, communicative, business-minded, witty.',
    'Guruvara':
        'Thursday: Wise, religious, respectful to elders, philosophical.',
    'Shukravara':
        'Friday: Artistic, fond of luxury, pleasures, and beautiful things.',
    'Shanivara': 'Saturday: Hardworking, disciplined, serious, may face '
        'delays but perseveres.',
  };
  preds['Vara'] = (vara is String ? varaPreds[vara] : null) ?? 'Unknown Day';

  final nak = _get(data, 'Nakshatra', <String, Object?>{});
  final nName = _get(nak, 'name', '');
  preds['Nakshatra'] =
      'Born in ${pyStr(nName)}: Influence of ${pyStr(_get(nak, 'lord', 'Unknown'))} '
      'planet. See specific Nakshatra traits.';

  final yoga = _get(_get(data, 'Yoga', <String, Object?>{}), 'name', '');
  if (inList(yoga, [
    'Vishkumbha',
    'Atiganda',
    'Shula',
    'Ganda',
    'Vyaghata',
    'Vajra',
    'Vyatipata',
    'Parigha',
    'Vaidhriti',
  ])) {
    preds['Yoga'] = 'Born in ${pyStr(yoga)} Yoga: May face some obstacles or '
        'health challenges; resilience required.';
  } else {
    preds['Yoga'] = 'Born in ${pyStr(yoga)} Yoga: Generally auspicious, '
        'supportive of success and harmony.';
  }

  final karana = _get(_get(data, 'Karana', <String, Object?>{}), 'name', '');
  if (inList(karana, ['Shakuni', 'Chatushpada', 'Naga', 'Kimstughna'])) {
    preds['Karana'] = 'Born in ${pyStr(karana)} (Sthira Karana): Steady, '
        'fixed in purpose, may be slow but stable.';
  } else if (karana == 'Vishti') {
    preds['Karana'] = 'Born in Vishti (Bhadra): Strong, aggressive, capable '
        'of destroying enemies, but life may have struggle.';
  } else {
    preds['Karana'] =
        'Born in ${pyStr(karana)}: Active, variable, success through effort.';
  }
  return preds;
}

Map<String, Object?> generateAshtamangalaNumber(
  int pile1,
  int pile2,
  int pile3,
) {
  final total = pile1 + pile2 + pile3;
  if (total != 108) {
    throw PyValueError(
        'Ashtamangala requires exactly 108 cowries, got $total.');
  }
  int rem(int count) {
    final r = pyIntMod(count, 8);
    return r == 0 ? 8 : r;
  }

  final p1 = rem(pile1);
  final p2 = rem(pile2);
  final p3 = rem(pile3);
  Map<String, Object?> analyze(int d, String timeline) {
    final isOdd = pyIntMod(d, 2) != 0;
    return {
      'digit': d,
      'timeline': timeline,
      'is_auspicious': isOdd,
      'nature': isOdd ? 'Good/Auspicious' : 'Bad/Inauspicious',
    };
  }

  return {
    'ashtamangala_number': int.parse('$p1$p2$p3'),
    'breakdown': [
      analyze(p1, 'Past'),
      analyze(p2, 'Present'),
      analyze(p3, 'Future'),
    ],
    'overall_auspiciousness':
        p1.isOdd && p2.isOdd && p3.isOdd ? 'Favorable' : 'Mixed/Check Doshas',
  };
}

double calculateNavamsaPrasnaDegree(num number) {
  if (!(1 <= number && number <= 108)) {
    throw PyValueError('Navamsa Prasna number must be between 1 and 108.');
  }
  const navamsaSpan = 30 / 9.0;
  final idx = number - 1;
  return idx.toDouble() * navamsaSpan;
}
