// Port of astrology/medical/death_prediction.py: DeathPredictionEngine
// (Maraka, Badhaka, Trisadaya, 64th Navamsha, 22nd Drekkana, Ayurdaya span,
// dasha overlays, D30/D8/D11/D16/D27/D60 modifiers and the final synthesis).
// ignore_for_file: no_adjacent_strings_in_list

import '../core/constants_data.dart'
    show
        acuteDeathModifiers,
        d60KarmaDeities,
        deathLocations,
        dualSigns,
        fatalDiseasesD30,
        fixedSigns,
        movableSigns,
        planetsList,
        signLords,
        zodiacSigns;
import '../core/core.dart' show getHouseNumFromLagna, getSign, normalize;
import '../core/py_compat.dart';
import '../doshas/engine.dart' show checkKaalsarp;
import '../horoscope/aspects.dart' show getAspectsToHouse;
import '../horoscope/divisional.dart' show divisional;
import '../horoscope/points.dart' show calculateBhriguBindu, checkMrityuBhaga;
import '../strengths/avasthas.dart' show getBaaladiAvastha;
import '../strengths/combustion.dart' show checkCombustionSimple;

/// Python f-string formatting of a value (datetimes print as `str(dt)`).
String _s(Object? v) => v is PyDateTime ? v.toString() : pyStr(v);

Object? _get(Object? m, String key, [Object? dflt]) {
  if (m is Map) {
    return m.containsKey(key) ? m[key] : dflt;
  }
  throw PyAttributeError(
    "'${pyTypeName(m)}' object has no attribute 'get'",
  );
}

List<Object?> _iter(Object? v) {
  if (v is List) {
    return v.cast<Object?>();
  }
  throw PyTypeError("'${pyTypeName(v)}' object is not iterable");
}

bool _isNum(Object? v) => v is num || v is bool;

double _numKey(Object? v) => v is bool ? (v ? 1.0 : 0.0) : (v! as num) * 1.0;

final RegExp _strptimeRe = RegExp(
  r'(\d\d\d\d)-(1[0-2]|0[1-9]|[1-9])-(3[0-1]|[1-2]\d|0[1-9]|[1-9]| [1-9])'
  r'\s+(2[0-3]|[0-1]\d|\d):([0-5]\d|\d):(6[0-1]|[0-5]\d|\d)',
  caseSensitive: false,
);

/// `datetime.strptime(s, "%Y-%m-%d %H:%M:%S")`.
PyDateTime _strptime(String s) {
  final m = _strptimeRe.matchAsPrefix(s);
  if (m == null) {
    throw PyValueError(
      'time data ${pyReprStr(s)} does not match format '
      "'%Y-%m-%d %H:%M:%S'",
    );
  }
  if (m.end != s.length) {
    throw PyValueError('unconverted data remains: ${s.substring(m.end)}');
  }
  return PyDateTime(
    int.parse(m[1]!),
    int.parse(m[2]!),
    int.parse(m[3]!.trim()),
    int.parse(m[4]!),
    int.parse(m[5]!),
    int.parse(m[6]!),
  );
}

int _key(PyDateTime d) => DateTime.utc(
      d.year,
      d.month,
      d.day,
      d.hour,
      d.minute,
      d.second,
      0,
      d.microsecond,
    ).microsecondsSinceEpoch;

const Map<int, String?> _yogakarakaMap = {
  0: null,
  1: 'Saturn',
  2: null,
  3: 'Mars',
  4: 'Mars',
  5: null,
  6: 'Saturn',
  7: null,
  8: null,
  9: 'Venus',
  10: 'Venus',
  11: null,
};

const List<String> _malefics5 = ['Saturn', 'Mars', 'Rahu', 'Ketu', 'Sun'];

/// Ayurdaya and Maraka prediction engine.
class DeathPredictionEngine {
  DeathPredictionEngine(
    this.planets,
    this.ascLon,
    this.moonLon, {
    List<Object?>? vimsottariDasha,
    List<Object?>? yoginiDasha,
    Map<String, Object?>? longevityReport,
    Map<String, Object?>? nadiTransits,
    Map<String, Object?>? bhavaChalitMapping,
    this.birthDatetime,
  })  : ascSign = getSign(ascLon),
        moonSign = getSign(moonLon),
        vimsottariDasha = vimsottariDasha ?? const [],
        yoginiDasha = yoginiDasha ?? const [],
        longevityReport = longevityReport ?? const {},
        nadiTransits = nadiTransits ?? const {},
        bhavaChalitMapping = bhavaChalitMapping ?? const {} {
    for (final n in const [1, 3, 8, 9, 11, 16, 27, 30, 60]) {
      dCharts[n] = _batchDivisional(n);
    }
  }

  final Map<String, double> planets;
  final double ascLon;
  final double moonLon;
  final PyDateTime? birthDatetime;
  final int ascSign;
  final int moonSign;
  final List<Object?> vimsottariDasha;
  final List<Object?> yoginiDasha;
  final Map<String, Object?> longevityReport;
  final Map<String, Object?> nadiTransits;
  final Map<String, Object?> bhavaChalitMapping;
  final Map<int, Map<String, int>> dCharts = {};

  Map<String, int> _batchDivisional(int n) {
    final res = <String, int>{};
    for (final p in planetsList) {
      if (planets.containsKey(p)) {
        res[p] = divisional(planets[p]!, n).$1;
      }
    }
    res['Ascendant'] = divisional(ascLon, n).$1;
    if (n == 9) {
      res['Moon'] = divisional(moonLon, 9).$1;
    }
    return res;
  }

  List<String> getPlanetInHouse(int divNumber, int targetHouse) {
    final chart = dCharts[divNumber]!;
    final ascSignD = chart['Ascendant']!;
    return [
      for (final p in planetsList)
        if (chart[p] != null &&
            getHouseNumFromLagna(chart[p]!, ascSignD) == targetHouse)
          p,
    ];
  }

  int _houseOf(String p) => pyIntMod(getSign(planets[p]!) - ascSign, 12) + 1;

