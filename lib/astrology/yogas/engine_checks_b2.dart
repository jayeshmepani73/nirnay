// Checks ported from astrology/yogas/engine.py: Pravrajya, Muni Ayu, Bhadra
// and Gulika doshas, Jaimini ayu, Parajata, Shashta-varsha, Kaal Sarp,
// Suka Nadi rules, arishta-bhanga branches and Jaimini Daridra.
part of 'engine.dart';

const List<int> tripadaNakshatras = [2, 6, 11, 15, 20, 24];

extension ChecksB2 on YogaVerifier {
  Map<String, Map<String, double>> _charts(Ctx ctx) =>
      (ctx['charts'] ?? const <String, Map<String, double>>{})
          as Map<String, Map<String, double>>;

  Map<String, Object?> _stateOf(Ctx ctx, String? p) =>
      _states(ctx)[p] ?? const <String, Object?>{};

  Object pravrajya(Ctx ctx, String planet) {
    final planets = _planets(ctx);
    const grahas = [
      'Sun', 'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn', //
    ];
    final bySign = <int, List<String>>{};
    for (final p in grahas) {
      if (planets.containsKey(p)) {
        (bySign[getSign(planets[p]!)] ??= []).add(p);
      }
    }
    for (final MapEntry(key: sign, value: group) in bySign.entries) {
      if (group.length < 4 || !group.contains(planet)) {
        continue;
      }
      if (pyTruthy(clsOpt('pravrajya_kendra_trikona'))) {
        if (!const [1, 4, 5, 7, 9, 10]
            .contains(getHouseNumFromLagna(sign, _ascSign(ctx)))) {
          continue;
        }
      }
      final strong = {for (final p in group) p: isStrong(p, ctx)};
      final strongPs = [
        for (final p in group)
          if (strong[p]!) p,
      ];
      if (strongPs.length < 4) {
        continue;
      }
      final yv = ctx['yoga_options'];
      final yo = pyTruthy(yv)
          ? yv! as Map<String, Object?>
          : const <String, Object?>{};
      final sv = yo['shadbala_virupas'];
      final sbv = pyTruthy(sv)
          ? sv! as Map<String, Object?>
          : const <String, Object?>{};
      final sb = <String, Object?>{
        for (final p in strongPs)
          p: sbv.containsKey(p) ? sbv[p] : _stateOf(ctx, p)['shadbala'],
      };
      if (sb.values.any((v) => v == null)) {
        return false;
      }
      final top = sb.values.map((v) => v! as num).reduce(math.max);
      var strongest = [
        for (final p in strongPs)
          if (sb[p] == top) p,
      ];
      final l10 = getHouseLord(10, _ascSign(ctx));
      final pd272 =
          pyTruthy(clsOpt('pravrajya_pd_27_2')) && group.contains(l10);
      if (pd272) {
        strongest = [l10!];
      }
      if (!strongest.contains(planet)) {
        continue;
      }
      if (pyTruthy(isCombust(planet, ctx))) {
        return false;
      }
      if (pyTruthy(_stateOf(ctx, planet)['war_defeated'])) {
        if (clsOpt('pravrajya_war_mode') == 'bphs_79_10') {
          return false;
        }
        final others = [
          for (final q in grahas)
            if (q != planet) q,
        ];
        if (signAspectedBy(sign, planets, others).isNotEmpty) {
          return false;
        }
      }
      if (pyTruthy(clsOpt('pravrajya_jataka_tattva'))) {
        final ml = planets.containsKey('Moon')
            ? getSignLord(getSign(planets['Moon']!))
            : null;
        if (ml != null &&
            ml.isNotEmpty &&
            ml != 'Saturn' &&
            planets.containsKey(ml) &&
            planets.containsKey('Saturn')) {
          final ls = getSign(planets[ml]!);
          final oth = [
            for (final q in grahas)
              if (q != 'Saturn' && q != ml) q,
          ];
          if (signAspectedBy(ls, planets, const ['Saturn']).isNotEmpty &&
              signAspectedBy(ls, planets, oth).isEmpty) {
            return false;
          }
        }
        final ab = (ctx['all_bodies'] ?? const <String, double>{})
            as Map<String, double>;
        final gk = ab.containsKey('Gulika') ? ab['Gulika'] : ab['Mandi'];
        if (planets.containsKey('Moon') &&
            planets.containsKey('Rahu') &&
            getSign(planets['Moon']!) == getSign(planets['Rahu']!)) {
          if (gk != null && getSign(gk) == getSign(planets['Moon']!)) {
            return false;
          }
          if (isKruraShashtyamsha(planets['Moon']!) &&
              isKruraShashtyamsha(planets['Rahu']!)) {
            return false;
          }
        }
      }
      return {
        'is_formed': true,
        'sign': sign,
        'group': group,
        'strong': strongPs,
        'strongest': planet,
        'shadbala': sb,
        'order': pravrajyaOrderOf(planet),
        'order_table': clsOpt('pravrajya_order_table'),
        'orders_by_text': pravrajyaOrdersByTextOf(planet),
        'order_source': pd272
            ? 'PD 27.2 (10th lord)'
            : 'BPHS 79.3 / BJ 15.1 (strongest)',
        'multiple_orders': strongest.length > 1,
      };
    }
    return false;
  }

