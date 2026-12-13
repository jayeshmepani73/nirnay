// Port of astrology/mundane/vastu.py: Ayadi Shadvarga and the Vastu Purusha
// Mandala plot analysis. Inputs keep Python int/float typing (num).

import '../core/constants_data.dart'
    show
        brahmaCenter,
        entranceAuspiciousness,
        innerDeities13,
        marmaPoints,
        nakshatraNames,
        outerDeities32,
        roomPlacementRules,
        vastuPurushaGridZones;
import '../core/py_compat.dart';

/// Python `a % m` for int or float `a`.
num _mod(num a, int m) =>
    a is int ? pyIntMod(a, m) : pyMod(a.toDouble(), m.toDouble());

int _int(num v) => v is int ? v : pyInt(v.toDouble());

/// Ayadi Shadvarga from the perimeter of the mother wall.
Map<String, Object?> calculateAyadiVargas(num length, num width) {
  final perimeter = 2 * (length + width);
  final area = length * width;

  num rem(num val, int mod) {
    final res = _mod(val, mod);
    return res == 0 ? mod : res;
  }

  final aya = rem(perimeter * 8, 12);
  final vyaya = rem(perimeter * 9, 10);
  final yoni = rem(perimeter * 3, 8);
  final nak = rem(perimeter * 8, 27);
  final vara = rem(perimeter * 9, 7);
  final tithi = rem(perimeter * 9, 30);
  final amsa = rem(perimeter * 6, 9);

  const yoniNames = {
    1: 'Dhvaja (East)',
    2: 'Dhuma (South-East)',
    3: 'Simha (South)',
    4: 'Shvana (South-West)',
    5: 'Vrisha (West)',
    6: 'Khara (North-West)',
    7: 'Gaja (North)',
    8: 'Kaka (North-East)',
  };
  const varaNames = {
    1: 'Sunday',
    2: 'Monday',
    3: 'Tuesday',
    4: 'Wednesday',
    5: 'Thursday',
    6: 'Friday',
    7: 'Saturday',
  };
  const amsaNames = {
    1: 'Taskara (Thief)',
    2: 'Bhukti (Enjoyment)',
    3: 'Shakti (Power)',
    4: 'Sampat (Wealth)',
    5: 'Dhana (Money)',
    6: 'Vriddhi (Growth)',
    7: 'Sukha (Hapiness)',
    8: 'Vibhuti (Glorious)',
    9: 'Labha (Gain)',
  };

  final yi = _int(yoni);
  final odd = pyIntMod(yi, 2) != 0;
  return {
    'input_dimensions': <String, Object?>{
      'length': length,
      'width': width,
      'perimeter': perimeter,
      'area': area,
    },
    'formula_results': <String, Object?>{
      'aaya': <String, Object?>{'value': aya, 'desc': 'Income/Inflow'},
      'vyaya': <String, Object?>{'value': vyaya, 'desc': 'Expenditure/Outflow'},
      'yoni': <String, Object?>{
        'index': yi,
        'name': yoniNames[yi],
        'nature':
            const [1, 3, 5, 7].contains(yi) ? 'Auspicious' : 'Inauspicious',
      },
      'nakshatra': <String, Object?>{
        'index': _int(nak),
        'name': nakshatraNames[pyIntMod(_int(nak - 1), 27)],
      },
      'vara': <String, Object?>{
        'index': _int(vara),
        'name': varaNames[_int(vara)]
      },
      'tithi': <String, Object?>{'index': _int(tithi)},
      'amsa': <String, Object?>{
        'index': _int(amsa),
        'name': amsaNames[_int(amsa)]
      },
    },
    'analysis': <String, Object?>{
      'is_benefit_positive': aya > vyaya,
      'yoni_status': odd ? 'Auspicious' : 'Inauspicious',
      'overall_suitability': aya > vyaya && odd ? 'High' : 'Low',
    },
  };
}

/// Vastu Purusha Mandala (9x9 padas) analysis for a plot.
Map<String, Object?> calculateVastuPurushaAnalysis(
  num plotWidth,
  num plotLength, [
  String entranceDirection = 'E',
]) {
  final w = plotWidth;
  final length = plotLength;
  final padaW = w / 9.0;
  final padaL = length / 9.0;
  final bxs = 3 * padaW;
  final bxe = 6 * padaW;
  final bys = 3 * padaL;
  final bye = 6 * padaL;
  final brahmaArea = (bxe - bxs) * (bye - bys);

  final marma = <String, Object?>{};
  for (final e in marmaPoints.entries) {
    final (fx, fy) = e.value['fraction']! as (double, double);
    marma[e.key] = <String, Object?>{
      'x': fx * length,
      'y': fy * w,
      'severity': e.value['severity'],
    };
  }

  final entrance = entranceAuspiciousness[entranceDirection] ??
      const <String, Object>{
        'overall': 'Unknown',
        'best_padas': <Object>[],
        'deity': 'Unknown',
      };

  final total = w * length;
  if (total == 0) {
    throw PyZeroDivisionError('float division by zero');
  }
  return {
    'source': 'Mānasāra / Mayamata / Matsya Purāṇa',
    'plot': <String, Object?>{
      'width': w,
      'length': length,
      'total_area': total,
      'pada_width': padaW,
      'pada_length': padaL,
      'total_padas': 81,
      'grid': '9×9 Paramasaayika Mandala',
    },
    'brahmasthan': <String, Object?>{
      'description': brahmaCenter,
      'x_range': '${pyStr(bxs)} to ${pyStr(bxe)}',
      'y_range': '${pyStr(bys)} to ${pyStr(bye)}',
      'area': brahmaArea,
      'area_percentage': (brahmaArea / total) * 100,
      'rule': 'MUST remain open — no pillars, walls, stairs, or toilets',
    },
    'deity_zones': vastuPurushaGridZones,
    'total_deities': 45,
    'outer_deities_32': outerDeities32,
    'inner_deities_13': innerDeities13,
    'marma_points': marma,
    'entrance_analysis': <String, Object?>{
      'direction': entranceDirection,
      'auspiciousness': entrance['overall'],
      'presiding_deity': entrance['deity'],
      'recommended_padas': entrance['best_padas'],
    },
    'room_placement': roomPlacementRules,
    'vastu_purusha_orientation': const <String, Object?>{
      'head': 'NE (Ishanya)',
      'right_arm': 'SE (Agneya)',
      'left_arm': 'NW (Vayavya)',
      'feet': 'SW (Nairutya)',
      'navel': 'Center (Brahmasthan)',
    },
  };
}