  /// BPHS Ch.44, Laghu Parashari, Phaladipika Ch.14 Maraka analysis.
  Map<String, Object?> calculateMarakaHierarchy() {
    final marakas = <Map<String, Object?>>[];
    final secondSign = pyIntMod(ascSign + 1, 12);
    final seventhSign = pyIntMod(ascSign + 6, 12);
    final lord2 = signLords[secondSign]!;
    final lord7 = signLords[seventhSign]!;
    final z2 = zodiacSigns[secondSign];
    final z7 = zodiacSigns[seventhSign];

    final occupants2 = getPlanetInHouse(1, 2);
    final occupants7 = getPlanetInHouse(1, 7);

    for (final p in occupants2) {
      marakas.add({
        'planet': p,
        'role': 'Maraka Sthana Occupant (2nd House)',
        'house': 2,
        'sign': z2,
        'reasoning': '$p occupies the 2nd house. Per BPHS and Laghu '
            'Parashari, a planet occupying a Maraka Sthana acts as an '
            'independent Maraka.',
      });
    }
    for (final p in occupants7) {
      marakas.add({
        'planet': p,
        'role': 'Maraka Sthana Occupant (7th House)',
        'house': 7,
        'sign': z7,
        'reasoning': '$p occupies the 7th house (12th from 8th house of '
            'longevity). It acquires Maraka capabilities.',
      });
    }

    int? lord2House;
    int? lord7House;
    if (planets.containsKey(lord2)) {
      lord2House = _houseOf(lord2);
    }
    if (planets.containsKey(lord7)) {
      lord7House = _houseOf(lord7);
    }

    marakas.add({
      'planet': lord2,
      'role': 'Primary Marakesh (2nd Lord)',
      'house': 2,
      'sign': z2,
      'placed_in_house': lord2House,
      'reasoning': '$lord2 rules the 2nd house ($z2). BPHS Ch.44 designates '
          'the 2nd Lord as a stronger Marakesh than the 7th Lord. Currently '
          'placed in house ${_s(lord2House)}.',
    });
    if (lord7 != lord2) {
      marakas.add({
        'planet': lord7,
        'role': 'Marakesh (7th Lord)',
        'house': 7,
        'sign': z7,
        'placed_in_house': lord7House,
        'reasoning': '$lord7 rules the 7th house ($z7). Classically milder '
            'than the 2nd Lord per BPHS. Currently placed in house '
            '${_s(lord7House)}.',
      });
    }

    final signLord2 = signLords[secondSign]!;
    final signLord7 = signLords[seventhSign]!;

    List<String> names() => [for (final m in marakas) m['planet']! as String];

    for (final p in planetsList) {
      if (planets.containsKey(p) && getSign(planets[p]!) == secondSign) {
        if (!names().contains(p)) {
          marakas.add({
            'planet': p,
            'role': 'Planet in 2nd Sign ($z2)',
            'house': 2,
            'sign': z2,
            'reasoning': '$p is placed in $z2, the sign of the 2nd house. It '
                'absorbs Maraka energy from this sign.',
          });
        }
      }
    }
    for (final p in planetsList) {
      if (planets.containsKey(p) && getSign(planets[p]!) == seventhSign) {
        if (!names().contains(p)) {
          marakas.add({
            'planet': p,
            'role': 'Planet in 7th Sign ($z7)',
            'house': 7,
            'sign': z7,
            'reasoning': '$p is placed in $z7, the sign of the 7th house. It '
                'absorbs Maraka energy from this sign.',
          });
        }
      }
    }

    for (final p in [...occupants2, ...occupants7]) {
      if (planets.containsKey(p)) {
        final disp = signLords[getSign(planets[p]!)]!;
        if (!names().contains(disp)) {
          marakas.add({
            'planet': disp,
            'role': 'Maraka Dispositor',
            'house': occupants2.contains(p) ? 2 : 7,
            'sign': zodiacSigns[getSign(planets[p]!)],
            'reasoning': '$disp is the sign lord (dispositor) of $p, which '
                'occupies a Maraka house.',
          });
        }
      }
    }

    var saturnConnected = false;
    if (planets.containsKey('Saturn')) {
      final satSign = getSign(planets['Saturn']!);
      for (final m in marakas) {
        final mp = m['planet']! as String;
        if (planets.containsKey(mp) && mp != 'Saturn') {
          if (satSign == getSign(planets[mp]!)) {
            saturnConnected = true;
            break;
          }
        }
      }
      if (!saturnConnected) {
        final satHouse = pyIntMod(satSign - ascSign, 12) + 1;
        for (final m in marakas) {
          final mp = m['planet']! as String;
          if (planets.containsKey(mp)) {
            final diff = pyIntMod(_houseOf(mp) - satHouse, 12);
            if (const [2, 6, 9].contains(diff)) {
              saturnConnected = true;
              break;
            }
          }
        }
      }
    }

    String? saturnNote;
    if (saturnConnected) {
      saturnNote = 'Saturn is connected to a Marakesh by conjunction or '
          'aspect. Per BPHS, Saturn becomes a first-rate killer when '
          'associated with Maraka planets.';
    } else if (names().contains('Saturn')) {
      saturnNote = 'Saturn itself occupies a Maraka Sthana.';
    }

    final rahuKetuNotes = <String>[];
    for (final node in const ['Rahu', 'Ketu']) {
      if (planets.containsKey(node)) {
        final nodeHouse = _houseOf(node);
        if (const [1, 7, 8, 12].contains(nodeHouse)) {
          rahuKetuNotes.add(
            '$node is in house $nodeHouse. Per BPHS, nodes in '
            '1st/7th/8th/12th acquire Maraka power.',
          );
        }
        for (final ml in [lord2, lord7]) {
          if (planets.containsKey(ml)) {
            if (pyIntMod(nodeHouse - _houseOf(ml), 12) == 6) {
              rahuKetuNotes.add(
                '$node is in the 7th from Marakesh $ml. Per BPHS, this '
                'grants Maraka status.',
              );
            }
          }
        }
      }
    }

    final result = <String, Object?>{
      'Maraka_Planets': marakas,
      'Sign_Lord_2nd_House': signLord2,
      'Sign_Lord_7th_House': signLord7,
    };
    if (saturnNote != null) {
      result['Saturn_Special_Rule'] = saturnNote;
    }
    if (rahuKetuNotes.isNotEmpty) {
      result['Rahu_Ketu_Maraka_Status'] = rahuKetuNotes;
    }
    return result;
  }

  List<String> _marakaNames() => [
        for (final m
            in calculateMarakaHierarchy()['Maraka_Planets']! as List<Object?>)
          (m! as Map<String, Object?>)['planet']! as String,
      ];

  /// Laghu Parashari: lords of the 3rd, 6th and 11th.
  List<Map<String, Object?>> calculateTrisadayaHierarchy() {
    const notes = {11: 'primary', 6: 'secondary', 3: 'tertiary'};
    const ordinals = {11: '11th', 6: '6th', 3: '3rd'};
    final out = <Map<String, Object?>>[];
    for (final h in const [11, 6, 3]) {
      final sign = pyIntMod(ascSign + (h - 1), 12);
      final lord = signLords[sign]!;
      int? placedIn;
      if (planets.containsKey(lord)) {
        placedIn = _houseOf(lord);
      }
      out.add({
        'planet': lord,
        'role': 'Trishadaaya Lord (${ordinals[h]})',
        'house': h,
        'sign': zodiacSigns[sign],
        'placed_in_house': placedIn,
        'reasoning': '$lord rules the ${ordinals[h]} house. Per Laghu '
            'Parashari, Trishadaaya lords are functional malefics. The '
            '${ordinals[h]} lord acts as a ${notes[h]} malefic. Currently '
            'placed in house ${_s(placedIn)}.',
      });
    }
    return out;
  }

  Map<String, Object?> calculateLongevityLords() {
    final lord8 = signLords[pyIntMod(ascSign + 7, 12)]!;
    final lord3 = signLords[pyIntMod(ascSign + 2, 12)]!;
    final lord8House = planets.containsKey(lord8) ? _houseOf(lord8) : null;
    final lord3House = planets.containsKey(lord3) ? _houseOf(lord3) : null;
    return {
      'Primary_Ayushkaraka': <String, Object?>{
        'planet': lord8,
        'role': '8th Lord',
        'placed_in_house': lord8House,
        'reasoning': '$lord8 rules the 8th house, governing longevity. '
            'Currently placed in house ${_s(lord8House)}.',
      },
      'Secondary_Ayushkaraka': <String, Object?>{
        'planet': lord3,
        'role': '3rd Lord (8th from 8th)',
        'placed_in_house': lord3House,
        'reasoning': '$lord3 rules the 3rd house (Bhavat Bhavam: 8th from '
            '8th). Placed in house ${_s(lord3House)}.',
      },
    };
  }

