// Port of astrology/satyacharya/engine.py: the Satyacharya birth star
// (stronger of the Moon and the lagna lord), planetary rays, and gross
// longevity by the Satyacharya method (longitude / 200).
import '../core/constants_data.dart'
    show exaltationSigns, shadbalaGrahas, signLords;
import '../core/core.dart' show getSign;
import '../core/py_compat.dart';
import '../dasha/mudda.dart' show getNakshatraInfo;
import '../horoscope/divisional.dart' show divisional;
import '../rashmi/engine.dart' show calculateRashmiSystems;
import '../strengths/shadbala.dart' show ShadbalaCalculator;

/// The seed nakshatra for Satyacharya dasha: the Moon's when the Moon's
/// shadbala exceeds the lagna lord's, otherwise the lagna's (ties go to
/// the lagna).
Map<String, Object?> determineSatyacharyaBirthStar(
  Map<String, double> planets,
  double ascendant,
  ShadbalaCalculator shadbalaCalc,
) {
  final (totals, _) = shadbalaCalc.calculateAll();
  final moonBala = totals['Moon'] ?? 0.0;
  final lagnaLord = pyMapGet(signLords, getSign(ascendant));
  final lagnaLordBala = totals[lagnaLord] ?? 0.0;

  final String winner;
  final double sourceLon;
  final String strengthDesc;
  if (moonBala > lagnaLordBala) {
    winner = 'Moon';
    sourceLon = pyMapGet(planets, 'Moon');
    strengthDesc = 'Moon (${pyFormatF(moonBala, 2)}) > Lagna Lord $lagnaLord '
        '(${pyFormatF(lagnaLordBala, 2)})';
  } else {
    winner = 'Lagna';
    sourceLon = ascendant;
    strengthDesc = 'Lagna Lord $lagnaLord (${pyFormatF(lagnaLordBala, 2)}) '
        '>= Moon (${pyFormatF(moonBala, 2)})';
  }

  final (nakName, pada, lord) = getNakshatraInfo(sourceLon);
  return {
    'method': 'Satyacharya Strength Comparison',
    'winner': winner,
    'description': strengthDesc,
    'seed_nakshatra': nakName,
    'seed_pada': pada,
    'seed_lord': lord,
    'seed_longitude': sourceLon,
    'moon_shadbala': moonBala,
    'lagna_lord': lagnaLord,
    'lagna_lord_shadbala': lagnaLordBala,
  };
}

/// Planetary rays: `rays`, `total_rays` and `interpretation` follow
/// Parashara; every text's rule is under `systems`. [ascendant] is not used
/// by the ray counts.
Map<String, Object?> calculateRashmi(
  Map<String, double> planets,
  double ascendant, [
  Map<String, Object?>? planetaryStates,
]) {
  final systems = calculateRashmiSystems(planets, planetaryStates);
  final parashara = systems['parashara']! as Map<String, Object?>;
  return {
    'rays': parashara['rays'],
    'total_rays': parashara['total_rays'],
    'interpretation': parashara['reading'],
    'systems': systems,
  };
}

/// Gross longevity (before reductions) by the Satyacharya method: years =
/// longitude in arc-minutes / 200, tripled when exalted or retrograde,
/// doubled when vargottama or in its own sign, navamsa or drekkana.
Map<String, Object?> calculateSatyacharyaLongevity(
  Map<String, double> planets,
  double ascendant, [
  Map<String, Object?>? planetaryStates,
  Map<String, Map<String, double>>? vargaCharts,
]) {
  final contributions = <String, Object?>{};
  var totalYears = 0.0;

  for (final p in [...shadbalaGrahas, 'Ascendant']) {
    final double lon;
    Object? isRetro;
    if (p == 'Ascendant') {
      lon = ascendant;
      isRetro = false;
    } else {
      lon = pyMapGet(planets, p);
      final state = planetaryStates != null && planetaryStates.isNotEmpty
          ? (planetaryStates[p] ?? const <String, Object?>{})
              as Map<String, Object?>
          : const <String, Object?>{};
      isRetro =
          state.containsKey('is_retrograde') ? state['is_retrograde'] : false;
    }

    final baseYears = lon * 60.0 / 200.0;
    var multiplier = 1.0;
    final details = <String>[];

    final signIdx = getSign(lon);
    if (exaltationSigns[p] == signIdx) {
      multiplier = 3.0;
      details.add('Exalted (x3)');
    } else if (pyTruthy(isRetro)) {
      multiplier = 3.0;
      details.add('Retrograde (x3)');
    }

    if (multiplier < 3.0) {
      final (d9S, _) = divisional(lon, 9);
      final isVarg = d9S == signIdx;
      final isOwnD1 = pyMapGet(signLords, signIdx) == p;
      final isOwnD9 = pyMapGet(signLords, d9S) == p;
      final (d3S, _) = divisional(lon, 3);
      final isOwnD3 = pyMapGet(signLords, d3S) == p;
      if (isVarg) {
        multiplier = 2.0;
        details.add('Vargottama (x2)');
      } else if (isOwnD1) {
        multiplier = 2.0;
        details.add('Own Sign (x2)');
      } else if (isOwnD9) {
        multiplier = 2.0;
        details.add('Own Navamsa (x2)');
      } else if (isOwnD3) {
        multiplier = 2.0;
        details.add('Own Drekkana (x2)');
      }
    }

    final finalYears = baseYears * multiplier;
    contributions[p] = {
      'longitude': lon,
      'base_years': baseYears,
      'multiplier': pyInt(multiplier),
      'details': details.isNotEmpty ? details.join(', ') : 'Normal',
      'final_years': finalYears,
    };
    totalYears += finalYears;
  }

  return {
    'contributions': contributions,
    'total_gross_years': totalYears,
    'note':
        'Gross years before Harana (Reductions). Satyacharya Method (Lon/200).',
  };
}
