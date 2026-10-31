// Port of astrology/tajika/configurations.py: the sixteen Tajika
// configurations after Balabhadra, Hayanaratna ch. 3. Every rule keeps the
// citation of the Python source; nothing is rounded.

import '../core/py_compat.dart';

const List<String> planets7 = [
  'Sun', 'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn', //
];

/// Orbs of light (diptamsha), Hayanaratna 2 (Tajikasara 88 / Daivajnalankrti
/// 8.9).
const Map<String, double> orbs = {
  'Sun': 15.0,
  'Moon': 12.0,
  'Mars': 8.0,
  'Mercury': 7.0,
  'Jupiter': 9.0,
  'Venus': 7.0,
  'Saturn': 9.0,
};

/// Mean daily motion order, used only when true speeds are unavailable
/// (Hayanaratna 3.3).
const List<String> meanSpeedOrder = [
  'Moon', 'Mercury', 'Venus', 'Sun', 'Mars', 'Jupiter', 'Saturn', //
];

/// Domiciles, Vamana quoted in Hayanaratna 2.5.
const List<String> domicileLord = [
  'Mars', 'Venus', 'Mercury', 'Moon', 'Sun', 'Mercury', //
  'Venus', 'Mars', 'Jupiter', 'Saturn', 'Saturn', 'Jupiter',
];

/// Exaltation sign, TYS 4.16 (Hayanaratna 2.5); fall is the 7th from it.
const Map<String, int> exaltSign = {
  'Sun': 0,
  'Moon': 1,
  'Mars': 9,
  'Mercury': 5,
  'Jupiter': 3,
  'Venus': 11,
  'Saturn': 6,
};

final Map<String, int> fallSign = {
  for (final MapEntry(key: p, value: s) in exaltSign.entries)
    p: pyIntMod(s + 6, 12),
};

/// Haddas, Samjnatantra 1.33-38 (Hayanaratna 2.5): (span, lord) in order.
const Map<int, List<(int, String)>> haddaSt = {
  0: [(6, 'Jupiter'), (6, 'Venus'), (8, 'Mercury'), (5, 'Mars'), (5, 'Saturn')],
  1: [(8, 'Venus'), (6, 'Mercury'), (8, 'Jupiter'), (5, 'Saturn'), (3, 'Mars')],
  2: [(6, 'Mercury'), (6, 'Venus'), (5, 'Jupiter'), (7, 'Mars'), (6, 'Saturn')],
  3: [(7, 'Mars'), (6, 'Venus'), (6, 'Mercury'), (7, 'Jupiter'), (4, 'Saturn')],
  4: [(6, 'Jupiter'), (5, 'Venus'), (7, 'Saturn'), (6, 'Mercury'), (6, 'Mars')],
  5: [
    (7, 'Mercury'),
    (10, 'Venus'),
    (4, 'Jupiter'),
    (7, 'Mars'),
    (2, 'Saturn')
  ],
  6: [(6, 'Saturn'), (8, 'Mercury'), (7, 'Jupiter'), (7, 'Venus'), (2, 'Mars')],
  7: [(7, 'Mars'), (4, 'Venus'), (8, 'Mercury'), (5, 'Jupiter'), (6, 'Saturn')],
  8: [
    (12, 'Jupiter'),
    (5, 'Venus'),
    (4, 'Mercury'),
    (5, 'Mars'),
    (4, 'Saturn')
  ],
  9: [(7, 'Mercury'), (7, 'Jupiter'), (8, 'Venus'), (4, 'Saturn'), (4, 'Mars')],
  10: [
    (7, 'Mercury'),
    (6, 'Venus'),
    (7, 'Jupiter'),
    (5, 'Mars'),
    (5, 'Saturn')
  ],
  11: [
    (12, 'Venus'),
    (4, 'Jupiter'),
    (3, 'Mercury'),
    (9, 'Mars'),
    (2, 'Saturn')
  ],
};

/// Decan rulers (Tajikalankara / ST 1.30), Chaldean order.
const List<String> _chaldean = [
  'Saturn', 'Jupiter', 'Mars', 'Sun', 'Venus', 'Mercury', 'Moon', //
];

/// Mercury and Moon are conditional benefics.
const Set<String> tajikaBenefics = {'Jupiter', 'Venus', 'Mercury', 'Moon'};
const Set<String> tajikaMalefics = {'Sun', 'Mars', 'Saturn'};

/// Default sandhi width (one arc-second), operational.
const double sandhiEps = 1.0 / 3600.0;

/// Half an arc-minute (TYS 6.7).
const double perfectEps = 0.5 / 60.0;

int signOf(double lon) => pyInt(pyFloorDiv(pyMod(lon, 360), 30));

double degOf(double lon) => pyMod(lon, 360) - 30.0 * signOf(lon);