  String? pravrajyaOrderOf(String planet) {
    final t = clsOpt('pravrajya_order_table');
    if (t == 'bphs_79') {
      return pravrajyaOrder[planet];
    }
    final table = pravrajyaOrdersByText[t];
    if (table == null) {
      throw PyKeyError(t);
    }
    return table[planet];
  }

  Map<String, String?> pravrajyaOrdersByTextOf(String planet) => {
        'bphs_79': pravrajyaOrder[planet],
        for (final MapEntry(key: k, value: v) in pravrajyaOrdersByText.entries)
          k: v[planet],
      };

  Object checkGolukaPravrajya(Ctx ctx) => pravrajya(ctx, 'Moon');
  Object checkHamsaPravrajya(Ctx ctx) => pravrajya(ctx, 'Jupiter');
  Object checkShaktiPravrajya(Ctx ctx) => pravrajya(ctx, 'Mars');

  Object checkMuniAyu(Ctx ctx) {
    final planets = _planets(ctx);
    final charts = _charts(ctx);
    const vargas = ['D2', 'D3', 'D7', 'D9', 'D10', 'D12', 'D16', 'D30', 'D60'];
    const good = ['Exalted', 'Moolatrikona', 'Own'];
    int? count(String p) {
      var n = 0;
      if (good.contains(getPlanetDignity(p, planets[p]!))) {
        n += 1;
      }
      for (final v in vargas) {
        final lon = (charts[v] ?? const <String, double>{})[p];
        if (lon == null) {
          return null;
        }
        if (good.contains(getPlanetDignity(p, lon))) {
          n += 1;
        }
      }
      return n;
    }

    const need = {'Jupiter': 5, 'Mars': 6, 'Saturn': 7};
    if (need.keys.any((p) => !planets.containsKey(p))) {
      return false;
    }
    if (houseOf('Jupiter', ctx) != 1) {
      return false;
    }
    final got = {for (final p in need.keys) p: count(p)};
    if (got.values.any((v) => v == null)) {
      return false;
    }
    final exact = clsOpt('muni_varga_count') == 'exact';
    for (final MapEntry(key: p, value: n) in need.entries) {
      if (exact ? got[p] != n : got[p]! < n) {
        return false;
      }
    }
    final spoiled = need.keys.any(
      (p) =>
          pyTruthy(isCombust(p, ctx)) ||
          getPlanetDignity(p, planets[p]!) == 'Debilitated',
    );
    if (spoiled) {
      return false;
    }
    return {
      'is_formed': true,
      'good_varga_counts': got,
      'source': 'BPHS 43.58',
    };
  }

  Object checkBhadraDosha(Ctx ctx) {
    final pl = _planets(ctx);
    final sun = pl['Sun'];
    final moon = pl['Moon'];
    if (sun == null || moon == null) {
      return false;
    }
    if (!BhadraEngine.isVishtiKarana(sun, moon)) {
      return false;
    }
    if (pyTruthy(clsOpt('bhadra_jupiter_cancel'))) {
      final jup = pl['Jupiter'];
      if (jup != null) {
        if (getHouseNumFromLagna(getSign(jup), _ascSign(ctx)) == 1) {
          return false;
        }
        if (signAspectedBy(getSign(moon), pl, const ['Jupiter']).isNotEmpty) {
          return false;
        }
      }
    }
    return {'is_formed': true, 'source': 'BPHS 85.2'};
  }

  Object checkGulikaDosha(Ctx ctx) {
    final ab = pyMapGet(ctx, 'all_bodies')! as Map<String, double>;
    final gLon = ab['Gulika'];
    if (gLon == null) {
      return false;
    }
    final h = getHouseNumFromLagna(getSign(gLon), _ascSign(ctx));
    if (!(clsOpt('gulika_houses')! as List).contains(h)) {
      return false;
    }
    final gl = getSignLord(getSign(gLon));
    final out = <String, Object?>{
      'is_formed': true,
      'house': h,
      'gulika_lord': gl,
    };
    final pl = _planets(ctx);
    if (pl.containsKey(gl)) {
      final kt = const [1, 4, 5, 7, 9, 10].contains(houseOf(gl, ctx));
      final dig = getPlanetDignity(gl!, pl[gl]!);
      final stg = isStrong(gl, ctx);
      out['pd_25_30'] = {
        'kendra_trikona': kt,
        'strong': stg,
        'dignity': dig,
        'favourable': kt &&
            (stg ||
                const ['Exalted', 'Moolatrikona', 'Own', 'Friend']
                    .contains(dig)),
      };
    }
    return out;
  }

