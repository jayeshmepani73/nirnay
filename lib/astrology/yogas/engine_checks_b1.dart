// Checks ported from astrology/yogas/engine.py: Jaimini Kemadruma through the
// BPHS 42 Daridra clauses, with the arishta option table and helpers.
part of 'engine.dart';

const List<int> vimsatiGargaMoonHouses = [6, 8];
const bool vimsatiSaravali1081 = false;
const bool vimsatiSaravaliTrineIncludes1 = false;
const bool vimsatiManasagari = false;

/// Interpretation switches read from `YogaVerifier.options`.
const Map<String, Object?> arishtaDefaultOptions = {
  'pd_bhava_mode': 'literal',
  'node_aspects': false,
  'daridra_42_5_ripu': '6th_house',
  'muni_varga_count': 'exact',
  'bhadra_jupiter_cancel': false,
  'parajata_mode': 'bj_5_6',
  'arishta_bhanga_mode': 'bphs_10',
  'pravrajya_kendra_trikona': false,
  'strength_mode': 'bphs_27',
  'pravrajya_war_mode': 'bphs_79_10',
  'jaimini_kakshya': true,
  'arishta_bhanga_10_5': true,
  'shashta_mode': 'garga_1_7',
  'shashta_garga_houses': [2, 6, 8],
  'gulika_houses': [1],
  'kaalsarp_mode': 'longitude',
  'jaimini_daridra_mode': 'db',
  'paksha_fn': null,
  'arishta_hora_sara': false,
  'pravrajya_jataka_tattva': false,
  'saravali_10_8_benefics': ['Jupiter', 'Mercury'],
  'moon_nature_mode': 'paksha',
  'moon_benefic_association': false,
  'arishta_bphs_10_9': true,
  'arishta_10_9_mode': 'literal',
  'arishta_10_9_nodes': false,
  'arishta_moon_bhanga': false,
  'moon_full_mode': 'purnima',
  'arishta_saravali_12_3': false,
  'jb_16_12_mode': 'conjunctive',
  'tripushkara_nakshatra': 'odd_pada',
  'krura_shashtyamsha_source': 'pd_3_5',
  'shashtyamsha_even_sign_rule': 'reverse_order',
  'pravrajya_order_table': 'bphs_79',
  'arishta_sc_11': false,
  'pravrajya_pd_27_2': false,
};

/// R. Santhanam's malefic shashtyamshas for odd signs (BPHS 6 table).
const Set<int> kruraShashtyamshaOdd = {
  1, 2, 7, 8, 9, 10, 11, 12, 15, 16, 30, 31, 32, 33, 34, 35, 36, 40, 41, //
  42, 43, 44, 48, 51, 52, 55, 59,
};

/// Phaladeepika 3.5 (katapayadi list), odd signs.
const Set<int> kruraShashtyamshaPd35Etext = {
  1, 2, 8, 9, 10, 11, 12, 15, 16, 30, 31, 32, 33, 34, 35, 39, 40, 42, 43, //
  44, 48, 52, 59,
};

/// Sastri's English adds 51.
const Set<int> kruraShashtyamshaPd35 = {...kruraShashtyamshaPd35Etext, 51};

const Map<String, Map<String, String>> pravrajyaOrdersByText = {
  'bj_15_1': {
    'Mars': 'shakya',
    'Mercury': 'ajivika',
    'Jupiter': 'bhikshu',
    'Moon': 'vriddha-shravaka',
    'Venus': 'charaka',
    'Saturn': 'nirgrantha',
    'Sun': 'vanyashana',
  },
  'saravali_20': {
    'Sun': 'fire/Sun worshipper (Saravali 20.30)',
    'Moon': 'Shaiva ash-smearer / kapalika (Saravali 20.31)',
    'Mars': 'Buddhist, red robes (Saravali 20.32)',
    'Mercury': 'alms-seeker, conjurer (Saravali 20.33)',
    'Jupiter': 'ekadandi/tridandi, vanaprastha (Saravali 20.34)',
    'Venus': 'Saiva/Vaishnava mendicant (Saravali 20.35)',
    'Saturn': 'naked mendicant (Saravali 20.36)',
  },
  'pd_27_5': {
    'Sun': 'chief of contemplative saints',
    'Moon': 'pilgrim',
    'Mars': 'Buddhist, base spells',
    'Mercury': 'ignorant mendicant',
    'Jupiter': 'Vedantin',
    'Venus': 'hypocrite/outcast/dancer',
    'Saturn': 'outcast/heretic',
  },
};

