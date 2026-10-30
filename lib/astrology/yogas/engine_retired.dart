// Yoga checks ported from astrology dc50701 that astrology 733e3fd no longer
// defines (or, for Parajata, defines later in the module with a different
// rule, ported as checkParajata; the earlier rule is kept here as
// checkParajataRetired). They are kept unchanged here so no ported code is
// lost; YogaVerifier no longer calls them, and they are not part of the
// parity suite against 733e3fd.
part of 'engine.dart';

extension RetiredYogaChecks on YogaVerifier {
  static const _rCore = [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ];

  bool checkNabhasaSankhya(String name, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final occupiedSigns = <int>{
      for (final p in _rCore)
        if (pl.containsKey(p)) getSign(pl[p]!),
    };
    final count = occupiedSigns.length;
    final n = pyLower(name);
    if (n.contains('gola')) {
      return count == 1;
    }
    if (n.contains('yuga')) {
      return count == 2;
    }
    if (n.contains('sula') || n.contains('shoola')) {
      return count == 3;
    }
    if (n.contains('kedara')) {
      return count == 4;
    }
    if (n.contains('pasha')) {
      return count == 5;
    }
    if (n.contains('damini')) {
      return count == 6;
    }
    if (n.contains('vallaki') || n.contains('veena')) {
      return count == 7;
    }
    return false;
  }

  bool checkNabhasaAshraya(String name, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final signs = [
      for (final p in _rCore)
        if (pl.containsKey(p)) getSign(pl[p]!),
    ];
    if (signs.isEmpty) {
      return false;
    }
    // Case-sensitive, as in Python.
    if (name.contains('rajju')) {
      return signs.every(checkMovable);
    }
    if (name.contains('musala')) {
      return signs.every(checkFixed);
    }
    if (name.contains('nala')) {
      return signs.every(checkDual);
    }
    return false;
  }

  bool checkNabhasaDala(String name, Map<String, Object?> ctx) {
    const kendras = kendraHouses;
    final beneficsInKendra = <String>[];
    final maleficsInKendra = <String>[];
    final pl = _planets(ctx);

    for (final MapEntry(key: p, value: lon) in pl.entries) {
      if (!planetsList.contains(p)) {
        continue;
      }
      if (p == 'Rahu' || p == 'Ketu') {
        continue;
      }
      final h = getHouseNumFromLagna(getSign(lon), _ascSign(ctx));
      if (kendras.contains(h)) {
        if (naturalBenefics.contains(p)) {
          beneficsInKendra.add(p);
        }
        if (naturalMalefics.contains(p)) {
          maleficsInKendra.add(p);
        }
      }
    }

    for (final node in const ['Rahu', 'Ketu']) {
      if (pl.containsKey(node)) {
        final h = getHouseNumFromLagna(getSign(pl[node]!), _ascSign(ctx));
        if (kendras.contains(h)) {
          maleficsInKendra.add(node);
        }
      }
    }

    final nLower = pyLower(name);

    if (nLower.contains('mala')) {
      return beneficsInKendra.isNotEmpty && maleficsInKendra.isEmpty;
    }
    if (nLower.contains('sarpa')) {
      return maleficsInKendra.isNotEmpty && beneficsInKendra.isEmpty;
    }
    return false;
  }