  Object checkJaiminiAyu(Ctx ctx) {
    final planets = _planets(ctx);
    final asc = _ascSign(ctx);
    final slv = ctx['special_lagnas'];
    final sl = pyTruthy(slv)
        ? slv! as Map<String, Object?>
        : const <String, Object?>{};
    final hl = (sl.containsKey('Hora Lagna') ? sl['Hora Lagna'] : sl['HL'])
        as num?;
    int cat(int s) => pyIntMod(s, 3);
    String life(int a, int b) {
      final x = [cat(a), cat(b)]..sort();
      final pair = (x[0], x[1]);
      if (pair == (0, 0) || pair == (1, 2)) {
        return 'Long';
      }
      if (pair == (0, 1) || pair == (2, 2)) {
        return 'Medium';
      }
      return 'Short';
    }

    final l1 = getSignLord(asc);
    final l8 = getSignLord(pyIntMod(asc + 7, 12));
    if ([l1, l8, 'Saturn', 'Moon'].any((p) => !planets.containsKey(p)) ||
        hl == null) {
      return false;
    }
    final r1 = life(getSign(planets[l1]!), getSign(planets[l8]!));
    final r2 = life(getSign(planets['Saturn']!), getSign(planets['Moon']!));
    final r3 = life(asc, getSign(hl.toDouble()));
    final res = [r1, r2, r3];
    final moonH = houseOf('Moon', ctx);
    var fin = const [1, 7].contains(moonH)
        ? r2
        : res.firstWhere(
            (x) => res.where((y) => y == x).length >= 2,
            orElse: () => r3,
          );
    final base = fin;
    final notes = <String>[];
    if (pyTruthy(clsOpt('jaimini_kakshya'))) {
      const order = ['Short', 'Medium', 'Long', 'Beyond-long'];
      final deciding = <String, List<String?>>{
        'L1-L8': [l1, l8],
        'Saturn-Moon': ['Saturn', 'Moon'],
        'Lagna-HL': [],
      };
      final keys = deciding.keys.toList();
      final used = const [1, 7].contains(moonH)
          ? ['Saturn-Moon']
          : [
              for (var i = 0; i < keys.length; i++)
                if (res[i] == fin) keys[i],
            ];
      final satHetu = used.any((k) => deciding[k]!.contains('Saturn'));
      final ss = getSign(planets['Saturn']!);
      final satDig = const ['Exalted', 'Own', 'Moolatrikona']
          .contains(getPlanetDignity('Saturn', planets['Saturn']!));
      final ben = bf(ctx, const ['Jupiter', 'Venus', 'Mercury', 'Moon']);
      const mal = ['Sun', 'Mars', 'Rahu', 'Ketu'];
      List<String> contacts(int sign, List<String> who) => [
            for (final q in who)
              if (planets.containsKey(q) && getSign(planets[q]!) == sign) q,
            ...signAspectedBy(sign, planets, who),
          ];
      final satOnlyMal =
          contacts(ss, mal).isNotEmpty && contacts(ss, ben).isEmpty;
      var idx = order.indexOf(fin);
      if (satHetu && !satDig && !satOnlyMal) {
        idx -= 1;
        notes.add('BPHS 43.47 decrease (Saturn yogahetu)');
      }
      if (planets.containsKey('Jupiter') &&
          const [1, 7].contains(houseOf('Jupiter', ctx))) {
        final js = getSign(planets['Jupiter']!);
        if (contacts(js, ben).isNotEmpty &&
            contacts(js, [...mal, 'Saturn']).isEmpty) {
          idx += 1;
          notes.add('BPHS 43.48-49 increase (Jupiter in 1/7, benefic-only)');
        }
      }
      fin = order[math.max(0, math.min(idx, 3))];
    }
    if (fin != 'Long' && fin != 'Beyond-long') {
      return false;
    }
    return {
      'is_formed': true,
      'pairs': {'L1-L8': r1, 'Saturn-Moon': r2, 'Lagna-HL': r3},
      'base_category': base,
      'category': fin,
      'kakshya': notes,
      'source': 'BPHS 43.33-43.49',
    };
  }

  /// Jaimini Maheshwara: lord of the 8th sign from the Atmakaraka.
  String? getMaheshwara(Ctx ctx) {
    final kv = ctx['karakas'];
    final k = pyTruthy(kv)
        ? kv! as Map<Object?, Object?>
        : const <Object?, Object?>{};
    final ak = k['Atmakaraka'] as String?;
    final pl = _planets(ctx);
    if (ak == null || ak.isEmpty || !pl.containsKey(ak)) {
      return null;
    }
    return getSignLord(pyIntMod(getSign(pl[ak]!) + 7, 12));
  }