/// BPHS 79.2-3.
const Map<String, String> pravrajyaOrder = {
  'Sun': 'tapasvi',
  'Moon': 'kapali',
  'Mars': 'raktavastra',
  'Mercury': 'ekadandi',
  'Jupiter': 'yati',
  'Venus': 'chakradhara',
  'Saturn': 'nirgranthika',
};

const Map<int, String> pd657Names = {
  1: 'Ava',
  2: 'Nihsva',
  3: 'Mriti',
  4: 'Kuhu',
  5: 'Pamara',
  7: 'Dushkriti',
  9: 'Nirbhagya',
  10: 'Duryoga',
  11: 'Daridra',
};

/// Planets in [by] that cast graha drishti (aspect rules) on [targetSign].
List<String> signAspectedBy(
  int targetSign,
  Map<String, double> planets,
  Iterable<String?> by,
) {
  final out = <String>[];
  for (final p in by) {
    if (!planets.containsKey(p) || !aspectRules.containsKey(p)) {
      continue;
    }
    final count = pyIntMod(targetSign - getSign(planets[p]!), 12) + 1;
    if (aspectRules[p]!.contains(count)) {
      out.add(p!);
    }
  }
  return out;
}

extension ChecksB1 on YogaVerifier {
  Object checkJaiminiKemadruma(Ctx ctx) {
    final planets = _planets(ctx);
    const malefics = ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'];
    (List<String>, List<String>) split(int ref) {
      final s2 = pyIntMod(ref + 1, 12);
      final s8 = pyIntMod(ref + 7, 12);
      final m2 = <String>[];
      final m8 = <String>[];
      for (final p in malefics) {
        final lon = planets[p];
        if (lon == null) {
          continue;
        }
        final s = getSign(lon);
        if (s == s2) {
          m2.add(p);
        } else if (s == s8) {
          m8.add(p);
        }
      }
      return (m2, m8);
    }

    bool formed((List<String>, List<String>) pair) =>
        pair.$1.isNotEmpty && pair.$1.length == pair.$2.length;
    final asc = _ascSign(ctx);
    final lagnaPair = split(asc);
    final av = ctx['arudhas'];
    final arudhas =
        pyTruthy(av) ? av! as Map<String, Object?> : const <String, Object?>{};
    int? alSign;
    Object? coLordMode;
    if (arudhas.containsKey('AL') && arudhas['AL'] != null) {
      alSign = getSign((arudhas['AL']! as num).toDouble());
      coLordMode = 'supplied';
    } else {
      alSign = getArudhaLagna(ctx);
      coLordMode = _get(ctx, 'arudha_co_lord_mode', 'stronger');
    }
    final lagnaOk = formed(lagnaPair);
    var arudhaOk = false;
    var arudhaPair = (<String>[], <String>[]);
    if (alSign != asc) {
      arudhaPair = split(alSign);
      arudhaOk = formed(arudhaPair);
    }
    if (!lagnaOk && !arudhaOk) {
      return false;
    }
    final String reference;
    final (List<String>, List<String>) pick;
    if (lagnaOk && arudhaOk) {
      reference = 'lagna_and_arudha';
      pick = lagnaPair;
    } else if (lagnaOk) {
      reference = 'lagna';
      pick = lagnaPair;
    } else {
      reference = 'arudha';
      pick = arudhaPair;
    }
    return {
      'is_formed': true,
      'reference': reference,
      'malefics_2nd': pick.$1,
      'malefics_8th': pick.$2,
      'arudha_sign': alSign,
      'co_lord_mode': coLordMode,
      'source': 'JUS 1.2.119',
    };
  }

  Object checkBrihatDhana(Ctx ctx) {
    final pl = _planets(ctx);
    if (isConjunct('Venus', 'Rahu', pl)) {
      return true;
    }
    return isConjunct('Jupiter', 'Venus', pl);
  }

  Object checkBrahmandaBuddhi(Ctx ctx) => bdConj('Mercury', 'Rahu', ctx);

