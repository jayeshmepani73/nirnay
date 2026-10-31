// Checks ported from astrology/yogas/engine.py: khadga through kalanidhi
// (the block that follows the Nabhasa sankhya checks).
part of 'engine.dart';

extension ChecksA on YogaVerifier {
  /// Day birth: `ctx["is_day_birth"]`, else the Sun in the half of the
  /// zodiac above the horizon measured from the ascendant degree.
  bool? bdIsDay(Ctx ctx) {
    if (ctx.containsKey('is_day_birth')) {
      return pyTruthy(ctx['is_day_birth']);
    }
    final sun = _planets(ctx)['Sun'];
    final al = ctx['asc_lon'] as num?;
    if (sun == null || al == null) {
      return null;
    }
    final d = pyMod(sun - al, 360);
    return d == 0.0 || d > 180.0;
  }

  Object checkKhadga(Ctx ctx) {
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    final l2 = getHouseLord(2, asc);
    final l9 = getHouseLord(9, asc);
    if (bdHouse(l9, ctx) == 2 &&
        bdHouse(l2, ctx) == 9 &&
        const [1, 4, 7, 10, 5, 9].contains(bdHouse(l1, ctx))) {
      return bdAnnotate(
        {'is_formed': true, 'source': 'BPHS 36.25-26'},
        [l1, l2, l9],
        ctx,
      );
    }
    return false;
  }

  Object checkMahabhagya(Ctx ctx) {
    final day = bdIsDay(ctx);
    if (day == null) {
      return false;
    }
    final signs = [bdSign('Sun', ctx), bdSign('Moon', ctx), _ascSign(ctx)];
    if (signs.contains(null)) {
      return false;
    }
    final odd = signs.every((s) => pyIntMod(s!, 2) == 0);
    final even = signs.every((s) => pyIntMod(s!, 2) == 1);
    final maleOk = day && odd;
    final femaleOk = !day && even;
    final gv = ctx['gender'];
    final g = (pyTruthy(gv) ? gv! as String : '').toLowerCase();
    bool ok;
    String variant;
    if (g == 'male') {
      ok = maleOk;
      variant = 'male_day_odd';
    } else if (g == 'female') {
      ok = femaleOk;
      variant = 'female_night_even';
    } else {
      if (!(maleOk || femaleOk)) {
        return false;
      }
      return {
        'is_formed': true,
        'requires_gender_confirmation': true,
        'variant': maleOk ? 'male_day_odd' : 'female_night_even',
        'source': 'Phaladeepika 6.14',
      };
    }
    return ok
        ? {'is_formed': true, 'variant': variant, 'source': 'Phaladeepika 6.14'}
        : false;
  }

  Object checkShrapit(Ctx ctx) {
    final pl = _planets(ctx);
    final sat = pl['Saturn'];
    final rahu = pl['Rahu'];
    if (sat == null || rahu == null) {
      return false;
    }
    return getSign(sat) == getSign(rahu);
  }

  Object checkKusuma(Ctx ctx) {
    final opts = bdOpts(ctx);
    final asc = _ascSign(ctx);
    if (_get(opts, 'kusuma_school') == 'raman') {
      final ms = bdSign('Moon', ctx);
      final ok = bdHouse('Jupiter', ctx) == 1 &&
          bdHouse('Moon', ctx) == 7 &&
          ms != null &&
          bdHouse('Sun', ctx, ms) == 8;
      return ok ? {'is_formed': true, 'source': 'Raman 300 #52'} : false;
    }
    if (!fixedSigns.contains(asc)) {
      return false;
    }
    final ms = bdSign('Moon', ctx);
    final moonOk = trikonaHouses.contains(bdHouse('Moon', ctx)) &&
        (ms == null ? const <String>[] : bdOcc(ms, ctx, bdBenefics(ctx)))
            .any((p) => p != 'Moon');
    if (kendraHouses.contains(bdHouse('Venus', ctx)) &&
        moonOk &&
        bdHouse('Saturn', ctx) == 10) {
      return {'is_formed': true, 'source': 'BPHS 36.29-30'};
    }
    return false;
  }

  Map<String, double> _d9(Ctx ctx) {
    final charts = (ctx['charts'] ?? const <String, Map<String, double>>{})
        as Map<String, Map<String, double>>;
    return charts['D9'] ?? const <String, double>{};
  }

  Map<Object?, Object?>? _karakas(Ctx ctx) {
    final k = ctx['karakas'] as Map<Object?, Object?>?;
    return k == null || k.isEmpty ? null : k;
  }