  /// Prasna Marga, Saravali: Badhaka Sthana.
  Map<String, Object?> calculateBadhakaSthana() {
    final int badhakaHouse;
    if (movableSigns.contains(ascSign)) {
      badhakaHouse = 11;
    } else if (fixedSigns.contains(ascSign)) {
      badhakaHouse = 9;
    } else {
      badhakaHouse = 7;
    }
    final badhakaSign = pyIntMod(ascSign + (badhakaHouse - 1), 12);
    final badhakesh = signLords[badhakaSign]!;
    final badhakeshHouse =
        planets.containsKey(badhakesh) ? _houseOf(badhakesh) : null;
    final occupants = getPlanetInHouse(1, badhakaHouse);
    final kind = movableSigns.contains(ascSign)
        ? 'Movable'
        : fixedSigns.contains(ascSign)
            ? 'Fixed'
            : 'Dual';
    return {
      'badhaka_house': badhakaHouse,
      'badhaka_sign': zodiacSigns[badhakaSign],
      'badhakesh': badhakesh,
      'badhakesh_placed_in_house': badhakeshHouse,
      'occupants': occupants,
      'reasoning': 'Per Prasna Marga, the Badhaka Sthana for '
          '${zodiacSigns[ascSign]} Lagna ($kind) is the ${badhakaHouse}th '
          'house. Badhakesh $badhakesh is placed in house '
          '${_s(badhakeshHouse)}. Prasna Marga considers Badhaka more potent '
          'than Maraka for timing death.',
    };
  }

  /// BPHS, Phaladipika, Laghu Parashari: 3rd, 8th and 12th lords.
  List<Map<String, Object?>> calculateSecondaryMarakas() {
    final thirdSign = pyIntMod(ascSign + 2, 12);
    final eighthSign = pyIntMod(ascSign + 7, 12);
    final twelfthSign = pyIntMod(ascSign + 11, 12);
    final lord12 = signLords[twelfthSign]!;
    final out = <Map<String, Object?>>[];
    for (final (lord, h, sign) in [
      (signLords[thirdSign]!, 3, thirdSign),
      (signLords[eighthSign]!, 8, eighthSign),
    ]) {
      final placedIn = planets.containsKey(lord) ? _houseOf(lord) : null;
      out.add({
        'planet': lord,
        'role': 'Secondary Maraka (${h}th Lord)',
        'house': h,
        'sign': zodiacSigns[sign],
        'placed_in_house': placedIn,
        'reasoning': '$lord rules the ${h}th house. Per BPHS and Phaladipika, '
            'the 3rd and 8th lords act as backup Marakas when primary '
            'Marakas do not operate.',
      });
    }
    final placed12 = planets.containsKey(lord12) ? _houseOf(lord12) : null;
    out.add({
      'planet': lord12,
      'role': 'Tertiary Maraka (12th Lord)',
      'house': 12,
      'sign': zodiacSigns[twelfthSign],
      'placed_in_house': placed12,
      'reasoning': '$lord12 rules the 12th house (loss, exit). Per Laghu '
          'Parashari, if no Maraka Dasha is running, the 12th lord can '
          'inflict death.',
    });
    return out;
  }

  /// Jataka Parijata Ch.5, Brihat Jataka Ch.6 protective factors.
  Map<String, Object?> analyzeProtectiveFactors() {
    final factors = <String, Object?>{};
    final occupants8 = getPlanetInHouse(1, 8);
    final jupiterIn8 = occupants8.contains('Jupiter');
    var jupiterAspects8 = false;
    if (planets.containsKey('Jupiter')) {
      final jupHouse = _houseOf('Jupiter');
      final aspectHouses = [
        for (final h in const [5, 7, 9]) pyIntMod(jupHouse + h - 1, 12) + 1,
      ];
      if (aspectHouses.contains(8)) {
        jupiterAspects8 = true;
      }
    }
    if (jupiterIn8) {
      factors['Jupiter_8th_Protection'] = 'Jupiter occupies the 8th house. '
          'Per Jataka Parijata, this provides significant protection to '
          'longevity and aids recovery.';
    } else if (jupiterAspects8) {
      factors['Jupiter_8th_Protection'] = 'Jupiter aspects the 8th house. Per '
          "Jataka Parijata, Jupiter's aspect on the 8th house protects "
          'longevity.';
    } else {
      factors['Jupiter_8th_Protection'] = 'Jupiter does not occupy or aspect '
          'the 8th house. No Jupiter protection on the house of longevity.';
    }

    final beneficsInKendra = <String>[
      for (final p in const ['Jupiter', 'Venus', 'Mercury', 'Moon'])
        if (planets.containsKey(p) && const [1, 4, 7, 10].contains(_houseOf(p)))
          p,
    ];
    if (beneficsInKendra.isNotEmpty) {
      factors['Arishta_Bhanga'] = 'Benefics in Kendra '
          '(${beneficsInKendra.join(', ')}). Per Brihat Jataka Ch.6, '
          'benefics in angular houses cancel early death combinations.';
    } else {
      factors['Arishta_Bhanga'] = 'No natural benefics occupy Kendra houses. '
          'Arishta Bhanga (cancellation of early death) is not activated.';
    }

    final lagnaLord = signLords[ascSign]!;
    final llHouse = planets.containsKey(lagnaLord) ? _houseOf(lagnaLord) : null;
    final inKT = llHouse != null && const [1, 4, 5, 7, 9, 10].contains(llHouse);
    if (inKT) {
      factors['Lagna_Lord_Strength'] = '$lagnaLord (Lagna Lord) is placed in '
          'house $llHouse (Kendra/Trikona). This strengthens overall '
          'vitality and longevity.';
    } else {
      factors['Lagna_Lord_Strength'] = '$lagnaLord (Lagna Lord) is placed in '
          'house ${_s(llHouse)}. Not in a Kendra or Trikona, limiting its '
          'protective potential.';
    }

    final yk = _yogakarakaMap[ascSign];
    if (yk != null && planets.containsKey(yk)) {
      final ykHouse = _houseOf(yk);
      final z = zodiacSigns[ascSign];
      if (const [2, 7].contains(ykHouse)) {
        factors['Yogakaraka_Maraka_Paradox'] = '$yk is the Yogakaraka for $z '
            'Lagna but occupies house $ykHouse (Maraka Sthana). Per Laghu '
            'Parashari, a Yogakaraka in a Maraka house first provides its '
            "material benefits, then acts as the 'releaser' at the end of a "
            'long life. It gives a decisive exit after fulfilling its benefic '
            'agenda.';
      } else {
        factors['Yogakaraka_Maraka_Paradox'] = '$yk is the Yogakaraka for $z '
            'Lagna, placed in house $ykHouse (not a Maraka Sthana). Per Laghu '
            'Parashari, a Yogakaraka generally protects and does not kill '
            'unless placed in the 2nd or 7th house.';
      }
    } else {
      factors['Yogakaraka_Maraka_Paradox'] = 'No Yogakaraka identified for '
          'this Lagna, or Yogakaraka not in chart data, or not in Maraka '
          'Sthana.';
    }
    return factors;
  }