String haddaLord(double lon) {
  final s = signOf(lon);
  final d = degOf(lon);
  var acc = 0.0;
  for (final (span, lord) in haddaSt[s]!) {
    acc += span;
    if (d < acc) {
      return lord;
    }
  }
  return haddaSt[s]!.last.$2;
}

String decanLord(double lon) {
  final s = signOf(lon);
  final k = pyInt(pyFloorDiv(degOf(lon), 10));
  final start = _chaldean.indexOf('Mars');
  return _chaldean[pyIntMod(start + 3 * s + k, 7)];
}

String navamsaLord(double lon) {
  final s = signOf(lon);
  final part = pyInt(pyFloorDiv(degOf(lon) * 9, 30));
  final start = const [0, 9, 6, 3][s % 4];
  return domicileLord[pyIntMod(start + part, 12)];
}

/// Sign aspect (Hayanaratna 2.1; TS 57): (kind, inclusive count); kind is
/// null when there is no aspect.
(String?, int) tajikaAspect(int sFrom, int sTo) {
  final n = pyIntMod(sTo - sFrom, 12) + 1;
  if (n == 1) {
    return ('conjunction', n);
  }
  if (n == 3 || n == 11) {
    return ('friendly_secret', n);
  }
  if (n == 5 || n == 9) {
    return ('friendly_open', n);
  }
  if (n == 4 || n == 10) {
    return ('inimical_secret', n);
  }
  if (n == 7) {
    return ('inimical_open', n);
  }
  return (null, n);
}

bool isInimical(String? kind) =>
    kind == 'conjunction' ||
    kind == 'inimical_secret' ||
    kind == 'inimical_open';

/// Positions and states against which every configuration is evaluated.
class TajikaChart {
  TajikaChart(
    Map<String, num> planets, {
    num? ascLon,
    Map<String, Object?>? states,
    Map<String, Object?>? houses,
    Iterable<String>? retrogradeList,
    this.orbMode = 'swifter_own',
    this.friendship = 'aspect',
    num? sandhiArcsec = 1.0,
    this.ikkavalaMode = 'samjnatantra',
  })  : lon = {
          for (final p in planets7)
            if (planets.containsKey(p)) p: pyMod(planets[p]!.toDouble(), 360),
        },
        ascLon = ascLon == null ? null : pyMod(ascLon.toDouble(), 360),
        states = states ?? const {},
        _housesCtx = houses ?? const {},
        retro = {...?retrogradeList},
        sandhiEpsilon = sandhiArcsec == null ? null : sandhiArcsec / 3600.0 {
    for (final MapEntry(key: p, value: st) in this.states.entries) {
      if (st is Map && pyTruthy(st['is_retrograde'])) {
        retro.add(p);
      }
    }
  }

  final Map<String, double> lon;
  final double? ascLon;
  final Map<String, Object?> states;
  final Map<String, Object?> _housesCtx;
  final Set<String> retro;

  /// Ithasala pairing threshold: swifter_own (default), either_own, moiety
  /// or tilaka12.
  final String orbMode;
  final double? sandhiEpsilon;
  final String ikkavalaMode;
  final String friendship;
  final Set<String> unverified = {};

  double _lon(String p) => pyMapGet(lon, p);

  double? speed(String p) {
    final st = states[p];
    if (st is Map && st['speed_deg_per_day'] != null) {
      return pyFloatOf(st['speed_deg_per_day']).abs();
    }
    return null;
  }

  (String, String) swifter(String a, String b) {
    final sa = speed(a);
    final sb = speed(b);
    if (sa != null && sb != null && sa != sb) {
      return sa > sb ? (a, b) : (b, a);
    }
    unverified.add('speed: mean-motion order used (true speeds unavailable)');
    return _index(meanSpeedOrder, a) < _index(meanSpeedOrder, b)
        ? (a, b)
        : (b, a);
  }

  static int _index(List<String> l, String x) {
    final i = l.indexOf(x);
    if (i < 0) {
      throw PyValueError("'$x' is not in list");
    }
    return i;
  }

  double orb(String fast, String slow) {
    switch (orbMode) {
      case 'either_own':
        return _max(pyMapGet(orbs, fast), pyMapGet(orbs, slow));
      case 'moiety':
        return (pyMapGet(orbs, fast) + pyMapGet(orbs, slow)) / 2.0;
      case 'swifter_own':
        return pyMapGet(orbs, fast);
      case 'tilaka12':
        return _max(_max(pyMapGet(orbs, fast), pyMapGet(orbs, slow)), 12);
    }
    throw PyValueError(orbMode);
  }

  static double _max(double a, double b) => b > a ? b : a;

  int? house(String p) {
    if (ascLon != null) {
      return pyIntMod(signOf(_lon(p)) - signOf(ascLon!), 12) + 1;
    }
    final h = _housesCtx[p];
    unverified.add("houses: taken from ctx['houses'] (no asc_lon)");
    return h as int?;
  }