  Object checkParajata(Ctx ctx) {
    final planets = _planets(ctx);
    if (clsOpt('parajata_mode') == 'karakamsa') {
      final kv = ctx['karakas'];
      final k = pyTruthy(kv)
          ? kv! as Map<Object?, Object?>
          : const <Object?, Object?>{};
      final ak = k['Atmakaraka'] as String?;
      final d9 = _d9(ctx);
      if (ak == null ||
          ak.isEmpty ||
          !d9.containsKey(ak) ||
          naturalMaleficsWithoutNodes.contains(ak)) {
        return false;
      }
      final kk = getSign(d9[ak]!);
      final occ = [
        for (final MapEntry(key: p, value: lon) in d9.entries)
          if (planetsList.contains(p) && getSign(lon) == kk && p != ak) p,
      ];
      if (occ.isNotEmpty && occ.every(naturalMalefics.contains)) {
        return {'is_formed': true, 'mode': 'karakamsa', 'occupants': occ};
      }
      return false;
    }
    if (const ['Jupiter', 'Moon', 'Sun'].any((p) => !planets.containsKey(p))) {
      return false;
    }
    final ms = getSign(planets['Moon']!);
    final ss = getSign(planets['Sun']!);
    bool asp(int s) =>
        signAspectedBy(s, planets, const ['Jupiter']).isNotEmpty ||
        getSign(planets['Jupiter']!) == s;
    final reasons = <String>[];
    if (!(asp(_ascSign(ctx)) && asp(ms))) {
      reasons.add('Jupiter does not aspect both Lagna and Moon');
    }
    if (ms == ss) {
      if (!asp(ms)) {
        reasons.add('Jupiter does not aspect Sun-Moon conjunction');
      }
      if (const ['Mars', 'Saturn', 'Rahu', 'Ketu'].any(
        (m) => planets.containsKey(m) && getSign(planets[m]!) == ms,
      )) {
        reasons.add('Sun-Moon conjunction joined by a malefic');
      }
    }
    if (reasons.isEmpty) {
      return false;
    }
    return {'is_formed': true, 'mode': 'bj_5_6', 'reasons': reasons};
  }

  Object checkShashtaVarshaMrityu(Ctx ctx) {
    final pl = _planets(ctx);
    var mode = clsOpt('shashta_mode');
    final br = <String>[];
    if (mode == 'saravali_10_7') {
      mode = 'saravali_10_8';
    }
    if ((mode == 'saravali_10_8' || mode == 'any') && pl.containsKey('Venus')) {
      final vs = getSign(pl['Venus']!);
      if (vs == 3 || vs == 4) {
        final bens = [
          for (final b in clsOpt('saravali_10_8_benefics')! as List) b as String,
        ];
        final ok = bens.every(
          (b) =>
              pl.containsKey(b) &&
              const [6, 8, 12].contains(houseOf(b, ctx)) &&
              signAspectedBy(vs, pl, [b]).isNotEmpty,
        );
        if (ok) {
          br.add('Saravali 10.8');
        }
      }
    }
    if ((mode == 'jp_4_44' || mode == 'any') &&
        pl.containsKey('Saturn') &&
        pl.containsKey('Moon')) {
      final l1 = ctx['asc_lord'] as String?;
      if (divisional(pl['Saturn']!, 9).$1 == 3 &&
          signAspectedBy(getSign(pl['Saturn']!), pl, const ['Moon'])
              .isNotEmpty &&
          pl.containsKey(l1) &&
          l1 != 'Moon' &&
          signAspectedBy(getSign(pl[l1]!), pl, const ['Moon']).isNotEmpty) {
        br.add('JP 4.44');
      }
    }
    if ((mode == 'garga_1_7' || mode == 'db_garga' || mode == 'any') &&
        pl.containsKey('Jupiter')) {
      final js = getSign(pl['Jupiter']!);
      if ((js == 0 || js == 7) &&
          (clsOpt('shashta_garga_houses')! as List)
              .contains(houseOf('Jupiter', ctx))) {
        br.add('Garga Hora 1.7');
      }
    }
    return br.isNotEmpty ? {'is_formed': true, 'branches': br} : false;
  }

  Object checkKaalsarp(Ctx ctx) {
    final planets = _planets(ctx);
    final r = planets['Rahu'];
    final k = planets['Ketu'];
    if (r == null || k == null) {
      return false;
    }
    final g = [
      for (final p in const [
        'Sun', 'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn', //
      ])
        if (planets.containsKey(p)) planets[p]!,
    ];
    if (g.length != 7) {
      return false;
    }
    final span = pyMod(k - r, 360);
    final sideA = g.every((x) {
      final d = pyMod(x - r, 360);
      return 0 < d && d < span;
    });
    final sideB = g.every((x) {
      final d = pyMod(x - r, 360);
      return span < d && d < 360;
    });
    if ((sideA || sideB) && clsOpt('kaalsarp_mode') == 'same_sign_breaks') {
      final ns = {getSign(r), getSign(k)};
      if (g.any((x) => ns.contains(getSign(x)))) {
        return false;
      }
    }
    if (sideA || sideB) {
      return {
        'is_formed': true,
        'type': sideA ? 'Kaal Sarp (Rahu->Ketu)' : 'Kaal Amrit (Ketu->Rahu)',
      };
    }
    return false;
  }

