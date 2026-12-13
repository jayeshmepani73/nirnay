// Port of astrology/jaimini/transits.py: transits counted from the Arudha
// Lagna, Karakamsha, Upapada and Amsha Lagna, and over the Jaimini trinity
// (Brahma, Rudra, Maheshwara).
import '../core/constants_data.dart' show zodiacSigns;
import '../core/py_compat.dart';
import 'engine.dart' show allArudhas, charaKarakas, getKarakamshaInfo;
import 'longevity.dart'
    show calculateBrahma, calculateMaheshwara, calculateRudra;

int getSignIndex(double lon) => pyIntMod(pyInt(lon / 30), 12);

int _houseFrom(int t, int base) => pyIntMod(t - base, 12) + 1;

/// Transits counted from the natal Arudha Lagna: Kantaka Shani, Jupiter's
/// blessing, and the Moon, Sun and nodes.
Map<String, Object?> checkArudhaLagnaTransit(
  Map<String, double> transitPlanets,
  Map<String, double> natalPlanets,
  double ascLon,
) {
  final arudhas = allArudhas(ascLon, natalPlanets);
  final alSignIdx = getSignIndex(arudhas['AL'] ?? 0.0);
  final transits = <String, Object?>{};

  for (final MapEntry(key: planet, value: lon) in transitPlanets.entries) {
    if (!const ['Saturn', 'Jupiter', 'Moon', 'Sun', 'Rahu', 'Ketu']
        .contains(planet)) {
      continue;
    }
    final h = _houseFrom(getSignIndex(lon), alSignIdx);
    final effects = <String>[];
    var isFavorable = false;

    if (planet == 'Saturn') {
      if (const [1, 4, 8, 10].contains(h)) {
        effects.add('Kantaka Shani (Transit in ${h}H from AL): Obstacles, '
            'fall in status, or intense pressure.');
        isFavorable = false;
      } else if (const [3, 6, 11, 12].contains(h)) {
        effects.add('Favorable Saturn (Transit in ${h}H from AL): Success, '
            'overcoming challenges.');
        isFavorable = true;
      }
    } else if (planet == 'Jupiter') {
      if (const [1, 4, 7, 10].contains(h)) {
        effects.add('Blessing of Jupiter (Transit in ${h}H from AL): Major '
            'expansion, increase in public trust, and prosperity.');
        isFavorable = true;
      } else if (const [6, 8, 12].contains(h)) {
        effects.add('Challenging Jupiter (Transit in ${h}H from AL): '
            'Potential loss of reputation or over-extension.');
        isFavorable = false;
      }
    } else if (planet == 'Moon') {
      if (const [5, 9, 12].contains(h)) {
        effects.add('Favorable Moon (Transit in ${h}H from AL): Fruitful '
            'emotional and material period.');
        isFavorable = true;
      } else if (h == 8) {
        effects.add('Challenging Moon (Transit in 8H from AL): Sudden damage '
            'to image or emotional turmoil.');
        isFavorable = false;
      }
    } else if (planet == 'Sun') {
      if (const [1, 5, 9].contains(h)) {
        effects.add('Sun in Trines (Transit in ${h}H from AL): Energizes the '
            'Arudha, bringing focus and authority.');
        isFavorable = true;
      } else if (h == 10) {
        effects.add('Sun in 10H from AL: Professional pressure and '
            'visibility.');
        isFavorable = true;
      }
    } else if (planet == 'Rahu') {
      if (const [3, 6, 11, 1, 5, 9].contains(h)) {
        effects.add('Rahu Transit (in ${h}H from AL): Material gains, '
            'ambition, potentially volatile success.');
        isFavorable = true;
      } else if (const [1, 2, 5, 9].contains(h)) {
        if (h == 2) {
          effects.add('Rahu in 2H from AL: Financial volatility, sudden '
              'changes in wealth.');
          isFavorable = false;
        }
      }
    } else if (planet == 'Ketu') {
      if (const [1, 5, 9].contains(h)) {
        effects.add('Ketu in Trines (Transit in ${h}H from AL): Triggers '
            'spiritual pursuits, detachment, or loss of interest in material '
            'status.');
        isFavorable = false;
      }
    }

    if (effects.isNotEmpty) {
      transits[planet] = {
        'House_From_AL': h,
        'Effects': effects,
        'Is_Favorable': isFavorable,
      };
    }
  }
  return {
    'Arudha_Lagna_Sign': zodiacSigns[alSignIdx],
    'Transits': transits,
  };
}