  bool? isCombust(String p) {
    final st = states[p];
    if (st is Map && st.containsKey('is_combust')) {
      return pyTruthy(st['is_combust']);
    }
    return null;
  }

  List<double> _bounds(String p, String which) {
    if (which == 'sign') {
      return const [0.0, 30.0];
    }
    if (which == 'decan') {
      return const [0.0, 10.0, 20.0, 30.0];
    }
    if (which == 'navamsa') {
      return [for (var i = 0; i < 10; i++) i * 30.0 / 9];
    }
    var acc = 0.0;
    final out = <double>[0];
    for (final (span, _) in haddaSt[signOf(_lon(p))]!) {
      acc += span;
      out.add(acc);
    }
    return out;
  }

  /// 'Minute' lack of dignity at the junction of the division that gives
  /// the dignity (Hayanaratna 3.6 on ST 2.42).
  bool _atSandhi(String p, String which) {
    final d = degOf(_lon(p));
    if (sandhiEpsilon == null) {
      return false;
    }
    return _bounds(p, which).any((b) => (d - b).abs() < sandhiEpsilon!);
  }

  bool isEnemy(String p, String other) {
    if (friendship == 'aspect') {
      if (!lon.containsKey(other)) {
        return false;
      }
      final n = pyIntMod(signOf(lon[other]!) - signOf(_lon(p)), 12) + 1;
      return const [1, 4, 7, 10].contains(n) && other != p;
    }
    const friends = <String, Set<String>>{
      'Sun': {'Moon', 'Mars', 'Jupiter'},
      'Moon': {'Mars', 'Jupiter', 'Sun'},
      'Mars': {'Sun', 'Moon', 'Jupiter'},
      'Mercury': {'Venus', 'Saturn'},
      'Jupiter': {'Sun', 'Moon', 'Mars'},
      'Venus': {'Mercury', 'Saturn'},
      'Saturn': {'Mercury', 'Venus'},
    };
    return other != p && !pyMapGet(friends, p).contains(other);
  }

  /// Kambula classes (ST 2.36; Hayanaratna 3.6).
  String dignity(String p) {
    final l = _lon(p);
    final s = signOf(l);
    if ((domicileLord[s] == p || pyMapGet(exaltSign, p) == s) &&
        !_atSandhi(p, 'sign')) {
      return 'superior';
    }
    for (final (which, fn) in [
      ('hadda', haddaLord),
      ('decan', decanLord),
      ('navamsa', navamsaLord),
    ]) {
      if (fn(l) == p && !_atSandhi(p, which)) {
        return 'middling';
      }
    }
    if (pyMapGet(fallSign, p) == s || isEnemy(p, domicileLord[s])) {
      return 'inferior';
    }
    return 'neutral';
  }

  bool hasDignity(String p) {
    final d = dignity(p);
    return d == 'superior' || d == 'middling';
  }

  /// Weakness for Dutthottha-davira: fall or enemy domicile (operational).
  bool weak(String p) {
    final s = signOf(_lon(p));
    return pyMapGet(fallSign, p) == s || isEnemy(p, domicileLord[s]);
  }

  /// Full itthasala / isarapha analysis between two planets (Hayanaratna
  /// 3.3-3.4).
  Map<String, Object?>? relation(String a, String b) {
    if (a == b || !lon.containsKey(a) || !lon.containsKey(b)) {
      return null;
    }
    final (f, s) = swifter(a, b);
    final lf = lon[f]!;
    final ls = lon[s]!;
    final sf = signOf(lf);
    final ss = signOf(ls);
    final df = degOf(lf);
    final ds = degOf(ls);
    final o = orb(f, s);
    final (kind, n) = tajikaAspect(sf, ss);
    final orbF = orbs[f]!;
    final out = <String, Object?>{
      'swifter': f,
      'slower': s,
      'orb': o,
      'aspect': kind,
      'count': n,
      'swifter_deg': df,
      'slower_deg': ds,
    };
    if (kind != null) {
      if (df <= ds) {
        final diff = ds - df;
        out['diff'] = diff;
        if (retro.contains(f)) {
          out['type'] = 'none_swifter_retrograde';
          return out;
        }
        if (diff <= perfectEps) {
          out['type'] = 'itthasala_perfected';
        } else if (diff <= o) {
          out['type'] = 'itthasala_ongoing';
        } else {
          out['type'] = 'itthasala_future_beyond_orb';
        }
        if (out['type'] != 'itthasala_future_beyond_orb') {
          out['strength20'] = diff <= orbF ? (orbF - diff) / orbF * 20.0 : 0.0;
          out['strength_beyond_swifter_orb'] = diff > orbF;
        }
        out['days_remaining_yadava'] = diff * 12.0;
        out['slower_retrograde'] = retro.contains(s);
        return out;
      }
      final diff = df - ds;
      out['diff'] = diff;
      if (diff < 1.0) {
        out['type'] = 'itthasala_within_one_degree_past';
        out['strength20'] = (orbF - diff) / orbF * 20.0;
        return out;
      }
      if (diff <= o) {
        out['type'] = 'isarapha';
        out['strength20'] = diff * 20.0 / orbF;
        out['yadava_good_past_12'] = diff >= 12.0;
        out['benefic_pair_non_destructive'] =
            tajikaBenefics.contains(f) && tajikaBenefics.contains(s);
        return out;
      }
      out['type'] = 'separated_beyond_orb';
      return out;
    }
    // No sign aspect: Vamana's future itthasala across the sign boundary.
    final (k2, _) = tajikaAspect(pyIntMod(sf + 1, 12), ss);
    if (k2 != null && !retro.contains(f)) {
      final eff = (30.0 - df) + ds;
      if (eff <= o) {
        final literal = ss == pyIntMod(sf + 1, 12);
        out['type'] = literal
            ? 'itthasala_future_boundary'
            : 'itthasala_future_boundary_generalized';
        out['diff'] = eff;
        out['literal_vamana'] = literal;
        out['next_sign_aspect'] = k2;
        out['strength20'] = eff <= orbF ? (orbF - eff) / orbF * 20.0 : 0.0;
        return out;
      }
    }
    out['type'] = 'no_aspect';
    return out;
  }