  Object checkBahistree(Ctx ctx) {
    final planets = _planets(ctx);
    final asc = _ascSign(ctx);
    if (!planets.containsKey('Moon')) {
      return false;
    }
    final s4 = pyIntMod(asc + 3, 12);
    final s10 = pyIntMod(asc + 9, 12);
    if (!(getSign(planets['Moon']!) == s4 ||
        signAspectedBy(s4, planets, const ['Moon']).isNotEmpty)) {
      return false;
    }
    final (joined, asp) = maleficContactOnSign(s10, ctx);
    final mal = {...joined, ...asp}.toList()..sort();
    if (mal.length < 2) {
      return false;
    }
    if (planets.containsKey('Jupiter')) {
      final js = getSign(planets['Jupiter']!);
      for (final s in [s4, asc]) {
        if (js == s ||
            signAspectedBy(s, planets, const ['Jupiter']).isNotEmpty) {
          return false;
        }
      }
    }
    return {'is_formed': true, 'malefics_on_10th': mal};
  }

  Object checkSukaHousingDeprivation(Ctx ctx) {
    final planets = _planets(ctx);
    final ven = planets['Venus'];
    if (ven == null || getPlanetDignity('Venus', ven) != 'Debilitated') {
      return false;
    }
    final venSign = getSign(ven);
    final fourthLord = getHouseLord(4, _ascSign(ctx));
    if (!planets.containsKey(fourthLord)) {
      return false;
    }
    if (fourthLord != 'Venus' && getSign(planets[fourthLord]!) != venSign) {
      return false;
    }
    final lordSign = getSign(planets[fourthLord]!);
    if (signAspectedBy(lordSign, planets, const ['Saturn']).isEmpty) {
      return false;
    }
    if (!planets.containsKey('Ketu') || !planets.containsKey('Saturn')) {
      return false;
    }
    if (getSign(planets['Saturn']!) != getSign(planets['Ketu']!)) {
      return false;
    }
    return {
      'is_formed': true,
      'rule': 60,
      'fourth_lord': fourthLord,
      'source': 'Doctrines of Suka Nadi\u2014Retold, ch. 4, rules 58-60',
    };
  }

  Object checkSukaResidenceOwnership(Ctx ctx) {
    final planets = _planets(ctx);
    if (houseOf('Rahu', ctx) != 4) {
      return false;
    }
    final rs = getSign(planets['Rahu']!);
    final malefics = [
      for (final m in const ['Sun', 'Mars', 'Saturn', 'Ketu'])
        if (planets.containsKey(m) && getSign(planets[m]!) == rs) m,
    ];
    if (malefics.isEmpty ||
        signAspectedBy(rs, planets, const ['Saturn']).isEmpty) {
      return false;
    }
    return {
      'is_formed': true,
      'rule': 61,
      'malefics': malefics,
      'source': 'Doctrines of Suka Nadi\u2014Retold, ch. 4, rule 61',
    };
  }

  bool _kendraH(int? h) => h != null && checkKendra(h);

