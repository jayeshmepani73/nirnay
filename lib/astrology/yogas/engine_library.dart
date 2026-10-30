// The catalog dispatcher, the verify_chart loop and the last two checks
// ported from astrology/yogas/engine.py (Trimurti per BPHS 36.35-36 and
// Bhu Dhana).
part of 'engine.dart';

extension Library on YogaVerifier {
  /// Main entry point: the yogas of the loaded catalog that form for this
  /// chart. Held names are skipped (and listed in [YogaVerifier.notEvaluated])
  /// unless `yoga_options["allow_unsourced_rules"]` asks for them.
  List<Map<String, Object?>> verifyChart(
    Map<String, double> planets,
    double ascLon, {
    Map<String, double>? allBodies,
    Map<String, double>? specialLagnas,
    Map<String, Map<String, double>>? externalCharts,
    Map<String, double>? arudhas,
    Map<String, Map<String, Object?>>? planetaryStates,
    String chartType = 'D1',
    Map<String, Object?>? yogaOptions,
  }) {
    final results = <Map<String, Object?>>[];
    final ctx = buildContext(
      planets,
      ascLon,
      allBodies: allBodies,
      specialLagnas: specialLagnas,
      externalCharts: externalCharts,
      arudhas: arudhas,
      planetaryStates: planetaryStates,
      chartType: chartType,
      yogaOptions: yogaOptions,
    );
    notEvaluated = [];
    kemadrumaDetail = null;
    for (final raw in yogas) {
      final yogaDef = raw! as Map<String, Object?>;
      final name = yogaDef['name'] as String?;
      final held = unsourcedRules.contains(pyLower(pyStrip(name ?? '')));
      if (held &&
          !unsourcedRequested(
            name,
            ctx['yoga_options']! as Map<String, Object?>,
          )) {
        notEvaluated.add({'name': name, 'status': notEvaluatedNoSource});
        continue;
      }
      ctx['_bd_strength_basis'] = <String?, Object?>{};
      var checkRes = checkLibrary(name, ctx);
      if (pyTruthy(checkRes) &&
          (ctx['_bd_strength_basis']! as Map<String?, Object?>)
              .values
              .contains('dignity_fallback')) {
        if (checkRes is! Map<String, Object?>) {
          checkRes = <String, Object?>{'is_formed': true};
        }
        checkRes = <String, Object?>{
          ...checkRes,
          'provisional': true,
          'strength_basis': 'dignity_fallback',
        };
      }
      if (pyTruthy(checkRes)) {
        var formatted = checkRes is Map<String, Object?>
            ? formatResult(yogaDef, ctx, strengthInfo: checkRes)
            : formatResult(yogaDef, ctx);
        if (held) {
          formatted = markExperimental(yogaDef, formatted);
        }
        results.add(formatted);
      }
    }
    return results;
  }