/// Transits counted from the Karakamsha Lagna.
Map<String, Object?> checkKarakamshaTransit(
  Map<String, double> transitPlanets,
  Map<String, double> natalPlanets,
  Map<String, double> natalD9Planets,
) {
  final klInfo = getKarakamshaInfo(natalPlanets, natalD9Planets);
  if (klInfo.isEmpty || !klInfo.containsKey('Swamsha_Sign_ID')) {
    return {'error': 'Karakamsha Lagna not found.'};
  }
  final klSignIdx = (klInfo['Swamsha_Sign_ID']! as int) - 1;
  final atmakaraka = pyMapGet(klInfo, 'Atmakaraka');
  final transits = <String, Object?>{};

  for (final MapEntry(key: planet, value: lon) in transitPlanets.entries) {
    if (!['Saturn', 'Jupiter', atmakaraka, 'Ketu', 'Rahu', 'Mars']
        .contains(planet)) {
      continue;
    }
    final h = _houseFrom(getSignIndex(lon), klSignIdx);
    final effects = <String>[];

    if (planet == 'Saturn') {
      if (const [1, 5, 9].contains(h)) {
        effects.add('Saturn Trine to KL (Transit in ${h}H): Phenomenal rise '
            'to power, soul-testing events, and major karmic trigger.');
      }
    } else if (planet == 'Jupiter') {
      if (const [1, 5, 9].contains(h)) {
        effects.add('Jupiter Trine to KL (Transit in ${h}H): Spiritual '
            'initiation, meeting a Guru, soul-level fulfillment.');
      }
    } else if (planet == atmakaraka) {
      if (h == 1) {
        effects.add('Atmakaraka transiting KL: Deep introspection, personal '
            'transformation, fulfillment of a soul desire.');
      }
    } else if (planet == 'Ketu') {
      if (h == 12) {
        effects.add('Ketu in 12H from KL: Strong indicator of spiritual '
            'liberation (Moksha) or pilgrimages.');
      }
    }

    if (h == 10 && const ['Jupiter', 'Venus', 'Mercury'].contains(planet)) {
      effects.add('Benefic $planet in 10H from KL: Siddhi (success) in '
          'career and major positive professional shifts.');
    } else if (h == 10 &&
        const ['Saturn', 'Mars', 'Rahu', 'Ketu'].contains(planet)) {
      effects.add('Malefic $planet in 10H from KL: Professional struggle or '
          'intense transformation in career.');
    }

    if ((h == 3 || h == 6) &&
        const ['Saturn', 'Mars', 'Rahu', 'Ketu'].contains(planet)) {
      effects.add('Malefic $planet in ${h}H from KL: Grants courage, '
          'overcoming enemies, success in competitive fields.');
    }

    if (effects.isNotEmpty) {
      transits[planet] = {'House_From_KL': h, 'Effects': effects};
    }
  }
  return {
    'Karakamsha_Sign': pyListIndex(zodiacSigns, klSignIdx),
    'Atmakaraka': atmakaraka,
    'Transits': transits,
  };
}

/// Transits counted from the Upapada Lagna and its 2nd house (marriage
/// timing and sustenance).
Map<String, Object?> checkUpapadaTransit(
  Map<String, double> transitPlanets,
  Map<String, double> natalPlanets,
  double ascLon,
) {
  final arudhas = allArudhas(ascLon, natalPlanets);
  final ulSignIdx = getSignIndex(arudhas['UL'] ?? 0.0);
  final dk = charaKarakas(natalPlanets)['Darakaraka'];
  final transits = <String, Object?>{};

  for (final MapEntry(key: planet, value: lon) in transitPlanets.entries) {
    if (![
      'Saturn',
      'Jupiter',
      'Mars',
      dk,
      'Venus',
      'Mercury',
      'Moon',
      'Rahu',
      'Ketu',
      'Sun',
    ].contains(planet)) {
      continue;
    }
    final h = _houseFrom(getSignIndex(lon), ulSignIdx);
    final effects = <String>[];
    var isMarriageTrigger = false;

    if (planet == 'Jupiter' && const [1, 2, 5, 9].contains(h)) {
      effects.add("Jupiter's Blessing (Transit in ${h}H from UL): Highly "
          'auspicious for marriage timing or stabilizing the union.');
      isMarriageTrigger = true;
    }
    if (planet == 'Saturn' && const [1, 5, 9].contains(h)) {
      effects.add("Saturn's Approval (Transit in ${h}H from UL): Karmic "
          'sanction for a relationship to manifest.');
      isMarriageTrigger = true;
    }
    if (planet == dk && const [1, 5, 9].contains(h)) {
      effects.add('Darakaraka Connection (Transit in ${h}H from UL): DK '
          'activating the UL, strong marriage indicator.');
      isMarriageTrigger = true;
    }
    if (h == 2) {
      if (const ['Jupiter', 'Venus', 'Mercury', 'Moon'].contains(planet)) {
        effects.add('Benefic $planet in 2H from UL: Promotes marital bliss, '
            'stability, and sustenance of the relationship.');
      } else if (const ['Saturn', 'Mars', 'Rahu', 'Ketu'].contains(planet)) {
        effects.add('Malefic $planet in 2H from UL: Potential for temporary '
            'separation, spouse health issues, or significant friction.');
      }
    }

    if (effects.isNotEmpty) {
      transits[planet] = {
        'House_From_UL': h,
        'Effects': effects,
        'Is_Marriage_Trigger': isMarriageTrigger,
      };
    }
  }
  return {
    'Upapada_Lagna_Sign': zodiacSigns[ulSignIdx],
    'Darakaraka': dk,
    'Transits': transits,
  };
}

