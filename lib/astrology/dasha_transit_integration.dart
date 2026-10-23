/// Port of `astrology/dasha_transit_integration.py`.
///
/// Dasha-transit convergence: the Activation and Enhancement principles, the
/// Saravali directive (Moon at the start of a Mahadasha, Saravali Ch. 42) and
/// the Master Integration Matrix that combines them.
library;

import 'core/constants_data.dart' show zodiacSigns;
import 'core/py_compat.dart';

/// Python `int(lon / 30)` for an `int` or `float` longitude.
int _signOf(num lon) =>
    lon is int ? pyInt(pyIntTrueDiv(lon, 30)) : pyInt((lon as double) / 30);

/// Python `a + b` keeping Python's int/float result type.
num _pyAdd(num a, num b) =>
    a is int && b is int ? a + b : a.toDouble() + b.toDouble();

class DashaTransitIntegrationEngine {
  DashaTransitIntegrationEngine(this.birthChart)
      : lagnaIdx = (birthChart.containsKey('lagna_idx')
            ? birthChart['lagna_idx']
            : 0)! as int,
        planetPositions = (birthChart.containsKey('planet_positions')
            ? birthChart['planet_positions']
            : <String, Object?>{})! as Map<String, Object?>;

  final Map<String, Object?> birthChart;
  final int lagnaIdx;
  final Map<String, Object?> planetPositions;

  num _natalLon(String planet) => planetPositions.containsKey(planet)
      ? planetPositions[planet]! as num
      : 0.0;

  Map<String, Object?> checkActivationPrinciple(
    String dashaLord,
    Map<String, num> transitPlanets,
    int targetHouse,
  ) {
    final dlNatalSign = _signOf(_natalLon(dashaLord));
    final dlHouseFromLagna = pyIntMod(dlNatalSign - lagnaIdx, 12) + 1;

    final dashaPermits = (dlHouseFromLagna == targetHouse) ||
        _checkGeneralAspect(dlHouseFromLagna, targetHouse);

    final targetSign = pyIntMod(lagnaIdx + targetHouse - 1, 12);
    var transitTrigger = false;
    final triggeringPlanets = <Object?>[];

    for (final MapEntry(key: p, value: tLon) in transitPlanets.entries) {
      final tSign = _signOf(tLon);
      if (tSign == targetSign) {
        transitTrigger = true;
        triggeringPlanets.add(p);
      }
    }

    final isActivated = dashaPermits && transitTrigger;

    return {
      'principle': 'Activation Principle',
      'dasha_lord': dashaLord,
      'dasha_permits': dashaPermits,
      'target_house': targetHouse,
      'transit_trigger': transitTrigger,
      'triggering_planets': triggeringPlanets,
      'is_activated': isActivated,
      'logic': 'Transit triggers event only if Dasha lord is connected to '
          'the target house.',
    };
  }

  Map<String, Object?> checkEnhancementPrinciple(
    String dashaLord,
    Map<String, num> transitPlanets,
  ) {
    final dlNatalSign = _signOf(_natalLon(dashaLord));

    final dlTransitLon = transitPlanets.containsKey(dashaLord)
        ? transitPlanets[dashaLord]!
        : -1.0;

    var enhancementScore = 0.0;
    final reasons = <Object?>[];

    if (dlTransitLon >= 0) {
      final dlTransitSign = _signOf(dlTransitLon);

      if (dlTransitSign == dlNatalSign) {
        enhancementScore += 0.5;
        reasons.add('$dashaLord transiting its natal sign (Dasha return).');
      }

      final houseFromLagna = pyIntMod(dlTransitSign - lagnaIdx, 12) + 1;
      if (const [1, 4, 7, 10].contains(houseFromLagna)) {
        enhancementScore += 0.5;
        reasons.add('$dashaLord transiting Kendra (${houseFromLagna}H).');
      }
    }

    final jupTLon =
        transitPlanets.containsKey('Jupiter') ? transitPlanets['Jupiter']! : -1;
    if (jupTLon >= 0) {
      final jupTSign = _signOf(jupTLon);
      if (jupTSign == dlNatalSign ||
          _checkJupiterAspect(
            pyIntMod(jupTSign - lagnaIdx, 12) + 1,
            pyIntMod(dlNatalSign - lagnaIdx, 12) + 1,
          )) {
        enhancementScore += 0.5;
        reasons
            .add('Jupiter transiting/aspecting natal Dasha Lord $dashaLord.');
      }
    }

    return {
      'principle': 'Enhancement Principle',
      'dasha_lord': dashaLord,
      'enhancement_score': pyMin(enhancementScore, 1),
      'reasons': reasons,
      'status': enhancementScore > 0 ? 'Enhanced' : 'Neutral/Weak',
    };
  }