  /// BPHS 36.35-36 (Santhanam: three separate yogas): Hari = benefics in the
  /// 2nd, 12th and 8th from the 2nd lord; Hara = benefics in the 4th, 9th
  /// and 8th from the 7th lord; Brahma = benefics in the 4th, 10th and 11th
  /// from the lagna lord. Each listed house must hold at least one natural
  /// benefic. Option harihara_school "raman": Hari needs the 2nd and the
  /// 8th or 12th; Hara = Jupiter, Moon, Mercury in the 4th, 9th, 8th from
  /// the 7th lord; Brahma = Sun, Venus, Mars in the 4th, 10th, 11th from
  /// the lagna lord.
  Object checkTrimurtiBphs(Ctx ctx) {
    final opts = bdOpts(ctx);
    final asc = _ascSign(ctx);
    final raman = const ['raman', 'jataka_parijata']
        .contains(_get(opts, 'harihara_school'));
    final formed = <String>[];

    bool benIn(int ref, int h) =>
        bdOcc(pyIntMod(ref + h - 1, 12), ctx, bdBenefics(ctx)).isNotEmpty;

    final r2 = bdSign(getHouseLord(2, asc), ctx);
    if (r2 != null) {
      if (raman) {
        if (benIn(r2, 2) && (benIn(r2, 12) || benIn(r2, 8))) {
          formed.add('Hari');
        }
      } else if (const [2, 12, 8].every((h) => benIn(r2, h))) {
        formed.add('Hari');
      }
    }
    final r7 = bdSign(getHouseLord(7, asc), ctx);
    if (r7 != null) {
      if (raman) {
        const trio = [('Jupiter', 4), ('Moon', 9), ('Mercury', 8)];
        if (trio.every((t) => bdHouse(t.$1, ctx, r7) == t.$2)) {
          formed.add('Hara');
        }
      } else if (const [4, 9, 8].every((h) => benIn(r7, h))) {
        formed.add('Hara');
      }
    }
    final r1 = bdSign(getHouseLord(1, asc), ctx);
    if (r1 != null) {
      if (raman) {
        const trio = [('Sun', 4), ('Venus', 10), ('Mars', 11)];
        if (trio.every((t) => bdHouse(t.$1, ctx, r1) == t.$2)) {
          formed.add('Brahma');
        }
      } else if (const [4, 10, 11].every((h) => benIn(r1, h))) {
        formed.add('Brahma');
      }
    }
    if (formed.isEmpty) {
      return false;
    }
    return <String, Object?>{
      'is_formed': true,
      'formed': formed,
      'source': 'BPHS 36.35-36',
    };
  }

  /// DB rule: Venus conjunct Rahu (Bhrigu Nandi Nadi, unverified).
  bool checkBhuDhana(Ctx ctx) => bdConj('Venus', 'Rahu', ctx);

