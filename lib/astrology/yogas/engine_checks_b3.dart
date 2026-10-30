// Checks ported from astrology/yogas/engine.py: Sreemanta through Subharya,
// the Tajika pair checks, the bhava-yoga family, the Garga Hora checks and
// the Lomasa varga yogas through Gauri.
part of 'engine.dart';

extension ChecksB3 on YogaVerifier {
  Object checkSreemanta(Ctx ctx) {
    final opts = bdOpts(ctx);
    final al = getArudhaLagna(ctx);
    if (_get(opts, 'sreemanta_rule') == 'db_2nd') {
      final t = pyIntMod(al + 1, 12);
      final ok =
          const ['Moon', 'Jupiter', 'Venus'].any((p) => bdSign(p, ctx) == t);
      return ok ? {'is_formed': true, 'source': 'DB rule (unverified)'} : false;
    }
    final t = pyIntMod(al + 10, 12);
    final infl = <List<String>>[];
    for (final p in _planets(ctx).keys) {
      final s = bdSign(p, ctx);
      if (s == t) {
        infl.add([p, 'occupies']);
      } else if (_get(opts, 'sreemanta_aspect') == 'graha') {
        if (bdAspectsSign(p, t, ctx)) {
          infl.add([p, 'aspects']);
        }
      } else if (hasp.getRashiAspects(s!).contains(t)) {
        infl.add([p, 'aspects']);
      }
    }
    if (infl.isEmpty) {
      return false;
    }
    final t12 = pyIntMod(al + 11, 12);
    final mal12 = [
      for (final p in naturalMalefics)
        if (bdSign(p, ctx) == t12) p,
    ];
    final bens = bdBenefics(ctx);
    return {
      'is_formed': true,
      'arudha_lagna_sign': al,
      'influences_11th_from_AL': infl,
      'fair_means': infl.any((x) => bens.contains(x[0])),
      'questionable_means': infl.any((x) => naturalMalefics.contains(x[0])),
      'malefics_in_12th_from_AL': mal12,
      'source': 'BPHS Bhava Padas 8-15; Jaimini 1.3.2-5',
    };
  }

  Object checkLakshmiNarayana(Ctx ctx) {
    if (!bdConj('Mercury', 'Venus', ctx)) {
      return false;
    }
    return const [1, 4, 7, 10, 5, 9].contains(bdHouse('Mercury', ctx));
  }

  Object checkKarmadhipati(Ctx ctx) =>
      const [1, 4, 7, 10].contains(hn(ctx, getHouseLord(10, _ascSign(ctx))));

  Object checkBhagyaYoga(Ctx ctx) {
    final r = _get(bdOpts(ctx), 'bhagya_rule');
    if (r == 'db_l9_kendra') {
      return kendraHouses
          .contains(bdHouse(getHouseLord(9, _ascSign(ctx)), ctx));
    }
    if (r == 'raman_241') {
      final t = bdHsign(9, ctx);
      return bdBenefics(ctx).any(
        (p) =>
            const [1, 3, 5].contains(bdHouse(p, ctx)) &&
            bdStrong(p, ctx) &&
            bdAspectsSign(p, t, ctx),
      );
    }
    return checkBhavaYogaGeneric(9, ctx);
  }

  Object checkVidyaYoga(Ctx ctx) {
    final asc = _ascSign(ctx);
    final l2 = getHouseLord(2, asc);
    final l5 = getHouseLord(5, asc);
    if (l2 == l5) {
      return pyTruthy(_get(bdOpts(ctx), 'vidya_same_lord_counts')) &&
          _planets(ctx).containsKey(l2);
    }
    return bdConj(l2, l5, ctx);
  }

  Object checkIndraYoga(Ctx ctx) {
    final a = _ascSign(ctx);
    final l5 = getHouseLord(5, a);
    final l11 = getHouseLord(11, a);
    if (l5 == l11) {
      return false;
    }
    return hn(ctx, l5) == 11 && hn(ctx, l11) == 5 && hn(ctx, 'Moon') == 5;
  }

  Object checkShakraYoga(Ctx ctx) {
    if (ctx['asc_sign'] != 2) {
      return false;
    }
    const places = {'Sun': 0, 'Jupiter': 3, 'Venus': 11, 'Mercury': 11};
    const houses = {'Sun': 11, 'Jupiter': 2, 'Venus': 10, 'Mercury': 10};
    final pl = _planets(ctx);
    for (final MapEntry(key: planet, value: sign) in places.entries) {
      if (!pl.containsKey(planet) || getSign(pl[planet]!) != sign) {
        return false;
      }
      if (hn(ctx, planet) != houses[planet]) {
        return false;
      }
    }
    return {
      'is_formed': true,
      'ascendant': 'Gemini',
      'source': 'Bhrigu Yogavali Part 1 verse 186',
    };
  }

  Object checkVishwaYoga(Ctx ctx) =>
      hn(ctx, 'Jupiter') == 10 && hn(ctx, 'Venus') == 10;

  Object checkKalaYoga(Ctx ctx) =>
      hn(ctx, 'Jupiter') == 10 && hn(ctx, 'Saturn') == 10;

  Object checkSubhapada(Ctx ctx) {
    final a = _ascSign(ctx);
    final pl = _planets(ctx);
    final ps = [
      for (final h in const [1, 4, 9]) getHouseLord(h, a)
    ];
    if (ps.any((p) => !pl.containsKey(p))) {
      return false;
    }
    return ps.every(
      (p) => const ['Exalted', 'Own', 'Moolatrikona']
          .contains(getPlanetDignity(p!, pl[p]!)),
    );
  }

  Object checkNarayanaAngular(Ctx ctx) => const ['Mercury', 'Jupiter', 'Venus']
      .every((p) => const [1, 4, 7, 10].contains(hn(ctx, p)));

  Object checkShivaYogaRaj(Ctx ctx) {
    final a = _ascSign(ctx);
    return hn(ctx, getHouseLord(5, a)) == 9 &&
        hn(ctx, getHouseLord(9, a)) == 10 &&
        hn(ctx, getHouseLord(10, a)) == 5;
  }