  Map<String, Object?>? itthasala(
    String a,
    String b, {
    bool includeFutureBeyondOrb = false,
  }) {
    final r = relation(a, b);
    if (r == null) {
      return null;
    }
    final ok = {
      'itthasala_perfected',
      'itthasala_ongoing',
      'itthasala_within_one_degree_past',
      'itthasala_future_boundary',
      if (includeFutureBeyondOrb) 'itthasala_future_beyond_orb',
    };
    return ok.contains(r['type']) ? r : null;
  }

  bool signAspect(String a, String b) =>
      tajikaAspect(signOf(_lon(a)), signOf(_lon(b))).$1 != null;

  bool aspectWithinOrbs(String a, String b) {
    final r = relation(a, b);
    return r != null &&
        r['aspect'] != null &&
        ((r['diff'] as double?) ?? 1e9) <= (r['orb']! as double);
  }
}

// ============================================================================
//  The sixteen configurations
// ============================================================================

const _angSuc = {1, 2, 4, 5, 7, 8, 10, 11};
const _cadent = {3, 6, 9, 12};
const _angles = {1, 4, 7, 10};

/// Ikkavala / Induvara: ST 2.17 by default (all planets in angles and
/// succedents, or all cadent); option ikkavala_mode "yadava" (TYS 6.5) uses
/// the two significators. Both results are always reported.
Map<String, Object?> ikkavalaInduvara(
  TajikaChart ch, [
  String? lagnaLord,
  String? karyaLord,
]) {
  final hs = {for (final p in ch.lon.keys) p: ch.house(p)};
  final out = <String, Object?>{
    'houses': hs,
    'mode': ch.ikkavalaMode,
    'source': 'ST 2.17 (default); TYS 6.5 (yadava option)',
  };
  final stOk = !(hs.values.any((h) => h == null) || hs.length < 7);
  final st = <String, Object?>{
    'ikkavala': stOk && hs.values.every(_angSuc.contains),
    'induvara': stOk && hs.values.every(_cadent.contains),
    'evaluable': stOk,
  };
  out['st'] = st;
  var y = <String, Object?>{
    'ikkavala': false,
    'induvara': false,
    'evaluable': false,
  };
  if (lagnaLord != null &&
      lagnaLord.isNotEmpty &&
      karyaLord != null &&
      karyaLord.isNotEmpty &&
      ch.lon.containsKey(lagnaLord) &&
      ch.lon.containsKey(karyaLord) &&
      pyTruthy(hs[lagnaLord]) &&
      pyTruthy(hs[karyaLord])) {
    final asp = ch.signAspect(lagnaLord, karyaLord);
    final hl = hs[lagnaLord]!;
    final hk = hs[karyaLord]!;
    y = {
      'ikkavala': asp && _angSuc.contains(hl) && _angSuc.contains(hk),
      'induvara': asp &&
          ((_angles.contains(hl) && _cadent.contains(hk)) ||
              (_angles.contains(hk) && _cadent.contains(hl))),
      'evaluable': true,
    };
  }
  out['yadava'] = y;
  final sel = ch.ikkavalaMode == 'yadava' ? y : st;
  out['ikkavala'] = sel['ikkavala'];
  out['induvara'] = sel['induvara'];
  out['evaluable'] = sel['evaluable'];
  return out;
}

