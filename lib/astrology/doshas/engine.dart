/// Port of `astrology/doshas/engine.py`: Kaalsarp, Mangal and Pitra dosha
/// checks.
library;

import '../core/constants_data.dart' show kaalsarpTypes;
import '../core/py_compat.dart';

/// Python `int(lon / 30)` for an `int` or `float` longitude.
int _signOf(num lon) =>
    lon is int ? pyInt(pyIntTrueDiv(lon, 30)) : pyInt((lon as double) / 30);

num _lon(Map<String, num> planets, String body) => pyMapGet(planets, body);

Map<String, Object?> checkKaalsarp(Map<String, num> planets, num ascDeg) {
  final rahu = _lon(planets, 'Rahu');
  final ketu = _lon(planets, 'Ketu');
  final lons = [
    for (final b in const [
      'Sun',
      'Moon',
      'Mars',
      'Mercury',
      'Jupiter',
      'Venus',
      'Saturn',
    ])
      _lon(planets, b),
  ];

  bool within(num lon, num s, num e) => s < e
      ? (s <= lon && lon <= e)
      : (s <= lon && lon < 360 || 0 <= lon && lon <= e);

  final ak = lons.every((lon) => within(lon, rahu, ketu));
  final ka = lons.every((lon) => within(lon, ketu, rahu));
  final has = ak || ka;
  final dr = ak ? 'Ascending' : (ka ? 'Descending' : 'None');
  final rh = pyIntMod(_signOf(rahu) - _signOf(ascDeg), 12) + 1;
  final tn = kaalsarpTypes[rh] ?? 'Unknown';
  return {
    'Has_Dosha': has,
    'Type': has ? tn : 'None',
    'Direction': dr,
    'Description': has
        ? '$tn Kaalsarp Yoga ($dr). All planets are hemmed between Rahu and '
            'Ketu.'
        : 'No Kaalsarp Dosha Detected.',
  };
}