  Object checkBrahmaSpecific(Ctx ctx) {
    final a = _ascSign(ctx);
    final pl = _planets(ctx);
    String limb(String planet, String? lord) {
      if (lord == null ||
          lord.isEmpty ||
          !pl.containsKey(lord) ||
          !pl.containsKey(planet)) {
        return 'missing';
      }
      if (planet == lord) {
        return 'self';
      }
      if (const [1, 4, 7, 10].contains(hn(ctx, planet, getSign(pl[lord]!)))) {
        return 'held';
      }
      return 'absent';
    }

    final mercuryParts = [
      limb('Mercury', getHouseLord(1, a)),
      limb('Mercury', getHouseLord(10, a)),
    ];
    final String mercury;
    if (mercuryParts.contains('held')) {
      mercury = 'held';
    } else if (mercuryParts.every((x) => x == 'self')) {
      mercury = 'self';
    } else if (mercuryParts.every((x) => x == 'missing')) {
      mercury = 'missing';
    } else {
      mercury = 'absent';
    }
    final limbs = {
      'Jupiter': limb('Jupiter', getHouseLord(9, a)),
      'Venus': limb('Venus', getHouseLord(11, a)),
      'Mercury': mercury,
    };
    if (limbs.values.every((x) => x == 'held')) {
      return {
        'is_formed': true,
        'formation': 'full',
        'limbs': limbs,
        'source': 'Raman 300 #63',
      };
    }
    final partial = pyTruthy(_get(bdOpts(ctx), 'brahma_report_partial')) &&
        limbs.values.any((x) => x == 'held') &&
        limbs.values.any((x) => x == 'self') &&
        limbs.values.every((x) => x == 'held' || x == 'self');
    if (partial) {
      return {
        'is_formed': false,
        'formation': 'partial',
        'provisional': true,
        'status': 'Partial',
        'limbs': limbs,
        'source': 'Raman 300 #63',
      };
    }
    return false;
  }

  Object checkHaraBphs(Ctx ctx) {
    final p = _planets(ctx);
    final l7 = getHouseLord(7, _ascSign(ctx));
    if (p[l7] == null) {
      return false;
    }
    final ref = getSign(p[l7]!);
    final bens = bf(ctx, naturalBenefics);
    final got = {
      for (final MapEntry(key: q, value: lon) in p.entries)
        if (bens.contains(q)) relHouse(ref, getSign(lon)),
    };
    return got.containsAll(const {4, 8, 9});
  }

  Object checkKashyapaDhana(Ctx ctx) {
    final pl = _planets(ctx);
    final saturn = pl['Saturn'];
    final venus = pl['Venus'];
    if (saturn == null || venus == null) {
      return false;
    }
    if (isConjunct('Saturn', 'Venus', pl)) {
      return true;
    }
    return (getSign(saturn) - getSign(venus)).abs() == 6;
  }

  Object checkSivaraja(Ctx ctx) {
    final pl = _planets(ctx);
    final jup = pl['Jupiter'];
    final sun = pl['Sun'];
    if (jup == null || sun == null) {
      return false;
    }
    final j = getSign(jup);
    final s = getSign(sun);
    return j == s || pyIntMod(j, 4) == pyIntMod(s, 4);
  }

  Object checkParamaRaja(Ctx ctx) => checkJaiminiRajayoga(ctx);