  Object checkChandraMouleeswara(Ctx ctx) {
    final pl = _planets(ctx);
    final jup = pl['Jupiter'];
    final mon = pl['Moon'];
    final ket = pl['Ketu'];
    if (jup == null || mon == null || ket == null) {
      return false;
    }
    return getSign(jup) == getSign(mon) && getSign(mon) == getSign(ket);
  }

  Object checkDattatreya(Ctx ctx) {
    final pl = _planets(ctx);
    final jup = pl['Jupiter'];
    final mer = pl['Mercury'];
    final sun = pl['Sun'];
    if (jup == null || mer == null || sun == null) {
      return false;
    }
    final gj = pyIntMod(getSign(jup), 4);
    final gm = pyIntMod(getSign(mer), 4);
    final gs = pyIntMod(getSign(sun), 4);
    return gj == gm && gm == gs;
  }

  Object checkDharmaKarmaSaptarishi(Ctx ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final rahu = pl['Rahu'];
    if (rahu == null || getHouseNumFromLagna(getSign(rahu), asc) != 2) {
      return false;
    }
    final sat = pl['Saturn'];
    if (sat == null || getHouseNumFromLagna(getSign(sat), asc) != 5) {
      return false;
    }
    final mer = pl['Mercury'];
    final jup = pl['Jupiter'];
    if (mer == null || jup == null) {
      return false;
    }
    return getHouseNumFromLagna(getSign(mer), asc) == 11 &&
        getHouseNumFromLagna(getSign(jup), asc) == 11;
  }

  Object checkGuruChandra(Ctx ctx) {
    final pl = _planets(ctx);
    final jup = pl['Jupiter'];
    final moon = pl['Moon'];
    if (jup == null || moon == null) {
      return false;
    }
    final js = getSign(jup);
    final ms = getSign(moon);
    if (js == ms) {
      return true;
    }
    return const [1, 5, 9].contains(pyIntMod(ms - js, 12) + 1);
  }

  Object checkSthiraRashiRaja(Ctx ctx) {
    final pl = _planets(ctx);
    final sat = pl['Saturn'];
    final mon = pl['Moon'];
    final mar = pl['Mars'];
    final rah = pl['Rahu'];
    final jup = pl['Jupiter'];
    if (sat == null ||
        mon == null ||
        mar == null ||
        rah == null ||
        jup == null) {
      return false;
    }
    return getSign(sat) == 5 &&
        getSign(mon) == 5 &&
        getSign(mar) == 9 &&
        getSign(rah) == 10 &&
        getSign(jup) == 4;
  }

  Object checkChatraGarga(Ctx ctx) {
    final ps = [
      'Sun', 'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn', //
      if (pyTruthy(ctx['chatra_include_nodes'])) ...['Rahu', 'Ketu'],
    ];
    for (final p in ps) {
      final h = ghHouse(ctx, p);
      if (h == null || !const [1, 2, 7, 12].contains(h)) {
        return false;
      }
    }
    return true;
  }

  Object checkSuryaVyayaDaridraGarga(Ctx ctx) {
    if (ghHouse(ctx, 'Venus') != 1 || ghHouse(ctx, 'Mercury') != 12) {
      return false;
    }
    if (ghHouse(ctx, 'Sun') != 12) {
      return false;
    }
    return const ['Mars', 'Saturn', 'Rahu', 'Ketu']
        .any((m) => ghHouse(ctx, m) == 2);
  }

  Object checkGargaMulaRaja(Ctx ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    int h(double v) => getHouseNumFromLagna(getSign(v), asc);
    final sat = pl['Saturn'];
    final mon = pl['Moon'];
    if (sat == null || mon == null) {
      return false;
    }
    if (h(sat) != 1 || h(mon) != 1) {
      return false;
    }
    final mar = pl['Mars'];
    if (mar == null || h(mar) != 10) {
      return false;
    }
    final sun = pl['Sun'];
    final jup = pl['Jupiter'];
    if (sun == null || jup == null) {
      return false;
    }
    return const [5, 9].contains(h(sun)) && const [5, 9].contains(h(jup));
  }