  bool checkNabhasaAkriti(String name, Map<String, Object?> ctx) {
    final occupied = getOccupiedHouses(ctx);
    bool sub(Set<int> s) => s.containsAll(occupied);
    final n = pyLower(name);
    if (n.contains('gada')) {
      return sub({1, 4, 7, 10});
    }
    if (n.contains('sakata')) {
      return sub({1, 7});
    }
    if (n.contains('vihaga')) {
      return sub({4, 10});
    }
    if (n.contains('sringataka')) {
      return sub({1, 5, 9});
    }
    if (n.contains('hala')) {
      return sub({2, 6, 10}) || sub({3, 7, 11}) || sub({4, 8, 12});
    }
    if (n.contains('kamala')) {
      return occupied.containsAll({1, 4, 7, 10});
    }
    if (n.contains('vapi')) {
      return sub({2, 5, 8, 11}) || sub({3, 6, 9, 12});
    }
    if (n.contains('yupa')) {
      return sub({1, 2, 3, 4});
    }
    if (n.contains('shara') || n.contains('arrow')) {
      return sub({4, 5, 6, 7});
    }
    if (n.contains('shakti')) {
      return sub({7, 8, 9, 10});
    }
    if (n.contains('danda')) {
      return sub({10, 11, 12, 1});
    }
    if (n.contains('nauka')) {
      return _setEquals(occupied, {1, 2, 3, 4, 5, 6, 7});
    }
    if (n.contains('koota')) {
      return _setEquals(occupied, {4, 5, 6, 7, 8, 9, 10});
    }
    if (n.contains('chatra')) {
      return _setEquals(occupied, {7, 8, 9, 10, 11, 12, 1});
    }
    if (n.contains('chapa')) {
      return _setEquals(occupied, {10, 11, 12, 1, 2, 3, 4});
    }
    if (n.contains('chakra')) {
      return sub({1, 3, 5, 7, 9, 11});
    }
    if (n.contains('samudra')) {
      return sub({2, 4, 6, 8, 10, 12});
    }
    return false;
  }

  bool _rIsStrong(String? planetName, Map<String, Object?> ctx) {
    final lon = _planets(ctx)[planetName];
    if (lon == null || lon == 0.0) {
      return false;
    }
    final dig = getPlanetDignity(planetName!, lon);
    return const ['Exalted', 'Own', 'Moolatrikona'].contains(dig);
  }

  double? _rLonOf(String? p, Map<String, Object?> ctx) {
    final lon = _planets(ctx)[p];
    return lon == null || lon == 0.0 ? null : lon;
  }

  int _rHouseOf(double lon, Map<String, Object?> ctx) =>
      getHouseNumFromLagna(getSign(lon), _ascSign(ctx));

  /// Whether Jupiter's sign sees sign [s] (same sign or 5/7/9 from it).
  bool? _rJupiterSees(int s, Map<String, Object?> ctx) {
    final jup = _rLonOf('Jupiter', ctx);
    if (jup == null) {
      return null;
    }
    final dist = pyIntMod(s - getSign(jup), 12) + 1;
    return const [1, 5, 7, 9].contains(dist);
  }

  bool checkGouri(Map<String, Object?> ctx) {
    final mon = _rLonOf('Moon', ctx);
    if (mon == null) {
      return false;
    }
    if (!_rIsStrong('Moon', ctx)) {
      return false;
    }
    final s = getSign(mon);
    final h = getHouseNumFromLagna(s, _ascSign(ctx));
    if (!(checkKendra(h) || checkTrikona(h))) {
      return false;
    }
    return _rJupiterSees(s, ctx) ?? false;
  }

  bool checkSaraswati(Map<String, Object?> ctx) {
    const validHouses = [1, 2, 4, 5, 7, 9, 10];
    final pl = _planets(ctx);
    for (final p in const ['Mercury', 'Jupiter', 'Venus']) {
      if (!pl.containsKey(p)) {
        return false;
      }
      if (!validHouses.contains(_rHouseOf(pl[p]!, ctx))) {
        return false;
      }
    }
    return true;
  }

  bool checkBudhaAditya(Map<String, Object?> ctx) =>
      isConjunct('Sun', 'Mercury', _planets(ctx));

  bool checkGuruMangala(Map<String, Object?> ctx) =>
      isConjunct('Jupiter', 'Mars', _planets(ctx));

  bool checkParajataRetired(Map<String, Object?> ctx) {
    final k = ctx['karakas'] as Map<String, String>?;
    if (k == null || k.isEmpty) {
      return false;
    }
    final ak = k['Atmakaraka'];
    if (ak == null || ak.isEmpty) {
      return false;
    }
    if (naturalMaleficsWithoutNodes.contains(ak)) {
      return false;
    }
    final charts = pyMapGet(ctx, 'charts')! as Map<String, Map<String, double>>;
    final d9Ak = (charts['D9'] ?? const <String, double>{})[ak];
    if (d9Ak == null) {
      return false;
    }
    final karakamsa = pyInt(d9Ak / 30);

    final planetsInKk = [
      for (final MapEntry(key: p, value: lon) in _planets(ctx).entries)
        if (getSign(lon) == karakamsa) p,
    ];
    if (planetsInKk.isEmpty) {
      return false;
    }
    const benefics = {'Jupiter', 'Venus', 'Mercury', 'Moon'};
    for (final p in planetsInKk) {
      if (benefics.contains(p)) {
        return false;
      }
    }
    final jup = _rLonOf('Jupiter', ctx);
    if (jup != null) {
      final dig = getPlanetDignity('Jupiter', jup);
      if (const ['Exalted', 'Own', 'Moolatrikona'].contains(dig)) {
        return false;
      }
    }
    return true;
  }