  Object checkArishtaBhangaKendraShubha(Ctx ctx) {
    final planets = _planets(ctx);
    bool strong(String? p) => isStrong(p, ctx);
    if (clsOpt('arishta_bhanga_mode') == 'db_garga') {
      final found = [
        for (final b in bf(ctx, const ['Jupiter', 'Venus', 'Mercury', 'Moon']))
          if (planets.containsKey(b) &&
              _kendraH(houseOf(b, ctx)) &&
              getPlanetDignity(b, planets[b]!) != 'Debilitated' &&
              !pyTruthy(isCombust(b, ctx)))
            b,
      ];
      return found.isNotEmpty
          ? {
              'is_formed': true,
              'branches': ['db_garga'],
              'planets': found,
            }
          : false;
    }
    final br = <Object?>[];
    if (bf(ctx, const ['Mercury', 'Jupiter', 'Venus']).any(
      (b) => planets.containsKey(b) && _kendraH(houseOf(b, ctx)),
    )) {
      br.add('BPHS 10.2');
    }
    if (strong('Jupiter') && houseOf('Jupiter', ctx) == 1) {
      br.add('BPHS 10.3');
    }
    final l1 = ctx['asc_lord'] as String?;
    if (strong(l1) && _kendraH(houseOf(l1, ctx))) {
      br.add('BPHS 10.4');
    }
    if (planets.containsKey('Jupiter') && planets.containsKey('Mars')) {
      final ms = getSign(planets['Mars']!);
      if (getSign(planets['Jupiter']!) == ms ||
          signAspectedBy(ms, planets, const ['Jupiter']).isNotEmpty) {
        br.add('BPHS 10.7');
      }
    }
    final pk = paksha(ctx);
    if (pyTruthy(clsOpt('arishta_bhanga_10_5')) &&
        pk != null &&
        planets.containsKey('Sun')) {
      final shukla = pk == 'shukla';
      final day = const [7, 8, 9, 10, 11, 12].contains(houseOf('Sun', ctx));
      final lagBen = signAspectedBy(
        _ascSign(ctx),
        planets,
        bf(ctx, const ['Jupiter', 'Venus', 'Mercury']),
      ).isNotEmpty;
      if ((shukla && !day && lagBen) || (!shukla && day)) {
        br.add('BPHS 10.5');
      }
    }
    if (pyTruthy(clsOpt('arishta_hora_sara'))) {
      if (strong(l1) &&
          const [1, 4, 5, 7, 9, 10].contains(houseOf(l1, ctx))) {
        br.add('Hora Sara 5.49');
      }
      final l8 = getHouseLord(8, _ascSign(ctx));
      for (final b in bf(ctx, const ['Jupiter', 'Venus', 'Mercury'])) {
        if (strong(b) &&
            _kendraH(houseOf(b, ctx)) &&
            !(planets.containsKey(l8) &&
                l8 != b &&
                getSign(planets[l8]!) == getSign(planets[b]!))) {
          br.add('Hora Sara 5.50');
          break;
        }
      }
      final sunS =
          planets.containsKey('Sun') ? getSign(planets['Sun']!) : null;
      for (final p in const [
        'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn', //
      ]) {
        if (strong(p) &&
            const [1, 4, 10].contains(houseOf(p, ctx)) &&
            getSign(planets[p]!) != sunS) {
          br.add('Hora Sara 5.51');
          break;
        }
      }
    }
    if (pyTruthy(clsOpt('arishta_bphs_10_9')) && bphs10_9(ctx).isNotEmpty) {
      br.add('BPHS 10.9');
    }
    if (pyTruthy(clsOpt('arishta_moon_bhanga')) && planets.containsKey('Moon')) {
      br.addAll(moonBhangaBranches(ctx));
    }
    if (pyTruthy(clsOpt('arishta_saravali_12_3')) &&
        planets.containsKey('Rahu') &&
        const [3, 6, 11].contains(houseOf('Rahu', ctx)) &&
        signAspectedBy(getSign(planets['Rahu']!), planets, clsBenefics(ctx))
            .isNotEmpty) {
      br.add('Saravali 12.3');
    }
    if (pyTruthy(clsOpt('arishta_sc_11'))) {
      final mals = clsMalefics(ctx);
      if (houseOf('Jupiter', ctx) == 1) {
        br.add('SC 11.1');
      }
      for (final b in bf(ctx, const ['Jupiter', 'Venus', 'Mercury'])) {
        if (planets.containsKey(b) && strong(b) && _kendraH(houseOf(b, ctx))) {
          final bs = getSign(planets[b]!);
          if (signAspectedBy(bs, planets, mals).isEmpty &&
              !mals.any((m) => m != b && getSign(planets[m]!) == bs)) {
            br.add('SC 11.5');
            break;
          }
        }
      }
      if (planets.containsKey('Rahu') &&
          const [3, 6].contains(houseOf('Rahu', ctx))) {
        final rs = getSign(planets['Rahu']!);
        final others = [
          for (final m in mals)
            if (m != 'Rahu') m,
        ];
        if (!others.any((m) => getSign(planets[m]!) == rs) &&
            signAspectedBy(rs, planets, clsBenefics(ctx)).isNotEmpty) {
          br.add('SC 11.11');
        }
      }
    }
    return br.isNotEmpty ? {'is_formed': true, 'branches': br} : false;
  }

  bool moonFull(Ctx ctx) {
    final pl = _planets(ctx);
    if (clsOpt('moon_full_mode') == 'shukla_any') {
      return paksha(ctx) == 'shukla';
    }
    if (ctx['tithi'] != null) {
      return ctx['tithi'] == 15;
    }
    if (!pl.containsKey('Sun') || !pl.containsKey('Moon')) {
      return false;
    }
    final e = pyMod(pl['Moon']! - pl['Sun']!, 360);
    return 168 <= e && e < 180;
  }

  bool? isTripushkara(Ctx ctx) {
    final t = ctx['tithi'] as int?;
    final wd = ctx['weekday'] as int?;
    if (t == null || wd == null || !_planets(ctx).containsKey('Moon')) {
      return null;
    }
    final moon = _planets(ctx)['Moon']!;
    final nak = pyIntMod(pyInt(pyFloorDiv(moon, 40 / 3)), 27);
    final pada = pyInt(pyFloorDiv(pyMod(moon, 40 / 3), 10 / 3)) + 1;
    final bool okN;
    if (clsOpt('tripushkara_nakshatra') == 'tripada_nakshatras') {
      okN = tripadaNakshatras.contains(nak);
    } else {
      okN = pada == 1 || pada == 3;
    }
    return const [2, 7, 12].contains(pyIntMod(t - 1, 15) + 1) &&
        const [2, 4, 6].contains(wd) &&
        okN;
  }