  Object checkTejoAgni(Ctx ctx) {
    final pl = _planets(ctx);
    if (isConjunct('Sun', 'Mars', pl)) {
      return true;
    }
    final s = pl['Sun'];
    final m = pl['Mars'];
    if (s == null || m == null) {
      return false;
    }
    return (getSign(s) - getSign(m)).abs() == 6;
  }

  Object checkVisheshaRajaGarga(Ctx ctx) {
    final pl = _planets(ctx);
    final ven = pl['Venus'];
    final mer = pl['Mercury'];
    if (ven == null || mer == null) {
      return false;
    }
    final asc = _ascSign(ctx);
    if (getHouseNumFromLagna(getSign(ven), asc) != 1) {
      return false;
    }
    if (getHouseNumFromLagna(getSign(mer), asc) != 12) {
      return false;
    }
    final sun = pl['Sun'];
    if (sun != null && getHouseNumFromLagna(getSign(sun), asc) == 12) {
      return false;
    }
    for (final m in const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu']) {
      if (!pl.containsKey(m)) {
        continue;
      }
      if (getHouseNumFromLagna(getSign(pl[m]!), asc) == 2) {
        return true;
      }
    }
    return false;
  }

  Object checkVimsatiDinaMrityu(Ctx ctx) {
    final pl = _planets(ctx);
    final rahu = pl['Rahu'];
    final moon = pl['Moon'];
    if (rahu == null || moon == null) {
      return false;
    }
    final asc = _ascSign(ctx);
    final rh = getHouseNumFromLagna(getSign(rahu), asc);
    final mh = getHouseNumFromLagna(getSign(moon), asc);
    if (rh == 1 && vimsatiGargaMoonHouses.contains(mh)) {
      return true;
    }
    if (rh == 4 && const [1, 4, 7, 10].contains(mh)) {
      return true;
    }
    if (vimsatiManasagari && rh == 4 && const [6, 8].contains(mh)) {
      return true;
    }
    if (vimsatiSaravali1081) {
      final sun = pl['Sun'];
      if (sun != null) {
        final d = pyIntMod(getSign(sun) - getSign(moon), 12) + 1;
        final trines =
            vimsatiSaravaliTrineIncludes1 ? const [1, 5, 9] : const [5, 9];
        if (trines.contains(d)) {
          return true;
        }
      }
    }
    return false;
  }

  Object checkMakuta(Ctx ctx) {
    final l9 = getHouseLord(9, _ascSign(ctx));
    final r9 = bdSign(l9, ctx);
    final js = bdSign('Jupiter', ctx);
    if (r9 == null || js == null || bdHouse('Jupiter', ctx, r9) != 9) {
      return false;
    }
    final t = pyIntMod(js + 8, 12);
    if (!bdOcc(t, ctx, bdBenefics(ctx)).any((p) => p != 'Jupiter')) {
      return false;
    }
    return bdHouse('Saturn', ctx) == 10;
  }

  Object checkSukiNadi(Ctx ctx) {
    final pl = _planets(ctx);
    final ven = pl['Venus'];
    if (ven == null || getHouseNumFromLagna(getSign(ven), _ascSign(ctx)) != 1) {
      return false;
    }
    final sat = pl['Saturn'];
    if (sat == null) {
      return false;
    }
    final rel = pyIntMod(getSign(ven) - getSign(sat), 12) + 1;
    return const [3, 7, 10].contains(rel);
  }

  int shashtyamshaIndex(double lon) {
    final sign = pyIntMod(pyInt(pyFloorDiv(lon, 30)), 12);
    final k = pyInt(pyMod(lon, 30) * 2) + 1;
    return pyIntMod(sign, 2) == 0 ? k : 61 - k;
  }

  Set<int> kruraShashtyamshaSet() {
    final src = clsOpt('krura_shashtyamsha_source');
    if (src == 'santhanam') {
      return kruraShashtyamshaOdd;
    }
    if (src == 'pd_3_5_etext') {
      return kruraShashtyamshaPd35Etext;
    }
    if (src == 'none') {
      return const <int>{};
    }
    return kruraShashtyamshaPd35;
  }