/// Mangal (Kuja) dosha.
///
/// Default: Mars in the 1st, 4th, 7th, 8th or 12th from the Lagna (scheme A,
/// the anonymous verse quoted in Piyushadhara on Muhurta Chintamani 6.7;
/// Raman, Muhurtha pp. 98-100).
/// Options:
///   mangal_scheme="B" - 2nd, 4th, 7th, 8th, 12th (the Kerala verse, Raman
///       Muhurtha p. 98).
///   mangal_refs="lagna_moon_venus" - also count from the Moon and Venus
///       (Raman Muhurtha pp. 98-99); "lagna_moon" counts from the Moon too.
/// Cancellations (result kept with and without them): the sign exceptions
/// (Raman Muhurtha pp. 99-100; Muhurta Ganapati 63) and Mars joined with
/// Jupiter or the Moon (Raman Muhurtha p. 100).
Map<String, Object?> checkMangalDosha(
  Map<String, num> planets,
  num ascDeg, [
  Map<String, Object?>? options,
]) {
  final o =
      (options == null || options.isEmpty) ? <String, Object?>{} : options;
  final ml = _lon(planets, 'Mars');
  final mol = _lon(planets, 'Moon');
  final vl = _lon(planets, 'Venus');
  final ms = _signOf(ml);
  final mos = _signOf(mol);
  final vs = _signOf(vl);
  final ass = _signOf(ascDeg);
  final dh = (o.containsKey('mangal_scheme') ? o['mangal_scheme'] : 'A') == 'B'
      ? const [1, 3, 6, 7, 11]
      : const [0, 3, 6, 7, 11];
  final refs = o.containsKey('mangal_refs') ? o['mangal_refs'] : 'lagna';
  final mhl = pyIntMod(ms - ass, 12);
  final mhm = pyIntMod(ms - mos, 12);
  final mhv = pyIntMod(ms - vs, 12);
  final dl = dh.contains(mhl);
  final dm =
      (refs == 'lagna_moon' || refs == 'lagna_moon_venus') && dh.contains(mhm);
  final dv = refs == 'lagna_moon_venus' && dh.contains(mhv);
  final ex = <String>[];
  if (const [0, 7].contains(ms)) {
    ex.add('Own Sign');
  } else if (ms == 9) {
    ex.add('Exalted');
  }
  if (ms == 4) {
    ex.add('Leo');
  }
  if (mhl == 1 && const [2, 5].contains(ms)) {
    ex.add('2nd in Gemini/Virgo');
  }
  if (mhl == 11 && const [1, 6].contains(ms)) {
    ex.add('12th in Venus Sign');
  }
  if (mhl == 3 && const [0, 7].contains(ms)) {
    ex.add('4th in Own Sign');
  }
  if (mhl == 6 && const [3, 9].contains(ms)) {
    ex.add('7th in Cancer/Capricorn');
  }
  if (mhl == 7 && const [8, 11].contains(ms)) {
    ex.add('8th in Jupiter Sign');
  }
  final ju = planets['Jupiter'];
  if (ju != null && _signOf(ju) == ms) {
    ex.add('Mars with Jupiter');
  }
  if (ms == mos) {
    ex.add('Mars with Moon');
  }
  final has = dl || dm || dv;
  final src = [
    for (final (n, f) in [('Lagna', dl), ('Moon', dm), ('Venus', dv)])
      if (f) n,
  ];
  final st =
      (has && ex.isEmpty) ? 'EFFECTIVE' : (has ? 'LESS_EFFECTIVE' : 'NONE');
  final rems = <String, Object?>{
    'Simple': 'Feed red lentils and jaggery to cows on Tuesdays. Recite '
        'Hanuman Chalisa.',
    'Mantra': 'Om Kram Krim Krom Sah Bhomayay Namah. \nRecite Batuk Bhairav '
        "Mantra: 'Om Hreen Bum Batu-Kaye Apad-Uddha-Ranaye Kuru Kuru "
        "Batu-Kaye Hreen Om Namah Shivaye'",
    'Pooja': 'Kumbh Vivah is a ritual incase of High Mangal Dosha.',
  };
  return {
    'Has_Dosha': has,
    'Status': st,
    'Description': has ? 'Present (from ${src.join(', ')})' : 'No Mangal Dosha',
    'Exceptions': ex.isEmpty ? 'None' : ex.join(', '),
    'Has_Dosha_With_Cancellation': has && ex.isEmpty,
    'Remedies': has ? rems : <String, Object?>{},
  };
}

const List<String> _signLords = [
  'Mars',
  'Venus',
  'Mercury',
  'Moon',
  'Sun',
  'Mercury',
  'Venus',
  'Mars',
  'Jupiter',
  'Saturn',
  'Saturn',
  'Jupiter',
];
const List<String> _pitraMalefics = ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'];