  Object checkVahan(Ctx ctx) {
    final k = _karakas(ctx);
    if (k == null) {
      return false;
    }
    final ak = k['Atmakaraka'] as String?;
    final d9Ak = _d9(ctx)[ak];
    if (ak == null || ak.isEmpty || d9Ak == null) {
      return false;
    }
    final fourth = pyIntMod(pyInt(d9Ak / 30) + 3, 12);
    final pl = _planets(ctx);
    bool infl(String p) {
      if (pl[p] == null) {
        return false;
      }
      final s = getSign(pl[p]!);
      return s == fourth || getRashiAspects(s).contains(fourth);
    }

    if (infl('Moon') && infl('Venus')) {
      return true;
    }
    for (final MapEntry(key: p, value: v) in pl.entries) {
      if (getSign(v) == fourth && getPlanetDignity(p, v) == 'Exalted') {
        return true;
      }
    }
    return false;
  }

  (num?, num?) _hlGl(Ctx ctx) {
    final slv = ctx['special_lagnas'];
    final sl = pyTruthy(slv)
        ? slv! as Map<String, Object?>
        : const <String, Object?>{};
    Object? g(String k, Object? d) => sl.containsKey(k) ? sl[k] : d;
    final hl = g('Hora Lagna', sl['HL']) as num?;
    final gl = g('Ghati Lagna', g('Ghatika Lagna', sl['GL'])) as num?;
    return (hl, gl);
  }

  (int, int, int)? specialLagnaSigns(Ctx ctx) {
    final (hl, gl) = _hlGl(ctx);
    if (hl == null || gl == null) {
      return null;
    }
    return (_ascSign(ctx), getSign(hl.toDouble()), getSign(gl.toDouble()));
  }

  Object checkJaiminiRajayoga(
    Ctx ctx, {
    String mode = 'all',
    bool occupationCounts = false,
    List<String> vargas = const ['D1'],
    bool samePlanet = true,
  }) {
    final (hl, gl) = _hlGl(ctx);
    if (hl == null || gl == null) {
      return false;
    }
    final pl = _planets(ctx);
    final alon = ctx['asc_lon'] as num?;
    if (alon == null && vargas.any((v) => v != 'D1')) {
      return false;
    }
    List<int> targets(String v) => [
          if (v == 'D1')
            _ascSign(ctx)
          else
            YogaVerifier.vsign(alon!.toDouble(), v),
          YogaVerifier.vsign(hl.toDouble(), v),
          YogaVerifier.vsign(gl.toDouble(), v),
        ];
    bool covers(String p, String v, int t) {
      final s = YogaVerifier.vsign(pl[p]!, v);
      return hasp.getRashiAspects(s).contains(t) ||
          (occupationCounts && s == t);
    }

    bool ok(List<bool> hits) =>
        mode == 'all' ? hits.every((h) => h) : hits.any((h) => h);
    if (samePlanet) {
      return pl.keys.any(
        (p) => vargas.every(
          (v) => ok([for (final t in targets(v)) covers(p, v, t)]),
        ),
      );
    }
    return vargas.every(
      (v) => ok([
        for (final t in targets(v)) pl.keys.any((p) => covers(p, v, t)),
      ]),
    );
  }

  Object checkJaiminiAkAmk(Ctx ctx) =>
      checkJaiminiKarakaRelation('Atmakaraka', 'Amatyakaraka', ctx);

  Object checkJaiminiAkDk(Ctx ctx) =>
      checkJaiminiKarakaRelation('Atmakaraka', 'Darakaraka', ctx);

  Object checkJaiminiAkPk(Ctx ctx, {String school = 'bphs_39_3'}) {
    if (school != 'bphs_39_6') {
      return checkJaiminiKarakaRelation('Atmakaraka', 'Putrakaraka', ctx);
    }
    final kv = ctx['karakas'];
    final k = pyTruthy(kv)
        ? kv! as Map<Object?, Object?>
        : const <Object?, Object?>{};
    final pl = _planets(ctx);
    for (final xo in [k['Atmakaraka'], k['Putrakaraka']]) {
      if (!pl.containsKey(xo)) {
        return false;
      }
      final x = xo! as String;
      final place = const [1, 5].contains(hn(ctx, x)) ||
          const ['Exalted', 'Own'].contains(getPlanetDignity(x, pl[x]!)) ||
          getSignLord(YogaVerifier.vsign(pl[x]!, 'D9')) == x;
      final sx = getSign(pl[x]!);
      final ben = pl.keys.any(
        (b) =>
            b != x &&
            isBenefic(ctx, b) &&
            (getSign(pl[b]!) == sx ||
                hasp
                    .getGrahaDrishtiHouses(b)
                    .contains(pyIntMod(sx - getSign(pl[b]!), 12) + 1)),
      );
      if (!(place && ben)) {
        return false;
      }
    }
    return true;
  }

  Object checkJaiminiAmkPk(Ctx ctx) =>
      checkJaiminiKarakaRelation('Amatyakaraka', 'Putrakaraka', ctx);