/// Nakta: ST 2.25-27; alternate TYS 6.14 (no aspect within orbs).
Map<String, Object?> nakta(TajikaChart ch, String lagnaLord, String karyaLord) {
  final res = <Map<String, Object?>>[];
  final lordsAspect = ch.signAspect(lagnaLord, karyaLord);
  final lordsOrbAspect = ch.aspectWithinOrbs(lagnaLord, karyaLord);
  for (final m in ch.lon.keys) {
    if (m == lagnaLord || m == karyaLord) {
      continue;
    }
    if (ch.swifter(m, lagnaLord).$1 != m || ch.swifter(m, karyaLord).$1 != m) {
      continue;
    }
    if (!(ch.signAspect(m, lagnaLord) && ch.signAspect(m, karyaLord))) {
      continue;
    }
    final dm = degOf(ch.lon[m]!);
    for (final (giver, recv) in [
      (lagnaLord, karyaLord),
      (karyaLord, lagnaLord),
    ]) {
      final dg = degOf(ch.lon[giver]!);
      final dr = degOf(ch.lon[recv]!);
      if (!(dg <= dm && dm <= dr)) {
        continue;
      }
      if (dm - dg > ch.orb(m, giver) || dr - dm > ch.orb(m, recv)) {
        continue;
      }
      if (ch.itthasala(m, recv) == null) {
        continue;
      }
      res.add({
        'mediator': m,
        'from': giver,
        'to': recv,
        'strict_text_direction': ch.swifter(giver, recv).$1 == giver,
        'variant_ST': !lordsAspect,
        'variant_TYS_6_14': !lordsOrbAspect,
      });
    }
  }
  final formed = [
    for (final r in res)
      if (r['variant_ST'] == true && r['strict_text_direction'] == true) r,
  ];
  return {
    'formed': formed.isNotEmpty,
    'matches': formed,
    'alternate_matches': [
      for (final r in res)
        if (!formed.contains(r) &&
            (r['variant_ST'] == true || r['variant_TYS_6_14'] == true))
          r,
    ],
  };
}

/// Yamaya: TBh 4.13, ST 2.29-30.
Map<String, Object?> yamaya(
  TajikaChart ch,
  String lagnaLord,
  String karyaLord,
) {
  final res = <Map<String, Object?>>[];
  final lordsAspect = ch.signAspect(lagnaLord, karyaLord);
  final lordsOrbAspect = ch.aspectWithinOrbs(lagnaLord, karyaLord);
  for (final m in ch.lon.keys) {
    if (m == lagnaLord || m == karyaLord) {
      continue;
    }
    // The mediator must be slower than both.
    if (ch.swifter(m, lagnaLord).$1 == m || ch.swifter(m, karyaLord).$1 == m) {
      continue;
    }
    if (!(ch.signAspect(m, lagnaLord) && ch.signAspect(m, karyaLord))) {
      continue;
    }
    final dm = degOf(ch.lon[m]!);
    for (final (giver, recv) in [
      (lagnaLord, karyaLord),
      (karyaLord, lagnaLord),
    ]) {
      final dg = degOf(ch.lon[giver]!);
      final dr = degOf(ch.lon[recv]!);
      if (!(dg <= dm && dm <= dr)) {
        continue;
      }
      if (dm - dg > orbs[m]! || dr - dm > orbs[m]!) {
        continue;
      }
      res.add({
        'mediator': m,
        'from': giver,
        'to': recv,
        'strict_text_direction': ch.swifter(giver, recv).$1 == giver,
        'variant_text': !lordsAspect,
        'variant_no_orb_aspect': !lordsOrbAspect,
      });
    }
  }
  final formed = [
    for (final r in res)
      if (r['variant_text'] == true && r['strict_text_direction'] == true) r,
  ];
  return {
    'formed': formed.isNotEmpty,
    'matches': formed,
    'alternate_matches': [
      for (final r in res)
        if (!formed.contains(r)) r,
    ],
  };
}

/// Manau: TYS 6.19-22; Samarasimha MJ 3.8; alternate Haribhatta.
Map<String, Object?> manau(TajikaChart ch, String lagnaLord, String karyaLord) {
  final it = ch.itthasala(lagnaLord, karyaLord);
  if (it == null) {
    return {'formed': false};
  }
  final f = it['swifter']! as String;
  final hits = <Map<String, Object?>>[];
  for (final m in const ['Mars', 'Saturn']) {
    if (!ch.lon.containsKey(m) || m == lagnaLord || m == karyaLord) {
      continue;
    }
    final (kind, _) = tajikaAspect(signOf(ch.lon[m]!), signOf(ch.lon[f]!));
    final d = (degOf(ch.lon[m]!) - degOf(ch.lon[f]!)).abs();
    if (isInimical(kind) && d <= orbs[m]!) {
      hits.add({
        'malefic': m,
        'robs': f,
        'aspect': kind,
        'diff': d,
        'rule': 'TYS 6.19 / MJ 3.8',
      });
    }
  }
  final alt = <Map<String, Object?>>[];
  for (final m in const ['Mars', 'Saturn']) {
    if (ch.lon.containsKey(m) && m != lagnaLord && m != karyaLord) {
      final r = ch.relation(m, f);
      final t = (r?['type'] as String?) ?? '';
      if (r != null &&
          (t.startsWith('itthasala') || t.startsWith('isarapha')) &&
          t != 'itthasala_future_beyond_orb' &&
          ch.isEnemy(f, m)) {
        alt.add({'malefic': m, 'with': f, 'type': t, 'rule': 'Haribhatta'});
      }
    }
  }
  return {
    'formed': hits.isNotEmpty,
    'matches': hits,
    'alternate_matches': alt,
    'unverified': [
      _secondLimbNote,
    ],
  };
}

