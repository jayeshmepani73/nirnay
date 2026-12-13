// Port of astrology/medical/gemology.py: nine-planet Ratna Shastra profile
// (life stone, auspicious, conditional and destructive gems).
// ignore_for_file: no_adjacent_strings_in_list

import '../core/constants_data.dart'
    show
        antagonisticGems,
        gemstones,
        naturalMalefics,
        uparatnas,
        wearingRituals,
        zodiacSigns;
import '../core/core.dart' show getHouseNumFromLagna, getSign;
import '../core/py_compat.dart';
import '../horoscope/aspects.dart' show getAspectsToPlanet;
import '../strengths/combustion.dart' show isCombust;
import '../utils.dart' show getFunctionalNature, getPlanetDignity;

const List<String> _lords = [
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
  'Rahu',
  'Ketu',
];

/// Gemstone profile for every graha.
Map<String, Object?> calculateComprehensiveGemstones(
  Map<String, double> planets,
  double ascDegree,
  Map<int, String> houseLords,
) {
  final ascSignIdx = pyInt(ascDegree / 30);
  final sunLon = planets['Sun'] ?? 0.0;
  final lagnaLord = houseLords[1] ?? '';

  final lifeStone = <String, Object?>{};
  final auspicious = <String, Object?>{};
  final neutral = <String, Object?>{};
  final destructive = <String, Object?>{};
  final recommended = <String>[];
  final warnings = <String>[];

  for (final lord in _lords) {
    if (!gemstones.containsKey(lord)) {
      continue;
    }
    final gemstone = gemstones[lord]!;
    final lordLon = planets[lord] ?? 0.0;
    final lordSignIdx = getSign(lordLon);

    final functionalNature = getFunctionalNature(lord, ascSignIdx);
    final isFunctionalMalefic = functionalNature.contains('Malefic');
    final placementHouse = getHouseNumFromLagna(lordSignIdx, ascSignIdx);
    final isDusthana = const [6, 8, 12].contains(placementHouse);
    final dignity = getPlanetDignity(lord, lordLon);
    final isDebilitated = dignity == 'Debilitated';
    final combust = isCombust(lord, lordLon, sunLon)[0] as bool;
    final maleficAspects = [
      for (final p in getAspectsToPlanet(lord, planets))
        if (naturalMalefics.contains(p)) p,
    ];

    final conditions = <String>[];
    var isSafe = true;
    var overallStatus = 'Auspicious';
    final isLagnaLord = lord == lagnaLord;

    if (isFunctionalMalefic && !isLagnaLord) {
      isSafe = false;
      overallStatus = 'Destructive (DO NOT WEAR)';
      if (functionalNature.contains('Kendradhipati Dosha')) {
        conditions.add('Lord suffers from Kendradhipati Dosha '
            '($functionalNature). Wearing the gem will empower this severe '
            'dosha.');
      } else {
        conditions.add('Lord acts as a $functionalNature for this Ascendant. '
            'Strengthening a functional malefic causes adversity.');
      }
    } else if (isFunctionalMalefic && isLagnaLord) {
      overallStatus = 'Auspicious (Life Stone Exception)';
      conditions.add('Lord acts as a $functionalNature, but as the Lagna Lord '
          '(Life Stone), its gemstone is fundamentally protective for '
          'physical vitality.');
    }

    if (isDusthana) {
      isSafe = false;
      overallStatus = 'Destructive (DO NOT WEAR)';
      conditions.add('Lord is placed in a Dusthana (${placementHouse}th '
          'house). Wearing this gem will amplify suffering and obstacles.');
    }

    if (isDebilitated) {
      isSafe = false;
      overallStatus = 'Destructive (DO NOT WEAR)';
      conditions.add('Lord is Debilitated (Neecha). Strengthening a '
          'debilitated planet amplifies its most flawed and weakened traits.');
    }

    if (combust) {
      if (isSafe) {
        conditions.add('Lord is Combust (Astangata). Wearing this gem is '
            'highly recommended to restore the vitality burned away by the '
            'Sun.');
      } else {
        conditions.add('Lord is Combust (Astangata). Since the planet is also '
            'severely afflicted by other factors, the gem remains dangerous.');
      }
    }

    if (maleficAspects.isNotEmpty) {
      if (!isSafe) {
        conditions.add('Heavily afflicted by malefic aspects '
            '(${maleficAspects.join(', ')}), further compromising its ability '
            'to deliver good results.');
      } else {
        if (!const ['Rahu', 'Ketu'].contains(lord)) {
          overallStatus = 'Neutral/Conditional';
        }
        conditions.add('Aspected by malefics (${maleficAspects.join(', ')}). '
            'The gem may bring mixed results or provoke the aspecting malefic '
            'energies.');
      }
    }

    if (const ['Rahu', 'Ketu'].contains(lord) &&
        !const ['Exalted', 'Moolatrikona', 'Own'].contains(dignity)) {
      isSafe = false;
      overallStatus = 'Destructive (DO NOT WEAR)';
      conditions.add('$lord is a shadowy node without strong inherent dignity '
          'here. Wearing its stone can trigger sudden karmic upheavals.');
    }

    if (isSafe && conditions.isEmpty) {
      conditions.add('Lord is well-placed as a $functionalNature. The '
          'gemstone will naturally enhance positive significations.');
    }

    final profile = <String, Object?>{
      'gemstone': gemstone,
      'uparatnas_substitutes': uparatnas[lord] ?? <String>[],
      'functional_nature': functionalNature,
      'overall_suitability': overallStatus,
      'wearing_rituals': wearingRituals[lord] ?? <String, String>{},
      'astrological_analysis': conditions,
    };

    if (isLagnaLord) {
      lifeStone[lord] = profile;
      if (isSafe) {
        recommended.add(gemstone);
      } else {
        profile['overall_suitability'] =
            'Conditional (Lagna Lord but Afflicted)';
      }
    } else if (isSafe) {
      if (overallStatus == 'Auspicious' ||
          functionalNature.contains('Benefic')) {
        auspicious[lord] = profile;
      } else {
        neutral[lord] = profile;
      }
      recommended.add(gemstone);
    } else {
      destructive[lord] = profile;
    }
  }

  final gemKeys = gemstones.keys.toList();
  final gemValues = gemstones.values.toList();
  for (final stone in recommended) {
    final antagonistic = antagonisticGems[stone] ?? const <String>[];
    for (final other in recommended) {
      if (other != stone && antagonistic.contains(other)) {
        final p1 = gemKeys[gemValues.indexOf(stone)];
        final p2 = gemKeys[gemValues.indexOf(other)];
        warnings.add('CRITICAL WARNING: The gems $stone (for $p1) and $other '
            '(for $p2) are astrologically hostile. NEVER wear them '
            'simultaneously!');
      }
    }
  }
  final uniqueWarnings = warnings.toSet().toList();
  final ascendantName = pyListIndex(zodiacSigns, ascSignIdx);

  return {
    'ascendant_sign': ascendantName,
    '1_life_stone': lifeStone,
    '2_auspicious_benefic_stones': auspicious,
    '3_neutral_conditional_stones': neutral,
    '4_destructive_malefic_stones': destructive,
    'antagonistic_warnings': uniqueWarnings.isNotEmpty
        ? uniqueWarnings
        : [
            'Your recommended safe gemstones are mutually friendly and can be '
                'worn together.',
          ],
    'classical_rules_applied': [
      'Complete 9-Planet Profiling: Analyzed Life Stone, Benefics, Neutrals, '
          'and Malefics in depth.',
      'Uparatna Selection: Provided deeply researched substitute stones for '
          'financial accessibility.',
      'Consecration Rituals: Hardcoded exact BPHS wearing rites (Finger, '
          'Metal, Day, Mantra).',
      'Kendradhipati Dosha Rule: Natural benefics ruling Kendras become '
          'functional malefics and their stones are rejected.',
      'Dusthana Placement Rule: Gems belonging to planets placed in 6th, 8th, '
          'or 12th houses are rejected.',
      'Debilitation Rule: Gems belonging to debilitated planets are rejected.',
      'Combustion Exception: Gems belonging to safe, combust lords are '
          'promoted to restore vitality.',
    ],
  };
}