  /// BPHS: 64th Navamsha from the Moon and from the Lagna.
  Map<String, Object?> calculate64thNavamsha() {
    final moonTarget = pyIntMod(dCharts[9]!['Moon']! + 3, 12);
    final moonLord = signLords[moonTarget]!;
    final lagnaTarget = pyIntMod(dCharts[9]!['Ascendant']! + 3, 12);
    final lagnaLord = signLords[lagnaTarget]!;
    return {
      'from_Moon': <String, Object?>{
        'navamsha_sign': zodiacSigns[moonTarget],
        'lord': moonLord,
        'exact_activation_degree': normalize(moonLon + 210.0),
        'significance': '$moonLord is the 64th Navamsha Lord from Moon. Per '
            'BPHS, this primarily affects mind, health crises, and mother.',
      },
      'from_Lagna': <String, Object?>{
        'navamsha_sign': zodiacSigns[lagnaTarget],
        'lord': lagnaLord,
        'exact_activation_degree': normalize(ascLon + 210.0),
        'significance': '$lagnaLord is the 64th Navamsha Lord from Lagna. Per '
            'BPHS, this primarily affects physical health and general '
            'wellbeing.',
      },
    };
  }

  Map<String, Object?> calculate22ndDrekkana() {
    final target = pyIntMod(dCharts[3]!['Ascendant']! + 7, 12);
    final kharesh = signLords[target]!;
    return {
      'drekkana_sign': zodiacSigns[target],
      'kharesh_lord': kharesh,
      'exact_activation_degree': normalize(ascLon + 210.0),
      'significance': '$kharesh is the Kharesh (Lord of 22nd Drekkana).',
    };
  }

  static Object? _years(Object? data) {
    if (data is Map) {
      return _get(data, 'Total_Years', 0);
    }
    return _isNum(data) ? data : 0;
  }

  /// Span from the strength-selected Ayurdaya method.
  Map<String, Object?> synthesizeAyurdayaDangerZone() {
    if (longevityReport.isEmpty) {
      return {'status': 'Longevity data not provided'};
    }
    final pindayu =
        _years(_get(longevityReport, 'Pindayu', <String, Object?>{}));
    final amsayu = _years(_get(longevityReport, 'Amsayu', <String, Object?>{}));
    final nisargayu =
        _years(_get(longevityReport, 'Nisargayu', <String, Object?>{}));

    final jFactors =
        _get(longevityReport, 'Jaimini_Lung_Factors', <String, Object?>{});
    final selRaw = _get(longevityReport, 'BPHS_Selection');
    final selection = pyTruthy(selRaw) ? selRaw! : <String, Object?>{};
    final selectedYears = _get(selection, 'Selected_Years');
    final method = _get(selection, 'Method_Selected');
    final report = <String, Object?>{
      'Pindayu_Years': pindayu,
      'Amsayu_Years': amsayu,
      'Nisargayu_Years': nisargayu,
      'Jaimini_Brahma': _get(jFactors, 'Brahma', 'Unknown'),
      'Jaimini_Maheshwara': _get(jFactors, 'Maheshwara', 'Unknown'),
      'Jaimini_Rudra': _get(jFactors, 'Rudra', 'Unknown'),
      'Method_Selected': method,
      'Selected_Years': selectedYears,
      'Strengths_Virupas': _get(selection, 'Strengths_Virupas'),
      'Calculated_Average_Lifespan': null,
    };
    if (selectedYears is! num) {
      report['Mathematical_Danger_Zone'] = 'No strength selection was '
          'supplied. Pindayu, Amsayu, and Nisargayu are not averaged into a '
          'lifespan.';
      return report;
    }
    final span = selectedYears.toDouble();
    final lo = pyFloor(span - 2);
    final hi = pyCeil(span + 2);
    final tiedRaw = _get(selection, 'Tied_Methods');
    final tied = pyTruthy(tiedRaw) ? tiedRaw! : const <Object?>[];
    if ((tied as List).length > 1) {
      report['Calculated_Average_Lifespan'] = span;
    }
    report['Mathematical_Danger_Zone'] = 'Selected ${_s(method)} span is '
        '${pyFormatF(span, 2)} years. A band of two years on either side runs '
        'from age $lo to $hi. The band is not a death date.';
    return report;
  }

  /// Vimshottari/Yogini/Nadi overlaps with Maraka/Trisadaya/Kharesh.
  Map<String, Object?> overlayDashaTransits() {
    final report = <String, Object?>{};
    final marakaPlanets = _marakaNames();
    final trisadayaPlanets = [
      for (final t in calculateTrisadayaHierarchy()) t['planet'],
    ];
    final nav64Lord =
        (calculate64thNavamsha()['from_Moon']! as Map<String, Object?>)['lord'];
    final khareshLord = calculate22ndDrekkana()['kharesh_lord'];

    final exact = <Object?>[];
    var secondary = <Object?>[];
    for (final md in vimsottariDasha) {
      if (marakaPlanets.contains(_get(md, 'lord'))) {
        for (final ad in _iter(_get(md, 'sub_periods', const <Object?>[]))) {
          if (trisadayaPlanets.contains(_get(ad, 'lord'))) {
            secondary.add(<String, Object?>{
              'Mahadasha_Maraka': _get(md, 'lord'),
              'Antardasha_Trisadaya': _get(ad, 'lord'),
              'Date_Range':
                  '${_s(_get(ad, 'start', ''))} to ${_s(_get(ad, 'end', ''))}',
            });
            for (final pd
                in _iter(_get(ad, 'sub_periods', const <Object?>[]))) {
              final pl = _get(pd, 'lord');
              if (pl == nav64Lord || pl == khareshLord) {
                exact.add(<String, Object?>{
                  'Mahadasha_Maraka': _get(md, 'lord'),
                  'Antardasha_Trisadaya': _get(ad, 'lord'),
                  'Pratyantardasha_Trigger': pl,
                  'Date_Range': '${_s(_get(pd, 'start', ''))} to '
                      '${_s(_get(pd, 'end', ''))}',
                });
              }
            }
          }
        }
      }
    }
    report['Vimshottari_Exact_Triggers'] = exact;
    report['Vimshottari_Secondary_Triggers'] = secondary;

    final yogini = <Object?>[];
    for (final yd in yoginiDasha) {
      final l = _get(yd, 'lord');
      if (marakaPlanets.contains(l) || trisadayaPlanets.contains(l)) {
        yogini.add(<String, Object?>{
          'Dasha_Lord': l,
          'Start_Date': _get(yd, 'start', ''),
          'End_Date': _get(yd, 'end', ''),
        });
      }
    }
    report['Yogini_Maraka_Alignments'] = yogini;

    final nadi = <Object?>[];
    final watch = [nav64Lord, khareshLord, ...marakaPlanets];
    for (final e in nadiTransits.entries) {
      for (final t in _iter(e.value)) {
        if (watch.contains(_get(t, 'planet'))) {
          nadi.add(<String, Object?>{
            'Event': e.key,
            'Planet': _get(t, 'planet'),
            'Date': _get(t, 'date'),
          });
        }
      }
    }
    report['Nadi_Transit_Cross_Reference'] = nadi;
    if (exact.isEmpty && secondary.isEmpty) {
      secondary = [
        <String, Object?>{
          'Status': 'Computed depth did not reach structural '
              'Maraka/Trisadaya/Trigger alignment within the 120-year span.',
        },
      ];
      report['Vimshottari_Secondary_Triggers'] = secondary;
    }
    return report;
  }

