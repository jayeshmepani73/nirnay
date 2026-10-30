// Port of astrology/medical/ayurveda.py: Ayurvedic and medical astrology
// profile (tridosha, vitality, Khara Drekkana, 64th Navamsa, Kala Purusha,
// Sapta Dhatu, pathologies and dusthana houses).
// ignore_for_file: no_adjacent_strings_in_list

import '../core/constants_data.dart'
    show
        bphsDrekkanaMatrix,
        houseHealthSignifications,
        kalaPurusha,
        naturalMalefics,
        planetDoshas,
        planetaryPathologies,
        saptaDhatus,
        signLords,
        zodiacSigns;
import '../core/core.dart' show getHouseNumFromLagna, getSign;
import '../core/py_compat.dart';
import '../horoscope/aspects.dart' show getAspectsToPlanet;
import '../horoscope/divisional.dart' show d3Drekkana, d9Navamsa;
import '../strengths/combustion.dart' show isCombust;
import '../utils.dart' show getPlanetDignity;

const List<String> _grahas = [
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

List<String> _maleficAspects(String planet, Map<String, double> planets) => [
      for (final p in getAspectsToPlanet(planet, planets))
        if (naturalMalefics.contains(p)) p,
    ];

/// Classical afflictions of a vitality planet (lagna lord or Moon).
List<String> analyzeVitalityPlanet(
  String planetName,
  double lon,
  int ascSignIdx,
  double sunLon,
  Map<String, double> planets,
) {
  final afflictions = <String>[];
  final houseNum = getHouseNumFromLagna(getSign(lon), ascSignIdx);
  if (const [6, 8, 12].contains(houseNum)) {
    afflictions.add('Placed in Dusthana (${houseNum}th house)');
  }
  if (isCombust(planetName, lon, sunLon)[0] as bool) {
    afflictions.add('Combust (Burned by Sun)');
  }
  if (getPlanetDignity(planetName, lon) == 'Debilitated') {
    afflictions.add('Debilitated (Neecha)');
  }
  final mal = _maleficAspects(planetName, planets);
  if (mal.isNotEmpty) {
    afflictions.add('Aspected by Malefics (${mal.join(', ')})');
  }
  return afflictions;
}

/// Ayurvedic and medical profile of a D1 chart.
Map<String, Object?> calculateAyurvedicProfile(
  Map<String, double> planets,
  double ascDeg, [
  Map<String, double>? shadbala,
]) {
  final ascSignIdx = pyInt(ascDeg / 30);
  final lagnaLord = pyMapGet(signLords, ascSignIdx);
  final moonLon = planets['Moon'] ?? 0.0;
  final moonLord = pyMapGet(signLords, pyInt(moonLon / 30));

  String? strongest;
  if (shadbala != null && shadbala.isNotEmpty) {
    const classical = [
      'Sun',
      'Moon',
      'Mars',
      'Mercury',
      'Jupiter',
      'Venus',
      'Saturn',
    ];
    final valid = <String, double>{
      for (final p in classical)
        if (shadbala.containsKey(p)) p: shadbala[p]!,
    };
    if (valid.isNotEmpty) {
      // max(dict, key=dict.get): the first key whose value is not exceeded.
      final it = valid.entries.iterator..moveNext();
      var best = it.current;
      while (it.moveNext()) {
        if (it.current.value > best.value) {
          best = it.current;
        }
      }
      strongest = best.key;
    }
  }

  final String dominantDosha;
  if (strongest != null && strongest.isNotEmpty) {
    dominantDosha = 'Primary: ${pyMapGet(planetDoshas, strongest)} (Strongest '
        'Planet), Secondary: ${pyMapGet(planetDoshas, lagnaLord)} (Lagna Lord)';
  } else {
    dominantDosha = '${pyMapGet(planetDoshas, lagnaLord)} & '
        '${pyMapGet(planetDoshas, moonLord)}';
  }

  final sunLon = planets['Sun'] ?? 0.0;
  final llAfflictions = analyzeVitalityPlanet(
      lagnaLord, planets[lagnaLord] ?? 0.0, ascSignIdx, sunLon, planets);
  final moonAfflictions =
      analyzeVitalityPlanet('Moon', moonLon, ascSignIdx, sunLon, planets);
  var vitalityReport = 'Strong baseline immunity.';
  if (llAfflictions.isNotEmpty || moonAfflictions.isNotEmpty) {
    vitalityReport = 'Compromised immunity detected.';
  }

  final kharaDeg = pyMod(ascDeg + 210.0, 360);
  final (kharaSignIdx, _) = d3Drekkana(kharaDeg);
  final kharesh = pyMapGet(signLords, kharaSignIdx);
  var ascDrekkanaIdx = pyInt(pyMod(ascDeg, 30) / 10);
  if (ascDrekkanaIdx > 2) {
    ascDrekkanaIdx = 2;
  }
  final kharaBodyPart = pyListIndex(bphsDrekkanaMatrix[7], ascDrekkanaIdx);

  final nav64Deg = pyMod(moonLon + 210.0, 360);
  final (nav64SignIdx, _) = d9Navamsa(nav64Deg);
  final nav64Lord = pyMapGet(signLords, nav64SignIdx);

  final kala = <Map<String, Object?>>[];
  for (final name in _grahas) {
    final pSign = getSign(planets[name] ?? 0.0);
    final pHouse = getHouseNumFromLagna(pSign, ascSignIdx);
    if (const [6, 8, 12].contains(pHouse)) {
      final body = kalaPurusha[pSign] ?? const <String, String>{};
      final region = body['body_region'] ?? 'Unknown';
      kala.add({
        'planet': name,
        'sign_placement': zodiacSigns[pSign],
        'house': pHouse,
        'vulnerable_body_region': region,
        'interpretation': '$name in ${zodiacSigns[pSign]} (${pHouse}th house) '
            'creates vulnerability in the $region region.',
      });
    }
  }

  final dhatus = <Map<String, Object?>>[];
  for (final name in _grahas) {
    final pLon = planets[name] ?? 0.0;
    final pHouse = getHouseNumFromLagna(getSign(pLon), ascSignIdx);
    final dignity = getPlanetDignity(name, pLon);
    final combust = isCombust(name, pLon, sunLon)[0] as bool;
    final mal = _maleficAspects(name, planets);
    final dusthana = const [6, 8, 12].contains(pHouse);
    final afflicted =
        dusthana || dignity == 'Debilitated' || combust || mal.length >= 2;
    if (afflicted && saptaDhatus.containsKey(name)) {
      final info = saptaDhatus[name]!;
      final reasons = <String>[];
      if (dusthana) {
        reasons.add('placed in Dusthana (${pHouse}th house)');
      }
      if (dignity == 'Debilitated') {
        reasons.add('debilitated');
      }
      if (combust) {
        reasons.add('combust');
      }
      if (mal.length >= 2) {
        reasons.add('heavily aspected by malefics (${mal.join(', ')})');
      }
      dhatus.add({
        'planet': name,
        'dhatu': pyMapGet(info, 'dhatu'),
        'tissue_function': pyMapGet(info, 'tissue_function'),
        'affliction_reasons': reasons,
        'interpretation': '$name is afflicted (${reasons.join(', ')}), '
            'weakening the ${info['dhatu']} tissue. This may cause issues '
            'related to: ${info['tissue_function']}.',
      });
    }
  }

  final pathologies = <Map<String, Object?>>[];
  for (final name in _grahas) {
    final pLon = planets[name] ?? 0.0;
    final pSign = getSign(pLon);
    final pHouse = getHouseNumFromLagna(pSign, ascSignIdx);
    final dignity = getPlanetDignity(name, pLon);
    final combust = isCombust(name, pLon, sunLon)[0] as bool;
    final mal = _maleficAspects(name, planets);
    final active = const [6, 8, 12].contains(pHouse) ||
        dignity == 'Debilitated' ||
        combust;
    if (active && planetaryPathologies.containsKey(name)) {
      final patho = planetaryPathologies[name]!;
      pathologies.add({
        'planet': name,
        'placement': '${zodiacSigns[pSign]} (${pHouse}th house)',
        'dignity': dignity.isNotEmpty ? dignity : 'Normal',
        'is_combust': combust,
        'body_rulership': pyMapGet(patho, 'body_rulership'),
        'susceptible_diseases': pyMapGet(patho, 'afflicted_diseases'),
        'malefic_aspects': mal.isNotEmpty ? mal : ['None'],
      });
    }
  }

  final dusthanaHealth = <String, Object?>{};
  for (final dh in const [6, 8, 12]) {
    final dhSign = pyIntMod(ascSignIdx + dh - 1, 12);
    final dhLord = signLords[dhSign]!;
    final dhLordLon = planets[dhLord] ?? 0.0;
    final dhLordSign = getSign(dhLordLon);
    final dhLordHouse = getHouseNumFromLagna(dhLordSign, ascSignIdx);
    final dhLordDignity = getPlanetDignity(dhLord, dhLordLon);
    final occupants = [
      for (final n in _grahas)
        if (getHouseNumFromLagna(getSign(planets[n] ?? 0.0), ascSignIdx) == dh)
          n,
    ];
    dusthanaHealth['${dh}th_house'] = {
      'sign': zodiacSigns[dhSign],
      'signification': houseHealthSignifications[dh] ?? '',
      'lord': dhLord,
      'lord_placement': '${zodiacSigns[dhLordSign]} (${dhLordHouse}th house)',
      'lord_dignity': dhLordDignity.isNotEmpty ? dhLordDignity : 'Normal',
      'occupying_planets': occupants.isNotEmpty ? occupants : ['Empty'],
    };
  }

  final doshaBreakdown = <String, Object?>{
    for (final n in _grahas) n: planetDoshas[n] ?? 'Unknown',
  };

  return {
    'constitutional_dosha': {
      'lagna_lord': lagnaLord,
      'moon_lord': moonLord,
      'strongest_planet': strongest,
      'primary_dosha_makeup': dominantDosha,
      'dosha_breakdown_by_planet': doshaBreakdown,
    },
    'vitality_and_immunity': {
      'status': vitalityReport,
      'lagna_lord_afflictions':
          llAfflictions.isNotEmpty ? llAfflictions : ['None'],
      'moon_afflictions':
          moonAfflictions.isNotEmpty ? moonAfflictions : ['None'],
    },
    'bphs_critical_health_points': {
      'khara_drekkana_22nd': {
        'kharesh_lord': kharesh,
        'highly_susceptible_body_part': kharaBodyPart,
        'description': 'The 22nd Drekkana from Lagna. Its lord (Kharesh) and '
            'the body part it signifies are highly vulnerable to disease, '
            'surgery, or crisis during its periods.',
      },
      '64th_navamsa_from_moon': {
        'lord': nav64Lord,
        'description': 'The 64th Navamsa lord indicates sudden health crises, '
            'psychological trauma, or severe illness when activated by '
            'malefic transits or dashas.',
      },
    },
    'kala_purusha_anatomy': {
      'description': 'Planets placed in Dusthana houses (6th, 8th, 12th) '
          'activate disease in the body region ruled by their sign in the '
          'Kala Purusha (Cosmic Man) framework.',
      'vulnerable_regions': kala.isNotEmpty
          ? kala
          : [
              {
                'status': 'No planets in Dusthana signs — strong anatomical '
                    'resilience.',
              },
            ],
    },
    'sapta_dhatu_tissue_analysis': {
      'description': 'Each planet governs a specific bodily tissue (Dhatu). '
          'When a planet is severely afflicted (Dusthana, Debilitation, '
          'Combustion, or heavy malefic aspects), its corresponding tissue '
          'weakens.',
      'weakened_tissues': dhatus.isNotEmpty
          ? dhatus
          : [
              {'status': 'All planetary Dhatus are adequately supported.'},
            ],
    },
    'pathological_susceptibilities': {
      'description': 'Based on classical texts (BPHS, Phaladeepika, '
          'Saravali), planets placed in Dusthana houses or suffering from '
          'debilitation/combustion indicate susceptibility to specific '
          'diseases.',
      'active_pathologies': pathologies.isNotEmpty
          ? pathologies
          : [
              {
                'status': 'No major pathological indicators detected in this '
                    'chart.',
              },
            ],
    },
    'dusthana_house_health_analysis': {
      'description': 'Detailed analysis of the 6th (Disease), 8th '
          '(Chronic/Death), and 12th (Hospitalization) houses — their lords, '
          'occupants, and health implications.',
      'houses': dusthanaHealth,
    },
    'ayurvedic_advice': 'Focus on pacifying the dominant Dosha through diet '
        'and lifestyle. Extra caution is advised during the planetary periods '
        'of the Kharesh, 64th Navamsa Lord, and any planet triggering active '
        'pathologies. Consult an Ayurvedic practitioner for personalized '
        'Dosha management.',
  };
}