  bool isKruraShashtyamsha(double lon) {
    final krura = kruraShashtyamshaSet();
    if (krura.isEmpty) {
      return false;
    }
    final sign = pyIntMod(pyInt(pyFloorDiv(lon, 30)), 12);
    final k = pyInt(pyMod(lon, 30) * 2) + 1;
    if (pyIntMod(sign, 2) == 0) {
      return krura.contains(k);
    }
    if (clsOpt('shashtyamsha_even_sign_rule') == 'swap_nature') {
      return !krura.contains(k);
    }
    return krura.contains(61 - k);
  }

  bool? moonBeneficCls(Ctx ctx) {
    final pl = _planets(ctx);
    if (!pl.containsKey('Moon') || !pl.containsKey('Sun')) {
      return null;
    }
    final e = pyMod(pl['Moon']! - pl['Sun']!, 360);
    final mode = clsOpt('moon_nature_mode');
    bool ben;
    if (mode == 'ashtami_90') {
      ben = 90 <= e && e < 270;
    } else if (mode == 'ashtami_tithi') {
      ben = 84 <= e && e < 264;
    } else {
      ben = paksha(ctx) == 'shukla';
    }
    if (!ben && pyTruthy(clsOpt('moon_benefic_association'))) {
      final ms = getSign(pl['Moon']!);
      final nb = [
        for (final b in bf(ctx, const ['Jupiter', 'Venus', 'Mercury']))
          if (pl.containsKey(b)) b,
      ];
      if (nb.any((b) => getSign(pl[b]!) == ms) ||
          signAspectedBy(ms, pl, nb).isNotEmpty) {
        ben = true;
      }
    }
    return ben;
  }

  List<String> clsBenefics(Ctx ctx) {
    final pl = _planets(ctx);
    final out = [
      for (final b in bf(ctx, const ['Jupiter', 'Venus', 'Mercury']))
        if (pl.containsKey(b)) b,
    ];
    if (moonBeneficCls(ctx) == true) {
      out.add('Moon');
    }
    return out;
  }

  List<String> clsMalefics(Ctx ctx, {bool nodes = true}) {
    final pl = _planets(ctx);
    final out = [
      for (final m in const ['Sun', 'Mars', 'Saturn'])
        if (pl.containsKey(m)) m,
      if (nodes)
        for (final m in const ['Rahu', 'Ketu'])
          if (pl.containsKey(m)) m,
    ];
    if (pl.containsKey('Moon') && moonBeneficCls(ctx) == false) {
      out.add('Moon');
    }
    return out;
  }

  Object? paksha(Ctx ctx) {
    final fn = clsOpt('paksha_fn');
    if (fn is Object? Function(Ctx)) {
      return fn(ctx);
    }
    final pk = ctx['paksha'];
    if (pk == 'shukla' || pk == 'krishna') {
      return pk;
    }
    final pl = _planets(ctx);
    if (!pl.containsKey('Sun') || !pl.containsKey('Moon')) {
      return null;
    }
    return pyMod(pl['Moon']! - pl['Sun']!, 360) < 180 ? 'shukla' : 'krishna';
  }

  Object? clsOpt(String key) {
    if (options.containsKey(key)) {
      return options[key];
    }
    if (!arishtaDefaultOptions.containsKey(key)) {
      throw PyKeyError(key);
    }
    return arishtaDefaultOptions[key];
  }

  (List<String>, List<String>) maleficContactOnSign(
    int sign,
    Ctx ctx, {
    List<String?> exclude = const [],
  }) {
    final planets = _planets(ctx);
    const malAll = ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'];
    final malAsp = pyTruthy(clsOpt('node_aspects'))
        ? malAll
        : const ['Sun', 'Mars', 'Saturn'];
    final joined = [
      for (final m in malAll)
        if (planets.containsKey(m) &&
            !exclude.contains(m) &&
            getSign(planets[m]!) == sign)
          m,
    ];
    final asp = [
      for (final m in signAspectedBy(sign, planets, malAsp))
        if (!exclude.contains(m)) m,
    ];
    return (joined, asp);
  }

  int? houseOf(String? planet, Ctx ctx) {
    final lon = _planets(ctx)[planet];
    if (lon == null) {
      return null;
    }
    return getHouseNumFromLagna(getSign(lon), _ascSign(ctx));
  }