  /// BPHS: D1 Lagna lord in the D30 6th, 8th or 12th.
  List<String> analyzeD30ModeOfDeath() {
    final reports = <String>[];
    final lagnaLord = signLords[ascSign]!;
    final d30 = dCharts[30]!;
    if (d30.containsKey(lagnaLord)) {
      final h = getHouseNumFromLagna(d30[lagnaLord]!, d30['Ascendant']!);
      if (const [6, 8, 12].contains(h)) {
        reports.add(
          'Parashara D30 Rule Triggered: Lagna Lord ($lagnaLord) is in the '
          'Dusthana ${h}th house of Trimsamsa (D30).',
        );
        for (final p in getPlanetInHouse(30, h)) {
          if (p != lagnaLord && fatalDiseasesD30.containsKey(p)) {
            reports.add("Conjoined Malefic '$p': ${fatalDiseasesD30[p]}");
          }
        }
      }
    }
    final occupants8 = getPlanetInHouse(30, 8);
    if (occupants8.isNotEmpty) {
      reports
          .add('D30 8th House directly occupied by ${occupants8.join(', ')}.');
      for (final p in occupants8) {
        if (fatalDiseasesD30.containsKey(p)) {
          reports
              .add('Direct 8th House Affliction ($p): ${fatalDiseasesD30[p]}');
        }
      }
    }
    if (reports.isEmpty) {
      reports.add(
        'No strict Parashari afflictions on Lagna Lord or 8th House in D30. '
        'Implies peaceful or natural cessation.',
      );
    }
    return reports;
  }

  List<String> analyzeAcuteModifiers() {
    final modifiers = <String>[];
    final m8 = [
      for (final p in getPlanetInHouse(8, 8))
        if (_malefics5.contains(p)) p,
    ];
    if (m8.isNotEmpty) {
      modifiers.add(
        'D8 Malefics (${m8.join(', ')}): Strong indication of sudden, '
        'life-threatening crises and unexpected fatal obstacles.',
      );
    }
    final m11 = [
      for (final p in getPlanetInHouse(11, 8))
        if (_malefics5.contains(p)) p,
    ];
    if (m11.isNotEmpty) {
      modifiers.add(
        'D11 Malefics (${m11.join(', ')}): '
        '${pyMapGet(acuteDeathModifiers, 'D11_8th_Malefic')}',
      );
    }
    final d1FourthLord = signLords[pyIntMod(ascSign + 3, 12)]!;
    if (getPlanetInHouse(16, 8).contains(d1FourthLord)) {
      modifiers
          .add(pyMapGet(acuteDeathModifiers, 'D16_8th_Afflicted_4th_Lord'));
    }
    return modifiers;
  }

  String analyzeD27PhysicalStrength() {
    final ascLord = signLords[dCharts[27]!['Ascendant']!]!;
    final mal = [
      for (final p in getPlanetInHouse(27, 8))
        if (_malefics5.contains(p)) p,
    ];
    var report = 'D27 Ascendant Lord is $ascLord. ';
    if (mal.isNotEmpty) {
      report += 'The presence of malefics (${mal.join(', ')}) in the D27 8th '
          'house indicates weak physical tissue strength to survive severe '
          'health crises.';
    } else {
      report += 'No major malefics in the D27 8th house, suggesting inherent '
          'physical strength to endure diseases.';
    }
    return report;
  }

  String determineLocation() {
    final eighth = pyIntMod(ascSign + 7, 12);
    const modalityKeys = {0: 'Movable', 1: 'Fixed', 2: 'Dual'};
    const elementKeys = {
      0: 'Fiery_Sign',
      1: 'Earthy_Sign',
      2: 'Airy_Sign',
      3: 'Watery_Sign',
    };
    final modText = deathLocations[modalityKeys[eighth % 3] ?? 'Movable'];
    final elText = deathLocations[elementKeys[eighth % 4] ?? 'Fiery_Sign'];
    return '${_s(modText)} Specifically: ${_s(elText)}';
  }

  Map<String, String> analyzeD60KarmicExit() {
    final eighthLord = signLords[pyIntMod(ascSign + 7, 12)]!;
    if (!planets.containsKey(eighthLord)) {
      return {};
    }
    final signLon = pyMod(planets[eighthLord]!, 30);
    final idx = pyInt(signLon / 0.5) + 1;
    final deity = d60KarmaDeities[idx] ??
        const {'name': 'Unknown', 'meaning': 'Karmic debt completion.'};
    return {
      'eighth_lord': eighthLord,
      'shashtiamsha_index': '$idx',
      'deity_name': deity['name']!,
      'karmic_meaning': deity['meaning']!,
    };
  }

  Map<String, Object?> analyzeAstringentModifiers() {
    final modifiers = <String, Object?>{};
    final marakas = _marakaNames();
    final trisadayas = [
      for (final t in calculateTrisadayaHierarchy()) t['planet']! as String,
    ];
    // dict.fromkeys keeps first-seen order.
    final deathLords = <String>{...marakas, ...trisadayas}.toList();

    final mb = <String>[];
    for (final p in deathLords) {
      if (planets.containsKey(p)) {
        final res = checkMrityuBhaga(p, planets[p]!);
        if (pyTruthy(res['is_active'])) {
          mb.add(
            '$p is exactly placed on a fatal Mrityu Bhaga degree '
            '(Diff: ${_s(res.containsKey('diff') ? res['diff'] : 0)}°).',
          );
        }
      }
    }
    if (pyTruthy(checkMrityuBhaga('Ascendant', ascLon)['is_active'])) {
      mb.add('Ascendant is on a fatal Mrityu Bhaga degree.');
    }
    if (pyTruthy(checkMrityuBhaga('Moon', moonLon)['is_active'])) {
      mb.add('Moon is on a fatal Mrityu Bhaga degree.');
    }
    modifiers['Mrityu_Bhaga_Afflictions'] = mb.isNotEmpty
        ? mb
        : 'No planets or core points accurately hit fatal degrees.';

    final mrita = <String>[];
    for (final p in deathLords) {
      if (planets.containsKey(p)) {
        final avastha = getBaaladiAvastha(p, planets[p]!);
        if (avastha.contains('Mrityu')) {
          mrita.add(
            "$p is in $avastha state. When a Maraka is already 'Dead', it "
            'executes its death-inflicting agenda with zero resistance.',
          );
        }
      }
    }
    modifiers['Mrita_Avastha_Lords'] = mrita.isNotEmpty
        ? mrita
        : 'None of the Death Lords are in Mrita Avastha.';

    final combust = <String>[];
    final sunLon = planets['Sun'];
    if (sunLon != null) {
      for (final p in deathLords) {
        if (p != 'Sun' && planets.containsKey(p)) {
          if (checkCombustionSimple(p, planets[p]!, sunLon)) {
            combust.add(
              '$p is violently Combust by the Sun (Kopi Avastha). It will '
              'execute suddenly and unnaturally.',
            );
          }
        }
      }
    }
    modifiers['Combust_Death_Lords'] =
        combust.isNotEmpty ? combust : 'None of the Death Lords are combust.';

    final bb = <String>[];
    if (planets.containsKey('Rahu') && planets.containsKey('Moon')) {
      final bbLon = calculateBhriguBindu(planets['Moon']!, planets['Rahu']!);
      final bbSign = pyListIndex(zodiacSigns, pyInt(bbLon / 30));
      modifiers['Bhrigu_Bindu_Sign'] = bbSign;
      for (final p in deathLords) {
        if (planets.containsKey(p) &&
            pyListIndex(zodiacSigns, pyInt(planets[p]! / 30)) == bbSign) {
          bb.add(
            '$p (A Death Lord) occupies the destined Bhrigu Bindu sign '
            '($bbSign), anchoring fatal fate securely.',
          );
        }
      }
    }
    modifiers['Bhrigu_Bindu_Afflictions'] = bb.isNotEmpty
        ? bb
        : 'No Death Lords occupy the Bhrigu Bindu destiny point.';

    final doshas = checkKaalsarp(planets, ascLon);
    if (pyTruthy(doshas['Has_Dosha'])) {
      modifiers['Severe_Karmic_Dosha'] = 'Chart possesses '
          '${_s(doshas['Type'])} Kaalsarp Dosha (${_s(doshas['Direction'])}). '
          'All planets are hemmed by Nodes, massively restricting generic '
          'longevity unless broken by a powerful Jupiter.';
    } else {
      modifiers['Severe_Karmic_Dosha'] =
          'No Kaalsarp Dosha detected to blanket-restrict longevity.';
    }
    return modifiers;
  }