  bool checkParivartana(String name, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final owners = <String, String?>{};
    const signLordsLocal = <int, String>{
      0: 'Mars',
      1: 'Venus',
      2: 'Mercury',
      3: 'Moon',
      4: 'Sun',
      5: 'Mercury',
      6: 'Venus',
      7: 'Mars',
      8: 'Jupiter',
      9: 'Saturn',
      10: 'Saturn',
      11: 'Jupiter',
    };
    for (final p in _rCore) {
      if (!pl.containsKey(p)) {
        continue;
      }
      owners[p] = signLordsLocal[getSign(pl[p]!)];
    }

    for (final p1 in _rCore) {
      final lord1 = owners[p1];
      if (lord1 == null || lord1.isEmpty) {
        continue;
      }
      final p2 = lord1;
      if (p2 == p1) {
        continue;
      }
      if (!owners.containsKey(p2)) {
        continue;
      }
      final lord2 = owners[p2];
      if (lord2 == p1) {
        final h1 = _rHouseOf(pl[p1]!, ctx);
        final h2 = _rHouseOf(pl[p2]!, ctx);
        const khalaHouse = [3];
        final isDainya =
            dusthanaHouses.contains(h1) || dusthanaHouses.contains(h2);
        final isKhala = khalaHouse.contains(h1) || khalaHouse.contains(h2);
        final isMaha = !(isDainya || isKhala);
        final n = pyLower(name);
        if (n.contains('dainya') && isDainya) {
          return true;
        }
        if (n.contains('khala') && isKhala) {
          return true;
        }
        if (n.contains('maha') && isMaha) {
          return true;
        }
        if (n.contains('parivartana') || n.contains('parivartan')) {
          return true;
        }
      }
    }
    return false;
  }

  bool checkChatussagara(Map<String, Object?> ctx) =>
      getOccupiedHouses(ctx).containsAll(const {1, 4, 7, 10});

  bool checkRajalakshana(Map<String, Object?> ctx) {
    final cond1 = _rHasBeneficInHouse(2, ctx) &&
        _rHasBeneficInHouse(4, ctx) &&
        _rHasBeneficInHouse(5, ctx);
    if (cond1) {
      return true;
    }
    final l10 = getHouseLord(10, _ascSign(ctx));
    if (!_rIsStrong(l10, ctx)) {
      return false;
    }
    var isAssoc = false;
    for (final ben in naturalBenefics) {
      if (ben == l10) {
        continue;
      }
      // _rIsStrong(l10) held, so l10 names a planet in the chart.
      if (isConjunct(l10!, ben, _planets(ctx))) {
        isAssoc = true;
        break;
      }
    }
    return isAssoc;
  }

  bool checkHarihara(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final l2 = getHouseLord(2, _ascSign(ctx));
    if (l2 != null && l2.isNotEmpty && pl.containsKey(l2)) {
      final l2S = getSign(pl[l2]!);
      var hasBen812 = false;
      for (final b in naturalBenefics) {
        if (!pl.containsKey(b)) {
          continue;
        }
        final hRel = pyIntMod(getSign(pl[b]!) - l2S, 12) + 1;
        if (hRel == 8 || hRel == 12) {
          hasBen812 = true;
          break;
        }
      }
      if (hasBen812) {
        return true;
      }
    }
    final l7 = getHouseLord(7, _ascSign(ctx));
    if (l7 != null && l7.isNotEmpty && pl.containsKey(l7)) {
      final l7S = getSign(pl[l7]!);
      for (final tp in const ['Jupiter', 'Moon', 'Mercury']) {
        if (!pl.containsKey(tp)) {
          continue;
        }
        final hRel = pyIntMod(getSign(pl[tp]!) - l7S, 12) + 1;
        if (const [4, 8, 9].contains(hRel)) {
          return true;
        }
      }
    }
    return false;
  }