/// Pitra dosha.
///
/// Default mode "jp_8_34" (Jataka Parijata, putra chapter v.34, the verse
/// that names pitr-dosha: "navame papasamyukte mandayukte sutadhipe |
/// trikone mandisamyukte"): a malefic in the 9th, the 5th lord joined with
/// Saturn, and Mandi in a trine (1st, 5th or 9th). Needs Mandi.
/// Option pitra_dosha_mode="bphs_pitrishapa" (BPHS, curses from past births,
/// v.20): Sun in the 5th, debilitated, in a navamsa of Saturn, with malefics
/// on both sides (4th and 6th; Interp. of "parshvayoh").
/// Option "db" (no primary source; only with allow_unsourced_rules): the
/// earlier rule (Sun/Moon with a node, or a node in the 1st, 5th or 9th).
Map<String, Object?> checkPitraDosha(
  Map<String, num> planets,
  num ascDeg, [
  num? mandi,
  Map<String, Object?>? options,
]) {
  final o =
      (options == null || options.isEmpty) ? <String, Object?>{} : options;
  final mode =
      o.containsKey('pitra_dosha_mode') ? o['pitra_dosha_mode'] : 'jp_8_34';
  if (mode == 'db') {
    if (!pyTruthy(o['allow_unsourced_rules'])) {
      return {
        'Has_Dosha': false,
        'Type': 'None',
        'Mode': mode,
        'Description': 'not evaluated (no primary source)',
        'Effects': <Object?>['None'],
      };
    }
    return {..._pitraDb(planets, ascDeg), 'Mode': mode};
  }
  final ass = _signOf(ascDeg);

  int h(num lon) => pyIntMod(_signOf(lon) - ass, 12) + 1;

  var rea = <Object?>[];
  if (mode == 'jp_8_34') {
    if (mandi == null) {
      return {
        'Has_Dosha': false,
        'Type': 'None',
        'Mode': mode,
        'Description': 'not evaluated (Mandi longitude missing)',
        'Effects': <Object?>['None'],
      };
    }
    final mal9 = [
      for (final m in _pitraMalefics)
        if (planets[m] != null && h(planets[m]!) == 9) m,
    ];
    final l5 = _signLords[pyIntMod(ass + 4, 12)];
    final sat = planets['Saturn'];
    final l5Sat = l5 != 'Saturn' &&
        sat != null &&
        planets[l5] != null &&
        _signOf(planets[l5]!) == _signOf(sat);
    final mandiTr = const [1, 5, 9].contains(h(mandi));
    if (mal9.isNotEmpty && l5Sat && mandiTr) {
      rea = [
        'Malefic in 9th (${mal9.join(', ')})',
        '5th lord $l5 with Saturn',
        'Mandi in house ${h(mandi)}',
      ];
    }
  } else if (mode == 'bphs_pitrishapa') {
    final sun = planets['Sun'];
    if (sun != null &&
        h(sun) == 5 &&
        _signOf(sun) == 6 &&
        const [9, 10].contains(pyIntMod(_signOf(sun * 9), 12))) {
      final flank = [
        for (final x in const [4, 6])
          {
            for (final m in _pitraMalefics)
              if (m != 'Sun' && planets[m] != null && h(planets[m]!) == x) m,
          },
      ];
      if (flank[0].isNotEmpty && flank[1].isNotEmpty) {
        rea = [
          'Sun debilitated in the 5th in a Saturn navamsa, hemmed by malefics',
        ];
      }
    }
  } else {
    throw PyValueError(pyStr(mode));
  }
  final has = rea.isNotEmpty;
  return {
    'Has_Dosha': has,
    'Type': has ? 'Pitru-Dosha' : 'None',
    'Mode': mode,
    'Description': has
        ? 'Pitra Dosha per '
            '${mode == 'jp_8_34' ? 'Jataka Parijata (putra ch. v.34)' : 'BPHS (purvajanma-shapa v.20)'}'
        : 'No Pitra Dosha.',
    'Effects': rea.isEmpty ? <Object?>['None'] : rea,
  };
}

Map<String, Object?> _pitraDb(Map<String, num> planets, num ascDeg) {
  final sl = _lon(planets, 'Sun');
  final mol = _lon(planets, 'Moon');
  final rl = _lon(planets, 'Rahu');
  final kl = _lon(planets, 'Ketu');
  final ass = _signOf(ascDeg);

  int house(num lon) => pyIntMod(_signOf(lon) - ass, 12);

  final rh = house(rl);
  final kh = house(kl);
  final ss = _signOf(sl);
  final mos = _signOf(mol);
  final rs = _signOf(rl);
  final ks = _signOf(kl);
  final rea = <Object?>[];
  if (ss == rs || ss == ks) {
    rea.add('Sun conjunct Nodes');
  }
  if (mos == rs || mos == ks) {
    rea.add('Moon conjunct Nodes');
  }
  if (const [0, 4, 8].contains(rh)) {
    rea.add('Rahu in House ${rh + 1}');
  }
  if (const [0, 4, 8].contains(kh)) {
    rea.add('Ketu in House ${kh + 1}');
  }
  final has = rea.isNotEmpty;
  return {
    'Has_Dosha': has,
    'Type': has ? 'Pitru-Shrap' : 'None',
    'Description': has
        ? 'Pitra Dosha is a Karmic Debt of the ancestors and manifests as '
            'obstacles in life.'
        : 'No Pitra Dosha.',
    'Effects': rea.isEmpty ? <Object?>['None'] : rea,
  };
}