  /// Phaladeepika 14.12-14: strongest graha occupying or aspecting the 8th.
  Map<String, Object?> eighthSignAgency() {
    final occupants = getPlanetInHouse(1, 8);
    final aspectors = getAspectsToHouse(8, ascSign, planets);
    final balaRaw = _get(longevityReport, 'Shadbala_Virupas');
    final bala = pyTruthy(balaRaw) ? balaRaw! : <String, Object?>{};
    final sun = planets['Sun'];
    final rows = <Map<String, Object?>>[];
    final seen = <String>{};
    for (final planet in [...occupants, ...aspectors]) {
      if (seen.contains(planet) || !planets.containsKey(planet)) {
        continue;
      }
      seen.add(planet);
      final roles = <String>[
        if (occupants.contains(planet)) 'occupies the 8th sign',
        if (aspectors.contains(planet)) 'aspects the 8th sign',
      ];
      var combust = false;
      if (sun != null && planet != 'Sun') {
        combust = checkCombustionSimple(planet, planets[planet]!, sun);
      }
      final raw = _get(bala, planet);
      rows.add({
        'planet': planet,
        'role': roles.join('; '),
        'shadbala_virupas': _isNum(raw) ? raw : null,
        'combust': combust,
      });
    }
    final measured = [
      for (final r in rows)
        if (r['shadbala_virupas'] != null) r,
    ];
    // list.sort(reverse=True) is stable: equal keys keep their order.
    final idx = List<int>.generate(measured.length, (i) => i)
      ..sort((a, b) {
        final c = _numKey(measured[b]['shadbala_virupas'])
            .compareTo(_numKey(measured[a]['shadbala_virupas']));
        return c != 0 ? c : a.compareTo(b);
      });
    return {
      'occupants': occupants,
      'aspectors': aspectors,
      'candidates': rows,
      'strongest': idx.isNotEmpty ? measured[idx.first] : null,
    };
  }

