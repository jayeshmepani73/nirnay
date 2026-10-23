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

Map<String, Object?> checkMangalDosha(Map<String, num> planets, num ascDeg) {
  final ml = _lon(planets, 'Mars');
  final mol = _lon(planets, 'Moon');
  final vl = _lon(planets, 'Venus');
  final ms = _signOf(ml);
  final mos = _signOf(mol);
  // Python computes the Venus sign too, so a NaN or infinite Venus raises.
  _signOf(vl);
  final ass = _signOf(ascDeg);
  const dh = [0, 1, 3, 6, 7, 11];
  final mhl = pyIntMod(ms - ass, 12);
  final mhm = pyIntMod(ms - mos, 12);
  final dl = dh.contains(mhl);
  final dm = dh.contains(mhm);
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
  final has = dl || dm;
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
  final present = 'Present (from ${dl ? 'Lagna' : ''}${dl && dm ? ', ' : ''}'
      '${dm ? 'Moon' : ''})';
  return {
    'Has_Dosha': has,
    'Status': st,
    'Description': has ? present.replaceAll('()', '') : 'No Mangal Dosha',
    'Exceptions': ex.isEmpty ? 'None' : ex.join(', '),
    'Remedies': has ? rems : <String, Object?>{},
  };
}

Map<String, Object?> checkPitraDosha(Map<String, num> planets, num ascDeg) {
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