/// Kamboola: ST 2.36-54; TYS 6.23-24.
Map<String, Object?> kamboola(
  TajikaChart ch,
  String lagnaLord,
  String karyaLord,
) {
  if (lagnaLord == 'Moon' ||
      karyaLord == 'Moon' ||
      !ch.lon.containsKey('Moon')) {
    return {'formed': false, 'reason': 'Moon is a significator / absent'};
  }
  final it = ch.itthasala(lagnaLord, karyaLord);
  if (it == null) {
    return {'formed': false};
  }
  final mL = ch.itthasala('Moon', lagnaLord);
  final mK = ch.itthasala('Moon', karyaLord);
  if (mL == null && mK == null) {
    return {'formed': false};
  }
  final mc = ch.dignity('Moon');
  final grades = <String, Object?>{
    lagnaLord: '$mc/${ch.dignity(lagnaLord)}',
    karyaLord: '$mc/${ch.dignity(karyaLord)}',
  };
  final s = <double>[
    (it['strength20'] as double?) ?? 0.0,
    for (final r in [mL, mK])
      if (r != null) (r['strength20'] as double?) ?? 0.0,
  ];
  final dl = ch.dignity(lagnaLord);
  final dk = ch.dignity(karyaLord);
  final insignificant =
      (pyMapGet(fallSign, lagnaLord) == signOf(ch.lon[lagnaLord]!) &&
              dk == 'neutral') ||
          (pyMapGet(fallSign, karyaLord) == signOf(ch.lon[karyaLord]!) &&
              dl == 'neutral');
  return {
    'formed': true,
    'moon_with': [
      for (final (p, r) in [(lagnaLord, mL), (karyaLord, mK)])
        if (r != null) p,
    ],
    'moon_with_both': mL != null && mK != null,
    'moon_class': mc,
    'grades': grades,
    'strength20': s.length == 3 ? pySum(s) / 3.0 : null,
    'strength_components': s,
    'insignificant_ST_2_53': insignificant,
    'note': 'superior/superior standard requires Moon with both (Balabhadra); '
        'Yadava TYS 6.24 accepts either',
  };
}

const _presentItthasala = {
  'itthasala_perfected',
  'itthasala_ongoing',
  'itthasala_within_one_degree_past',
};

/// Gairi-Kamboola: TYS 6.25-26; ST 2.58-60.
Map<String, Object?> gairiKamboola(
  TajikaChart ch,
  String lagnaLord,
  String karyaLord,
) {
  if (lagnaLord == 'Moon' ||
      karyaLord == 'Moon' ||
      !ch.lon.containsKey('Moon') ||
      ch.itthasala(lagnaLord, karyaLord) == null) {
    return {'formed': false};
  }
  final sm = signOf(ch.lon['Moon']!);
  if (ch.signAspect(lagnaLord, 'Moon') || ch.signAspect(karyaLord, 'Moon')) {
    return {'formed': false};
  }
  final others = [
    for (final p in ch.lon.keys)
      if (p != 'Moon') p,
  ];
  final current = [
    for (final p in others)
      if (_presentItthasala.contains(ch.relation('Moon', p)?['type'])) p,
  ];
  if (current.isNotEmpty) {
    return {
      'formed': false,
      'reason': 'Moon has a present itthasala',
      'with': current,
    };
  }
  final nxt = pyIntMod(sm + 1, 12);
  for (final p in others) {
    if (signOf(ch.lon[p]!) != nxt) {
      continue;
    }
    final r = ch.relation('Moon', p);
    if (r != null && r['type'] == 'itthasala_future_boundary') {
      return {
        'formed': true,
        'target': p,
        'auspicious': domicileLord[nxt] == p || exaltSign[p] == nxt,
        'moon_class': ch.dignity('Moon'),
        'target_class': ch.dignity(p),
      };
    }
  }
  return {'formed': false};
}