  /// Part 8: span, manner, place and ranked dasha overlaps.
  Map<String, Object?> synthesizeFinalPrediction() {
    final synthesis = <String, Object?>{};
    final ayurdaya = synthesizeAyurdayaDangerZone();
    final spanRaw = ayurdaya['Selected_Years'];
    final pindayu = ayurdaya['Pindayu_Years'];
    final amsayu = ayurdaya['Amsayu_Years'];
    final nisargayu = ayurdaya['Nisargayu_Years'];
    final method = ayurdaya['Method_Selected'];

    num? span;
    var dangerStartAge = 0;
    var dangerEndAge = 0;
    if (spanRaw is! num) {
      synthesis['Longevity_Assessment'] = <String, Object?>{
        'Pindayu': pindayu,
        'Amsayu': amsayu,
        'Nisargayu': nisargayu,
        'Method_Selected': null,
        'Selected_Years': null,
        'Note': 'No strength selection was supplied. The three year-counts '
            'are not averaged, and no death window is drawn from them.',
      };
    } else {
      span = spanRaw;
      final String longevityClass;
      if (span < 32) {
        longevityClass = 'Alpayu (Short Life)';
      } else if (span < 64) {
        longevityClass = 'Madhyayu (Medium Life)';
      } else {
        longevityClass = 'Purnayu (Full Life)';
      }
      final lo = span is int ? span - 3 : pyFloor(span - 3);
      dangerStartAge = lo > 0 ? lo : 0;
      dangerEndAge = span is int ? span + 3 : pyCeil(span + 3);
      synthesis['Longevity_Assessment'] = <String, Object?>{
        'Pindayu': pindayu,
        'Amsayu': amsayu,
        'Nisargayu': nisargayu,
        'Method_Selected': method,
        'Selected_Years': span,
        'Calculated_Average': ayurdaya['Calculated_Average_Lifespan'],
        'Longevity_Class_From_Selected_Span': longevityClass,
        'Span_Band_Ages': '$dangerStartAge to $dangerEndAge',
        'Note': 'The class is the band of the selected year-count. It is not '
            'the Jaimini three-pair class, and the band is not a death date.',
      };
    }

    PyDateTime? dangerStart;
    PyDateTime? dangerEnd;
    final birth = birthDatetime;
    if (span != null && birth != null) {
      dangerStart =
          PyDateTime(birth.year + dangerStartAge, birth.month, birth.day);
      dangerEnd = PyDateTime(birth.year + dangerEndAge, birth.month, birth.day);
      synthesis['Danger_Zone_Dates'] = <String, Object?>{
        'from': dangerStart.strftime('%Y-%m-%d'),
        'to': dangerEnd.strftime('%Y-%m-%d'),
      };
    }

    final overlay = overlayDashaTransits();
    final exactTriggers = overlay['Vimshottari_Exact_Triggers']! as List;
    final secondaryTriggers =
        overlay['Vimshottari_Secondary_Triggers']! as List;

    final marakaPlanets = _marakaNames();
    final trisadayaLords = [
      for (final t in calculateTrisadayaHierarchy()) t['planet'],
    ];
    final nav64 = calculate64thNavamsha();
    final nav64MoonLord = (nav64['from_Moon']! as Map<String, Object?>)['lord'];
    final nav64LagnaLord =
        (nav64['from_Lagna']! as Map<String, Object?>)['lord'];
    final drekkana22 = calculate22ndDrekkana();
    final kharesh = drekkana22['kharesh_lord'];
    final badhakesh = calculateBadhakaSthana()['badhakesh'];

    int scoreTrigger(Map<String, Object?> t) {
      var score = 0;
      final md = _get(t, 'Mahadasha_Maraka', '');
      final ad = _get(t, 'Antardasha_Trisadaya', '');
      final pd = _get(t, 'Pratyantardasha_Trigger', '');
      if (marakaPlanets.take(2).contains(md)) {
        score += 10;
      } else if (marakaPlanets.contains(md)) {
        score += 8;
      } else if (md == badhakesh) {
        score += 7;
      }
      if (trisadayaLords.contains(ad)) {
        score += 5;
      }
      if (pd == nav64MoonLord || pd == nav64LagnaLord) {
        score += 8;
      }
      if (pd == kharesh) {
        score += 7;
      }
      if ([md, ad, pd].contains('Saturn')) {
        score += 3;
      }
      if (nav64MoonLord == kharesh && pd == nav64MoonLord) {
        score += 5;
      }
      return score;
    }

    (PyDateTime, PyDateTime) parseDateRange(String dr) {
      final parts = dr.split(' to ');
      String clean(String x) => x.trim().split('+')[0].split('.')[0].trim();
      return (_strptime(clean(parts[0])), _strptime(clean(parts[1])));
    }

    final allTriggers = <Map<String, Object?>>[];
    for (final t in exactTriggers) {
      final m = t! as Map<String, Object?>;
      m['_type'] = 'Exact (MD Maraka + AD Trisadaya + PD Trigger)';
      allTriggers.add(m);
    }
    for (final t in secondaryTriggers) {
      final m = t! as Map<String, Object?>;
      m['_type'] = 'Secondary (MD Maraka + AD Trisadaya)';
      allTriggers.add(m);
    }

    final scored = <Map<String, Object?>>[];
    for (final trigger in allTriggers) {
      final dr = _get(trigger, 'Date_Range', '')! as String;
      if (!dr.contains(' to ')) {
        continue;
      }
      // The range is parsed before the span check, so a malformed date
      // raises even when no span was selected (Python order).
      final (start, end) = parseDateRange(dr);
      if (dangerStart == null || dangerEnd == null) {
        continue;
      }
      if (_key(end) < _key(dangerStart) || _key(start) > _key(dangerEnd)) {
        continue;
      }
      scored.add({
        'date_start': start.strftime('%Y-%m-%d'),
        'date_end': end.strftime('%Y-%m-%d'),
        'mahadasha': _get(trigger, 'Mahadasha_Maraka', ''),
        'antardasha': _get(trigger, 'Antardasha_Trisadaya', ''),
        'pratyantardasha': _get(trigger, 'Pratyantardasha_Trigger', 'N/A'),
        'trigger_type': _get(trigger, '_type', ''),
        'maraka_score': scoreTrigger(trigger),
        '_start_year': start.year,
      });
    }
    final order = List<int>.generate(scored.length, (i) => i)
      ..sort((a, b) {
        final c = (scored[b]['maraka_score']! as int)
            .compareTo(scored[a]['maraka_score']! as int);
        return c != 0 ? c : a.compareTo(b);
      });
    final ranked = [for (final i in order) scored[i]];
    final startYears = [for (final r in ranked) r.remove('_start_year')];

    synthesis['Ranked_Death_Windows'] = ranked.take(10).toList();

    if (ranked.isNotEmpty) {
      final top = ranked.first;
      final sc = top['maraka_score']! as int;
      final primary = <String, Object?>{
        'Date_Range': '${top['date_start']} to ${top['date_end']}',
        'Mahadasha_Lord': top['mahadasha'],
        'Antardasha_Lord': top['antardasha'],
        'Pratyantardasha_Lord': top['pratyantardasha'],
        'Maraka_Score': sc,
        'Score_Label': sc >= 20
            ? 'HIGH'
            : sc >= 12
                ? 'MEDIUM'
                : 'LOW',
        'Note': 'Highest-scoring dasha overlap inside the selected span. '
            'It is not a death date.',
      };
      if (birth != null) {
        primary['Age_At_Window_Start'] =
            (startYears.first! as int) - birth.year;
      }
      synthesis['Primary_Predicted_Window'] = primary;
    } else {
      synthesis['Primary_Predicted_Window'] = <String, Object?>{
        'Note': 'No dasha overlap is dated inside the selected span. That is '
            'not a death date, and it is not a finding that protection '
            'cancelled death.',
      };
    }

    final d30Causes = analyzeD30ModeOfDeath();
    final acuteMods = analyzeAcuteModifiers();
    final drekkanaSign = _get(drekkana22, 'drekkana_sign', '');
    final String drekkanaMode;
    if (const ['Aries', 'Leo', 'Sagittarius'].contains(drekkanaSign)) {
      drekkanaMode = 'Fiery — death by fire, high fever, sudden heart '
          'failure, weapons, or acute inflammation';
    } else if (const ['Cancer', 'Scorpio', 'Pisces'].contains(drekkanaSign)) {
      drekkanaMode = 'Watery — death by drowning, tuberculosis, watery '
          'diseases, or fluid-related ailments';
    } else if (const ['Taurus', 'Virgo', 'Capricorn'].contains(drekkanaSign)) {
      drekkanaMode = 'Earthy — death by chronic disease, stomach ailments, or '
          'slow degenerative conditions';
    } else {
      drekkanaMode = 'Airy — death by respiratory failure, nerve disorders, '
          'or brain-related conditions';
    }

    final eighthSign = pyIntMod(ascSign + 7, 12);
    final eighthLord = signLords[eighthSign]!;
    final agency = eighthSignAgency();
    const causeMap = {
      'Sun': 'Fire, high fever, bile disorders, or heart failure',
      'Moon': 'Cholera, watery disease (jalodara), or pulmonary disease',
      'Mars': 'Weapons, surgery, blood disorders, or violent trauma',
      'Mercury': 'Anemia, giddiness, nervous exhaustion, or skin disease',
      'Jupiter': 'Phlegmatic disorders, consumption, or a peaceful passing',
      'Venus': 'Venereal diseases, kidney failure, or diabetes',
      'Saturn': 'Wind disease, chronic wasting, or a typhoid-like fever',
      'Rahu': 'Poisoning, food poisoning, leprosy, or venomous bites',
      'Ketu': 'Unnatural death, suicide, worm-related ailments, or '
          'assassination',
    };
    final strongest = agency['strongest'] as Map<String, Object?>?;
    String? primaryPlanet;
    String? primaryCause;
    final String causeSource;
    if (strongest != null) {
      primaryPlanet = strongest['planet']! as String;
      primaryCause = causeMap[primaryPlanet] ?? 'Unknown';
      causeSource = 'Phaladeepika 14.12-14: $primaryPlanet '
          '(${strongest['role']}) is the strongest measured graha that '
          'occupies or aspects the 8th sign.';
    } else if ((agency['occupants']! as List).isEmpty &&
        (agency['aspectors']! as List).isEmpty) {
      primaryPlanet = eighthLord;
      primaryCause = causeMap[eighthLord] ?? 'Unknown';
      causeSource = 'No graha occupies or aspects the 8th sign. The later '
          'test is the 8th lord ($eighthLord).';
    } else {
      causeSource = 'Grahas occupy or aspect the 8th sign, but no shadbala '
          'was supplied, so none of them is crowned as the strongest.';
    }

    synthesis['Predicted_Cause_of_Death'] = <String, Object?>{
      'Primary_Planet': primaryPlanet,
      'Primary_Cause': primaryCause,
      'Source': causeSource,
      'House_System': 'Whole sign. Graha aspect is by sign.',
      'Eighth_Sign_Candidates': agency['candidates'],
      'Other_Agencies_Remain': 'A weaker occupant or aspector keeps that '
          "planet's own agency. Combustion and the 22nd drekkana are "
          'separate tests.',
      '22nd_Drekkana_Mode': drekkanaMode,
      '22nd_Drekkana_Sign': drekkanaSign,
      'Kharesh': kharesh,
      'D30_Indications': d30Causes,
      'Acute_Modifiers': acuteMods,
    };

    final location = determineLocation();
    final String placePrediction;
    if (planets.containsKey(eighthLord)) {
      final s = getSign(planets[eighthLord]!);
      if (movableSigns.contains(s)) {
        placePrediction =
            'Foreign land, while traveling, or away from birthplace';
      } else if (fixedSigns.contains(s)) {
        placePrediction = 'At home, in a familiar place, or own residence';
      } else if (dualSigns.contains(s)) {
        placePrediction = 'In transit, at a hospital, or a public facility';
      } else {
        placePrediction = 'Indeterminate';
      }
    } else {
      placePrediction = 'Cannot determine — 8th lord not in planetary data';
    }
    const signPlaceMap = {
      'Aries': 'Near fire, kitchens, or high-temperature areas',
      'Taurus': 'Near gardens, agricultural land, or banks',
      'Gemini': 'Near communication centers, roads, or academic institutions',
      'Cancer': 'Near water bodies, rivers, seas, or bathrooms',
      'Leo': 'Near forests, government buildings, or places of authority',
      'Virgo': 'Near medical facilities, offices, or service centers',
      'Libra': 'Near marketplaces, courts, or social venues',
      'Scorpio': 'Near hidden places, underground spaces, or surgical '
          'theaters',
      'Sagittarius': 'Near temples, universities, or legal institutions',
      'Capricorn': 'Near mountains, factories, or industrial areas',
      'Aquarius': 'Near technology centers, humanitarian organizations, or '
          'aerial spaces',
      'Pisces': 'Near hospitals, spiritual centers, or water-related '
          'facilities',
    };
    final eighthSignName = zodiacSigns[eighthSign];
    synthesis['Predicted_Place_of_Death'] = <String, Object?>{
      'General_Location': placePrediction,
      'Specific_Environment': signPlaceMap[eighthSignName] ?? '',
      '8th_House_Sign': eighthSignName,
      'D1_D8_Location_Analysis': location,
    };

    final d60Exit = analyzeD60KarmicExit();
    final d27 = analyzeD27PhysicalStrength();
    synthesis['Karmic_Reason'] = <String, Object?>{
      'D60_Shashtiamsha_Deity': d60Exit,
      'Jaimini_Brahma': _get(ayurdaya, 'Jaimini_Brahma', <String, Object?>{}),
      'Jaimini_Rudra': _get(ayurdaya, 'Jaimini_Rudra', <String, Object?>{}),
      'Jaimini_Maheshwara':
          _get(ayurdaya, 'Jaimini_Maheshwara', <String, Object?>{}),
      'D27_Physical_Strength': d27,
      'Interpretation': _synthesizeKarmicInterpretation(d60Exit, ayurdaya),
    };

    synthesis['Key_Planets_Summary'] = <String, Object?>{
      'Primary_Maraka': marakaPlanets.isNotEmpty ? marakaPlanets.first : 'None',
      'Primary_Marakesh_2nd_Lord': signLords[pyIntMod(ascSign + 1, 12)],
      'Marakesh_7th_Lord': signLords[pyIntMod(ascSign + 6, 12)],
      'Badhakesh': badhakesh,
      '64th_Navamsha_Lord_Moon': nav64MoonLord,
      '64th_Navamsha_Lord_Lagna': nav64LagnaLord,
      'Kharesh_22nd_Drekkana': kharesh,
      'Yogakaraka': _yogakarakaMap[ascSign] ?? 'None',
    };
    return synthesis;
  }