  bool _rHasBeneficInHouse(int houseNum, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    for (final p in naturalBenefics) {
      if (!pl.containsKey(p)) {
        continue;
      }
      if (_rHouseOf(pl[p]!, ctx) == houseNum) {
        return true;
      }
    }
    return false;
  }

  static const _rTrimurtiBenefics = ['Jupiter', 'Venus', 'Mercury', 'Moon'];

  bool _rTrimurti(int lordHouse, List<int> targets, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final l = getHouseLord(lordHouse, _ascSign(ctx));
    if (l == null || l.isEmpty || !pl.containsKey(l)) {
      return false;
    }
    final lSign = getSign(pl[l]!);
    for (final h in targets) {
      final target = pyIntMod(lSign + h - 1, 12);
      var hasBenefic = false;
      for (final b in _rTrimurtiBenefics) {
        if (pl.containsKey(b) && getSign(pl[b]!) == target) {
          hasBenefic = true;
          break;
        }
      }
      if (!hasBenefic) {
        return false;
      }
    }
    return true;
  }

  bool checkBrahmaTrimurti(Map<String, Object?> ctx) =>
      _rTrimurti(1, const [4, 10, 11], ctx);

  bool checkHariTrimurti(Map<String, Object?> ctx) =>
      _rTrimurti(2, const [2, 8, 12], ctx);

  bool checkHara(Map<String, Object?> ctx) =>
      _rTrimurti(7, const [4, 8, 9], ctx);

  bool checkBhriguMangala(Map<String, Object?> ctx) {
    final mars = _rLonOf('Mars', ctx);
    final venus = _rLonOf('Venus', ctx);
    if (mars == null || venus == null) {
      return false;
    }
    return getSign(mars) == getSign(venus);
  }

  bool checkMala(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    for (final b in _rTrimurtiBenefics) {
      if (pl.containsKey(b)) {
        if (!kendraHouses.contains(_rHouseOf(pl[b]!, ctx))) {
          return false;
        }
      }
    }
    return true;
  }

  bool checkSiva(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final l5 = getHouseLord(5, asc);
    final l9 = getHouseLord(9, asc);
    final l10 = getHouseLord(10, asc);
    if (!(l5 != null &&
        l5.isNotEmpty &&
        l9 != null &&
        l9.isNotEmpty &&
        l10 != null &&
        l10.isNotEmpty)) {
      return false;
    }
    if (!(pl.containsKey(l5) && pl.containsKey(l9) && pl.containsKey(l10))) {
      return false;
    }
    if (_rHouseOf(pl[l5]!, ctx) != 9) {
      return false;
    }
    final l9Lon = pl[l9]!;
    final l9House = _rHouseOf(l9Lon, ctx);
    final l9Deg = getPlanetDignity(l9, l9Lon);
    if (!(l9House == 10 || l9Deg == 'Exalted')) {
      return false;
    }
    if (_rHouseOf(pl[l10]!, ctx) != 5) {
      return false;
    }
    return true;
  }

  bool checkGargaMoonMercuryGemini(Map<String, Object?> ctx) {
    final mon = _rLonOf('Moon', ctx);
    final mer = _rLonOf('Mercury', ctx);
    if (mon == null || mer == null) {
      return false;
    }
    if (getSign(mon) != 2 || getSign(mer) != 2) {
      return false;
    }
    return _rHouseOf(mon, ctx) == 9;
  }

  bool _rGargaSingle(String p, int sign, int house, Map<String, Object?> ctx) {
    final lon = _rLonOf(p, ctx);
    if (lon == null) {
      return false;
    }
    if (getSign(lon) != sign) {
      return false;
    }
    return _rHouseOf(lon, ctx) == house;
  }

  bool checkGargaSunLeo(Map<String, Object?> ctx) =>
      _rGargaSingle('Sun', 4, 9, ctx);

  bool checkGargaSaturnLibra(Map<String, Object?> ctx) =>
      _rGargaSingle('Saturn', 6, 6, ctx);
}