/// Khallasara: TYS 6.27 (the lords do have itthasala); alternate
/// Jirnatajika.
Map<String, Object?> khallasara(
  TajikaChart ch,
  String lagnaLord,
  String karyaLord,
) {
  if (lagnaLord == 'Moon' ||
      karyaLord == 'Moon' ||
      !ch.lon.containsKey('Moon')) {
    return {'formed': false};
  }
  final moonFree =
      !(ch.signAspect('Moon', lagnaLord) || ch.signAspect('Moon', karyaLord)) &&
          ch.itthasala('Moon', lagnaLord) == null &&
          ch.itthasala('Moon', karyaLord) == null;
  final lords = ch.itthasala(lagnaLord, karyaLord) != null;
  return {
    'formed': moonFree && lords,
    'alternate_jirnatajika': moonFree && !lords,
  };
}

/// Radda: TYS 6.28; TBh 4.26 timing rule.
Map<String, Object?> radda(TajikaChart ch, String lagnaLord, String karyaLord) {
  final it = ch.itthasala(lagnaLord, karyaLord);
  if (it == null) {
    return {'formed': false};
  }
  final reasons = <List<Object?>>[];
  for (final p in [lagnaLord, karyaLord]) {
    if (ch.retro.contains(p)) {
      reasons.add([p, 'retrograde']);
    }
    if (ch.isCombust(p) ?? false) {
      reasons.add([p, 'set/combust']);
    }
    final h = ch.house(p);
    if (h == 6 || h == 8 || h == 12) {
      reasons.add([p, 'house $h']);
    }
  }
  final hf = ch.house(it['swifter']! as String);
  final hs = ch.house(it['slower']! as String);
  String? timing;
  if (_cadent.contains(hf) && _angles.contains(hs)) {
    timing = 'delay_then_success';
  } else if (_angles.contains(hf) && _cadent.contains(hs)) {
    timing = 'success_then_destruction';
  }
  return {
    'formed': reasons.isNotEmpty,
    'reasons': reasons,
    'tbh_4_26_timing': timing,
    'unverified': [
      _combustionNote,
    ],
  };
}

/// Duhphali-Kuttha: TBh 4.27.
Map<String, Object?> duhphaliKuttha(
  TajikaChart ch,
  String lagnaLord,
  String karyaLord,
) {
  final it = ch.itthasala(lagnaLord, karyaLord);
  if (it == null) {
    return {'formed': false};
  }
  final f = it['swifter']! as String;
  final s = it['slower']! as String;
  final ls = ch.lon[s]!;
  final slowOk = domicileLord[signOf(ls)] == s ||
      exaltSign[s] == signOf(ls) ||
      decanLord(ls) == s;
  return {
    'formed': slowOk && !ch.hasDignity(f),
    'slower': s,
    'swifter': f,
    'alternate_commentator_swifter_dignified': slowOk && ch.hasDignity(f),
  };
}

/// Dutthottha-Davira: Jirnatajika (Hayanaratna 3.11).
Map<String, Object?> dutthotthaDavira(
  TajikaChart ch,
  String lagnaLord,
  String karyaLord,
) {
  final matches = <Map<String, Object?>>[];
  final out = <String, Object?>{'formed': false, 'matches': matches};
  final it = ch.itthasala(lagnaLord, karyaLord);
  if (it != null && ch.weak(lagnaLord) && ch.weak(karyaLord)) {
    for (final sig in [lagnaLord, karyaLord]) {
      for (final o in ch.lon.keys) {
        if (o != lagnaLord &&
            o != karyaLord &&
            ch.hasDignity(o) &&
            ch.itthasala(sig, o) != null) {
          matches.add({'form': 1, 'significator': sig, 'helper': o});
        }
      }
    }
  }
  final slow = ch.swifter(lagnaLord, karyaLord).$2;
  if (ch.weak(slow)) {
    final helpers = [
      for (final o in ch.lon.keys)
        if (o != lagnaLord &&
            o != karyaLord &&
            ch.hasDignity(o) &&
            ch.swifter(o, slow).$1 == o &&
            ch.itthasala(o, slow) != null)
          o,
    ];
    if (helpers.length >= 2) {
      matches.add({'form': 2, 'significator': slow, 'helpers': helpers});
    }
  }
  out['formed'] = matches.isNotEmpty;
  out['unverified'] = ["'weak' operationalised as fall or enemy domicile"];
  return out;
}

/// Tambira: Hayanasindhu (Hayanaratna 3.12).
Map<String, Object?> tambira(
  TajikaChart ch,
  String lagnaLord,
  String karyaLord,
) {
  if (ch.itthasala(lagnaLord, karyaLord) != null ||
      ch.relation(lagnaLord, karyaLord)?['type'] == 'isarapha') {
    return {'formed': false};
  }
  for (final sig in [lagnaLord, karyaLord]) {
    if (!ch.hasDignity(sig)) {
      continue;
    }
    final nxt = pyIntMod(signOf(ch.lon[sig]!) + 1, 12);
    for (final o in ch.lon.keys) {
      if (o == lagnaLord ||
          o == karyaLord ||
          signOf(ch.lon[o]!) != nxt ||
          !ch.hasDignity(o)) {
        continue;
      }
      if (ch.swifter(sig, o).$1 != sig) {
        continue;
      }
      final eff = (30.0 - degOf(ch.lon[sig]!)) + degOf(ch.lon[o]!);
      if (eff <= orbs[sig]!) {
        return {'formed': true, 'giver': sig, 'receiver': o, 'diff': eff};
      }
    }
  }
  return {'formed': false};
}