  /// Dispatches a catalog yoga name to its check. Unknown names are not
  /// formed.
  Object? checkLibrary(String? name, Ctx ctx) {
    if (name == null || name.isEmpty) {
      return false;
    }
    final n = pyStrip(pyLower(name));
    if (n == 'adhi yoga') {
      return checkAdhiYoga(ctx);
    }
    if (n == 'amala') {
      return checkAmala(ctx);
    }
    if (n == 'amitayu yoga') {
      return checkAmitayu(ctx);
    }
    if (n == 'amsavatara yoga') {
      return checkAmsavatara(ctx);
    }
    if (n == 'anapha yoga') {
      return checkAnapha(ctx);
    }
    if (n == 'ardhachandra') {
      return checkArdhachandra(ctx);
    }
    if (n == 'asubha yoga') {
      return checkAsubha(ctx);
    }
    if (n == 'bhadra dosha') {
      return checkBhadraDosha(ctx);
    }
    if (n == 'bhadra yoga') {
      return checkBhadra(ctx);
    }
    if (n == 'bheri yoga') {
      return checkBheri(ctx);
    }
    if (n == 'brahma (trimurti)') {
      return checkBrahmaTrimurti(ctx);
    }
    if (n == 'budhaditya') {
      return checkBudhaditya(ctx);
    }
    if (n == 'chakra') {
      return checkChakra(ctx);
    }
    if (n == 'chamara') {
      return checkChamara(ctx);
    }
    if (n == 'chandra mangala yoga') {
      return checkChandraMangala(ctx);
    }
    if (n == 'chapa') {
      return checkChapa(ctx);
    }
    if (n == 'chatra') {
      return checkChatra(ctx);
    }
    if (n == 'danda') {
      return checkDanda(ctx);
    }
    if (n == 'daridra yoga') {
      return checkDaridra11thLord(ctx);
    }
    if (n == 'devendra yoga') {
      return checkDevendra(ctx);
    }
    if (n == 'dharma-karmadhipati') {
      return checkDharmaKarmadhipati(ctx);
    }
    if (n == 'durudhara') {
      return checkDurudhara(ctx);
    }
    if (n == 'gada') {
      return checkGada(ctx);
    }
    if (n == 'gaja-kesari') {
      return checkGajaKesari(ctx);
    }
    if (n == 'gola') {
      return checkGola(ctx);
    }
    if (n == 'goluka pravrajya yoga') {
      return checkGolukaPravrajya(ctx);
    }
    if (n == 'gulika dosha') {
      return checkGulikaDosha(ctx);
    }
    if (n == 'hala') {
      return checkHala(ctx);
    }
    if (n == 'hamsa pravrajya yoga') {
      return checkHamsaPravrajya(ctx);
    }
    if (n == 'hamsa yoga') {
      return checkHamsa(ctx);
    }
    if (n == 'hara yoga' || n == 'hara yoga (specific)') {
      // "hara yoga (specific)" is a legacy name for the BPHS Hara check.
      return checkHaraBphs(ctx);
    }
    if (n == 'hari (trimurti)' || n == 'hari yoga (specific)') {
      // "hari yoga (specific)" is a legacy name for the BPHS Hari check.
      return checkHariTrimurti(ctx);
    }
    if (n == 'harihara brahma yoga') {
      return checkTrimurtiBphs(ctx);
    }
    if (n == 'kahala yoga') {
      return checkKahala(ctx);
    }
    if (n == 'kalanidhi yoga') {
      return checkKalanidhi(ctx);
    }
    if (n == 'kalpadruma yoga') {
      return checkKalpadruma(ctx);
    }
    if (n == 'kamala') {
      return checkKamala(ctx);
    }
    if (n == 'kedara yoga') {
      return checkKedara(ctx);
    }
    if (n == 'kemadruma yoga') {
      return checkKemadruma(ctx);
    }
    if (n == 'kendra/kona rajayoga') {
      return checkKendraKonaRajayoga(ctx);
    }
    if (n == 'khadga') {
      return checkKhadga(ctx);
    }
    if (n == 'koota') {
      return checkKoota(ctx);
    }
    if (n == 'kurma yoga') {
      return checkKurma(ctx);
    }
    if (n == 'kusuma yoga') {
      return checkKusuma(ctx);
    }
    if (n == 'kuta yoga') {
      return checkKoota(ctx);
    }
    if (n == 'lagnadhi yoga') {
      return checkLagnadhi(ctx);
    }
    if (n == 'lakshmi yoga') {
      return checkLakshmi(ctx);
    }
    if (n == 'maala') {
      return checkMaala(ctx);
    }
    if (n == 'mahabhagya') {
      return checkMahabhagya(ctx);
    }
    if (n == 'makuta yoga') {
      return checkMakuta(ctx);
    }
    if (n == 'malavya yoga') {
      return checkMalavya(ctx);
    }
    if (n == 'matsya yoga') {
      return checkMatsya(ctx);
    }
    if (n == 'mridanga') {
      return checkMridanga(ctx);
    }
    if (n == 'muni ayu yoga') {
      return checkMuniAyu(ctx);
    }
    if (n == 'musala') {
      return checkMusala(ctx);
    }
    if (n == 'nala') {
      return checkNala(ctx);
    }
    if (n == 'nauka') {
      return checkNauka(ctx);
    }
    if (n == 'neechabhanga') {
      return checkNeechabhanga(ctx);
    }
    if (n == 'parijata yoga') {
      return checkParijataYoga(ctx);
    }
    if (n == 'parvata yoga') {
      return checkParvata(ctx);
    }
    if (n == 'pasha yoga') {
      return checkPasha(ctx);
    }
    if (n == 'rajju') {
      return checkRajju(ctx);
    }
    if (n == 'ruchaka yoga') {
      return checkRuchaka(ctx);
    }
    if (n == 'sakata') {
      return checkSakata(ctx);
    }
    if (n == 'samudra') {
      return checkSamudra(ctx);
    }
    if (n == 'sara') {
      return checkSara(ctx);
    }
    if (n == 'sarada yoga') {
      return checkSarada(ctx);
    }
    if (n == 'sarpa') {
      return checkSarpa(ctx);
    }
    if (n == 'sasa yoga') {
      return checkSasa(ctx);
    }
    if (n == 'shakata yoga') {
      return checkShakata(ctx);
    }
    if (n == 'shakti') {
      return checkShakti(ctx);
    }
    if (n == 'shakti pravrajya yoga') {
      return checkShaktiPravrajya(ctx);
    }
    if (n == 'shankha yoga') {
      return checkShankha(ctx);
    }
    if (n == 'shoola yoga (arishta)') {
      return checkShoolaArishta(ctx);
    }
    if (n == 'shoola yoga (nabhasa)') {
      return checkSoola(ctx);
    }
    if (n == 'srikantha yoga') {
      return checkSrikantha(ctx);
    }
    if (n == 'srinatha yoga') {
      return checkSrinatha(ctx);
    }
    if (n == 'sringataka') {
      return checkSringataka(ctx);
    }
    if (n == 'subha yoga') {
      return checkSubha(ctx);
    }
    if (n == 'sunapha yoga') {
      return checkSunapha(ctx);
    }
    if (n == 'ubhayachari') {
      return checkUbhayachari(ctx);
    }
    if (n == 'vajra') {
      return checkVajra(ctx);
    }
    if (n == 'vajra yoga (parashara)') {
      return checkVajra(ctx);
    }
    if (n == 'vapi') {
      return checkVapi(ctx);
    }
    if (n == 'vasi') {
      return checkVasi(ctx);
    }
    if (n == 'veena yoga') {
      return checkVallaki(ctx);
    }
    if (n == 'vesi yoga') {
      return checkVesi(ctx);
    }
    if (const {'vibhuka', 'vibhuka yoga'}.contains(n)) {
      return checkVibhuka(ctx);
    }
    if (n == 'vihaga') {
      return checkVihaga(ctx);
    }
    if (n == 'virinchi yoga') {
      return checkVirinchi(ctx);
    }
    if (n == 'vishnu') {
      return checkVishnu(ctx);
    }
    if (n == 'yava') {
      return checkYava(ctx);
    }
    if (n == 'yuga yoga') {
      return checkYuga(ctx);
    }
    if (n == 'yupa') {
      return checkYupa(ctx);
    }
    if (n == 'daridra yoga (phaladeepika)') {
      return checkDaridraPhaladeepika(ctx);
    }
    if (n == 'dur yoga') {
      return checkDur(ctx);
    }
    if (n == 'duskrti yoga') {
      return checkDuskrti(ctx);
    }
    if (n == 'harsha yoga') {
      return checkViparitaNamed(6, ctx);
    }
    if (n == 'kuhu yoga') {
      return checkKuhu(ctx);
    }
    if (n == 'nirbhagya yoga') {
      return checkNirbhagya(ctx);
    }
    if (n == 'pamara yoga') {
      return checkPamara(ctx);
    }
    if (n == 'sarala yoga') {
      return checkViparitaNamed(8, ctx);
    }
    if (n == 'vimala yoga') {
      return checkViparitaNamed(12, ctx);
    }
    if (n == 'parijata yoga (parashara)') {
      return checkParijataClassic(ctx);
    }
    if (n == 'vasumati yoga') {
      return checkVasumatiYoga(ctx);
    }
    if (n == 'ardhargala') {
      return checkArdhargala(ctx);
    }
    if (n == 'jaimini ayu yoga') {
      return checkJaiminiAyu(ctx);
    }
    if (n == 'jaimini daridra yoga') {
      return checkJaiminiDaridra(ctx);
    }
    if (n == 'jaimini kemadruma yoga') {
      return checkJaiminiKemadruma(ctx);
    }
    if (n == 'jaimini rajayoga') {
      return checkJaiminiRajayoga(ctx);
    }
    if (n == 'jaimini rajayoga (ak-amk)') {
      return checkJaiminiAkAmk(ctx);
    }
    if (n == 'jaimini rajayoga (ak-dk)') {
      return checkJaiminiAkDk(ctx);
    }
    if (n == 'jaimini rajayoga (ak-pk)') {
      return checkJaiminiAkPk(ctx);
    }
    if (n == 'jaimini rajayoga (amk-pk)') {
      return checkJaiminiAmkPk(ctx);
    }
    if (n == 'karakamsa-guru krishi yoga') {
      return checkKarakamsaGuruKrishi(ctx);
    }
    if (n == 'maheshwara yoga') {
      return false; // a significator, not a yoga; get_maheshwara remains
    }
    if (n == 'padargala') {
      return checkPadargala(ctx);
    }
    if (n == 'parajata yoga') {
      return checkParajata(ctx);
    }
    if (n == 'parama raja yoga (jaimini)') {
      return checkParamaRaja(ctx);
    }
    if (n == 'poornargala') {
      return checkPoornargala(ctx);
    }
    if (n == 'senadhipa yoga') {
      return checkSenadhipa(ctx);
    }
    if (n == 'sreemanta yoga') {
      return checkSreemanta(ctx);
    }
    if (n == 'subhargala') {
      return checkSubhargala(ctx);
    }
    if (n == 'tripadargala') {
      return checkTripadargala(ctx);
    }
    if (n == 'upapada yoga') {
      return checkUpapada(ctx);
    }
    if (n == 'vahan yoga (jaimini)') {
      return checkVahan(ctx);
    }
    if (n == 'paramparagat vivah yoga') {
      return checkParamparagatVivah(ctx);
    }

    // New Tajika Yogas
    if (n == 'ikkabala yoga') {
      return tajikaCanonical(ctx, 'ikkavala');
    }
    if (n == 'induvara yoga') {
      return tajikaCanonical(ctx, 'induvara');
    }
    if (n == 'ithasala yoga') {
      return tajikaCanonical(ctx, 'itthasala');
    }
    if (n == 'isharafa yoga') {
      return tajikaCanonical(ctx, 'isarapha');
    }
    if (n == 'nakta yoga') {
      return tajikaCanonical(ctx, 'nakta');
    }
    if (n == 'yamaya yoga') {
      return tajikaCanonical(ctx, 'yamaya');
    }
    if (n == 'manau yoga') {
      return tajikaCanonical(ctx, 'manau');
    }
    if (n == 'kamboola yoga') {
      return tajikaCanonical(ctx, 'kamboola');
    }
    if (n == 'gairi-kamboola yoga') {
      return tajikaCanonical(ctx, 'gairi_kamboola');
    }
    if (n == 'khallasara yoga') {
      return tajikaCanonical(ctx, 'khallasara');
    }
    if (n == 'rudda yoga') {
      return tajikaCanonical(ctx, 'radda');
    }
    if (n == 'duphali-kuttha yoga') {
      return tajikaCanonical(ctx, 'duhphali_kuttha');
    }
    if (n == 'dutthottha-davira yoga') {
      return tajikaCanonical(ctx, 'dutthottha_davira');
    }
    if (n == 'tambira yoga') {
      return tajikaCanonical(ctx, 'tambira');
    }
    if (n == 'kuttha yoga') {
      return tajikaCanonical(ctx, 'kuttha');
    }
    if (n == 'durpaha yoga') {
      return tajikaCanonical(ctx, 'duruhpha');
    }

    // New Phaladeepika Yogas
    if (n == 'dhenu yoga') {
      return checkDhenu(ctx);
    }
    if (n == 'saurya yoga') {
      return checkSaurya(ctx);
    }
    if (n == 'jaladhi yoga') {
      return checkJaladhi(ctx);
    }
    if (n == 'astra yoga') {
      return checkAstra(ctx);
    }
    if (n == 'kama yoga') {
      return checkKama(ctx);
    }
    if (n == 'asura yoga') {
      return checkAsura(ctx);
    }
    if (n == 'khyati yoga') {
      return checkKhyati(ctx);
    }
    if (n == 'subhakartari yoga') {
      return checkSubhakartari(ctx);
    }
    if (n == 'nīhśva (nissva) yoga') {
      return checkNihsva(ctx);
    }
    if (n == 'mrityu (mṛti) yoga') {
      return checkMrityu(ctx);
    }
    if (n == 'rashmi yoga') {
      return checkRashmiYoga(ctx);
    }
    if (n == 'satkalatra yoga') {
      return checkSatkalatraYoga(ctx);
    }
    if (n == 'subharya yoga') {
      return checkSubharyaYoga(ctx);
    }
    if (n == 'bhu dhana yoga') {
      return checkBhuDhana(ctx);
    }
    if (n == 'brahmanda buddhi yoga') {
      return checkBrahmandaBuddhi(ctx);
    }
    if (n == 'brihat dhana yoga') {
      return checkBrihatDhana(ctx);
    }
    if (n == 'chandra mouleeswara yoga') {
      return checkChandraMouleeswara(ctx);
    }
    if (n == 'dattatreya yoga') {
      return checkDattatreya(ctx);
    }
    if (n == 'dharma-karma yoga (saptarishi)') {
      return checkDharmaKarmaSaptarishi(ctx);
    }
    if (n == 'dharma-karmadhipati yoga (bhrigu)') {
      return checkDharmaKarmadhipatiBhrigu(ctx);
    }
    if (n == 'guru gangadhara yoga') {
      return checkGuruGangadhara(ctx);
    }
    if (n == 'guru-chandra yoga') {
      return checkGuruChandra(ctx);
    }
    if (n == 'kantaka yoga (nadi)') {
      return checkKantakaNadi(ctx);
    }
    if (n == 'sanjeevani yoga') {
      return checkSanjeevani(ctx);
    }
    if (n == 'saraswati yoga (nadi)') {
      return checkSaraswatiNadi(ctx);
    }
    if (n == 'sharada yoga') {
      return checkSharada(ctx);
    }
    if (n == 'shrapit yoga') {
      return checkShrapit(ctx);
    }
    if (n == 'sivaraja yoga') {
      return checkSivaraja(ctx);
    }
    if (n == 'suki nadi yoga') {
      return checkSukiNadi(ctx);
    }
    if (n == 'tejo agni yoga') {
      return checkTejoAgni(ctx);
    }
    if (n == 'ashta lakshmi yoga') {
      return checkAshtaLakshmi(ctx);
    }
    if (n == 'suka nadi — housing deprivation, rule 60') {
      return checkSukaHousingDeprivation(ctx);
    }
    if (n == 'suka nadi — residence ownership, rule 61') {
      return checkSukaResidenceOwnership(ctx);
    }
    if (n == 'venus-node raja yoga' || n == 'suka nadi — raja yoga, rule 16') {
      // "venus-node raja yoga" is a deprecated alias of Śuka rule 16.
      return checkVenusNodeRaja(ctx);
    }
    if (n == 'arishta bhanga (kendra-shubha)') {
      return checkArishtaBhangaKendraShubha(ctx);
    }
    if (n == 'arishta yoga (garga - mars/jupiter exchange)') {
      return checkGargaArishtaMarsJup(ctx);
    }
    if (n == 'arishta yoga (garga - rahu/moon)') {
      return checkGargaArishtaRahuMoon(ctx);
    }
    if (n == 'chatra yoga (garga)') {
      return checkChatraGarga(ctx);
    }
    if (n == 'dhana yoga (garga - saturn/mars/moon/sun)') {
      return checkGargaDhana4planets(ctx);
    }
    if (n == 'garga mula raja yoga') {
      return checkGargaMulaRaja(ctx);
    }
    if (n == 'rajayoga (garga - jupiter lagna, venus 12th)') {
      return checkGargaRajaJupVen12(ctx);
    }
    if (n == 'rajayoga (garga - jupiter in 8th, venus in 3rd)') {
      return checkGargaRajaJup8Ven3(ctx);
    }
    if (n == 'rajayoga (garga - libra lagna specific)') {
      return checkGargaRajaLibra(ctx);
    }
    if (n == 'rajayoga (garga - moon & mercury in gemini 9th)') {
      return checkGargaRajaMoonMerGem9(ctx);
    }
    if (n == 'rajayoga (garga - moon/saturn 2nd, jupiter aries)') {
      return checkGargaRajaMoonSat2JupAri(ctx);
    }
    if (n == 'rajayoga (garga - saturn 6th libra)') {
      return checkGargaRajaSat6Libra(ctx);
    }
    if (n == 'rajayoga (garga - sun in 9th leo)') {
      return checkGargaRajaSun9Leo(ctx);
    }
    if (n == 'rajayoga (garga - venus/jupiter/moon pisces)') {
      return checkGargaRajaVenJupMoonPisces(ctx);
    }
    if (n == 'shashta-varsha mrityu yoga') {
      return checkShashtaVarshaMrityu(ctx);
    }
    if (n == 'shubha yoga (garga - jiva lagna)') {
      return checkGargaShubhaJivaLagna(ctx);
    }
    if (n == 'sthira-rashi raja yoga' || n == 'garga hora — statement 39') {
      // "sthira-rashi raja yoga" is a deprecated alias of the Garga statement.
      return checkSthiraRashiRaja(ctx);
    }
    if (n == 'surya-vyaya daridra yoga (garga)') {
      return checkSuryaVyayaDaridraGarga(ctx);
    }
    if (n == 'vimsati-dina mrityu yoga') {
      return checkVimsatiDinaMrityu(ctx);
    }
    if (n == 'vishesha raja yoga (garga)') {
      return checkVisheshaRajaGarga(ctx);
    }
    if (n == 'chandratreya yoga') {
      return checkChandratreya(ctx);
    }
    if (n == 'pushkala yoga (bharadvaja)') {
      return checkPushkalaBharadvaja(ctx);
    }
    if (n == 'brihaspati raja yoga') {
      return checkBrihaspatiRaja(ctx);
    }
    if (n == 'gurumangala yoga') {
      return checkGurumangala(ctx);
    }
    if (n == 'kaal sarp yoga') {
      return checkKaalsarp(ctx);
    }
    if (n == 'dhana-karma yoga') {
      return checkKashyapaDhana(ctx);
    }
    if (const {'dharma-karma yoga', 'dharma-karma yoga (kashyapa)'}
        .contains(n)) {
      return checkKashyapaDharmaKarma(ctx);
    }
    if (n == 'jivatma yoga') {
      return checkJivatma(ctx);
    }
    if (n == 'karma-klesha yoga') {
      return checkKarmaKlesha(ctx);
    }
    if (n == 'pitra-dosha yoga (kashyapa)') {
      return checkKashyapaPitraDosha(ctx);
    }
    if (n == 'pitra-matra yoga') {
      return checkPitraMatra(ctx);
    }
    if (n == 'bahistree yoga') {
      return checkBahistree(ctx);
    }
    if (n == 'brahmaloka yoga') {
      return checkBrahmaloka(ctx);
    }
    if (n == 'devaloka yoga') {
      return checkDevalokaYoga(ctx);
    }
    if (n == 'gopura yoga') {
      return checkGopuraYoga(ctx);
    }
    if (n == 'paravata yoga') {
      return checkParavataLomasa(ctx);
    }
    if (n == 'parijata yoga (lomasa)') {
      return checkParijataLomasa(ctx);
    }
    if (n == 'shakravahana yoga') {
      return checkShakravahana(ctx);
    }
    if (n == 'shridhama yoga') {
      return checkShridhama(ctx);
    }
    if (n == 'simhasana yoga') {
      return checkSimhasanaYoga(ctx);
    }
    if (n == 'kamala yoga (saunaka)') {
      return checkKamala(ctx);
    }
    if (n == 'vajra yoga (saunaka)') {
      return checkVajra(ctx);
    }
    if (n == 'gauri yoga') {
      return checkGauri(ctx);
    }
    if (n == 'lakshmi-narayana yoga') {
      return checkLakshmiNarayana(ctx);
    }
    if (n == 'karmadhipati yoga') {
      return checkKarmadhipati(ctx);
    }
    if (n == 'bhagya yoga') {
      return checkBhagyaYoga(ctx);
    }
    if (n == 'vidya yoga') {
      return checkVidyaYoga(ctx);
    }
    if (n == 'indra yoga') {
      return checkIndraYoga(ctx);
    }
    if (n == 'shakra yoga') {
      return checkShakraYoga(ctx);
    }
    if (n == 'vishwa yoga') {
      return checkVishwaYoga(ctx);
    }
    if (n == 'kala yoga') {
      return checkKalaYoga(ctx);
    }
    if (n == 'subhapada yoga') {
      return checkSubhapada(ctx);
    }
    if (n == 'narayana yoga') {
      return checkNarayanaAngular(ctx);
    }
    if (n == 'shiva yoga') {
      return checkShivaYogaRaj(ctx);
    }
    if (n == 'brahma yoga (specific)') {
      return checkBrahmaSpecific(ctx);
    }

    return false;
  }
}