  List<Map<String, Object?>> bphs10_9(Ctx ctx) {
    final planets = _planets(ctx);
    final bens = clsBenefics(ctx);
    final mals =
        clsMalefics(ctx, nodes: pyTruthy(clsOpt('arishta_10_9_nodes')));
    if (bens.isEmpty || mals.isEmpty) {
      return [];
    }
    final bsigns = {for (final b in bens) getSign(planets[b]!)};
    const kt = [1, 4, 5, 7, 9, 10];
    final hemmed = [
      for (final m in mals)
        if (bsigns.contains(pyIntMod(getSign(planets[m]!) + 1, 12)) &&
            bsigns.contains(pyIntMod(getSign(planets[m]!) - 1, 12)))
          m,
    ];
    final anyKt = bens.any((b) => kt.contains(houseOf(b, ctx)));
    final mode = clsOpt('arishta_10_9_mode');
    final bool ok;
    if (mode == 'all_quantified') {
      ok = bens.every((b) => kt.contains(houseOf(b, ctx))) &&
          hemmed.length == mals.length;
    } else if (mode == 'pvr') {
      ok = anyKt && hemmed.length == mals.length;
    } else {
      ok = anyKt && hemmed.isNotEmpty;
    }
    return ok
        ? [
            for (final m in hemmed) {'malefic': m, 'house': houseOf(m, ctx)},
          ]
        : [];
  }

