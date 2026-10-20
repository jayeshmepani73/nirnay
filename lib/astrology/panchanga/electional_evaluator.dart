// Constants GENERATED from astrology `astrology/panchanga/electional_evaluator.py` by tool/astrology_parity/gen_class_constants.
/// Port of `astrology/panchanga/electional_evaluator.py`, in progress: only the class constants that
/// `astrology/utils.py` reads are ported so far. The rest of the class is
/// tracked in docs/PORTING_TRACKER.md.
// ignore_for_file: constant_identifier_names
library;

abstract final class ElectionalEvaluator {
  static const Map<int, Map<String, String>> PANCHAKA_TYPES =
      <int, Map<String, String>>{
    1: <String, String>{
      'name': 'Mrityu',
      'english': 'Death',
      'severity': 'critical',
    },
    2: <String, String>{
      'name': 'Agni',
      'english': 'Fire',
      'severity': 'high',
    },
    3: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none',
    },
    4: <String, String>{
      'name': 'Raja',
      'english': 'King',
      'severity': 'medium',
    },
    5: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none',
    },
    6: <String, String>{
      'name': 'Chora',
      'english': 'Thief',
      'severity': 'high',
    },
    7: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none',
    },
    8: <String, String>{
      'name': 'Roga',
      'english': 'Disease',
      'severity': 'high',
    },
    9: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none',
    },
    0: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none',
    },
  };

  static const Map<int, List<int>> DAGDHA_TITHI_MAP = <int, List<int>>{
    0: <int>[
      12,
      17,
      22,
    ],
    1: <int>[
      7,
      27,
    ],
    2: <int>[
      2,
      25,
    ],
    3: <int>[
      10,
      15,
      20,
    ],
    4: <int>[
      5,
      23,
    ],
    5: <int>[
      1,
      26,
    ],
    6: <int>[
      11,
      16,
      21,
    ],
    7: <int>[
      6,
      28,
    ],
    8: <int>[
      3,
      24,
    ],
    9: <int>[
      9,
      14,
      19,
    ],
    10: <int>[
      4,
      29,
    ],
    11: <int>[
      8,
      13,
      18,
      30,
    ],
  };

  static const Map<String, List<int>> BHADRA_ABODES = <String, List<int>>{
    'earth': <int>[
      3,
      4,
      10,
      11,
    ],
    'heaven': <int>[
      0,
      1,
      2,
      9,
    ],
    'underworld': <int>[
      5,
      6,
      7,
      8,
    ],
  };
}