List<String> _contacts(TajikaChart ch, Set<String> pool, String p, int sp) => [
      for (final b in pool)
        if (ch.lon.containsKey(b) &&
            b != p &&
            tajikaAspect(signOf(ch.lon[b]!), sp).$1 != null)
          b,
    ];

/// Kuttha: TBh 4.29a, the strength of one planet. The contact lists follow
/// the order of [tajikaBenefics] and [tajikaMalefics]; the Python source
/// iterates sets, so their order there is not fixed.
Map<String, Object?> kuttha(TajikaChart ch, String p) {
  if (ch.ascLon == null) {
    return {'formed': false, 'evaluable': false};
  }
  final ok = ch.hasDignity(p) && _angles.contains(ch.house(p));
  final sp = signOf(pyMapGet(ch.lon, p));
  final ben = _contacts(ch, tajikaBenefics, p, sp);
  final mal = _contacts(ch, tajikaMalefics, p, sp);
  final risen = ch.isCombust(p) != true;
  final direct = !ch.retro.contains(p);
  return {
    'formed': ok && ben.isNotEmpty && mal.isEmpty && risen && direct,
    'planet': p,
    'benefic_contacts': ben,
    'malefic_contacts': mal,
    'unverified': ['strength by time (kala-bala) not evaluated'],
  };
}

/// Duruhpha: TBh 4.30; ST 2.73-74 (Moon).
Map<String, Object?> duruhpha(TajikaChart ch, String p) {
  final r = <String>[];
  if (ch.isCombust(p) ?? false) {
    r.add('set');
  }
  if (ch.retro.contains(p)) {
    r.add('retrograde');
  }
  final sp = signOf(pyMapGet(ch.lon, p));
  final mal = _contacts(ch, tajikaMalefics, p, sp);
  if (mal.isNotEmpty) {
    r.add('malefic contact: ${(mal..sort()).join(',')}');
  }
  final h = ch.house(p);
  if (h == 6 || h == 8 || h == 12) {
    r.add('house ${ch.house(p)}');
  }
  if (domicileLord[pyIntMod(sp + 6, 12)] == p) {
    r.add('7th from own domicile');
  }
  for (final o in ch.lon.keys) {
    if (o != p &&
        pyMapGet(fallSign, o) == signOf(ch.lon[o]!) &&
        ch.itthasala(p, o) != null) {
      r.add('itthasala with fallen $o');
    }
  }
  return {
    'formed': r.isNotEmpty,
    'planet': p,
    'reasons': r,
    'unverified': [
      'mouth/tail of Rahu not evaluated',
      'ST 2.73-74 Moon rules not evaluated',
    ],
  };
}

/// All sixteen configurations for significators L (lagna lord) and K (karya
/// lord).
Map<String, Object?> analyze(
  TajikaChart ch,
  String lagnaLord,
  String karyaLord,
) {
  final rel = ch.relation(lagnaLord, karyaLord) ?? const <String, Object?>{};
  final out = <String, Object?>{
    'ikkavala_induvara': ikkavalaInduvara(ch, lagnaLord, karyaLord),
    'itthasala': ch.itthasala(lagnaLord, karyaLord),
    'isarapha': rel['type'] == 'isarapha' ? rel : null,
    'nakta': nakta(ch, lagnaLord, karyaLord),
    'yamaya': yamaya(ch, lagnaLord, karyaLord),
    'manau': manau(ch, lagnaLord, karyaLord),
    'kamboola': kamboola(ch, lagnaLord, karyaLord),
    'gairi_kamboola': gairiKamboola(ch, lagnaLord, karyaLord),
    'khallasara': khallasara(ch, lagnaLord, karyaLord),
    'radda': radda(ch, lagnaLord, karyaLord),
    'duhphali_kuttha': duhphaliKuttha(ch, lagnaLord, karyaLord),
    'dutthottha_davira': dutthotthaDavira(ch, lagnaLord, karyaLord),
    'tambira': tambira(ch, lagnaLord, karyaLord),
    'kuttha': {
      for (final p in [lagnaLord, karyaLord]) p: kuttha(ch, p)
    },
    'duruhpha': {
      for (final p in [lagnaLord, karyaLord]) p: duruhpha(ch, p)
    },
  };
  out['unverified_global'] = ch.unverified.toList()..sort();
  return out;
}

const _secondLimbNote =
    'second limb (malefic in house of the matter taking light) needs the '
    'karya house';
const _combustionNote =
    "'approaching the sun's rays' and 'overcome by a malefic' not "
    'operationalised';