  List<String> moonBhangaBranches(Ctx ctx) {
    final pl = _planets(ctx);
    final br = <String>[];
    final moon = pl['Moon']!;
    final ms = getSign(moon);
    final bens = [
      for (final b in clsBenefics(ctx))
        if (b != 'Moon') b,
    ];
    final mals = clsMalefics(ctx);
    const grahas = ['Sun', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'];
    final full = moonFull(ctx);
    int rel(String p) => pyIntMod(getSign(pl[p]!) - ms, 12) + 1;
    bool asp(int sign, List<String> who) =>
        signAspectedBy(sign, pl, who).isNotEmpty;
    if (full && grahas.every((g) => pl.containsKey(g) && asp(ms, [g]))) {
      br.add('JB 16.2a / Saravali 11.3a');
    }
    if (ms == 1 &&
        paksha(ctx) == 'krishna' &&
        pl.containsKey('Venus') &&
        asp(ms, const ['Venus']) &&
        asp(ms, [
          for (final b in bens)
            if (b != 'Venus') b,
        ])) {
      br.add('JB 16.2c');
    }
    final in678 = [
      for (final b in bens)
        if (const [6, 7, 8].contains(rel(b))) b,
    ];
    if (in678.isNotEmpty &&
        !mals.any((m) => m != 'Moon' && const [6, 7, 8].contains(rel(m)))) {
      br.add('JB 16.3 / Saravali 11.7');
    }
    if (full && bens.any((b) => houseOf(b, ctx) == 12)) {
      br.add('JB 16.4a');
    }
    final l1 = ctx['asc_lord'] as String?;
    if (const ['Jupiter', 'Venus', 'Mercury'].contains(getSignLord(ms)) &&
        pl.containsKey(l1) &&
        l1 != 'Moon' &&
        asp(ms, [l1!]) &&
        !asp(ms, [
          for (final g in grahas)
            if (g != l1 && pl.containsKey(g)) g,
        ])) {
      br.add('JB 16.4b');
    }
    final sl = getSignLord(ms);
    if (const ['Sun', 'Mars', 'Saturn'].contains(sl) &&
        pl.containsKey(sl) &&
        (asp(ms, [sl!]) || getSign(pl[sl]!) == ms)) {
      br.add('JB 16.6 / Saravali 11.11a');
    }
    if (sl != 'Moon' &&
        pl.containsKey(sl) &&
        isStrong(sl, ctx) &&
        asp(getSign(pl[sl]!), [
          for (final b in bens)
            if (b != sl) b,
        ])) {
      br.add('JB 16.7a / 16.10 / Saravali 11.11b');
    }
    if (pl.containsKey(sl) &&
        houseOf(sl, ctx) == 1 &&
        grahas
            .where((g) => g != sl)
            .every((g) => pl.containsKey(g) && asp(_ascSign(ctx), [g]))) {
      br.add('JB 16.7b / Saravali 11.13a');
    }
    final malO = [
      for (final m in mals)
        if (m != 'Moon') m,
    ];
    if (full &&
        (ms == 1 || ms == 3) &&
        asp(ms, bens) &&
        !asp(ms, malO) &&
        !malO.any((m) => getSign(pl[m]!) == ms)) {
      br.add('JB 16.8 / Saravali 11.13b');
    }
    if (const ['Jupiter', 'Mercury', 'Venus'].every(pl.containsKey) &&
        rel('Jupiter') == 10 &&
        rel('Mercury') == 12 &&
        rel('Venus') == 12 &&
        mals.any((m) => m != 'Moon' && rel(m) == 11)) {
      br.add('JB 16.9a / Saravali 11.15');
    }
    if (pl.containsKey(l1) && l1 != 'Moon' && asp(ms, bens)) {
      final h = pyIntMod(ms - getSign(pl[l1]!), 12) + 1;
      if (const [3, 4, 2, 12, 11].contains(h)) {
        br.add('JB 16.9b');
      }
      if (const [6, 3, 10, 11, 4].contains(h)) {
        br.add('Saravali 11.16');
      }
    }
    if (paksha(ctx) == 'shukla' &&
        const ['Jupiter', 'Venus', 'Mercury']
            .contains(getSignLord(divisional(moon, 12).$1))) {
      br.add('Saravali 11.9a');
    }
    if (full &&
        pl.containsKey('Sun') &&
        !const [7, 8, 9, 10, 11, 12].contains(houseOf('Sun', ctx)) &&
        const [0, 4].contains(getSign(pl['Sun']!)) &&
        asp(getSign(pl['Sun']!), bens)) {
      br.add('JB 16.11');
    }
    final nak = pyIntMod(pyInt(pyFloorDiv(moon, 40 / 3)), 27);
    final inNak = const [0, 2, 7].contains(nak);
    final varg = divisional(moon, 9).$1 == ms;
    final tp = isTripushkara(ctx);
    if (clsOpt('jb_16_12_mode') == 'disjunctive') {
      if (inNak) {
        br.add('JB 16.12 (nakshatra)');
      }
      if (varg) {
        br.add('JB 16.12 (vargottama)');
      }
      if (full) {
        br.add('JB 16.12 (full)');
      }
    } else if (inNak && varg && full) {
      br.add('JB 16.12');
    }
    if (tp ?? false) {
      br.add('JB 16.12 (Tripushkara)');
    }
    final pada = pyInt(pyFloorDiv(pyMod(moon, 40 / 3), 10 / 3)) + 1;
    if (((nak == 7 && (pada == 2 || pada == 3)) || (nak == 3 && pada == 2)) &&
        asp(ms, bens)) {
      br.add('JB 16.13');
    }
    if ((ms == 0 || ms == 3) &&
        _kendraH(houseOf('Moon', ctx)) &&
        asp(ms, bens)) {
      br.add('JB 16.14');
    }
    final bodies = [
      for (final b in [...grahas, 'Moon', 'Rahu', 'Ketu'])
        if (pl.containsKey(b)) b,
    ];
    final cnt = {
      for (final k in const [1, 4, 7, 10])
        k: bodies.where((b) => houseOf(b, ctx) == k).length,
    };
    if (houseOf('Moon', ctx) == 7 &&
        cnt.values.every((v) => v >= 2) &&
        bens.any((b) => houseOf(b, ctx) == 1)) {
      br.add('JB 16.15');
    }
    if (const ['Jupiter', 'Venus'].every(pl.containsKey) &&
        _kendraH(houseOf('Jupiter', ctx)) &&
        _kendraH(houseOf('Venus', ctx))) {
      br.add('Saravali 12.13');
    }
    return br;
  }

  Object checkJaiminiDaridra(Ctx ctx) {
    final planets = _planets(ctx);
    final arv = (ctx['arudhas'] ?? const <String, double>{}) as Map;
    final al = arv['AL'] as num?;
    final alSign = al != null ? getSign(al.toDouble()) : getArudhaLagna(ctx);
    final hits = <String>[];
    if (clsOpt('jaimini_daridra_mode') == 'bphs_29_32') {
      final a7v = ctx['arudhas'];
      final a7 = (pyTruthy(a7v) ? (a7v! as Map)['A7'] : null) as num?;
      if (a7 == null) {
        return false;
      }
      final h = pyIntMod(getSign(a7.toDouble()) - alSign, 12) + 1;
      return const [6, 8, 12].contains(h)
          ? {'is_formed': true, 'source': 'BPHS 29.32', 'a7_from_al': h}
          : false;
    }
    final s12 = pyIntMod(alSign + 11, 12);
    for (final p in const ['Sun', 'Venus', 'Rahu', 'Mercury']) {
      if (planets.containsKey(p) && getSign(planets[p]!) == s12) {
        hits.add('${p}_12th_from_AL');
      }
    }
    final kv = ctx['karakas'];
    final ak = (pyTruthy(kv) ? (kv! as Map)['Atmakaraka'] : null) as String?;
    final d9 = _d9(ctx);
    if (ak != null && ak.isNotEmpty && d9.containsKey(ak)) {
      final kk = getSign(d9[ak]!);
      for (final off in const [0, 3, 6, 9]) {
        final lord = getSignLord(pyIntMod(kk + off, 12));
        if (planets.containsKey(lord)) {
          if (getPlanetDignity(lord!, planets[lord]!) == 'Debilitated' ||
              const [6, 8, 12].contains(houseOf(lord, ctx))) {
            hits.add('kendra_lord_${lord}_from_KK');
          }
        }
      }
    }
    return hits.isNotEmpty ? {'is_formed': true, 'conditions': hits} : false;
  }
}