  Map<String, Object?> evaluateSaravaliDirective(
    String dashaLord,
    num dashaStartMoonLon,
  ) {
    final dlNatalSign = _signOf(_natalLon(dashaLord));

    final moonStartSign = _signOf(dashaStartMoonLon);

    final houseFromDl = pyIntMod(moonStartSign - dlNatalSign, 12) + 1;

    const favorableHouses = [1, 3, 5, 6, 9, 10, 11];
    const challengingHouses = [8, 12];

    final isFavorable = favorableHouses.contains(houseFromDl);
    final isChallenging = challengingHouses.contains(houseFromDl);

    final String effects;
    if (isFavorable) {
      effects = 'Moon at Dasha start in ${houseFromDl}H from Dasha Lord: '
          'Auspicious, successful period.';
    } else if (isChallenging) {
      effects = 'Moon at Dasha start in ${houseFromDl}H from Dasha Lord: '
          'Period of struggles or transformations.';
    } else {
      effects = 'Moon at Dasha start in ${houseFromDl}H from Dasha Lord: '
          'Neutral/mixed results.';
    }

    return {
      'principle': 'Saravali Directive',
      'dasha_lord': dashaLord,
      'moon_start_sign': pyListIndex(zodiacSigns, moonStartSign),
      'house_from_dl': houseFromDl,
      'is_favorable': isFavorable,
      'effects': effects,
    };
  }

  Map<String, Object?> masterIntegrationMatrix(
    String dashaLord,
    Map<String, num> transitPlanets,
    num dashaStartMoonLon,
    int targetHouse,
  ) {
    final activation =
        checkActivationPrinciple(dashaLord, transitPlanets, targetHouse);
    final enhancement = checkEnhancementPrinciple(dashaLord, transitPlanets);
    final saravali = evaluateSaravaliDirective(dashaLord, dashaStartMoonLon);

    num score = 0;
    if (activation['is_activated']! as bool) {
      score = _pyAdd(score, 40);
    }
    final enhancementScore = enhancement['enhancement_score']! as double;
    if (enhancementScore > 0) {
      score = _pyAdd(score, 30 * enhancementScore);
    }
    if (saravali['is_favorable']! as bool) {
      score = _pyAdd(score, 30);
    }

    final verdict = score >= 80
        ? 'Very Strong'
        : score >= 60
            ? 'Strong'
            : score >= 40
                ? 'Moderate'
                : 'Weak';

    return {
      'matrix_name': 'Master Integration Matrix',
      'target_house': targetHouse,
      'dasha_lord': dashaLord,
      'components': {
        'activation': activation,
        'enhancement': enhancement,
        'saravali_imprint': saravali,
      },
      'overall_score': score,
      'verdict': verdict,
      'summary': 'Integration Score: ${pyStr(score)}/100. Verdict: $verdict '
          'indication for events related to house $targetHouse.',
    };
  }

  bool _checkGeneralAspect(int fromHouse, int toHouse) {
    final diff = pyIntMod(toHouse - fromHouse + 12, 12);
    return diff == 6;
  }

  bool _checkJupiterAspect(int fromHouse, int toHouse) {
    final diff = pyIntMod(toHouse - fromHouse + 12, 12);
    return const [0, 4, 6, 8].contains(diff);
  }
}