  bool joinedOrAspectedByAny(String? planet, List<String?> by, Ctx ctx) {
    final planets = _planets(ctx);
    if (!planets.containsKey(planet)) {
      return false;
    }
    final s = getSign(planets[planet]!);
    for (final b in by) {
      if (b == planet || !planets.containsKey(b)) {
        continue;
      }
      if (getSign(planets[b]!) == s) {
        return true;
      }
    }
    return signAspectedBy(s, planets, [
      for (final b in by)
        if (b != planet) b,
    ]).isNotEmpty;
  }

  Object pdBhavaYoga(Ctx ctx, int house) {
    final asc = _ascSign(ctx);
    final lord = getHouseLord(house, asc);
    final lordHouse =
        lord != null && lord.isNotEmpty ? houseOf(lord, ctx) : null;
    final lordClause = const [6, 8, 12].contains(lordHouse);
    final bhavaSign = pyIntMod(asc + house - 1, 12);
    final (joined, asp) = maleficContactOnSign(bhavaSign, ctx);
    final maleficClause = joined.isNotEmpty || asp.isNotEmpty;
    final formed = clsOpt('pd_bhava_mode') == 'lord_only'
        ? lordClause
        : (lordClause || maleficClause);
    if (!formed) {
      return false;
    }
    return {
      'is_formed': true,
      'pd_name': pd657Names[house],
      'bhava': house,
      'bhava_lord': lord,
      'bhava_lord_house': lordHouse,
      'lord_in_dusthana': lordClause,
      'malefics_joining': joined,
      'malefics_aspecting': asp,
      'source': 'Phaladeepika 6.57',
    };
  }

  Object checkNihsva(Ctx ctx) => pdBhavaYoga(ctx, 2);
  Object checkMrityu(Ctx ctx) => pdBhavaYoga(ctx, 3);
  Object checkKuhu(Ctx ctx) => pdBhavaYoga(ctx, 4);
  Object checkPamara(Ctx ctx) => pdBhavaYoga(ctx, 5);
  Object checkDuskrti(Ctx ctx) => pdBhavaYoga(ctx, 7);
  Object checkNirbhagya(Ctx ctx) => pdBhavaYoga(ctx, 9);
  Object checkDur(Ctx ctx) => pdBhavaYoga(ctx, 10);
  Object checkDaridraPhaladeepika(Ctx ctx) => pdBhavaYoga(ctx, 11);