  Object checkJaiminiKarakaRelation(String k1Name, String k2Name, Ctx ctx) {
    final k = _karakas(ctx);
    if (k == null) {
      return false;
    }
    final p1 = k[k1Name] as String?;
    final p2 = k[k2Name] as String?;
    final pl = _planets(ctx);
    if (!pl.containsKey(p1) || !pl.containsKey(p2)) {
      return false;
    }
    if (isConjunct(p1!, p2!, pl)) {
      return true;
    }
    final s1 = getSign(pl[p1]!);
    final s2 = getSign(pl[p2]!);
    if (dualSigns.contains(s1) && dualSigns.contains(s2)) {
      return s1 != s2;
    }
    if (dualSigns.contains(s1) != dualSigns.contains(s2)) {
      return false;
    }
    if (movableSigns.contains(s1) && fixedSigns.contains(s2)) {
      if (pyIntMod(s1 + 1, 12) != s2) {
        return true;
      }
    }
    if (fixedSigns.contains(s1) && movableSigns.contains(s2)) {
      if (pyIntMod(s1 - 1, 12) != s2) {
        return true;
      }
    }
    return false;
  }

  Object checkParijataClassic(
    Ctx ctx, {
    bool allowOwnSign = false,
    String navamsaOf = 'D2',
  }) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    if (!pl.containsKey(l1)) {
      return false;
    }
    final d1 = getSignLord(getSign(pl[l1]!));
    if (!pl.containsKey(d1)) {
      return false;
    }
    final d2 = getSignLord(getSign(pl[d1]!));
    final cands = <String?>[d2];
    final src = navamsaOf == 'D1' ? d1 : d2;
    if (pl.containsKey(src)) {
      final d9 = _d9(ctx);
      final nav = d9.containsKey(src)
          ? getSign(d9[src]!)
          : YogaVerifier.vsign(pl[src]!, 'D9');
      cands.add(getSignLord(nav));
    }
    final good = {
      'Exalted',
      if (allowOwnSign) ...['Own', 'Moolatrikona'],
    };
    for (final c in cands) {
      if (!pl.containsKey(c)) {
        continue;
      }
      final h = getHouseNumFromLagna(getSign(pl[c]!), asc);
      if (checkKendra(h) ||
          checkTrikona(h) ||
          good.contains(getPlanetDignity(c!, pl[c]!))) {
        return true;
      }
    }
    return false;
  }

  Object checkSharada(Ctx ctx) {
    final asc = _ascSign(ctx);
    final pl = _planets(ctx);
    final l10 = getHouseLord(10, asc);
    final l4 = getHouseLord(4, asc);
    final l1 = getHouseLord(1, asc);
    if (![l10, l4, l1].every((x) => x != null && x.isNotEmpty)) {
      return false;
    }
    if (!(pl.containsKey(l10) && pl.containsKey(l4) && pl.containsKey(l1))) {
      return false;
    }
    if (getHouseNumFromLagna(getSign(pl[l10]!), asc) != 4) {
      return false;
    }
    if (getHouseNumFromLagna(getSign(pl[l4]!), asc) != 10) {
      return false;
    }
    if (!checkKendra(getHouseNumFromLagna(getSign(pl[l1]!), asc))) {
      return false;
    }
    final moon = pl['Moon'];
    if (moon == null) {
      return false;
    }
    return const [5, 9].contains(getHouseNumFromLagna(getSign(moon), asc));
  }

  Object checkSrikantha(Ctx ctx) => bdPd28Trio(
        [getHouseLord(1, _ascSign(ctx)), 'Sun', 'Moon'],
        ctx,
        'Srikantha',
      );

  Object checkVirinchi(Ctx ctx) => bdPd28Trio(
        ['Jupiter', getHouseLord(5, _ascSign(ctx)), 'Saturn'],
        ctx,
        'Virinchi',
      );

  Object checkKarakamsaGuruKrishi(Ctx ctx) {
    final k = _karakas(ctx);
    if (k == null) {
      return false;
    }
    final ak = k['Atmakaraka'] as String?;
    if (ak == null || ak.isEmpty) {
      return false;
    }
    final charts = pyMapGet(ctx, 'charts')! as Map<String, Map<String, double>>;
    final d9Ak = (charts['D9'] ?? const <String, double>{})[ak];
    if (d9Ak == null) {
      return false;
    }
    final ninth = pyIntMod(pyInt(d9Ak / 30) + 8, 12);
    final jup = _planets(ctx)['Jupiter'];
    if (jup == null) {
      return false;
    }
    return getSign(jup) == ninth;
  }

  Object checkSanjeevani(Ctx ctx) =>
      isConjunct('Jupiter', 'Venus', _planets(ctx));

  Object checkUpapada(Ctx ctx) {
    final pl = _planets(ctx);
    final arv = ctx['arudhas'];
    final ar = (pyTruthy(arv)
        ? arv! as Map<String, Object?>
        : const <String, Object?>{})['UL'] as num?;
    final ul = ar != null
        ? getSign(ar.toDouble())
        : ghArudhaSign(ctx, opt(ctx, 'upapada_house', 12)! as int);
    if (ul == null) {
      return false;
    }
    final bens = [
      for (final b in moduleBenefics(ctx))
        if (pl.containsKey(b)) b,
    ];
    final mals = [
      for (final m in (pyMapGet(ctx, 'malefics_cache')! as List).cast<String>())
        if (pl.containsKey(m) && m != 'Sun' && m != 'Moon') m,
    ];
    if (pl.containsKey('Moon') && !moduleMoonBenefic(ctx)) {
      mals.add('Moon');
    }
    List<String> touch(List<String> group, int s) {
      final a = getRashiAspects(s).toSet();
      return [
        for (final p in group)
          if (pl[p] != null &&
              (getSign(pl[p]!) == s || a.contains(getSign(pl[p]!))))
            p,
      ];
    }

    final occAsp = touch(bens, ul);
    final ul2 = pyIntMod(ul + 1, 12);
    final malAff = <String>[
      for (final p in mals)
        if (pl[p] != null && [ul, ul2].contains(getSign(pl[p]!))) p,
    ];
    if (mals.contains(signLords[ul])) {
      malAff.add('lord:${signLords[ul]}');
    }
    final protect = touch(bens, ul).isNotEmpty || touch(bens, ul2).isNotEmpty;
    if (occAsp.isEmpty) {
      return false;
    }
    return {
      'is_formed': true,
      'ul_sign': ul,
      'benefics': occAsp,
      'malefic_affliction': malAff,
      'benefic_protection': protect,
      'note': 'UL per BPHS 29.1-5; JS 1.4.2 affliction cancelled by '
          'JS 1.4.3 when benefic_protection.',
    };
  }

  // Argala family. Default formation rules follow I. Rangacharya (modern);
  // school "legacy" keeps the earlier engine rule.
  static const String argalaSource = 'Rangacharya (modern, non-Arsha)';

  bool legacyArgalaFromSignClass(Ctx ctx, List<int> signs, bool needAll) {
    final pl = _planets(ctx);
    for (final lon in pl.values) {
      final s0 = getSign(lon);
      if (!signs.contains(s0)) {
        continue;
      }
      final hits = [
        for (final h in const [2, 4, 11])
          pl.values.any((l) => getSign(l) == pyIntMod(s0 + h - 1, 12)),
      ];
      if (needAll ? hits.every((x) => x) : hits.any((x) => x)) {
        return true;
      }
    }
    return false;
  }

  int argalaApOrder(Ctx ctx, String p) {
    final pl = _planets(ctx);
    if (!pl.containsKey(p) || p == 'Rahu' || p == 'Ketu') {
      return 0;
    }
    final asc = _ascSign(ctx);
    final asp = hasp.getRashiAspects(getSign(pl[p]!)).toSet();
    if (!asp.contains(asc)) {
      return 0;
    }
    var order = asp.contains(pyIntMod(asc + 6, 12)) ? 2 : 1;
    final moon = pl['Moon'];
    if (moon != null && p != 'Moon' && getSignLord(getSign(moon)) == p) {
      order = math.max(order, asp.contains(getSign(moon)) ? 4 : 3);
    }
    final alon = ctx['asc_lon'] as num?;
    if (alon != null) {
      final a = alon.toDouble();
      final d9 = hasp
          .getRashiAspects(YogaVerifier.vsign(pl[p]!, 'D9'))
          .contains(YogaVerifier.vsign(a, 'D9'));
      final d3 = hasp
          .getRashiAspects(YogaVerifier.vsign(pl[p]!, 'D3'))
          .contains(YogaVerifier.vsign(a, 'D3'));
      if (d9 && d3) {
        order = 6;
      } else if (d9 || d3) {
        order = math.max(order, 5);
      }
    }
    return order;
  }

  Map<String, List<int>> argalaFormed(
    Ctx ctx,
    String p, [
    int direction = 1,
    bool strictVacant = false,
  ]) {
    final pl = _planets(ctx);
    final s = getSign(pl[p]!);
    List<String> occ(int h) {
      final t = pyIntMod(s + direction * (h - 1), 12);
      return [
        for (final MapEntry(key: q, value: l) in pl.entries)
          if (q != 'Rahu' && q != 'Ketu' && getSign(l) == t) q,
      ];
    }

    final out = <String, List<int>>{
      'primary': [],
      'third': [],
      'trikona': [],
    };
    for (final (a, v) in const [(2, 12), (4, 10), (11, 3)]) {
      final aa = occ(a);
      final vv = occ(v);
      if (aa.isNotEmpty &&
          (strictVacant ? vv.isEmpty : vv.length < aa.length)) {
        out['primary']!.add(a);
      }
    }
    if (occ(3).where((q) => isMaleficGraha(ctx, q)).length > 2) {
      out['third']!.add(3);
    }
    for (final (a, v) in const [(5, 9), (9, 5)]) {
      final aa = occ(a);
      final vv = occ(v);
      final ok = aa.every(
        (q) => isBenefic(ctx, q) || getPlanetDignity(q, pl[q]!) == 'Exalted',
      );
      if (aa.isNotEmpty && ok && vv.isEmpty) {
        out['trikona']!.add(a);
      }
    }
    return out;
  }

  Iterable<(String, Map<String, List<int>>)> argalaIter(
    Ctx ctx,
    int minOrder,
    String reverseEven,
    bool strictVacant,
    bool rahuSpoils,
  ) sync* {
    final pl = _planets(ctx);
    for (final p in pl.keys.toList()) {
      if (argalaApOrder(ctx, p) < minOrder) {
        continue;
      }
      if (rahuSpoils &&
          pl.containsKey('Rahu') &&
          getSign(pl['Rahu']!) == getSign(pl[p]!)) {
        continue;
      }
      final even = pyIntMod(getSign(pl[p]!), 2) == 1;
      var dirs = const [1];
      if (even && reverseEven == 'also') {
        dirs = const [1, -1];
      } else if (even && reverseEven == 'only') {
        dirs = const [-1];
      }
      for (final d in dirs) {
        yield (p, argalaFormed(ctx, p, d, strictVacant));
      }
    }
  }

  Object checkSubhargala(
    Ctx ctx, {
    String school = 'rangacharya',
    int minOrder = 1,
    String reverseEven = 'also',
    bool strictVacant = false,
    bool rahuSpoils = true,
  }) {
    var sc = school;
    if (sc == 'legacy') {
      sc = 'legacy_lagna';
    }
    if (sc == 'legacy_lagna') {
      return checkArgala(ctx);
    }
    for (final (_, f) in argalaIter(
      ctx,
      minOrder,
      reverseEven,
      strictVacant,
      rahuSpoils,
    )) {
      if (f['primary']!.isNotEmpty ||
          f['third']!.isNotEmpty ||
          f['trikona']!.isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  bool argalaNamed(
    Ctx ctx,
    List<int> signs,
    int need,
    int minOrder,
    String reverseEven,
    bool strictVacant,
    bool rahuSpoils,
  ) {
    final pl = _planets(ctx);
    for (final (p, f)
        in argalaIter(ctx, minOrder, reverseEven, strictVacant, rahuSpoils)) {
      if (signs.contains(getSign(pl[p]!)) && f['primary']!.length >= need) {
        return true;
      }
    }
    return false;
  }

  Map<String, (int, int)> argalaBestPrimary(
    Ctx ctx,
    int minOrder,
    String reverseEven,
    bool strictVacant,
    bool rahuSpoils,
  ) {
    final pl = _planets(ctx);
    final best = <String, (int, int)>{};
    for (final (planet, formed)
        in argalaIter(ctx, minOrder, reverseEven, strictVacant, rahuSpoils)) {
      final count = formed['primary']!.length;
      if (count > (best[planet]?.$1 ?? 0)) {
        best[planet] = (count, getSign(pl[planet]!));
      }
    }
    return best;
  }

  bool argalaGrade(
    Ctx ctx,
    String kind,
    int minOrder,
    String reverseEven,
    bool strictVacant,
    bool rahuSpoils,
  ) {
    for (final (count, sign) in argalaBestPrimary(
      ctx,
      minOrder,
      reverseEven,
      strictVacant,
      rahuSpoils,
    ).values) {
      if (kind == 'poorna' && count >= 3) {
        return true;
      }
      if (kind == 'tripada' &&
          count == 2 &&
          (fixedSigns.contains(sign) || dualSigns.contains(sign))) {
        return true;
      }
      if (kind == 'ardha' && count == 1 && dualSigns.contains(sign)) {
        return true;
      }
    }
    return false;
  }

  Object _gradeCheck(
    Ctx ctx,
    String kind,
    List<int> legacySigns,
    bool legacyAll,
    int minOrder,
    String reverseEven,
    bool strictVacant,
    bool rahuSpoils,
    String school,
  ) {
    if (school == 'legacy') {
      return legacyArgalaFromSignClass(ctx, legacySigns, legacyAll);
    }
    if (school != 'rangacharya') {
      throw PyValueError(school);
    }
    return argalaGrade(
        ctx, kind, minOrder, reverseEven, strictVacant, rahuSpoils);
  }

  Object checkPoornargala(
    Ctx ctx, {
    int minOrder = 4,
    String reverseEven = 'also',
    bool strictVacant = false,
    bool rahuSpoils = true,
    String school = 'rangacharya',
  }) =>
      _gradeCheck(ctx, 'poorna', movableSigns, true, minOrder, reverseEven,
          strictVacant, rahuSpoils, school);

  Object checkTripadargala(
    Ctx ctx, {
    int minOrder = 4,
    String reverseEven = 'also',
    bool strictVacant = false,
    bool rahuSpoils = true,
    String school = 'rangacharya',
  }) =>
      _gradeCheck(ctx, 'tripada', fixedSigns, true, minOrder, reverseEven,
          strictVacant, rahuSpoils, school);

  Object checkArdhargala(
    Ctx ctx, {
    int minOrder = 4,
    String reverseEven = 'also',
    bool strictVacant = false,
    bool rahuSpoils = true,
    String school = 'rangacharya',
  }) =>
      _gradeCheck(ctx, 'ardha', dualSigns, false, minOrder, reverseEven,
          strictVacant, rahuSpoils, school);

  Object checkPadargala(
    Ctx ctx, {
    int minOrder = 4,
    String reverseEven = 'also',
    bool strictVacant = false,
    bool rahuSpoils = true,
    String school = 'rangacharya',
  }) {
    if (school == 'legacy_ak' || school == 'legacy') {
      final kv = ctx['karakas'];
      final k = pyTruthy(kv)
          ? kv! as Map<Object?, Object?>
          : const <Object?, Object?>{};
      final ak = k['Atmakaraka'];
      final pl = _planets(ctx);
      if (!pl.containsKey(ak)) {
        return false;
      }
      final aks = getSign(pl[ak]!);
      return pl.keys
          .any((q) => q != ak && const [2, 4, 11].contains(hn(ctx, q, aks)));
    }
    for (final (_, f)
        in argalaIter(ctx, minOrder, reverseEven, strictVacant, rahuSpoils)) {
      if (f['trikona']!.isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  Object checkArgala(
    Ctx ctx, {
    String fromPoint = 'Lagna',
    String nature = 'Benefic',
  }) {
    if (fromPoint != 'Lagna') {
      return false;
    }
    final start = _ascSign(ctx);
    final pl = _planets(ctx);
    final cache = (pyMapGet(ctx, 'benefics_cache')! as List).cast<String>();
    var count = 0;
    for (final h in const [2, 4, 11]) {
      final s = pyIntMod(start + h - 1, 12);
      for (final p in pl.keys) {
        if (cache.contains(p) && getSign(pl[p]!) == s) {
          count += 1;
          break;
        }
      }
    }
    return count >= 1;
  }

  Object checkKendraKonaRajayoga(
    Ctx ctx, {
    List<int> evilHouses = const [6, 8, 12],
    bool usePlacement = false,
    bool oneSidedOccupation = true,
  }) {
    final asc = _ascSign(ctx);
    final pl = _planets(ctx);
    final lords = {for (var h = 1; h <= 12; h++) h: getHouseLord(h, asc)};
    final evil = {for (final h in evilHouses) lords[h]};
    bool ok(String? p) => p == lords[1] || !evil.contains(p);
    final kls = {
      for (final h in const [1, 4, 7, 10]) lords[h]
    };
    final tls = {
      for (final h in const [1, 5, 9]) lords[h]
    };
    for (final p in kls.intersection(tls)) {
      if (p != lords[1] && ok(p)) {
        return true;
      }
    }
    for (final kl in kls) {
      for (final tl in tls) {
        if (kl == tl ||
            !pl.containsKey(kl) ||
            !pl.containsKey(tl) ||
            !(ok(kl) && ok(tl))) {
          continue;
        }
        final sk = getSign(pl[kl]!);
        final st = getSign(pl[tl]!);
        if (sk == st || hasMutualAspect(kl!, tl!, pl)) {
          return true;
        }
        if (signLords[sk] == tl && signLords[st] == kl) {
          return true;
        }
        if (oneSidedOccupation &&
            (signLords[sk] == tl || signLords[st] == kl)) {
          return true;
        }
        final hk = getHouseNumFromLagna(sk, asc);
        final ht = getHouseNumFromLagna(st, asc);
        if (usePlacement &&
            (const [4, 7, 10].contains(ht) || const [5, 9].contains(hk))) {
          return true;
        }
      }
    }
    return false;
  }

  Object checkSarada(Ctx ctx) {
    final opts = bdOpts(ctx);
    final asc = _ascSign(ctx);
    final l10 = getHouseLord(10, asc);
    final a = bdHouse(l10, ctx) == 5 &&
        kendraHouses.contains(bdHouse('Mercury', ctx)) &&
        bdSign('Sun', ctx) == 4;
    final ms = bdSign('Moon', ctx);
    var b = ms != null &&
        const ['Jupiter', 'Mercury']
            .any((p) => trikonaHouses.contains(bdHouse(p, ctx, ms))) &&
        bdHouse('Mars', ctx) == 11;
    bool ok;
    if (_get(opts, 'sarada_school') == 'jataka_parijata') {
      final mer = bdSign('Mercury', ctx);
      final jm =
          ms != null && trikonaHouses.contains(bdHouse('Jupiter', ctx, ms));
      final j11 = mer != null && bdHouse('Jupiter', ctx, mer) == 11;
      final mt =
          mer != null && trikonaHouses.contains(bdHouse('Mars', ctx, mer));
      b = mt && (jm || j11);
      ok = a && b;
    } else {
      ok = pyTruthy(_get(opts, 'sarada_split')) ? (a || b) : (a && b);
    }
    if (!ok) {
      return false;
    }
    return bdAnnotate(
      {'is_formed': true, 'part_a': a, 'part_b': b, 'source': 'BPHS 36.19-20'},
      [l10, 'Mercury', 'Sun', 'Jupiter', 'Mars', 'Moon'],
      ctx,
    );
  }

  Object checkGuruGangadhara(Ctx ctx) {
    final s = [
      for (final p in const ['Saturn', 'Moon', 'Jupiter']) bdSign(p, ctx),
    ];
    if (s.contains(null)) {
      return false;
    }
    return {for (final x in s) pyIntMod(x!, 4)}.length == 1;
  }

  Object checkAmitayu(Ctx ctx) {
    final asc = _ascSign(ctx);
    if (asc != 3) {
      return false;
    }
    final pl = _planets(ctx);
    final jupiter = pl['Jupiter'];
    final moon = pl['Moon'];
    if (jupiter == null || moon == null) {
      return false;
    }
    if (getSign(jupiter) != asc || getSign(moon) != asc) {
      return false;
    }
    final ven = pl['Venus'];
    final mer = pl['Mercury'];
    if (ven == null || mer == null) {
      return false;
    }
    if (!(checkKendra(getHouseNumFromLagna(getSign(ven), asc)) &&
        checkKendra(getHouseNumFromLagna(getSign(mer), asc)))) {
      return false;
    }
    for (final mf in const ['Sun', 'Mars', 'Saturn']) {
      if (pl.containsKey(mf)) {
        if (!const [3, 6, 11]
            .contains(getHouseNumFromLagna(getSign(pl[mf]!), asc))) {
          return false;
        }
      }
    }
    return true;
  }

  Object checkAmsavatara(Ctx ctx) {
    final asc = _ascSign(ctx);
    final pl = _planets(ctx);
    final ven = pl['Venus'];
    final jup = pl['Jupiter'];
    if (ven == null || jup == null) {
      return false;
    }
    if (!(checkKendra(getHouseNumFromLagna(getSign(ven), asc)) &&
        checkKendra(getHouseNumFromLagna(getSign(jup), asc)))) {
      return false;
    }
    final sat = pl['Saturn'];
    if (sat == null) {
      return false;
    }
    final satSign = getSign(sat);
    if (satSign != 6 || !checkKendra(getHouseNumFromLagna(satSign, asc))) {
      return false;
    }
    return movableSigns.contains(asc);
  }

  Object checkBudhaditya(Ctx ctx) {
    final pl = _planets(ctx);
    final sun = pl['Sun'];
    final mer = pl['Mercury'];
    if (sun == null || mer == null || getSign(sun) != getSign(mer)) {
      return false;
    }
    final maxOrb = opt(ctx, 'yuti_max_orb', null) as num?;
    if (maxOrb != null) {
      final d0 = pyMod((sun - mer).abs(), 360);
      if (math.min(d0, 360 - d0) > maxOrb) {
        return false;
      }
    }
    final minSep = opt(ctx, 'budhaditya_min_separation', null) as num?;
    if (minSep != null) {
      var d = pyMod((sun - mer).abs(), 360);
      if (d > 180) {
        d = 360 - d;
      }
      if (d < minSep) {
        return false;
      }
    }
    return true;
  }

  Object checkDevendra(Ctx ctx) {
    final asc = _ascSign(ctx);
    if (!fixedSigns.contains(asc)) {
      return false;
    }
    final l1 = getHouseLord(1, asc);
    final l2 = getHouseLord(2, asc);
    final l10 = getHouseLord(10, asc);
    final l11 = getHouseLord(11, asc);
    if (!(bdHouse(l1, ctx) == 11 &&
        bdHouse(l11, ctx) == 1 &&
        bdHouse(l2, ctx) == 10 &&
        bdHouse(l10, ctx) == 2)) {
      return false;
    }
    final lords = [l1, l2, l10, l11];
    final powerful = devendraPower(ctx, lords);
    if (pyTruthy(_get(bdOpts(ctx), 'devendra_require_strong')) &&
        powerful != true) {
      return false;
    }
    final res = <String, Object?>{
      'is_formed': true,
      'source': 'Raman 300 #55',
      'formation': powerful ?? false ? 'fully_qualified' : 'structural',
      'strength_status': powerful ?? false
          ? 'assessed'
          : powerful == false
              ? 'not_powerful'
              : 'unassessed',
    };
    if (powerful ?? false) {
      res['strength_basis'] = 'shadbala_bphs_27_32_33';
    } else {
      res['provisional'] = true;
      res['status'] = 'Provisional';
      res['strength_basis'] =
          powerful == false ? 'shadbala_bphs_27_32_33' : 'unassessed';
    }
    return bdAnnotate(res, lords, ctx);
  }

  /// Virupas supplied by the caller. Dignity is never filled in.
  Map<String, double> suppliedShadbala(Ctx ctx, List<String?> planets) {
    final opts = bdOpts(ctx);
    final a = opts['shadbala_virupas'];
    final b = ctx['shadbala'];
    final sb = <Object?, Object?>{
      ...((pyTruthy(a) ? a : (pyTruthy(b) ? b : const <Object?, Object?>{}))!
          as Map),
    };
    final sv = ctx['planetary_states'];
    final states = pyTruthy(sv)
        ? sv! as Map<Object?, Object?>
        : const <Object?, Object?>{};
    final out = <String, double>{};
    for (final planet in planets.toSet()) {
      if (planet == null) {
        continue;
      }
      if (sb.containsKey(planet)) {
        out[planet] = pyFloatOf(sb[planet]);
        continue;
      }
      final stv = states[planet];
      final state = pyTruthy(stv)
          ? stv! as Map<Object?, Object?>
          : const <Object?, Object?>{};
      if (state['shadbala_virupas'] != null) {
        out[planet] = pyFloatOf(state['shadbala_virupas']);
      } else if (state['shadbala'] != null) {
        out[planet] = pyFloatOf(state['shadbala']) * 60.0;
      }
    }
    return out;
  }

  bool? devendraPower(Ctx ctx, List<String?> lords) {
    final needed = lords.toSet().toList();
    final supplied = suppliedShadbala(ctx, needed);
    if (needed.any(
      (p) =>
          !supplied.containsKey(p) ||
          !minimumShadbalaRequirements.containsKey(p),
    )) {
      return null;
    }
    return needed.every((p) => supplied[p]! >= minimumShadbalaRequirements[p]!);
  }

  Object checkKalanidhi(Ctx ctx) {
    final pl = _planets(ctx);
    if (opt(ctx, 'kalanidhi_link', null) == 'ckn') {
      return kalanidhiCkn(ctx);
    }
    final jup = pl['Jupiter'];
    if (jup == null) {
      return false;
    }
    final js = getSign(jup);
    if (!const [2, 5].contains(getHouseNumFromLagna(js, _ascSign(ctx)))) {
      return false;
    }
    final mode = opt(ctx, 'kalanidhi_link', 'yuti_or_drishti');
    if (pyTruthy(opt(ctx, 'kalanidhi_sign_branch', true)) &&
        mode != 'strict' &&
        const ['Mercury', 'Venus'].contains(getSignLord(js))) {
      return true;
    }
    final aspecting = getAspectsToPlanet('Jupiter', pl).toSet();
    for (final b in const ['Mercury', 'Venus']) {
      if (pl[b] == null) {
        return false;
      }
      final yuti = getSign(pl[b]!) == js;
      final drishti = aspecting.contains(b);
      final ok = mode == 'yuti'
          ? yuti
          : mode == 'drishti'
              ? drishti
              : (yuti || drishti);
      if (!ok) {
        return false;
      }
    }
    return true;
  }

  Object kalanidhiCkn(Ctx ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    if (pyIntMod(asc, 3) != 0) {
      return false;
    }
    final lord = getSignLord(asc);
    if (pl[lord] == null) {
      return false;
    }
    final ls = getSign(pl[lord]!);
    if (!checkKendra(getHouseNumFromLagna(ls, asc))) {
      return false;
    }
    final asp = getAspectsToPlanet(lord!, pl).toSet();
    if (!const ['Jupiter', 'Venus'].any(
      (b) =>
          b != lord &&
          pl[b] != null &&
          (getSign(pl[b]!) == ls || asp.contains(b)),
    )) {
      return false;
    }
    var day = ctx['is_day_birth'];
    if (day == null) {
      if (pl['Sun'] == null) {
        return false;
      }
      day = getHouseNumFromLagna(getSign(pl['Sun']!), asc) >= 7;
    }
    return pyTruthy(day);
  }
}