  String _synthesizeKarmicInterpretation(
    Map<String, String> d60Exit,
    Map<String, Object?> jaimini,
  ) {
    final deityName = d60Exit['deity_name'] ?? 'Unknown';
    final karmicMeaning = d60Exit['karmic_meaning'] ?? '';
    final mah = _get(jaimini, 'Jaimini_Maheshwara', <String, Object?>{});
    final mahPlanet =
        mah is Map ? _s(_get(mah, 'planet', 'Unknown')) : 'Unknown';
    final rudra = _get(jaimini, 'Jaimini_Rudra', <String, Object?>{});
    final rudraPlanet =
        rudra is Map ? _s(_get(rudra, 'planet', 'Unknown')) : 'Unknown';
    return "The D60 Shashtiamsha deity '$deityName' indicates: "
        '$karmicMeaning. Jaimini Maheshwara ($mahPlanet) governs the finality '
        'of death — its Dasha/Antardasha marks the actual soul-exit window. '
        'Rudra ($rudraPlanet) is the destroyer who initiates the physical '
        'decline. Death arrives when the karmic purpose indicated by the '
        'Atmakaraka is fulfilled.';
  }

  Map<String, Object?> generateFullDeathSynthesis() => {
        'Part_1_Ayurdaya_Calculated_Longevity_Ages':
            synthesizeAyurdayaDangerZone(),
        'Part_2_The_Timing_Engine_When_Dasha_Transits': <String, Object?>{
          'Maraka_Hierarchy_Analysis': calculateMarakaHierarchy(),
          'Badhaka_Sthana_Analysis': calculateBadhakaSthana(),
          'Secondary_Marakas': calculateSecondaryMarakas(),
          'Longevity_House_Lords': calculateLongevityLords(),
          'Trisadaya_Hierarchy_Analysis': calculateTrisadayaHierarchy(),
          '64th_Navamsha_Final_Trigger': calculate64thNavamsha(),
          '22nd_Drekkana_Kharesh': calculate22ndDrekkana(),
          'Laghu_Parashari_Rule': const <String, Object?>{
            'Primary_Sequence': 'Death typically arrives in the Mahadasha of '
                'a Maraka (2nd/7th lord), Antardasha of a Trisadaya (3/6/11) '
                'or unrelated malefic, and Pratyantardasha of the 64th '
                'Navamsha Lord or Yogakaraka.',
            'Yogakaraka_As_Trigger': 'If the Pratyantardasha is of a '
                'Yogakaraka during a hostile Maraka MD + Trisadaya AD '
                "sequence, the Yogakaraka gives the only 'benefit' possible: "
                'release (Moksha) from suffering.',
            'Sambandhi_Rule': 'Per Laghu Parashari, a Maraka lord will NOT '
                'kill in the Antardasha of a planet related to it '
                '(Sambandhi). It prefers to kill in the Antardasha of an '
                'unrelated (Asambandhi) malefic.',
            'Dasha_Chidra': 'The final Antardasha of any Mahadasha (Dasha '
                'Chidra/Sandhi) is a critical death window. If this falls in '
                "a Maraka MD, it marks the soul's transition.",
            '12th_Lord_Fallback': 'If no Maraka Dasha is active, the 12th '
                "lord's Dasha can inflict death as a fallback.",
          },
          'Dasha_and_Transit_Alignments': overlayDashaTransits(),
        },
        'Part_3_The_Mode_Engine_How': <String, Object?>{
          'D30_Physical_Causes': analyzeD30ModeOfDeath(),
          'Acute_Accident_Modifiers': analyzeAcuteModifiers(),
        },
        'Part_4_The_Location_Engine_Where': <String, Object?>{
          'Bhava_Chalit_Modifiers': 'Maraka occupants and lords in this report '
              'are whole-sign houses from the lagna. Bhava-chalit cusps are '
              'stored on the engine and are not read by the maraka list.',
          'D1_D8_Modality_Location': determineLocation(),
        },
        'Part_5_The_Karmic_Engine_Why': <String, Object?>{
          'D27_Physical_Strength_Bala': analyzeD27PhysicalStrength(),
          'D60_Shashtiamsha_Exit_Vibration': analyzeD60KarmicExit(),
        },
        'Part_6_The_Astringent_Modifiers_Vulnerabilities':
            analyzeAstringentModifiers(),
        'Part_7_Protective_Factors': analyzeProtectiveFactors(),
        'Part_8_Final_Synthesis': synthesizeFinalPrediction(),
      };
}