  Object checkDaridra11thLord(Ctx ctx) {
    final planets = _planets(ctx);
    final asc = _ascSign(ctx);
    int? hh(String? p) => houseOf(p, ctx);
    String? lord(int h) => getHouseLord(h, asc);
    final l1 = lord(1);
    final marakas = [
      for (final m in {lord(2), lord(7)})
        if (m != null && m.isNotEmpty) m,
    ];
    const malefics = ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'];
    final benefics = bf(ctx, const ['Jupiter', 'Venus', 'Mercury', 'Moon']);
    final trikaLords = {lord(6), lord(8), lord(12)};
    final hit = <String>[];
    bool marakaTouch(String? p) => joinedOrAspectedByAny(p, marakas, ctx);

    for (final (h, v) in const [(12, '42.2'), (6, '42.3')]) {
      final lh = lord(h);
      if (planets.containsKey(l1) &&
          planets.containsKey(lh) &&
          hh(l1) == h &&
          hh(lh) == 1) {
        if (marakaTouch(l1) || marakaTouch(lh)) {
          hit.add(v);
        }
      }
    }
    if (planets.containsKey('Ketu') &&
        planets.containsKey('Moon') &&
        planets.containsKey(l1)) {
      final ks = getSign(planets['Ketu']!);
      if (ks == asc &&
          getSign(planets['Moon']!) == ks &&
          hh(l1) == 8 &&
          marakaTouch(l1)) {
        hit.add('42.4');
      }
    }
    final l2 = lord(2);
    if (planets.containsKey(l1) &&
        const [6, 8, 12].contains(hh(l1)) &&
        planets.containsKey(l2)) {
      final withMal = malefics.any(
        (m) =>
            m != l1 &&
            planets.containsKey(m) &&
            getSign(planets[m]!) == getSign(planets[l1]!),
      );
      final bool ripu;
      if (clsOpt('daridra_42_5_ripu') == 'enemy_sign') {
        ripu = getPlanetDignity(l2!, planets[l2]!) == 'Enemy';
      } else {
        ripu = hh(l2) == 6;
      }
      if (withMal &&
          (ripu || getPlanetDignity(l2!, planets[l2]!) == 'Debilitated')) {
        hit.add('42.5');
      }
    }
    if (planets.containsKey(l1)) {
      final s1 = getSign(planets[l1]!);
      final joinedTrika = trikaLords.any(
        (t) =>
            t != null &&
            t.isNotEmpty &&
            t != l1 &&
            planets.containsKey(t) &&
            getSign(planets[t]!) == s1,
      );
      if (joinedTrika) {
        final malAsp = signAspectedBy(s1, planets, [
          for (final m in malefics)
            if (m != l1) m,
        ]);
        final withSat = l1 != 'Saturn' &&
            planets.containsKey('Saturn') &&
            getSign(planets['Saturn']!) == s1;
        final benAsp = signAspectedBy(s1, planets, [
          for (final b in benefics)
            if (b != l1) b,
        ]);
        if (malAsp.isNotEmpty || withSat || benAsp.isEmpty) {
          hit.add('42.6');
        }
      }
    }
    final l5 = lord(5);
    final l9 = lord(9);
    if (planets.containsKey(l5) &&
        planets.containsKey(l9) &&
        hh(l5) == 6 &&
        hh(l9) == 12) {
      final asp5 = signAspectedBy(getSign(planets[l5]!), planets, [
        for (final m in marakas)
          if (m != l5) m,
      ]);
      final asp9 = signAspectedBy(getSign(planets[l9]!), planets, [
        for (final m in marakas)
          if (m != l9) m,
      ]);
      if (asp5.isNotEmpty || asp9.isNotEmpty) {
        hit.add('42.7');
      }
    }
    for (final m in malefics) {
      if (planets.containsKey(m) &&
          hh(m) == 1 &&
          m != lord(9) &&
          m != lord(10)) {
        if (marakaTouch(m)) {
          hit.add('42.8');
          break;
        }
      }
    }
    for (final t in trikaLords) {
      if (!planets.containsKey(t)) {
        continue;
      }
      final s = getSign(planets[t]!);
      final ls = getSignLord(s);
      if (planets.containsKey(ls) && const [6, 8, 12].contains(hh(ls))) {
        final (j, a) = maleficContactOnSign(s, ctx, exclude: [t]);
        if (j.isNotEmpty || a.isNotEmpty) {
          hit.add('42.9');
          break;
        }
      }
    }
    final d9 = _d9(ctx);
    if (d9.containsKey('Moon')) {
      final nl = getSignLord(getSign(d9['Moon']!));
      if (planets.containsKey(nl)) {
        final joined = marakas.any(
          (m) =>
              m != nl &&
              planets.containsKey(m) &&
              getSign(planets[m]!) == getSign(planets[nl]!),
        );
        if (joined || const [2, 7].contains(hh(nl))) {
          hit.add('42.10');
        }
      }
    }
    if (ctx.containsKey('asc_lon') && planets.containsKey(l1)) {
      final (d9AscSign, _) = divisional((ctx['asc_lon']! as num).toDouble(), 9);
      final nl = getSignLord(d9AscSign);
      if (planets.containsKey(nl) &&
          const [6, 8, 12].contains(hh(l1)) &&
          const [6, 8, 12].contains(hh(nl))) {
        if (marakaTouch(l1) || marakaTouch(nl)) {
          hit.add('42.11');
        }
      }
    }
    final sec = pyIntMod(asc + 1, 12);
    if (const ['Mars', 'Saturn']
        .every((p) => planets.containsKey(p) && getSign(planets[p]!) == sec)) {
      if (signAspectedBy(sec, planets, const ['Mercury']).isEmpty) {
        hit.add('42.16');
      }
    }
    if (planets.containsKey('Sun') && getSign(planets['Sun']!) == sec) {
      if (signAspectedBy(sec, planets, const ['Saturn']).isNotEmpty) {
        hit.add('42.17');
      }
    }
    if (hit.isEmpty) {
      return false;
    }
    return {
      'is_formed': true,
      'bphs_42_clauses': hit,
      'maraka_lords': [...marakas]..sort(),
    };
  }
}