/// Transits counted from the Amsha Lagna (the D9 ascendant sign).
Map<String, Object?> checkAmshaLagnaTransit(
  Map<String, double> transitPlanets,
  double ascLonD9,
) {
  final amshaSignIdx = getSignIndex(ascLonD9);
  final transits = <String, Object?>{};

  for (final MapEntry(key: planet, value: lon) in transitPlanets.entries) {
    if (!const ['Saturn', 'Jupiter', 'Rahu', 'Ketu'].contains(planet)) {
      continue;
    }
    final h = _houseFrom(getSignIndex(lon), amshaSignIdx);
    final effects = <String>[];

    if (h == 1) {
      effects.add('$planet in 1H from Amsha Lagna: Direct activation of core '
          'identity and physical health.');
    }
    if (planet == 'Jupiter') {
      if (const [1, 4, 7, 10, 5, 9].contains(h)) {
        effects.add('Jupiter in ${h}H from Amsha Lagna: Highly protective and '
            'auspicious, bringing growth or spiritual progress.');
      }
    } else if (planet == 'Saturn') {
      if (const [1, 4, 8, 10].contains(h)) {
        effects.add('Saturn in ${h}H from Amsha Lagna: Challenging period of '
            'significant karmic clearing.');
      }
    } else if (planet == 'Rahu') {
      if (const [1, 5, 9].contains(h)) {
        effects.add('Rahu in ${h}H from Amsha Lagna: Trine transit, can bring '
            "material 'Rajayoga' results.");
      }
    } else if (planet == 'Ketu') {
      if (const [1, 5, 9].contains(h)) {
        effects.add('Ketu in ${h}H from Amsha Lagna: Excellent for spiritual '
            'renunciation or deep research.');
      }
    }

    if (effects.isNotEmpty) {
      transits[planet] = {'House_From_Amsha': h, 'Effects': effects};
    }
  }
  return {
    'Amsha_Lagna_Sign': zodiacSigns[amshaSignIdx],
    'Transits': transits,
  };
}

bool _truthy(String? s) => s != null && s.isNotEmpty;

/// Transits over the natal signs of the Jaimini trinity: Brahma, Rudra and
/// Maheshwara.
Map<String, Object?> checkTrinityTransit(
  Map<String, double> transitPlanets,
  Map<String, double> natalPlanets,
  double ascLon, [
  String gender = 'Male',
]) {
  final karakas = charaKarakas(natalPlanets);
  final brahmaP = calculateBrahma(natalPlanets, ascLon,
      gender: gender, karakas: karakas)['planet'];
  final rudraP =
      calculateRudra(natalPlanets, ascLon, karakas: karakas)['planet'];
  final maheshwaraP =
      calculateMaheshwara(natalPlanets, karakas: karakas)['planet'];
  final transits = <String, Object?>{};

  for (final MapEntry(key: tPlanet, value: tLon) in transitPlanets.entries) {
    final tSignIdx = getSignIndex(tLon);
    final effects = <String>[];

    if (_truthy(brahmaP) && natalPlanets.containsKey(brahmaP)) {
      if (tSignIdx == getSignIndex(natalPlanets[brahmaP]!)) {
        effects.add('Transit $tPlanet is conjunct natal Brahma ($brahmaP): '
            'Activation of life creation and major new beginnings.');
      }
    }
    if (_truthy(rudraP) && natalPlanets.containsKey(rudraP)) {
      if (tSignIdx == getSignIndex(natalPlanets[rudraP]!)) {
        if (const ['Saturn', 'Mars', 'Rahu', 'Ketu'].contains(tPlanet)) {
          effects.add('Malefic $tPlanet is conjunct natal Rudra ($rudraP): '
              'Danger, destruction, or significant physical end '
              'indicators.');
        } else if (tPlanet == 'Jupiter') {
          effects.add('Jupiter is conjunct natal Rudra ($rudraP): Mitigation '
              'of destructive forces.');
        }
      }
    }
    if (_truthy(maheshwaraP) && natalPlanets.containsKey(maheshwaraP)) {
      if (tSignIdx == getSignIndex(natalPlanets[maheshwaraP]!)) {
        if (tPlanet == 'Saturn' || tPlanet == 'Ketu') {
          effects.add('$tPlanet is conjunct natal Maheshwara ($maheshwaraP): '
              'Triggers themes of soul liberation, ultimate detachment, or '
              'closure.');
        }
      }
    }

    if (effects.isNotEmpty) {
      transits[tPlanet] = effects;
    }
  }
  return {
    'Brahma': brahmaP,
    'Rudra': rudraP,
    'Maheshwara': maheshwaraP,
    'Transits': transits,
  };
}