  Object checkViparitaNamed(
    int lHouse,
    Ctx ctx, {
    bool requireMaleficOnBhava = false,
    String school = 'phaladeepika',
  }) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final lord = getHouseLord(lHouse, asc);
    if (lord == null || lord.isEmpty || !pl.containsKey(lord)) {
      return false;
    }
    if (school == 'uttara_kalamrita') {
      return checkViparitaUk(ctx, lHouse);
    }
    if (!const [6, 8, 12]
        .contains(getHouseNumFromLagna(getSign(pl[lord]!), asc))) {
      return false;
    }
    if (!requireMaleficOnBhava) {
      return true;
    }
    final target = pyIntMod(asc + lHouse - 1, 12);
    for (final m in const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu']) {
      if (!pl.containsKey(m)) {
        continue;
      }
      final s = getSign(pl[m]!);
      if (s == target ||
          hasp
              .getGrahaDrishtiHouses(m)
              .contains(pyIntMod(target - s, 12) + 1)) {
        return true;
      }
    }
    return false;
  }

  bool checkViparitaUk(Ctx ctx, [int? onlyHouse]) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final l = {
      for (final h in const [6, 8, 12]) h: getHouseLord(h, asc)
    };
    final dl = {
      for (final p in l.values)
        if (pl.containsKey(p)) p!,
    };
    bool rel(String a, String b) {
      if (isConjunct(a, b, pl) || hasMutualAspect(a, b, pl)) {
        return true;
      }
      final sa = getSign(pl[a]!);
      final sb = getSign(pl[b]!);
      return signLords[sa] == b && signLords[sb] == a;
    }

    const allowed = {
      6: [8, 12],
      8: [6, 12],
      12: [6, 8],
    };
    for (final h in onlyHouse != null && onlyHouse != 0
        ? [onlyHouse]
        : const [6, 8, 12]) {
      final p = pyMapGet(l, h);
      if (!pl.containsKey(p)) {
        continue;
      }
      if (!pyMapGet(allowed, h)
          .contains(getHouseNumFromLagna(getSign(pl[p]!), asc))) {
        continue;
      }
      final partners = [
        for (final q in dl)
          if (q != p && rel(p!, q)) q,
      ];
      if (partners.isEmpty) {
        continue;
      }
      final group = {p!, ...partners};
      final others = [
        for (final o in pl.keys)
          if (!dl.contains(o)) o,
      ];
      if (group.any((g) => others.any((o) => rel(g, o)))) {
        continue;
      }
      return true;
    }
    return false;
  }

  Object checkVasumatiYoga(Ctx ctx) {
    final p = _planets(ctx);
    final need = opt(ctx, 'vasumati_min_benefics', 3)! as num;
    final refs = [_ascSign(ctx)];
    if (p['Moon'] != null) {
      refs.add(getSign(p['Moon']!));
    }
    for (final ref in refs) {
      final n = bf(ctx, const ['Mercury', 'Jupiter', 'Venus'])
          .where(
            (b) =>
                p[b] != null &&
                const [3, 6, 10, 11].contains(relHouse(ref, getSign(p[b]!))),
          )
          .length;
      if (n >= need) {
        return true;
      }
    }
    return false;
  }

  Object checkDevalokaYoga(Ctx ctx) =>
      checkLomasaVargaYoga(ctx, 7, 'Devaloka', '7 good vargas (Dasavarga).');

  Object checkGopuraYoga(Ctx ctx) =>
      checkLomasaVargaYoga(ctx, 4, 'Gopura', '4 good vargas (Dasavarga).');

  Object checkSimhasanaYoga(Ctx ctx) =>
      checkLomasaVargaYoga(ctx, 5, 'Simhasana', '5 good vargas (Dasavarga).');

  Object checkRashmiYoga(Ctx ctx) {
    final pl = _planets(ctx);
    final sun = pl['Sun'];
    final moon = pl['Moon'];
    if (sun == null || moon == null) {
      return false;
    }
    final ss = getSign(sun);
    final ms = getSign(moon);
    for (final n in const ['Rahu', 'Ketu']) {
      final x = pl[n];
      if (x != null) {
        final s = getSign(x);
        if (s == ss || s == ms) {
          return false;
        }
      }
    }
    return ss == ms || pyIntMod(ss, 4) == pyIntMod(ms, 4);
  }

  Object checkParamparagatVivah(Ctx ctx) {
    final pl = _planets(ctx);
    final moon = pl['Moon'];
    final jupiter = pl['Jupiter'];
    if (moon == null || jupiter == null) {
      return false;
    }
    if (getHouseNumFromLagna(getSign(moon), _ascSign(ctx)) != 7) {
      return false;
    }
    return const [4, 6, 8]
        .contains(pyIntMod(getSign(moon) - getSign(jupiter), 12));
  }

  Object checkSatkalatraYoga(Ctx ctx) {
    final pl = _planets(ctx);
    final l7 = getHouseLord(7, _ascSign(ctx));
    final targets = <String>[];
    if (l7 != null && l7.isNotEmpty) {
      targets.add(l7);
    }
    if (!targets.contains('Venus')) {
      targets.add('Venus');
    }
    for (final t in targets) {
      if (!pl.containsKey(t)) {
        continue;
      }
      for (final b in const ['Mercury', 'Jupiter']) {
        if (!pl.containsKey(b) || t == b) {
          continue;
        }
        if (isConjunct(t, b, pl) || hasMutualAspect(t, b, pl)) {
          return true;
        }
        final d = pyIntMod(getSign(pl[t]!) - getSign(pl[b]!), 12);
        if (b == 'Mercury' && d == 6) {
          return true;
        }
        if (b == 'Jupiter' && const [4, 6, 8].contains(d)) {
          return true;
        }
      }
    }
    return false;
  }

  Object checkSubharyaYoga(Ctx ctx) {
    final planets = _planets(ctx);
    final asc = _ascSign(ctx);
    final l1 = pyMapGet(ctx, 'asc_lord') as String?;
    if (l1 == null) {
      throw PyKeyError(null);
    }
    final l1Dig = getDignity(l1, pyMapGet(planets, l1), ctx);
    final l1Strong =
        const ['Exalted', 'Own', 'Moolatrikona', 'Friend'].contains(l1Dig);
    final bens = bf(ctx, naturalBenefics);
    final benefics = [
      for (final p in getPlanetInHouse(2, asc, planets))
        if (bens.contains(p)) p,
    ];
    final l2 = getHouseLord(2, asc)!;
    final l2Dig = getDignity(l2, pyMapGet(planets, l2), ctx);
    final l2Strong = const ['Exalted', 'Own', 'Friend'].contains(l2Dig);
    if (l1Strong && (benefics.isNotEmpty || l2Strong)) {
      return {
        'lagna_lord_strength': l1Dig,
        'second_house_benefics': benefics,
        'second_lord_strength': l2Dig,
        'is_formed': true,
        'note': 'Auspicious combination of self-strength and domestic support.',
      };
    }
    return false;
  }

  /// Tajika configurations of Hayanaratna ch. 3 for the natal significators:
  /// lagna lord with 10th lord, and lagna lord with Moon for the
  /// configurations that do not need the Moon as third planet. Returns the
  /// analysis of the first formed pair.
  Object tajikaCanonical(Ctx ctx, String key) {
    final ch = tj.TajikaChart(
      _planets(ctx),
      ascLon: ctx['asc_lon'] as num?,
      states: pyTruthy(ctx['planetary_states'])
          ? ctx['planetary_states']! as Map<String, Object?>
          : const <String, Object?>{},
    );
    final l = pyMapGet(ctx, 'asc_lord')! as String;
    final k = getHouseLord(10, _ascSign(ctx))!;
    final pairs = <(String, String)>[if (l != k) (l, k)];
    if (!const ['kamboola', 'gairi_kamboola', 'khallasara'].contains(key) &&
        l != 'Moon') {
      pairs.add((l, 'Moon'));
    }
    for (final (a, b) in pairs) {
      final res = tj.analyze(ch, a, b);
      if (key == 'ikkavala' || key == 'induvara') {
        final r = res['ikkavala_induvara']! as Map<String, Object?>;
        return pyTruthy(r[key])
            ? {...r, 'is_formed': true, 'configuration': key}
            : false;
      }
      final r = pyMapGet(res, key) as Map<String, Object?>?;
      if (key == 'kuttha' || key == 'duruhpha') {
        final hit = <String, Object?>{
          for (final MapEntry(key: p, value: v) in r!.entries)
            if (pyTruthy((v! as Map<String, Object?>)['formed'])) p: v,
        };
        if (hit.isNotEmpty) {
          return {
            'pair': [a, b],
            'is_formed': true,
            'planets': hit,
            'unverified': res['unverified_global'],
          };
        }
        continue;
      }
      if (r != null &&
          r.isNotEmpty &&
          (pyTruthy(r['formed']) || key == 'itthasala' || key == 'isarapha')) {
        return {
          ...r,
          'pair': [a, b],
          'is_formed': true,
          'unverified_global': res['unverified_global'],
        };
      }
    }
    return false;
  }

  /// Runs [conditionFunc] on the lagna lord / 10th lord and lagna lord /
  /// Moon pairs and returns the first truthy result.
  Object checkTajikaPairCondition(
    Ctx ctx,
    Object? Function(String?, String?, Map<String, double>) conditionFunc,
  ) {
    final ascLord = pyMapGet(ctx, 'asc_lord') as String?;
    final tenLord = getHouseLord(10, _ascSign(ctx));
    final pairs = <(String?, String?)>[];
    if (ascLord != tenLord) {
      pairs.add((ascLord, tenLord));
    }
    if (ascLord != 'Moon') {
      pairs.add((ascLord, 'Moon'));
    }
    final planets = _planets(ctx);
    for (final (p1, p2) in pairs) {
      final res = conditionFunc(p1, p2, planets);
      if (pyTruthy(res)) {
        return res!;
      }
    }
    return false;
  }

  Object checkKamboola(Ctx ctx) {
    final p1 = pyMapGet(ctx, 'asc_lord')! as String;
    final p2 = getHouseLord(10, _ascSign(ctx))!;
    final planets = _planets(ctx);
    final (baseIth, _) = checkIthasala(p1, p2, planets);
    if (!baseIth) {
      return false;
    }
    if (p1 == 'Moon' || p2 == 'Moon') {
      return {
        'is_formed': true,
        'note': 'Moon is a direct significator, increasing certainty.',
      };
    }
    final (m1, _) = checkIthasala('Moon', p1, planets);
    final (m2, _) = checkIthasala('Moon', p2, planets);
    if (m1 || m2) {
      return {
        'is_formed': true,
        'note': 'Moon supports the connection, confirming the result.',
      };
    }
    return false;
  }

  Object checkGairiKamboola(Ctx ctx) {
    if (!pyTruthy(checkKamboola(ctx))) {
      return false;
    }
    final pl = _planets(ctx);
    getDignity('Moon', pl['Moon']!, ctx);
    final moonLon = pyMapGet(pl, 'Moon');
    final sunLon = pyMapGet(pl, 'Sun');
    checkTajikaOrb('Moon', moonLon, 'Sun', sunLon);
    var diff = (moonLon - sunLon).abs();
    if (diff > 180) {
      diff = 360 - diff;
    }
    return diff < 12;
  }

  Object checkDuphaliKuttha(Ctx ctx) {
    final p1 = pyMapGet(ctx, 'asc_lord')! as String;
    return const ['Exalted', 'Own']
        .contains(getDignity(p1, pyMapGet(_planets(ctx), p1), ctx));
  }

  Object checkBhavaYogaGeneric(int houseNum, Ctx ctx) {
    final opts = bdOpts(ctx);
    final asc = _ascSign(ctx);
    final hs = bdHsign(houseNum, ctx);
    final occB = bdOcc(hs, ctx, bdBenefics(ctx));
    final aspB = [
      for (final p in bdBenefics(ctx))
        if (_planets(ctx).containsKey(p) &&
            bdSign(p, ctx) != hs &&
            bdAspectsSign(p, hs, ctx))
          p,
    ];
    if (occB.isEmpty && aspB.isEmpty) {
      return false;
    }
    final lord = getHouseLord(houseNum, asc);
    final lh = bdHouse(lord, ctx);
    if (lh == null) {
      return false;
    }
    final goodHouse = !const [6, 8, 12].contains(lh);
    final bright = !pyTruthy(isCombust(lord!, ctx));
    final dignified =
        const ['Exalted', 'Moolatrikona', 'Own'].contains(bdDig(lord, ctx));
    final bool ok;
    if (pyTruthy(_get(opts, 'pd_bhava_conjunctive', true))) {
      ok = goodHouse && bright && dignified;
    } else {
      ok = goodHouse || (bright && dignified);
    }
    if (!ok) {
      return false;
    }
    return {
      'is_formed': true,
      'house': houseNum,
      'house_lord': lord,
      'lord_house': lh,
      'lord_dignity': bdDig(lord, ctx),
      'lord_combust': !bright,
      'benefics_in_house': occB,
      'benefics_aspecting': aspB,
      'source': 'Phaladeepika 6.44',
    };
  }

  Object checkDhenu(Ctx ctx) => checkBhavaYogaGeneric(2, ctx);
  Object checkSaurya(Ctx ctx) => checkBhavaYogaGeneric(3, ctx);
  Object checkJaladhi(Ctx ctx) => checkBhavaYogaGeneric(4, ctx);
  Object checkAstra(Ctx ctx) => checkBhavaYogaGeneric(6, ctx);
  Object checkKama(Ctx ctx) => checkBhavaYogaGeneric(7, ctx);
  Object checkAsura(Ctx ctx) => checkBhavaYogaGeneric(8, ctx);
  Object checkKhyati(Ctx ctx) => checkBhavaYogaGeneric(10, ctx);

  Object checkSubhakartari(Ctx ctx) {
    final asc = _ascSign(ctx);
    final pl = _planets(ctx);
    final p2 = getPlanetInHouse(2, asc, pl);
    final p12 = getPlanetInHouse(12, asc, pl);
    final bens = bf(ctx, naturalBenefics);
    final b2 = [
      for (final p in p2)
        if (bens.contains(p)) p,
    ];
    final b12 = [
      for (final p in p12)
        if (bens.contains(p)) p,
    ];
    if (b2.isEmpty || b12.isEmpty) {
      return false;
    }
    if (pyTruthy(opt(ctx, 'subhakartari_pure', false))) {
      if (b2.length != p2.length || b12.length != p12.length) {
        return false;
      }
    }
    return {
      'house_2_planets': p2,
      'house_12_planets': p12,
      'is_formed': true,
      'note': 'Lagna hemmed by benefics ${b12.join(', ')} (12th) and '
          '${b2.join(', ')} (2nd).',
    };
  }

  Object checkParijataYoga(Ctx ctx) => checkParijataClassic(ctx);

  Object checkDharmaKarmadhipatiBhrigu(Ctx ctx) {
    final pl = _planets(ctx);
    final j = pl['Jupiter'];
    final s = pl['Saturn'];
    if (j == null || s == null) {
      return false;
    }
    final d = pyIntMod(getSign(s) - getSign(j), 12);
    final String link;
    if (d == 0) {
      link = 'Conjunction';
    } else if (d == 6) {
      link = 'Opposition';
    } else if (hasMutualAspect('Jupiter', 'Saturn', pl)) {
      link = 'Mutual Aspect';
    } else {
      return false;
    }
    return {
      'link': link,
      'is_formed': true,
      'note': 'Jupiter-Saturn link (BNN dharma-karma).',
    };
  }

  Object checkKantakaNadi(Ctx ctx) {
    final pl = _planets(ctx);
    final m = pl['Mars'];
    final k = pl['Ketu'];
    if (m == null || k == null || getSign(m) != getSign(k)) {
      return false;
    }
    return {
      'is_formed': true,
      'status': 'Arishta',
      'note': 'Mars-Ketu conjunction (Mullu = thorn).',
    };
  }

  Object checkSaraswatiNadi(Ctx ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final details = <String, Map<String, Object?>>{};
    for (final p in const ['Jupiter', 'Venus', 'Mercury']) {
      if (pl[p] == null) {
        return false;
      }
      final h = getHouseNumFromLagna(getSign(pl[p]!), asc);
      if (!const [1, 4, 7, 10, 5, 9, 2].contains(h)) {
        return false;
      }
      details[p] = {'house': h};
    }
    final dig = getPlanetDignity('Jupiter', pl['Jupiter']!);
    if (!const ['Exalted', 'Moolatrikona', 'Own', 'Friend', 'GreatFriend']
        .contains(dig)) {
      return false;
    }
    if (!ghIsStrong(ctx, 'Jupiter')) {
      return false;
    }
    details['Jupiter']!['dignity'] = dig;
    return {
      'planets': details,
      'is_formed': true,
      'strength_mode': _get(ctx, 'strength_mode', strengthMode),
      'note': 'Phaladeepika 6.26.',
    };
  }

  Object checkAshtaLakshmi(Ctx ctx) {
    if (bdHouse('Rahu', ctx) != 6) {
      return false;
    }
    if (!kendraHouses.contains(bdHouse('Jupiter', ctx))) {
      return false;
    }
    if (!bdStrong('Jupiter', ctx)) {
      return false;
    }
    return {
      'is_formed': true,
      'variant': 'rahu_6th_jupiter_strong_kendra',
      'source': 'Doctrines of Suka Nadi\u2014Retold, rule 121 note',
      'devalokamsa_branch': 'not_implemented',
    };
  }

  Object checkVenusNodeRaja(Ctx ctx) {
    if (houseOf('Venus', ctx) != 1) {
      return false;
    }
    for (final node in const ['Rahu', 'Ketu']) {
      final nh = houseOf(node, ctx);
      if (nh == 6 || nh == 8) {
        return {
          'is_formed': true,
          'node': node,
          'node_house': nh,
          'venus_house': 1,
          'variant': nh == 6 ? '6th' : '8th',
          'source': 'Doctrines of Suka Nadi\u2014Retold, ch. 4, rule 16',
        };
      }
    }
    return false;
  }

  Object checkGargaArishtaMarsJup(Ctx ctx) {
    final pl = _planets(ctx);
    final mars = pl['Mars'];
    final jup = pl['Jupiter'];
    if (mars == null || jup == null) {
      return false;
    }
    if (getSignLord(getSign(mars)) == 'Jupiter' &&
        getSignLord(getSign(jup)) == 'Mars') {
      return {
        'is_formed': true,
        'status': 'Arishta',
        'bhanga': ghArishtaBhanga(ctx),
        'note': 'GH 6: death at 12 (bhanga lists GH 20-25 cancellers met).',
      };
    }
    return false;
  }

  Object checkGargaArishtaRahuMoon(Ctx ctx) {
    final hr = ghHouse(ctx, 'Rahu');
    final hm = ghHouse(ctx, 'Moon');
    if (hr == null || hm == null) {
      return false;
    }
    final rules = <String>[];
    if (hr == 1 && (hm == 6 || hm == 9)) {
      rules.add('GH 8: death within 20 days');
    }
    if (hr == 4 && const [1, 4, 7, 10].contains(hm)) {
      rules.add('GH 9: death within 20 days');
    }
    if (hr == 7 && hm == 1) {
      rules.add('GH 10: death in 10th year');
    }
    if ((hr == 1 && hm == 7) || (hr == 8 && hm == 2)) {
      rules.add('GH 18: instant death');
    }
    if ((hr == 1 && hm == 6) || (hr == 6 && hm == 6)) {
      rules.add('GH 14: disease (rectum/digestion/limb)');
    }
    if (rules.isEmpty) {
      return false;
    }
    return {
      'is_formed': true,
      'status': 'Arishta',
      'rules': rules,
      'bhanga': ghArishtaBhanga(ctx),
      'mother_excepted': hr == 4 && const [1, 7, 10].contains(hm),
      'note': 'Rahu-Moon arishta per Garga Hora; bhanga lists GH 20-25 '
          'cancellers met.',
    };
  }

  Object checkGargaDhana4planets(Ctx ctx) {
    final pl = _planets(ctx);
    if (const ['Saturn', 'Mars', 'Moon', 'Sun'].any((p) => pl[p] == null)) {
      return false;
    }
    if (!(getSign(pl['Saturn']!) == 10 &&
        getSign(pl['Mars']!) == 9 &&
        getSign(pl['Moon']!) == 0 &&
        ghHouse(ctx, 'Sun') == 2)) {
      return false;
    }
    return {
      'is_formed': true,
      'note': 'GH 52: paternal or self-earned wealth.'
    };
  }

  Object checkGargaRajaJupVen12(Ctx ctx) {
    if (ghHouse(ctx, 'Jupiter') != 1 || ghHouse(ctx, 'Venus') != 12) {
      return false;
    }
    if (!ghBetween(ctx, 'Venus', 'Jupiter',
        const ['Sun', 'Moon', 'Mars', 'Mercury', 'Saturn'])) {
      return false;
    }
    return {'is_formed': true, 'note': 'GH 55 Rajayoga.'};
  }

  Object checkGargaRajaJup8Ven3(Ctx ctx) {
    if (ghHouse(ctx, 'Jupiter') != 8 || ghHouse(ctx, 'Venus') != 3) {
      return false;
    }
    if (!ghBetween(ctx, 'Venus', 'Jupiter',
        const ['Sun', 'Moon', 'Mars', 'Mercury', 'Saturn'])) {
      return false;
    }
    return {'is_formed': true, 'note': 'GH 56: becomes a king.'};
  }

  Object checkGargaRajaLibra(Ctx ctx) {
    if (_ascSign(ctx) != 6) {
      return false;
    }
    const need = {
      'Saturn': 6,
      'Jupiter': 1,
      'Moon': 2,
      'Mars': 9,
      'Venus': 4,
      'Mercury': 5,
      'Sun': 5,
    };
    final pl = _planets(ctx);
    for (final MapEntry(key: p, value: s) in need.entries) {
      if (pl[p] == null || getSign(pl[p]!) != s) {
        return false;
      }
    }
    return {
      'is_formed': true,
      'balarishta': 'GH 59: danger in 8th or 12th year',
      'note': 'GH 57-58 Rajayoga.',
    };
  }

  Object checkGargaRajaMoonMerGem9(Ctx ctx) {
    final pl = _planets(ctx);
    final moon = pl['Moon'];
    final mer = pl['Mercury'];
    if (moon == null || mer == null) {
      return false;
    }
    if (getSign(moon) != 2 || getSign(mer) != 2) {
      return false;
    }
    if (getHouseNumFromLagna(2, _ascSign(ctx)) != 9) {
      return false;
    }
    return {
      'is_formed': true,
      'note': 'Moon+Mercury in Gemini 9th. Intellectual fortune per Garga.',
    };
  }

  Object checkGargaRajaMoonSat2JupAri(Ctx ctx) {
    if (ghHouse(ctx, 'Moon') != 2 || ghHouse(ctx, 'Saturn') != 2) {
      return false;
    }
    final jup = _planets(ctx)['Jupiter'];
    if (jup == null || getSign(jup) != 0) {
      return false;
    }
    if (ghHouse(ctx, 'Rahu') != 10 || ghHouse(ctx, 'Venus') != 10) {
      return false;
    }
    return {'is_formed': true, 'note': 'GH 35 Rajayoga.'};
  }

  Object checkGargaRajaSat6Libra(Ctx ctx) {
    final sat = _planets(ctx)['Saturn'];
    if (sat == null || getSign(sat) != 6) {
      return false;
    }
    if (getHouseNumFromLagna(6, _ascSign(ctx)) != 6) {
      return false;
    }
    return {
      'is_formed': true,
      'note': 'Exalted Saturn destroying enemies per Garga.',
    };
  }

  Object checkGargaRajaSun9Leo(Ctx ctx) {
    if (!pyTruthy(opt(ctx, 'garga_sun9_leo_rajayoga', false))) {
      return false;
    }
    final sun = _planets(ctx)['Sun'];
    if (sun == null || getSign(sun) != 4) {
      return false;
    }
    if (getHouseNumFromLagna(4, _ascSign(ctx)) != 9) {
      return false;
    }
    return {
      'is_formed': true,
      'status': 'Conditional',
      'arishta': 'GH 27: co-born do not survive',
      'condition': 'royal result only if a co-born survives; it may attach '
          'to the co-born, not the native',
      'note': 'GH 27; see GH 54(a) (Sun in Leo in 10th) for rajayoga.',
    };
  }

  Object checkGargaRajaVenJupMoonPisces(Ctx ctx) {
    final pl = _planets(ctx);
    for (final p in const ['Venus', 'Jupiter', 'Moon']) {
      if (!pl.containsKey(p) || getSign(pl[p]!) != 11) {
        return false;
      }
    }
    return {
      'is_formed': true,
      'note': 'Triple benefic in Pisces. Exceptional fortune per Garga.',
    };
  }

  Object checkGargaShubhaJivaLagna(Ctx ctx) {
    if (ghHouse(ctx, 'Jupiter') != 1) {
      return false;
    }
    if (ghHouse(ctx, 'Mars') == 7 &&
        ghHouse(ctx, 'Venus') == 8 &&
        ghHouse(ctx, 'Sun') == 9) {
      return false;
    }
    return {'is_formed': true, 'note': 'GH 64-65 auspicious yoga.'};
  }

  Object checkChandratreya(Ctx ctx) {
    final pl = _planets(ctx);
    final moon = pl['Moon'];
    final mer = pl['Mercury'];
    final jup = pl['Jupiter'];
    if (moon == null || mer == null || jup == null) {
      return false;
    }
    final ms = getSign(moon);
    final dMer = pyIntMod(getSign(mer) - ms, 12);
    final dJup = pyIntMod(getSign(jup) - ms, 12);
    if (!const [0, 4, 8].contains(dMer) || !const [0, 4, 8].contains(dJup)) {
      return false;
    }
    return {
      'moon_sign': ms,
      'mercury_trine': dMer,
      'jupiter_trine': dJup,
      'is_formed': true,
      'note': 'Moon in trines to Mercury and Jupiter per Atri lineage.',
    };
  }

  Object checkPushkalaBharadvaja(Ctx ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final ll = pyMapGet(ctx, 'asc_lord') as String?;
    final moon = pl['Moon'];
    if (moon == null || pl[ll] == null) {
      return false;
    }
    final disp = signLords[getSign(moon)]!;
    if (pl[disp] == null) {
      return false;
    }
    final dSign = getSign(pl[disp]!);
    final dHouse = getHouseNumFromLagna(dSign, asc);
    final host = signLords[dSign]!;
    final adhimitra =
        host != disp && compoundRelation(disp, host, pl) == 'GreatFriend';
    final placeOk = const [1, 4, 7, 10].contains(dHouse) || adhimitra;
    final reading = _get(ctx, 'pushkala_reading', 'phaladeepika');
    if (reading == 'phaladeepika') {
      if (getSign(pl[ll]!) != dSign || !placeOk) {
        return false;
      }
      final pool = ctx['pushkala_aspector'] == 'benefic'
          ? moduleBenefics(ctx)
          : bphs27SthanaMin.keys.toList();
      final aspectors = [
        for (final b in pool)
          if (ghAspects(ctx, b, asc) && ghIsStrong(ctx, b)) b,
      ];
      if (aspectors.isEmpty) {
        return false;
      }
      return {
        'is_formed': true,
        'reading': 'Phaladeepika 6.19',
        'dispositor': disp,
        'aspectors': aspectors,
      };
    }
    if (reading == 'hora_sara') {
      final rel = getSignRelationshipForPlanet(disp, dSign);
      if (getSign(pl[ll]!) != dSign ||
          !const [1, 4, 7, 10].contains(dHouse) ||
          !(rel == 'friend' || rel == 'own') ||
          !ghAspects(ctx, disp, asc) ||
          !ghIsStrong(ctx, disp)) {
        return false;
      }
      return {
        'is_formed': true,
        'reading': 'Hora Sara 21.12',
        'dispositor': disp,
      };
    }
    if (getSign(pl[ll]!) != dSign || !placeOk || !ghAspects(ctx, disp, asc)) {
      return false;
    }
    final strongInLagna = [
      for (final p in bphs27SthanaMin.keys)
        if (pl[p] != null && getSign(pl[p]!) == asc && ghIsStrong(ctx, p)) p,
    ];
    if (strongInLagna.isEmpty && reading != 'raman_optional') {
      return false;
    }
    return {
      'is_formed': true,
      'reading': 'Raman 300 #26',
      'dispositor': disp,
      'strong_in_lagna': strongInLagna,
    };
  }

  Object checkBrihaspatiRaja(Ctx ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final sat = pl['Saturn'];
    final moon = pl['Moon'];
    if (sat == null || moon == null) {
      return false;
    }
    if (getHouseNumFromLagna(getSign(sat), asc) != 10 ||
        getHouseNumFromLagna(getSign(moon), asc) != 4) {
      return false;
    }
    final ms = getSign(moon);
    return {
      'saturn_house': 10,
      'moon_house': 4,
      'moon_sign_specific': ms == 3 || ms == 9,
      'is_formed': true,
      'note': 'Saturn 10th + Moon 4th. Makes a King per Brihaspati Hora.',
    };
  }

  Object checkGurumangala(Ctx ctx) {
    final pl = _planets(ctx);
    final jup = pl['Jupiter'];
    final mars = pl['Mars'];
    if (jup == null || mars == null) {
      return false;
    }
    final js = getSign(jup);
    final ms = getSign(mars);
    final String link;
    if (js == ms) {
      link = 'Conjunction';
    } else if (pyIntMod(js - ms, 12) == 6) {
      link = 'Seventh';
    } else {
      return false;
    }
    return {
      'link': link,
      'is_formed': true,
      'note': 'Jupiter and Mars in one sign or opposite.',
      'source': 'P. V. R. Narasimha Rao, section 11.6',
    };
  }

  Map<String, Object?>? checkKashyapaPair(
    String planet1Name,
    String planet2Name,
    Map<String, double> planets,
  ) {
    final p1 = planets[planet1Name];
    final p2 = planets[planet2Name];
    if (p1 == null || p2 == null || getSign(p1) != getSign(p2)) {
      return null;
    }
    return {
      'planet1': planet1Name,
      'planet2': planet2Name,
      'sign': getSign(p1),
      'is_formed': true,
    };
  }

  Object checkKashyapaDharmaKarma(Ctx ctx) {
    final r = checkKashyapaPair('Saturn', 'Jupiter', _planets(ctx));
    if (r == null) {
      return false;
    }
    r['note'] = 'Saturn and Jupiter in one sign. Duty joined to work.';
    r['source'] = 'R. G. Rao, Core of Nadi Astrology';
    return r;
  }

  Object checkJivatma(Ctx ctx) {
    final r = checkKashyapaPair('Sun', 'Jupiter', _planets(ctx));
    if (r == null) {
      return false;
    }
    r['note'] =
        'Sun-Jupiter pair. Fame, respect, national-level service per Kashyapa.';
    return r;
  }

  Object checkKarmaKlesha(Ctx ctx) {
    final r = checkKashyapaPair('Saturn', 'Rahu', _planets(ctx));
    if (r == null) {
      return false;
    }
    r['note'] = 'Saturn-Rahu pair. Unnecessary strain and hardships per '
        'Kashyapa.';
    r['status'] = 'Arishta';
    return r;
  }

  Object checkKashyapaPitraDosha(Ctx ctx) {
    final r = checkKashyapaPair('Sun', 'Rahu', _planets(ctx));
    if (r == null) {
      return false;
    }
    r['note'] = 'Sun-Rahu pair. Problems to father/elder son per Kashyapa.';
    r['status'] = 'Dosha';
    return r;
  }

  Object checkPitraMatra(Ctx ctx) {
    final r = checkKashyapaPair('Sun', 'Moon', _planets(ctx));
    if (r == null) {
      return false;
    }
    r['note'] = 'Sun-Moon pair. Father travels, support from eminent persons '
        'per Kashyapa.';
    return r;
  }

  int countBeneficialVargas(String planet, Ctx ctx) {
    final opts = bdOpts(ctx);
    if (vargaYogaDestroyer(planet, ctx) != null) {
      return 0;
    }
    const keys = <String?>[
      null, 'D2', 'D3', 'D7', 'D9', 'D10', 'D12', 'D16', 'D30', 'D60', //
    ];
    var goodSigns = <int>{};
    if (pyTruthy(_get(opts, 'varga_arudha_kendra_lords', true))) {
      final al = getArudhaLagna(ctx);
      final kl = {
        for (final h in kendraHouses) getSignLord(pyIntMod(al + h - 1, 12)),
      };
      goodSigns = {
        for (var s = 0; s < 12; s++)
          if (kl.contains(getSignLord(s))) s,
      };
    }
    final d1 = bdSign(planet, ctx);
    var count = 0;
    for (final k in keys) {
      final dig = bdDig(planet, ctx, k);
      if (dig == null) {
        continue;
      }
      final s = bdSign(planet, ctx, k);
      var good = const ['Exalted', 'Moolatrikona', 'Own'].contains(dig) ||
          goodSigns.contains(s);
      if (!good &&
          pyTruthy(_get(opts, 'varga_count_vargottama')) &&
          k != null &&
          s == d1) {
        good = true;
      }
      count += good ? 1 : 0;
    }
    return count;
  }

  String? vargaYogaDestroyer(String planet, Ctx ctx) {
    final opts = bdOpts(ctx);
    final st = _states(ctx)[planet] ?? const <String, Object?>{};
    if (combustState(planet, ctx)) {
      return 'combust';
    }
    if (pyTruthy(st['is_defeated'])) {
      return 'defeated_in_war';
    }
    if (bdDig(planet, ctx) == 'Debilitated') {
      return 'debilitated';
    }
    final sv = _get(opts, 'shadbala_virupas');
    final cv = ctx['shadbala'];
    final sb = (pyTruthy(sv)
        ? sv
        : pyTruthy(cv)
            ? cv
            : const <String, Object?>{})! as Map;
    if (pyTruthy(st['is_weak']) ||
        (sb.containsKey(planet) &&
            minimumShadbalaRequirements.containsKey(planet) &&
            pyFloatOf(sb[planet]) < minimumShadbalaRequirements[planet]!)) {
      return 'weak';
    }
    final av =
        _get(opts, 'varga_shayanadi_avasthas', const ['Sayana'])! as List;
    if (av.contains(st['avastha'])) {
      return 'shayanadi';
    }
    return null;
  }

  Object checkLomasaVargaYoga(
    Ctx ctx,
    int requiredCount,
    String yogaName,
    String note,
  ) {
    final opts = bdOpts(ctx);
    final found = <Map<String, Object?>>[];
    for (final p in const [
      'Sun', 'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn', //
    ]) {
      if (!_planets(ctx).containsKey(p)) {
        continue;
      }
      final c = countBeneficialVargas(p, ctx);
      if (pyTruthy(_get(opts, 'varga_at_least'))
          ? c >= requiredCount
          : c == requiredCount) {
        found.add({'planet': p, 'beneficial_vargas': c});
      }
    }
    if (found.isEmpty) {
      return false;
    }
    return {
      'qualifying_planets': found,
      'required_vargas': requiredCount,
      'is_formed': true,
      'note': note,
      'source': 'BPHS 6.42-53 (Dasavarga)',
    };
  }

  Object checkBrahmaloka(Ctx ctx) => checkLomasaVargaYoga(ctx, 8, 'Brahmaloka',
      'Realm of the Creator. 8+ beneficial vargas per Lomasa Shodashavarga.');

  Object checkParavataLomasa(Ctx ctx) => checkLomasaVargaYoga(
      ctx,
      6,
      'Paravata',
      'High Flight. 6+ beneficial vargas per Lomasa Shodashavarga.');

  Object checkParijataLomasa(Ctx ctx) => checkLomasaVargaYoga(
      ctx,
      2,
      'Parijata',
      'First level of Varga hierarchy. 2+ beneficial vargas per Lomasa.');

  Object checkShakravahana(Ctx ctx) => checkLomasaVargaYoga(
      ctx,
      9,
      'Shakravahana',
      'Chariot of Indra. 9+ beneficial vargas per Lomasa Shodashavarga.');

  Object checkShridhama(Ctx ctx) => checkLomasaVargaYoga(ctx, 10, 'Shridhama',
      'Abode of Vishnu. Planet in ALL 10 beneficial vargas per Lomasa.');

  Object checkGauri(Ctx ctx, {String school = 'raman_primary'}) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    if (school == 'raman_alternate') {
      final l9 = getHouseLord(9, asc);
      for (final p in [l9, 'Moon']) {
        if (!pl.containsKey(p)) {
          return false;
        }
        final h = getHouseNumFromLagna(getSign(pl[p]!), asc);
        if (!const ['Exalted', 'Own', 'Moolatrikona']
            .contains(getPlanetDignity(p!, pl[p]!))) {
          return false;
        }
        if (!(checkKendra(h) || checkTrikona(h))) {
          return false;
        }
      }
      return true;
    }
    final ll = pyMapGet(ctx, 'asc_lord') as String?;
    final l10 = getHouseLord(10, asc);
    if (!pl.containsKey(ll) ||
        l10 == null ||
        l10.isEmpty ||
        !pl.containsKey(l10)) {
      return false;
    }
    final d9 = _d9(ctx);
    final int navSign;
    if (d9.containsKey(l10)) {
      navSign = getSign(d9[l10]!);
    } else {
      navSign = pyIntMod(pyInt(pyFloorDiv(pyMod(pl[l10]!, 360.0) * 9, 30)), 12);
    }
    final nl = getSignLord(navSign);
    if (!pl.containsKey(nl)) {
      return false;
    }
    final nlSign = getSign(pl[nl]!);
    if (getHouseNumFromLagna(nlSign, asc) != 10) {
      return false;
    }
    if (getPlanetDignity(nl!, pl[nl]!) != 'Exalted') {
      return false;
    }
    if (getSign(pl[ll]!) != nlSign) {
      return false;
    }
    return {
      'lagna_lord': ll,
      '10th_lord': l10,
      'navamsa_dispositor': nl,
      'is_formed': true,
      'note': 'Raman #28 (1947)',
    };
  }
}
