// GENERATED from astrology `astrology/constants.py` by tool/astrology_parity/py_to_dart_data.py. Do not edit.
/// Data port of `astrology.constants`.
///
/// Centralized constants for the Astrology & Astronomy Engine.
library;

import 'constants.dart' show LalKitabRemedy;

const List<String> zodiacSigns = <String>[
  'Aries',
  'Taurus',
  'Gemini',
  'Cancer',
  'Leo',
  'Virgo',
  'Libra',
  'Scorpio',
  'Sagittarius',
  'Capricorn',
  'Aquarius',
  'Pisces',
];

const List<int> oddSigns = <int>[
  0,
  2,
  4,
  6,
  8,
  10,
];

const List<int> evenSigns = <int>[
  1,
  3,
  5,
  7,
  9,
  11,
];

const List<int> movableSigns = <int>[
  0,
  3,
  6,
  9,
];

const List<int> fixedSigns = <int>[
  1,
  4,
  7,
  10,
];

const List<int> dualSigns = <int>[
  2,
  5,
  8,
  11,
];

const List<String> planetsList = <String>[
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

const List<String> nakshatraLords = <String>[
  'Ketu',
  'Venus',
  'Sun',
  'Moon',
  'Mars',
  'Rahu',
  'Jupiter',
  'Saturn',
  'Mercury',
  'Ketu',
  'Venus',
  'Sun',
  'Moon',
  'Mars',
  'Rahu',
  'Jupiter',
  'Saturn',
  'Mercury',
  'Ketu',
  'Venus',
  'Sun',
  'Moon',
  'Mars',
  'Rahu',
  'Jupiter',
  'Saturn',
  'Mercury',
];

const List<String> nakshatras28 = <String>[
  'Ashvini',
  'Bharani',
  'Krittika',
  'Rohini',
  'Mrigashirsha',
  'Ardra',
  'Punarvasu',
  'Pushya',
  'Ashlesha',
  'Magha',
  'Purva Phalguni',
  'Uttara Phalguni',
  'Hasta',
  'Chitra',
  'Swati',
  'Vishakha',
  'Anuradha',
  'Jyeshtha',
  'Mula',
  'Purvashadha',
  'Uttarashadha',
  'Abhijit',
  'Shravana',
  'Dhanishta',
  'Shatabhisha',
  'Purva Bhadrapada',
  'Uttara Bhadrapada',
  'Revati',
];

const Map<String, String> sbcVowels = <String, String>{
  'NE': 'A',
  'SE': 'I',
  'SW': 'U',
  'NW': 'E',
};

const Map<String, List<String>> sbcConsonants = <String, List<String>>{
  'East': <String>[
    'Bha',
    'Ma',
    'Da',
    'Tha',
    'Ta',
  ],
  'South': <String>[
    'Na',
    'Ya',
    'Ra',
    'La',
    'Va',
  ],
  'West': <String>[
    'Sha',
    'Sa',
    'Sa',
    'Ha',
    'Sa',
  ],
  'North': <String>[
    'Ksha',
    'Tra',
    'Gya',
    'Gha',
    'Nya',
  ],
};

const Map<int, String> signLords = <int, String>{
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

const List<String> naturalBenefics = <String>[
  'Jupiter',
  'Venus',
  'Moon',
  'Mercury',
];

const List<String> naturalMalefics = <String>[
  'Sun',
  'Mars',
  'Saturn',
  'Rahu',
  'Ketu',
];

const List<String> naturalMaleficsWithoutNodes = <String>[
  'Sun',
  'Mars',
  'Saturn',
];

const Map<String, int> planetaryRays = <String, int>{
  'Sun': 30,
  'Moon': 16,
  'Mars': 6,
  'Mercury': 8,
  'Jupiter': 10,
  'Venus': 12,
  'Saturn': 1,
};

const Map<String, double> combustionOrbs = <String, double>{
  'Moon': 12.0,
  'Mars': 17.0,
  'Mercury': 14.0,
  'Jupiter': 11.0,
  'Venus': 10.0,
  'Saturn': 15.0,
};

const Map<String, double> combustionOrbsRetro = <String, double>{
  'Mercury': 12.0,
  'Venus': 8.0,
};

const Map<String, int> exaltationSigns = <String, int>{
  'Sun': 0,
  'Moon': 1,
  'Mars': 9,
  'Mercury': 5,
  'Jupiter': 3,
  'Venus': 11,
  'Saturn': 6,
  'Rahu': 2,
  'Ketu': 8,
};

const Map<String, int> debilitationSigns = <String, int>{
  'Sun': 6,
  'Moon': 7,
  'Mars': 3,
  'Mercury': 11,
  'Jupiter': 9,
  'Venus': 5,
  'Saturn': 0,
  'Rahu': 7,
  'Ketu': 1,
};

const Map<String, (int, int, int)> moolatrikonaRanges =
    <String, (int, int, int)>{
  'Sun': (4, 0, 20),
  'Moon': (1, 3, 30),
  'Mars': (0, 0, 12),
  'Mercury': (5, 16, 20),
  'Jupiter': (8, 0, 10),
  'Venus': (6, 0, 15),
  'Saturn': (10, 0, 20),
};

const List<int> moolatrikonaSigns = <int>[
  4,
  1,
  0,
  5,
  8,
  6,
  10,
];

const Map<String, List<int>> aspectRules = <String, List<int>>{
  'Sun': <int>[
    7,
  ],
  'Moon': <int>[
    7,
  ],
  'Mercury': <int>[
    7,
  ],
  'Venus': <int>[
    7,
  ],
  'Mars': <int>[
    4,
    7,
    8,
  ],
  'Jupiter': <int>[
    5,
    7,
    9,
  ],
  'Saturn': <int>[
    3,
    7,
    10,
  ],
  'Rahu': <int>[
    5,
    7,
    9,
  ],
  'Ketu': <int>[
    5,
    7,
    9,
  ],
};

const Map<String, Map<String, List<String>>> parasharaRelationships =
    <String, Map<String, List<String>>>{
  'Sun': <String, List<String>>{
    'friends': <String>[
      'Moon',
      'Mars',
      'Jupiter',
    ],
    'neutrals': <String>[
      'Mercury',
    ],
    'enemies': <String>[
      'Venus',
      'Saturn',
      'Rahu',
      'Ketu',
    ],
  },
  'Moon': <String, List<String>>{
    'friends': <String>[
      'Sun',
      'Mercury',
    ],
    'neutrals': <String>[
      'Mars',
      'Jupiter',
      'Venus',
      'Saturn',
    ],
    'enemies': <String>[
      'Rahu',
      'Ketu',
    ],
  },
  'Mars': <String, List<String>>{
    'friends': <String>[
      'Sun',
      'Moon',
      'Jupiter',
      'Ketu',
    ],
    'neutrals': <String>[
      'Venus',
      'Saturn',
    ],
    'enemies': <String>[
      'Mercury',
      'Rahu',
    ],
  },
  'Mercury': <String, List<String>>{
    'friends': <String>[
      'Sun',
      'Venus',
    ],
    'neutrals': <String>[
      'Mars',
      'Jupiter',
      'Saturn',
      'Rahu',
      'Ketu',
    ],
    'enemies': <String>[
      'Moon',
    ],
  },
  'Jupiter': <String, List<String>>{
    'friends': <String>[
      'Sun',
      'Moon',
      'Mars',
    ],
    'neutrals': <String>[
      'Saturn',
      'Rahu',
      'Ketu',
    ],
    'enemies': <String>[
      'Mercury',
      'Venus',
    ],
  },
  'Venus': <String, List<String>>{
    'friends': <String>[
      'Mercury',
      'Saturn',
      'Rahu',
      'Ketu',
    ],
    'neutrals': <String>[
      'Mars',
      'Jupiter',
    ],
    'enemies': <String>[
      'Sun',
      'Moon',
    ],
  },
  'Saturn': <String, List<String>>{
    'friends': <String>[
      'Mercury',
      'Venus',
      'Rahu',
      'Ketu',
    ],
    'neutrals': <String>[
      'Jupiter',
    ],
    'enemies': <String>[
      'Sun',
      'Moon',
      'Mars',
    ],
  },
};

const Map<String, Map<String, Object>> nodeRelationships =
    <String, Map<String, Object>>{
  'Rahu': <String, Object>{
    'friends': <String>[
      'Jupiter',
      'Venus',
      'Saturn',
    ],
    'neutrals': <String>[
      'Mercury',
    ],
    'enemies': <String>[
      'Sun',
      'Moon',
      'Mars',
    ],
    'source': 'Garga Hora / Jaimini / Nadi Consensus',
  },
  'Ketu': <String, Object>{
    'friends': <String>[
      'Mars',
      'Venus',
      'Saturn',
    ],
    'neutrals': <String>[
      'Mercury',
      'Jupiter',
    ],
    'enemies': <String>[
      'Sun',
      'Moon',
    ],
    'source': 'Garga Hora / Jaimini / Nadi Consensus',
  },
};

const Map<int, List<int>> jaiminiRashiAspects = <int, List<int>>{
  0: <int>[
    4,
    7,
    10,
  ],
  1: <int>[
    3,
    6,
    9,
  ],
  2: <int>[
    5,
    8,
    11,
  ],
  3: <int>[
    1,
    7,
    10,
  ],
  4: <int>[
    0,
    6,
    9,
  ],
  5: <int>[
    2,
    8,
    11,
  ],
  6: <int>[
    1,
    4,
    10,
  ],
  7: <int>[
    0,
    3,
    9,
  ],
  8: <int>[
    2,
    5,
    11,
  ],
  9: <int>[
    1,
    4,
    7,
  ],
  10: <int>[
    0,
    3,
    6,
  ],
  11: <int>[
    2,
    5,
    8,
  ],
};

const List<String> nakshatraNames = <String>[
  'Ashwini',
  'Bharani',
  'Krittika',
  'Rohini',
  'Mrigashira',
  'Ardra',
  'Punarvasu',
  'Pushya',
  'Ashlesha',
  'Magha',
  'Purva Phalguni',
  'Uttara Phalguni',
  'Hasta',
  'Chitra',
  'Swati',
  'Vishakha',
  'Anuradha',
  'Jyeshtha',
  'Mula',
  'Purva Ashadha',
  'Uttara Ashadha',
  'Shravana',
  'Dhanishta',
  'Shatabhisha',
  'Purva Bhadrapada',
  'Uttara Bhadrapada',
  'Revati',
];

const List<String> nakshatras = <String>[
  'Ashwini',
  'Bharani',
  'Krittika',
  'Rohini',
  'Mrigashirsha',
  'Ardra',
  'Punarvasu',
  'Pushya',
  'Ashlesha',
  'Magha',
  'Purva Phalguni',
  'Uttara Phalguni',
  'Hasta',
  'Chitra',
  'Swati',
  'Vishakha',
  'Anuradha',
  'Jyeshta',
  'Mula',
  'Purva Ashadha',
  'Uttara Ashadha',
  'Shravana',
  'Dhanishta',
  'Shatabhisha',
  'Purva Bhadrapada',
  'Uttara Bhadrapada',
  'Revati',
];

const List<String> vimshottariOrder = <String>[
  'Ketu',
  'Venus',
  'Sun',
  'Moon',
  'Mars',
  'Rahu',
  'Jupiter',
  'Saturn',
  'Mercury',
];

const Map<String, int> dashaYears = <String, int>{
  'Ketu': 7,
  'Venus': 20,
  'Sun': 6,
  'Moon': 10,
  'Mars': 7,
  'Rahu': 18,
  'Jupiter': 16,
  'Saturn': 19,
  'Mercury': 17,
};

const List<int> kendraHouses = <int>[
  1,
  4,
  7,
  10,
];

const List<int> trikonaHouses = <int>[
  1,
  5,
  9,
];

const List<int> panaparaHouses = <int>[
  2,
  5,
  8,
  11,
];

const List<int> apoklimaHouses = <int>[
  3,
  6,
  9,
  12,
];

const List<int> dusthanaHouses = <int>[
  6,
  8,
  12,
];

const List<int> upachayaHouses = <int>[
  3,
  6,
  10,
  11,
];

const List<int> trishadayaHouses = <int>[
  3,
  6,
  11,
];

const List<int> marakaHouses = <int>[
  2,
  7,
];

const Map<int, int> mandiGhatiDay = <int, int>{
  0: 26,
  1: 22,
  2: 18,
  3: 14,
  4: 10,
  5: 6,
  6: 2,
};

const Map<int, int> mandiGhatiNight = <int, int>{
  0: 10,
  1: 6,
  2: 2,
  3: 26,
  4: 22,
  5: 18,
  6: 14,
};

const Map<String, Map<String, Object>> rahuKetuDignitiesBphs =
    <String, Map<String, Object>>{
  'Rahu': <String, Object>{
    'exaltation_sign': 1,
    'moolatrikona_sign': 2,
    'own_signs': <int>[
      10,
    ],
    'alt_own_signs_some_sages': <int>[
      5,
    ],
    'debilitation_sign_inferred': 7,
  },
  'Ketu': <String, Object>{
    'exaltation_sign': 7,
    'moolatrikona_sign': 8,
    'own_signs': <int>[
      7,
    ],
    'alt_own_signs_some_sages': <int>[
      11,
    ],
    'debilitation_sign_inferred': 1,
  },
};

const Map<String, int> sidmMap = <String, int>{
  'LAHIRI': 1,
  'KP': 377,
  'RAMAN': 378,
  'SS_CITRA': 380,
  'SS_REVATI': 381,
  'SURYASIDDHANTA': 382,
  'SURYA_SIDDHANTA': 382,
  'TRUE_CITRA': 383,
  'TRUE_LAHIRI': 383,
  'FAGAN': 0,
  'FAGAN_BRADLEY': 0,
  'TRUE_REVATI': 386,
};

const Map<String, int> jmePlanetIds = <String, int>{
  'Sun': 0,
  'Moon': 1,
  'Mars': 15,
  'Mercury': 2,
  'Jupiter': 16,
  'Venus': 3,
  'Saturn': 17,
  'Rahu': 21,
};

const List<String> charaKaranas = <String>[
  'Bava',
  'Balava',
  'Kaulava',
  'Taitila',
  'Gara',
  'Vanija',
  'Vishti',
];

const Map<int, String> sthiraKaranas = <int, String>{
  1: 'Kintughna',
  58: 'Shakuni',
  59: 'Chatushpada',
  60: 'Naga',
};

const double nakSpanDeg = 13.333333333333334;

const double nakSpanMin = 800;

const double totalDashaYears = 120;

const double kpEps = 1e-09;

const List<int> enemyHouses = <int>[
  6,
  8,
  12,
];

const double conjunctionOrbStrict = 8;

const Map<String, List<int>> rahuKetu4rasiOwnershipBphs = <String, List<int>>{
  'Rahu': <int>[
    10,
    11,
    0,
    1,
  ],
  'Ketu': <int>[
    7,
    8,
    9,
    10,
  ],
};

const Map<String, double> naisargikaBalaValues = <String, double>{
  'Sun': 60.0,
  'Moon': 51.428571429,
  'Venus': 42.857142857,
  'Jupiter': 34.285714286,
  'Mercury': 25.714285714,
  'Mars': 17.142857143,
  'Saturn': 8.571428571,
  'Rahu': 8.571428571,
  'Ketu': 17.142857143,
};

const Map<String, double> minimumShadbalaRequirements = <String, double>{
  'Sun': 390.0,
  'Moon': 360.0,
  'Mars': 300.0,
  'Mercury': 420.0,
  'Jupiter': 390.0,
  'Venus': 330.0,
  'Saturn': 300.0,
};

const Map<String, double> digBalaAngles = <String, double>{
  'Sun': 270.0,
  'Mars': 270.0,
  'Moon': 90.0,
  'Venus': 90.0,
  'Mercury': 0.0,
  'Jupiter': 0.0,
  'Saturn': 180.0,
  'Rahu': 270.0,
  'Ketu': 90.0,
};

const Map<String, double> sthanaBalaPoints = <String, double>{
  'Moolatrikona': 45.0,
  'Own': 30.0,
  'GreatFriend': 20.0,
  'Friend': 15.0,
  'Neutral': 10.0,
  'Enemy': 4.0,
  'GreatEnemy': 2.0,
  'Debilitated': 0.0,
};

/// Saptavargaja points after Sripati (Raman, Graha and Bhava Balas, Art.30).
const Map<String, double> sthanaBalaPointsSripati = <String, double>{
  'Moolatrikona': 45.0,
  'Own': 30.0,
  'GreatFriend': 22.5,
  'Friend': 15.0,
  'Neutral': 7.5,
  'Enemy': 3.75,
  'GreatEnemy': 1.875,
  'Debilitated': 0.0,
};

const Map<String, Map<String, double>> saptavargajaSchemes =
    <String, Map<String, double>>{
  'BPHS': sthanaBalaPoints,
  'Sripati': sthanaBalaPointsSripati,
};

const Map<String, double> vargaBalaScore = <String, double>{
  'Moolatrikona': 45.0,
  'Own': 30.0,
  'GreatFriend': 20.0,
  'Friend': 15.0,
  'Neutral': 10.0,
  'Enemy': 4.0,
  'GreatEnemy': 2.0,
  'Debilitated': 0.0,
};

const Map<String, double> meanDailyMotion = <String, double>{
  'Sun': 0.985555556,
  'Moon': 13.176666667,
  'Mars': 0.524166667,
  'Mercury': 0.985555556,
  'Jupiter': 0.083055556,
  'Venus': 0.985555556,
  'Saturn': 0.033333333,
  'Rahu': 0.052992484,
  'Ketu': 0.052992484,
};

const List<String> d60Deities = <String>[
  'Ghora',
  'Rakshasa',
  'Deva',
  'Kubera',
  'Yaksha',
  'Kinnara',
  'Bhrashta',
  'Kulaghna',
  'Garala',
  'Agni',
  'Maya',
  'Purishaka',
  'Apampati',
  'Marut',
  'Kaala',
  'Sarpa',
  'Amrita',
  'Indu',
  'Mridu',
  'Komala',
  'Heramba',
  'Brahma',
  'Vishnu',
  'Maheshwara',
  'Deva',
  'Ardra',
  'Kalinasha',
  'Kshitish',
  'Kamalakara',
  'Gulika',
  'Mrityu',
  'Kaala',
  'Daavagni',
  'Ghora',
  'Yama',
  'Kantaka',
  'Sudha',
  'Amrita',
  'Poornachandra',
  'Vishadagdha',
  'Kulnash',
  'Vamshakshaya',
  'Utpata',
  'Kaala',
  'Saumya',
  'Komala',
  'Sheetala',
  'Karaladamshtra',
  'Chandramukha',
  'Praveena',
  'Kaalpavaka',
  'Dandayudha',
  'Nirmala',
  'Saumya',
  'Krura',
  'Atisheetala',
  'Amrita',
  'Payodhi',
  'Bhramana',
  'Chandrarekha',
];

const Map<int, String> dayTriRashiLords = <int, String>{
  0: 'Sun',
  1: 'Venus',
  2: 'Mercury',
  3: 'Venus',
  4: 'Jupiter',
  5: 'Moon',
  6: 'Jupiter',
  7: 'Mars',
  8: 'Sun',
  9: 'Mars',
  10: 'Saturn',
  11: 'Saturn',
};

const Map<int, String> nightTriRashiLords = <int, String>{
  0: 'Jupiter',
  1: 'Moon',
  2: 'Venus',
  3: 'Mars',
  4: 'Sun',
  5: 'Jupiter',
  6: 'Mercury',
  7: 'Venus',
  8: 'Saturn',
  9: 'Saturn',
  10: 'Mars',
  11: 'Sun',
};

const Map<int, List<(int, String)>> haddaTerms = <int, List<(int, String)>>{
  0: <(int, String)>[
    (6, 'Mars'),
    (12, 'Venus'),
    (20, 'Mercury'),
    (25, 'Jupiter'),
    (30, 'Saturn'),
  ],
  1: <(int, String)>[
    (8, 'Venus'),
    (14, 'Mercury'),
    (22, 'Jupiter'),
    (27, 'Saturn'),
    (30, 'Mars'),
  ],
  2: <(int, String)>[
    (6, 'Mercury'),
    (12, 'Jupiter'),
    (17, 'Venus'),
    (24, 'Mars'),
    (30, 'Saturn'),
  ],
  3: <(int, String)>[
    (7, 'Moon'),
    (13, 'Mars'),
    (19, 'Mercury'),
    (26, 'Venus'),
    (30, 'Saturn'),
  ],
  4: <(int, String)>[
    (6, 'Jupiter'),
    (12, 'Venus'),
    (18, 'Saturn'),
    (24, 'Mercury'),
    (30, 'Mars'),
  ],
  5: <(int, String)>[
    (7, 'Mercury'),
    (13, 'Venus'),
    (18, 'Jupiter'),
    (24, 'Mars'),
    (30, 'Saturn'),
  ],
  6: <(int, String)>[
    (6, 'Saturn'),
    (14, 'Mercury'),
    (21, 'Jupiter'),
    (28, 'Venus'),
    (30, 'Mars'),
  ],
  7: <(int, String)>[
    (7, 'Mars'),
    (11, 'Venus'),
    (19, 'Mercury'),
    (24, 'Jupiter'),
    (30, 'Saturn'),
  ],
  8: <(int, String)>[
    (12, 'Jupiter'),
    (17, 'Venus'),
    (21, 'Mercury'),
    (26, 'Saturn'),
    (30, 'Mars'),
  ],
  9: <(int, String)>[
    (7, 'Mercury'),
    (14, 'Jupiter'),
    (22, 'Venus'),
    (26, 'Saturn'),
    (30, 'Mars'),
  ],
  10: <(int, String)>[
    (7, 'Venus'),
    (13, 'Mercury'),
    (20, 'Jupiter'),
    (25, 'Saturn'),
    (30, 'Mars'),
  ],
  11: <(int, String)>[
    (12, 'Jupiter'),
    (16, 'Venus'),
    (19, 'Mercury'),
    (28, 'Mars'),
    (30, 'Saturn'),
  ],
};

const Map<String, List<int>> tajikaAspects = <String, List<int>>{
  'Friendly': <int>[
    5,
    9,
    3,
    11,
  ],
  'Hostile': <int>[
    1,
    7,
    4,
    10,
  ],
  'Neutral': <int>[
    2,
    12,
    6,
    8,
  ],
};

const Map<String, Map<String, (String, String, String)>> sahams =
    <String, Map<String, (String, String, String)>>{
  'Punya': <String, (String, String, String)>{
    'Day': ('Moon', 'Sun', 'Ascendant'),
    'Night': ('Sun', 'Moon', 'Ascendant'),
  },
  'Vidya': <String, (String, String, String)>{
    'Day': ('Sun', 'Moon', 'Ascendant'),
    'Night': ('Moon', 'Sun', 'Ascendant'),
  },
  'Yashas': <String, (String, String, String)>{
    'Day': ('Jupiter', 'Punya', 'Ascendant'),
    'Night': ('Punya', 'Jupiter', 'Ascendant'),
  },
  'Mitra': <String, (String, String, String)>{
    'Day': ('Jupiter', 'Punya', 'Venus'),
    'Night': ('Punya', 'Jupiter', 'Venus'),
  },
  'Mahatmya': <String, (String, String, String)>{
    'Day': ('Punya', 'Mars', 'Ascendant'),
    'Night': ('Mars', 'Punya', 'Ascendant'),
  },
  'Asha': <String, (String, String, String)>{
    'Day': ('Saturn', 'Mars', 'Ascendant'),
    'Night': ('Mars', 'Saturn', 'Ascendant'),
  },
  'Samartha': <String, (String, String, String)>{
    'Day': ('Mars', 'Ascendant', 'Jupiter'),
    'Night': ('Ascendant', 'Mars', 'Jupiter'),
  },
  'Bhratri': <String, (String, String, String)>{
    'Day': ('Jupiter', 'Saturn', 'Ascendant'),
    'Night': ('Saturn', 'Jupiter', 'Ascendant'),
  },
  'Gaurava': <String, (String, String, String)>{
    'Day': ('Jupiter', 'Moon', 'Sun'),
    'Night': ('Moon', 'Jupiter', 'Sun'),
  },
  'Pitri': <String, (String, String, String)>{
    'Day': ('Saturn', 'Sun', 'Ascendant'),
    'Night': ('Sun', 'Saturn', 'Ascendant'),
  },
  'Matri': <String, (String, String, String)>{
    'Day': ('Moon', 'Venus', 'Ascendant'),
    'Night': ('Venus', 'Moon', 'Ascendant'),
  },
  'Putra': <String, (String, String, String)>{
    'Day': ('Jupiter', 'Moon', 'Ascendant'),
    'Night': ('Moon', 'Jupiter', 'Ascendant'),
  },
  'Jivana': <String, (String, String, String)>{
    'Day': ('Saturn', 'Jupiter', 'Ascendant'),
    'Night': ('Jupiter', 'Saturn', 'Ascendant'),
  },
  'Karma': <String, (String, String, String)>{
    'Day': ('Mars', 'Mercury', 'Ascendant'),
    'Night': ('Mercury', 'Mars', 'Ascendant'),
  },
  'Roga': <String, (String, String, String)>{
    'Day': ('Ascendant', 'Moon', 'Ascendant'),
    'Night': ('Ascendant', 'Moon', 'Ascendant'),
  },
  'Kali': <String, (String, String, String)>{
    'Day': ('Jupiter', 'Mars', 'Ascendant'),
    'Night': ('Mars', 'Jupiter', 'Ascendant'),
  },
  'Shastra': <String, (String, String, String)>{
    'Day': ('Jupiter', 'Saturn', 'Mercury'),
    'Night': ('Saturn', 'Jupiter', 'Mercury'),
  },
  'Bandhu': <String, (String, String, String)>{
    'Day': ('Mercury', 'Moon', 'Ascendant'),
    'Night': ('Moon', 'Mercury', 'Ascendant'),
  },
  'Mrityu': <String, (String, String, String)>{
    'Day': ('Saturn', 'Moon', 'Ascendant'),
    'Night': ('Moon', 'Saturn', 'Ascendant'),
  },
  'Paradesha': <String, (String, String, String)>{
    'Day': ('9th', '9th Lord', 'Ascendant'),
    'Night': ('9th Lord', '9th', 'Ascendant'),
  },
  'Artha': <String, (String, String, String)>{
    'Day': ('2nd', '2nd Lord', 'Ascendant'),
    'Night': ('2nd Lord', '2nd', 'Ascendant'),
  },
  'Vanik': <String, (String, String, String)>{
    'Day': ('Moon', 'Mercury', 'Ascendant'),
    'Night': ('Mercury', 'Moon', 'Ascendant'),
  },
  'Vivaha': <String, (String, String, String)>{
    'Day': ('Venus', 'Saturn', 'Ascendant'),
    'Night': ('Saturn', 'Venus', 'Ascendant'),
  },
};

const Map<String, int> deepatamsa = <String, int>{
  'Sun': 15,
  'Moon': 12,
  'Mars': 8,
  'Mercury': 7,
  'Jupiter': 9,
  'Venus': 7,
  'Saturn': 9,
  'Rahu': 0,
  'Ketu': 0,
};

const Map<(String, String), String> artificialPlanets =
    <(String, String), String>{
  ('Sun', 'Venus'): 'Moon',
  ('Mercury', 'Venus'): 'Sun',
  ('Sun', 'Jupiter'): 'Moon',
  ('Rahu', 'Ketu'): 'Venus',
  ('Sun', 'Mercury'): 'Mars',
  ('Sun', 'Saturn'): 'Mars',
  ('Jupiter', 'Rahu'): 'Mercury',
  ('Venus', 'Jupiter'): 'Saturn',
  ('Mars', 'Mercury'): 'Saturn',
  ('Mars', 'Saturn'): 'Rahu',
  ('Venus', 'Saturn'): 'Ketu',
  ('Moon', 'Saturn'): 'Ketu',
};

const Map<int, List<String>> houseSignificatorsLk = <int, List<String>>{
  1: <String>[
    'Mars',
    'Sun',
  ],
  2: <String>[
    'Venus',
    'Jupiter',
  ],
  3: <String>[
    'Mercury',
    'Mars',
  ],
  4: <String>[
    'Moon',
  ],
  5: <String>[
    'Sun',
    'Jupiter',
  ],
  6: <String>[
    'Ketu',
    'Mercury',
  ],
  7: <String>[
    'Venus',
    'Mercury',
  ],
  8: <String>[
    'Mars',
    'Saturn',
  ],
  9: <String>[
    'Jupiter',
  ],
  10: <String>[
    'Saturn',
  ],
  11: <String>[
    'Saturn',
    'Jupiter',
  ],
  12: <String>[
    'Jupiter',
    'Rahu',
  ],
};

const Map<String, Map<String, List<int>>> bavPoints =
    <String, Map<String, List<int>>>{
  'Sun': <String, List<int>>{
    'Sun': <int>[
      1,
      2,
      4,
      7,
      8,
      9,
      10,
      11,
    ],
    'Moon': <int>[
      3,
      6,
      10,
      11,
    ],
    'Mars': <int>[
      1,
      2,
      4,
      7,
      8,
      9,
      10,
      11,
    ],
    'Mercury': <int>[
      3,
      5,
      6,
      9,
      10,
      11,
      12,
    ],
    'Jupiter': <int>[
      5,
      6,
      9,
      11,
    ],
    'Venus': <int>[
      6,
      7,
      12,
    ],
    'Saturn': <int>[
      1,
      2,
      4,
      7,
      8,
      9,
      10,
      11,
    ],
    'Ascendant': <int>[
      3,
      4,
      6,
      10,
      11,
      12,
    ],
  },
  'Moon': <String, List<int>>{
    'Sun': <int>[
      3,
      6,
      7,
      8,
      10,
      11,
    ],
    'Moon': <int>[
      1,
      3,
      6,
      7,
      10,
      11,
    ],
    'Mars': <int>[
      2,
      3,
      5,
      6,
      9,
      10,
      11,
    ],
    'Mercury': <int>[
      1,
      3,
      4,
      5,
      7,
      8,
      10,
      11,
    ],
    'Jupiter': <int>[
      1,
      4,
      7,
      8,
      10,
      11,
      12,
    ],
    'Venus': <int>[
      3,
      4,
      5,
      7,
      9,
      10,
      11,
    ],
    'Saturn': <int>[
      3,
      5,
      6,
      11,
    ],
    'Ascendant': <int>[
      3,
      6,
      10,
      11,
    ],
  },
  'Mars': <String, List<int>>{
    'Sun': <int>[
      3,
      5,
      6,
      10,
      11,
    ],
    'Moon': <int>[
      3,
      6,
      11,
    ],
    'Mars': <int>[
      1,
      2,
      4,
      7,
      8,
      10,
      11,
    ],
    'Mercury': <int>[
      3,
      5,
      6,
      11,
    ],
    'Jupiter': <int>[
      6,
      10,
      11,
      12,
    ],
    'Venus': <int>[
      6,
      8,
      11,
      12,
    ],
    'Saturn': <int>[
      1,
      4,
      7,
      8,
      9,
      10,
      11,
    ],
    'Ascendant': <int>[
      1,
      3,
      6,
      10,
      11,
    ],
  },
  'Mercury': <String, List<int>>{
    'Sun': <int>[
      5,
      6,
      9,
      11,
      12,
    ],
    'Moon': <int>[
      2,
      4,
      6,
      8,
      10,
      11,
    ],
    'Mars': <int>[
      1,
      2,
      4,
      7,
      8,
      9,
      10,
      11,
    ],
    'Mercury': <int>[
      1,
      3,
      5,
      6,
      9,
      10,
      11,
      12,
    ],
    'Jupiter': <int>[
      6,
      8,
      11,
      12,
    ],
    'Venus': <int>[
      1,
      2,
      3,
      4,
      5,
      8,
      9,
      11,
    ],
    'Saturn': <int>[
      1,
      2,
      4,
      7,
      8,
      9,
      10,
      11,
    ],
    'Ascendant': <int>[
      1,
      2,
      4,
      6,
      8,
      10,
      11,
    ],
  },
  'Jupiter': <String, List<int>>{
    'Sun': <int>[
      1,
      2,
      3,
      4,
      7,
      8,
      9,
      10,
      11,
    ],
    'Moon': <int>[
      2,
      5,
      7,
      9,
      11,
    ],
    'Mars': <int>[
      1,
      2,
      4,
      7,
      8,
      10,
      11,
    ],
    'Mercury': <int>[
      1,
      2,
      4,
      5,
      6,
      9,
      10,
      11,
    ],
    'Jupiter': <int>[
      1,
      2,
      3,
      4,
      7,
      8,
      10,
      11,
    ],
    'Venus': <int>[
      2,
      5,
      6,
      9,
      10,
      11,
    ],
    'Saturn': <int>[
      3,
      5,
      6,
      12,
    ],
    'Ascendant': <int>[
      1,
      2,
      4,
      5,
      6,
      7,
      9,
      10,
      11,
    ],
  },
  'Venus': <String, List<int>>{
    'Sun': <int>[
      8,
      11,
      12,
    ],
    'Moon': <int>[
      1,
      2,
      3,
      4,
      5,
      8,
      9,
      11,
      12,
    ],
    'Mars': <int>[
      3,
      5,
      6,
      9,
      11,
      12,
    ],
    'Mercury': <int>[
      3,
      5,
      6,
      9,
      10,
      11,
    ],
    'Jupiter': <int>[
      5,
      8,
      9,
      10,
      11,
      12,
    ],
    'Venus': <int>[
      1,
      2,
      3,
      4,
      5,
      8,
      9,
      10,
      11,
    ],
    'Saturn': <int>[
      3,
      4,
      5,
      8,
      9,
      10,
      11,
    ],
    'Ascendant': <int>[
      1,
      2,
      3,
      4,
      5,
      8,
      9,
      11,
    ],
  },
  'Saturn': <String, List<int>>{
    'Sun': <int>[
      1,
      2,
      4,
      7,
      8,
      10,
      11,
    ],
    'Moon': <int>[
      3,
      6,
      11,
    ],
    'Mars': <int>[
      3,
      5,
      6,
      10,
      11,
      12,
    ],
    'Mercury': <int>[
      6,
      8,
      9,
      10,
      11,
      12,
    ],
    'Jupiter': <int>[
      5,
      6,
      11,
      12,
    ],
    'Venus': <int>[
      6,
      11,
      12,
    ],
    'Saturn': <int>[
      3,
      5,
      6,
      11,
    ],
    'Ascendant': <int>[
      1,
      3,
      4,
      6,
      10,
      11,
    ],
  },
};

const List<String> tithiNames = <String>[
  'Pratipada',
  'Dwitiya',
  'Tritiya',
  'Chaturthi',
  'Panchami',
  'Shashti',
  'Saptami',
  'Ashtami',
  'Navami',
  'Dashami',
  'Ekadashi',
  'Dwadashi',
  'Trayodashi',
  'Chaturdashi',
  'Purnima',
  'Pratipada',
  'Dwitiya',
  'Tritiya',
  'Chaturthi',
  'Panchami',
  'Shashti',
  'Saptami',
  'Ashtami',
  'Navami',
  'Dashami',
  'Ekadashi',
  'Dwadashi',
  'Trayodashi',
  'Chaturdashi',
  'Amavasya',
];

const List<String> yogaNames = <String>[
  'Vishkumbha',
  'Priti',
  'Ayushman',
  'Saubhagya',
  'Shobhana',
  'Atiganda',
  'Sukarma',
  'Dhriti',
  'Shula',
  'Ganda',
  'Vriddhi',
  'Dhruva',
  'Vyaghata',
  'Harshana',
  'Vajra',
  'Siddhi',
  'Vyatipata',
  'Variyana',
  'Parigha',
  'Shiva',
  'Siddha',
  'Sadhya',
  'Shubha',
  'Shukla',
  'Brahma',
  'Indra',
  'Vaidhriti',
];

const List<String> varaNames = <String>[
  'Ravivara',
  'Somavara',
  'Mangalvara',
  'Budhavara',
  'Guruvara',
  'Shukravara',
  'Shanivara',
];

const List<String> rituNames = <String>[
  'Vasant (Spring)',
  'Grishma (Summer)',
  'Varsha (Monsoon)',
  'Sharad (Autumn)',
  'Hemant (Pre-Winter)',
  'Shishir (Winter)',
];

const List<String> hinduMonths = <String>[
  'Chaitra',
  'Vaisakha',
  'Jyeshtha',
  'Ashadha',
  'Shravana',
  'Bhadrapada',
  'Ashvina',
  'Kartika',
  'Margashirsha',
  'Pausha',
  'Magha',
  'Phalguna',
];

const List<String> samvatsaraNames = <String>[
  'Prabhava',
  'Vibhava',
  'Shukla',
  'Pramoda',
  'Prajapati',
  'Angirasa',
  'Srimukha',
  'Bhava',
  'Yuva',
  'Dhatri',
  'Ishvara',
  'Bahudhanya',
  'Pramathi',
  'Vikrama',
  'Vrishaprajapati',
  'Chitrabhanu',
  'Subhanu',
  'Tarana',
  'Parthiva',
  'Vyaya',
  'Sarvajit',
  'Sarvadhari',
  'Virodhi',
  'Vikriti',
  'Khara',
  'Nandana',
  'Vijaya',
  'Jaya',
  'Manmatha',
  'Durmukhi',
  'Hemalamba',
  'Vilambi',
  'Vikari',
  'Sharvari',
  'Plava',
  'Shubhakrit',
  'Shobhakrit',
  'Krodhi',
  'Vishvavasu',
  'Parabhava',
  'Plavanga',
  'Kilaka',
  'Saumya',
  'Sadharana',
  'Virodhikrit',
  'Paridhavi',
  'Pramadi',
  'Ananda',
  'Rakshasa',
  'Nala',
  'Pingala',
  'Kalayukta',
  'Siddharthi',
  'Raudra',
  'Durmati',
  'Dundubhi',
  'Rudhirodgari',
  'Raktakshi',
  'Krodhana',
  'Kshaya',
];

const Map<int, Map<String, String>> nakshatraAttrs = <int, Map<String, String>>{
  0: <String, String>{
    'gana': 'Deva',
    'yoni': 'Horse',
    'nadi': 'Adi',
    'symbol': 'Horse\'s Head',
  },
  1: <String, String>{
    'gana': 'Manushya',
    'yoni': 'Elephant',
    'nadi': 'Madhya',
    'symbol': 'Yoni',
  },
  2: <String, String>{
    'gana': 'Rakshasa',
    'yoni': 'Sheep',
    'nadi': 'Antya',
    'symbol': 'Razor',
  },
  3: <String, String>{
    'gana': 'Manushya',
    'yoni': 'Serpent',
    'nadi': 'Antya',
    'symbol': 'Chariot',
  },
  4: <String, String>{
    'gana': 'Deva',
    'yoni': 'Serpent',
    'nadi': 'Madhya',
    'symbol': 'Deer\'s Head',
  },
  5: <String, String>{
    'gana': 'Manushya',
    'yoni': 'Dog',
    'nadi': 'Adi',
    'symbol': 'Teardrop',
  },
  6: <String, String>{
    'gana': 'Deva',
    'yoni': 'Cat',
    'nadi': 'Adi',
    'symbol': 'Quiver',
  },
  7: <String, String>{
    'gana': 'Deva',
    'yoni': 'Sheep',
    'nadi': 'Madhya',
    'symbol': 'Flower',
  },
  8: <String, String>{
    'gana': 'Rakshasa',
    'yoni': 'Cat',
    'nadi': 'Antya',
    'symbol': 'Serpent',
  },
  9: <String, String>{
    'gana': 'Rakshasa',
    'yoni': 'Rat',
    'nadi': 'Antya',
    'symbol': 'Palanquin',
  },
  10: <String, String>{
    'gana': 'Manushya',
    'yoni': 'Rat',
    'nadi': 'Madhya',
    'symbol': 'Bed (Front)',
  },
  11: <String, String>{
    'gana': 'Manushya',
    'yoni': 'Cow',
    'nadi': 'Adi',
    'symbol': 'Bed (Back)',
  },
  12: <String, String>{
    'gana': 'Deva',
    'yoni': 'Buffalo',
    'nadi': 'Adi',
    'symbol': 'Hand',
  },
  13: <String, String>{
    'gana': 'Rakshasa',
    'yoni': 'Tiger',
    'nadi': 'Madhya',
    'symbol': 'Pearl',
  },
  14: <String, String>{
    'gana': 'Deva',
    'yoni': 'Buffalo',
    'nadi': 'Antya',
    'symbol': 'Coral',
  },
  15: <String, String>{
    'gana': 'Rakshasa',
    'yoni': 'Tiger',
    'nadi': 'Antya',
    'symbol': 'Archway',
  },
  16: <String, String>{
    'gana': 'Deva',
    'yoni': 'Deer',
    'nadi': 'Madhya',
    'symbol': 'Lotus',
  },
  17: <String, String>{
    'gana': 'Rakshasa',
    'yoni': 'Deer',
    'nadi': 'Adi',
    'symbol': 'Umbrella',
  },
  18: <String, String>{
    'gana': 'Rakshasa',
    'yoni': 'Dog',
    'nadi': 'Adi',
    'symbol': 'Roots',
  },
  19: <String, String>{
    'gana': 'Manushya',
    'yoni': 'Monkey',
    'nadi': 'Madhya',
    'symbol': 'Fan',
  },
  20: <String, String>{
    'gana': 'Manushya',
    'yoni': 'Mongoose',
    'nadi': 'Antya',
    'symbol': 'Tusk',
  },
  21: <String, String>{
    'gana': 'Deva',
    'yoni': 'Monkey',
    'nadi': 'Antya',
    'symbol': 'Ear',
  },
  22: <String, String>{
    'gana': 'Rakshasa',
    'yoni': 'Lion',
    'nadi': 'Madhya',
    'symbol': 'Drum',
  },
  23: <String, String>{
    'gana': 'Rakshasa',
    'yoni': 'Horse',
    'nadi': 'Adi',
    'symbol': 'Circle',
  },
  24: <String, String>{
    'gana': 'Manushya',
    'yoni': 'Lion',
    'nadi': 'Adi',
    'symbol': 'Two Faces',
  },
  25: <String, String>{
    'gana': 'Manushya',
    'yoni': 'Cow',
    'nadi': 'Madhya',
    'symbol': 'Snake',
  },
  26: <String, String>{
    'gana': 'Deva',
    'yoni': 'Elephant',
    'nadi': 'Antya',
    'symbol': 'Drum/Fish',
  },
};

const List<List<String>> nakshatraSounds = <List<String>>[
  <String>[
    'Chu',
    'Che',
    'Cho',
    'La',
  ],
  <String>[
    'Li',
    'Lu',
    'Le',
    'Lo',
  ],
  <String>[
    'A',
    'I',
    'U',
    'E',
  ],
  <String>[
    'O',
    'Va',
    'Vi',
    'Vu',
  ],
  <String>[
    'Ve',
    'Vo',
    'Ka',
    'Ki',
  ],
  <String>[
    'Ku',
    'Gha',
    'Ng',
    'Chha',
  ],
  <String>[
    'Ke',
    'Ko',
    'Ha',
    'Hi',
  ],
  <String>[
    'Hu',
    'He',
    'Ho',
    'Da',
  ],
  <String>[
    'Di',
    'Du',
    'De',
    'Do',
  ],
  <String>[
    'Ma',
    'Mi',
    'Mu',
    'Me',
  ],
  <String>[
    'Mo',
    'Ta',
    'Ti',
    'Tu',
  ],
  <String>[
    'Te',
    'To',
    'Pa',
    'Pi',
  ],
  <String>[
    'Pu',
    'Sha',
    'Na',
    'Tha',
  ],
  <String>[
    'Pe',
    'Po',
    'Ra',
    'Ri',
  ],
  <String>[
    'Ru',
    'Re',
    'Ro',
    'Ta',
  ],
  <String>[
    'Ti',
    'Tu',
    'Te',
    'To',
  ],
  <String>[
    'Na',
    'Ni',
    'Nu',
    'Ne',
  ],
  <String>[
    'No',
    'Ya',
    'Yi',
    'Yu',
  ],
  <String>[
    'Ye',
    'Yo',
    'Bha',
    'Bhi',
  ],
  <String>[
    'Bhu',
    'Dha',
    'Pha',
    'Dha',
  ],
  <String>[
    'Bhe',
    'Bho',
    'Ja',
    'Ji',
  ],
  <String>[
    'Ju',
    'Je',
    'Jo',
    'Gha',
  ],
  <String>[
    'Ga',
    'Gi',
    'Gu',
    'Ge',
  ],
  <String>[
    'Go',
    'Sa',
    'Si',
    'Su',
  ],
  <String>[
    'Se',
    'So',
    'Da',
    'Di',
  ],
  <String>[
    'Du',
    'Th',
    'Jha',
    'Da',
  ],
  <String>[
    'De',
    'Do',
    'Cha',
    'Chi',
  ],
];

const Map<int, Map<String, String>> ghatakTable = <int, Map<String, String>>{
  0: <String, String>{
    'Bad_Month': 'Kartik',
    'Bad_Tithi': '1, 6, 11',
    'Bad_Day': 'Sunday',
    'Bad_Nakshatra': 'Magha',
    'Bad_Yoga': 'Vishkumbha',
    'Bad_Karan': 'Bava',
    'Bad_Prahar': '1',
    'Bad_Lagna': 'Aries',
    'Bad_Rasi': 'Leo',
  },
  1: <String, String>{
    'Bad_Month': 'Margashirsha',
    'Bad_Tithi': '5, 10, 15',
    'Bad_Day': 'Saturday',
    'Bad_Nakshatra': 'Hasta',
    'Bad_Yoga': 'Atiganda',
    'Bad_Karan': 'Shakuni',
    'Bad_Prahar': '2',
    'Bad_Lagna': 'Taurus',
    'Bad_Rasi': 'Libra',
  },
  2: <String, String>{
    'Bad_Month': 'Pausha',
    'Bad_Tithi': '2, 7, 12',
    'Bad_Day': 'Monday',
    'Bad_Nakshatra': 'Swati',
    'Bad_Yoga': 'Sukarma',
    'Bad_Karan': 'Kaulava',
    'Bad_Prahar': '3',
    'Bad_Lagna': 'Gemini',
    'Bad_Rasi': 'Cancer',
  },
  3: <String, String>{
    'Bad_Month': 'Magha',
    'Bad_Tithi': '2, 7, 12',
    'Bad_Day': 'Wednesday',
    'Bad_Nakshatra': 'Anuradha',
    'Bad_Yoga': 'Dhriti',
    'Bad_Karan': 'Taitila',
    'Bad_Prahar': '4',
    'Bad_Lagna': 'Cancer',
    'Bad_Rasi': 'Aquarius',
  },
  4: <String, String>{
    'Bad_Month': 'Phalguna',
    'Bad_Tithi': '3, 8, 13',
    'Bad_Day': 'Saturday',
    'Bad_Nakshatra': 'Mula',
    'Bad_Yoga': 'Shula',
    'Bad_Karan': 'Gara',
    'Bad_Prahar': '1',
    'Bad_Lagna': 'Leo',
    'Bad_Rasi': 'Capricorn',
  },
  5: <String, String>{
    'Bad_Month': 'Chaitra',
    'Bad_Tithi': '1, 6, 11',
    'Bad_Day': 'Saturday',
    'Bad_Nakshatra': 'Shravana',
    'Bad_Yoga': 'Ganda',
    'Bad_Karan': 'Vanija',
    'Bad_Prahar': '2',
    'Bad_Lagna': 'Virgo',
    'Bad_Rasi': 'Pisces',
  },
  6: <String, String>{
    'Bad_Month': 'Vaisakha',
    'Bad_Tithi': '4, 9, 14',
    'Bad_Day': 'Thursday',
    'Bad_Nakshatra': 'P.Bhadra',
    'Bad_Yoga': 'Vyaghata',
    'Bad_Karan': 'Vishti',
    'Bad_Prahar': '3',
    'Bad_Lagna': 'Libra',
    'Bad_Rasi': 'Aries',
  },
  7: <String, String>{
    'Bad_Month': 'Jyeshtha',
    'Bad_Tithi': '5, 10, 15',
    'Bad_Day': 'Friday',
    'Bad_Nakshatra': 'Revati',
    'Bad_Yoga': 'Vajra',
    'Bad_Karan': 'Bava',
    'Bad_Prahar': '4',
    'Bad_Lagna': 'Scorpio',
    'Bad_Rasi': 'Taurus',
  },
  8: <String, String>{
    'Bad_Month': 'Ashadha',
    'Bad_Tithi': '3, 8, 13',
    'Bad_Day': 'Friday',
    'Bad_Nakshatra': 'Bharani',
    'Bad_Yoga': 'Vyatipata',
    'Bad_Karan': 'Kaulava',
    'Bad_Prahar': '1',
    'Bad_Lagna': 'Sagittarius',
    'Bad_Rasi': 'Gemini',
  },
  9: <String, String>{
    'Bad_Month': 'Baisakh',
    'Bad_Tithi': '4, 9, 14',
    'Bad_Day': 'Tuesday',
    'Bad_Nakshatra': 'Rohini',
    'Bad_Yoga': 'Ganda',
    'Bad_Karan': 'Shakuni',
    'Bad_Prahar': '4',
    'Bad_Lagna': 'Aquarius',
    'Bad_Rasi': 'Singh',
  },
  10: <String, String>{
    'Bad_Month': 'Bhadrapada',
    'Bad_Tithi': '4, 9, 14',
    'Bad_Day': 'Thursday',
    'Bad_Nakshatra': 'Ardra',
    'Bad_Yoga': 'Shiva',
    'Bad_Karan': 'Gara',
    'Bad_Prahar': '3',
    'Bad_Lagna': 'Pisces',
    'Bad_Rasi': 'Virgo',
  },
  11: <String, String>{
    'Bad_Month': 'Ashvina',
    'Bad_Tithi': '5, 10, 15',
    'Bad_Day': 'Friday',
    'Bad_Nakshatra': 'Ashlesha',
    'Bad_Yoga': 'Sadhya',
    'Bad_Karan': 'Vanija',
    'Bad_Prahar': '4',
    'Bad_Lagna': 'Aquarius',
    'Bad_Rasi': 'Libra',
  },
};

const Map<String, String> gemstoneMapping = <String, String>{
  'Sun': 'Ruby',
  'Moon': 'Pearl',
  'Mars': 'Red Coral',
  'Mercury': 'Emerald',
  'Jupiter': 'Yellow Sapphire',
  'Venus': 'Diamond',
  'Saturn': 'Blue Sapphire',
  'Rahu': 'Hessonite',
  'Ketu': 'Cat\'s Eye',
};

const Map<String, String> metalMapping = <String, String>{
  'Sun': 'Gold',
  'Moon': 'Silver',
  'Mars': 'Copper',
  'Mercury': 'Gold',
  'Jupiter': 'Gold',
  'Venus': 'Silver',
  'Saturn': 'Iron',
  'Rahu': 'Lead',
  'Ketu': 'Lead',
};

const Map<String, String> fingerMapping = <String, String>{
  'Sun': 'Ring Finger',
  'Moon': 'Little Finger',
  'Mars': 'Ring Finger',
  'Mercury': 'Little Finger',
  'Jupiter': 'Index Finger',
  'Venus': 'Middle Finger',
  'Saturn': 'Middle Finger',
};

const Map<int, Object> yogakarakaMapping = <int, Object>{
  1: 'Saturn',
  3: 'Mars',
  4: 'Mars',
  6: 'Saturn',
  9: 'Venus',
  10: 'Venus',
  11: <String>[
    'Mars',
    'Moon',
  ],
};

const Map<int, String> functionalBeneficsMapping = <int, String>{
  0: 'Sun',
  2: 'Venus',
  5: 'Venus',
  7: 'Jupiter',
  8: 'Sun',
};

const Map<int, Map<String, String>> vedicNumerologyRelationships =
    <int, Map<String, String>>{
  1: <String, String>{
    'Friends': '1, 2, 3, 9',
    'Neutral': '5',
    'Enemy': '4, 6, 7, 8',
  },
  2: <String, String>{
    'Friends': '1, 5',
    'Neutral': '3, 6, 8, 9',
    'Enemy': '4, 7',
  },
  3: <String, String>{
    'Friends': '1, 2, 9',
    'Neutral': '8',
    'Enemy': '4, 5, 6, 7',
  },
  4: <String, String>{
    'Friends': '5, 6, 8',
    'Neutral': '3, 7',
    'Enemy': '1, 2, 9',
  },
  5: <String, String>{
    'Friends': '1, 6',
    'Neutral': '4, 8, 9',
    'Enemy': '2, 3, 7',
  },
  6: <String, String>{
    'Friends': '4, 5, 8',
    'Neutral': '3, 9',
    'Enemy': '1, 2, 7',
  },
  7: <String, String>{
    'Friends': '5, 6, 8',
    'Neutral': '3, 4',
    'Enemy': '1, 2, 9',
  },
  8: <String, String>{
    'Friends': '4, 5, 6',
    'Neutral': '3, 7',
    'Enemy': '1, 2, 9',
  },
  9: <String, String>{
    'Friends': '1, 2, 3',
    'Neutral': '6, 8',
    'Enemy': '4, 5, 7',
  },
};

const Map<String, int> chaldeanCharmap = <String, int>{
  'A': 1,
  'I': 1,
  'J': 1,
  'Q': 1,
  'Y': 1,
  'B': 2,
  'K': 2,
  'R': 2,
  'C': 3,
  'G': 3,
  'L': 3,
  'S': 3,
  'D': 4,
  'M': 4,
  'T': 4,
  'E': 5,
  'H': 5,
  'N': 5,
  'X': 5,
  'U': 6,
  'V': 6,
  'W': 6,
  'O': 7,
  'Z': 7,
  'F': 8,
  'P': 8,
};

const Map<int, String> varnaMapping = <int, String>{
  0: 'Kshatriya',
  4: 'Kshatriya',
  8: 'Kshatriya',
  1: 'Vaishya',
  5: 'Vaishya',
  9: 'Vaishya',
  2: 'Shudra',
  6: 'Shudra',
  10: 'Shudra',
  3: 'Brahmin',
  7: 'Brahmin',
  11: 'Brahmin',
};

const Map<int, String> vashyaMapping = <int, String>{
  0: 'Chatushpad',
  1: 'Chatushpad',
  2: 'Manav',
  3: 'Jalchar',
  4: 'Vanjar',
  5: 'Manav',
  6: 'Manav',
  7: 'Keeta',
  8: 'Manav',
  9: 'Jalchar',
  10: 'Manav',
  11: 'Jalchar',
};

const Map<int, String> tatvaMapping = <int, String>{
  0: 'Fire',
  4: 'Fire',
  8: 'Fire',
  1: 'Earth',
  5: 'Earth',
  9: 'Earth',
  2: 'Air',
  6: 'Air',
  10: 'Air',
  3: 'Water',
  7: 'Water',
  11: 'Water',
};

const Map<int, String> payaNakshatraMapping = <int, String>{
  0: 'Gold',
  1: 'Gold',
  26: 'Gold',
  2: 'Iron',
  3: 'Iron',
  4: 'Iron',
};

const Map<int, String> luckyNumbersMapping = <int, String>{
  0: '1, 9, 18, 27',
  1: '6, 15, 24, 33',
  2: '5, 14, 23, 6',
  3: '2, 1, 9',
  4: '1, 9, 5',
  5: '5, 14, 23, 6',
  6: '6, 15, 24, 33',
  7: '9, 1, 4, 7',
  8: '3, 12, 21, 9',
  9: '6, 8, 5',
  10: '8, 6, 5',
  11: '3, 12, 21, 7',
};

const Map<int, String> friendlySignsMapping = <int, String>{
  0: 'Ari,Sco,Leo,Sag,Pis,Cap,Aqu',
  1: 'Cap,Aqu,Tau,Lib,Gem,Vir,Can,Leo',
  2: 'Gem,Vir,Tau,Lib,Sag,Pis,Cap,Aqu',
  3: 'Ari,Sco,Sag,Pis',
  4: 'Ari,Sco,Leo,Sag,Pis',
  5: 'Gem,Vir,Tau,Lib',
  6: 'Cap,Aqu,Tau,Lib,Gem,Vir',
  7: 'Sag,Pis,Leo,Can',
  8: 'Ari,Sco,Leo,Gem,Vir',
  9: 'Tau,Lib,Cap,Aqu,Gem,Vir',
  10: 'Tau,Lib,Cap,Aqu,Sag,Pis,Can',
  11: 'Sag,Pis,Ari,Sco,Can',
};

const Map<String, int> pythagoreanCharmap = <String, int>{
  'A': 1,
  'B': 2,
  'C': 3,
  'D': 4,
  'E': 5,
  'F': 6,
  'G': 7,
  'H': 8,
  'I': 9,
  'J': 1,
  'K': 2,
  'L': 3,
  'M': 4,
  'N': 5,
  'O': 6,
  'P': 7,
  'Q': 8,
  'R': 9,
  'S': 1,
  'T': 2,
  'U': 3,
  'V': 4,
  'W': 5,
  'X': 6,
  'Y': 7,
  'Z': 8,
};

const Map<int, int> rituMonthMapping = <int, int>{
  11: 0,
  0: 0,
  1: 1,
  2: 1,
  3: 2,
  4: 2,
  5: 3,
  6: 3,
  7: 4,
  8: 4,
  9: 5,
  10: 5,
};

const List<String> signsEn = <String>[
  'Aries',
  'Taurus',
  'Gemini',
  'Cancer',
  'Leo',
  'Virgo',
  'Libra',
  'Scorpio',
  'Sagittarius',
  'Capricorn',
  'Aquarius',
  'Pisces',
];

const Map<int, String> kaalsarpTypes = <int, String>{
  1: 'Anant',
  2: 'Kulik',
  3: 'Vasuki',
  4: 'Shankhpal',
  5: 'Padma',
  6: 'Mahapadma',
  7: 'Takshak',
  8: 'Karkotak',
  9: 'Shankhchud',
  10: 'Ghatak',
  11: 'Vishdhar',
  12: 'Sheshnag',
};

const Map<int, int> rashiGunakaras = <int, int>{
  0: 7,
  1: 10,
  2: 8,
  3: 4,
  4: 10,
  5: 5,
  6: 7,
  7: 8,
  8: 9,
  9: 5,
  10: 11,
  11: 12,
};

const Map<String, int> grahaGunakaras = <String, int>{
  'Sun': 5,
  'Moon': 5,
  'Mars': 8,
  'Mercury': 5,
  'Jupiter': 10,
  'Venus': 7,
  'Saturn': 5,
};

const List<String> sayanaadiAvasthasList = <String>[
  'Sayana (Lying Down)',
  'Upavesana (Sitting)',
  'Netrapani (Hand on Eye)',
  'Prakasana (Shining)',
  'Gamana (Going)',
  'Agamana (Coming)',
  'Sabha (Assembly)',
  'Agama (Acquiring)',
  'Bhojana (Eating)',
  'Nrityalipsa (Desire to Dance)',
  'Kautuka (Eager/Curious)',
  'Nidra (Sleeping)',
];

const Map<String, int> planetIndices = <String, int>{
  'Sun': 1,
  'Moon': 2,
  'Mars': 3,
  'Mercury': 4,
  'Jupiter': 5,
  'Venus': 6,
  'Saturn': 7,
  'Rahu': 8,
  'Ketu': 9,
};

const Map<String, int> planetAddConstants = <String, int>{
  'Sun': 5,
  'Moon': 2,
  'Mars': 2,
  'Mercury': 3,
  'Jupiter': 5,
  'Venus': 3,
  'Saturn': 3,
  'Rahu': 4,
  'Ketu': 4,
};

const List<String> yoginiOrder = <String>[
  'Mangala',
  'Pingala',
  'Dhanya',
  'Bhramari',
  'Bhadrika',
  'Ulka',
  'Siddha',
  'Sankata',
];

const Map<String, int> yoginiYears = <String, int>{
  'Mangala': 1,
  'Pingala': 2,
  'Dhanya': 3,
  'Bhramari': 4,
  'Bhadrika': 5,
  'Ulka': 6,
  'Siddha': 7,
  'Sankata': 8,
};

const Map<int, List<String>> kalachakraDualLords = <int, List<String>>{
  0: <String>[
    'Mars',
    'Venus',
  ],
  1: <String>[
    'Mercury',
    'Saturn',
  ],
  2: <String>[
    'Jupiter',
    'Mercury',
  ],
  3: <String>[
    'Venus',
    'Mars',
  ],
  4: <String>[
    'Saturn',
    'Jupiter',
  ],
  5: <String>[
    'Mars',
    'Venus',
  ],
  6: <String>[
    'Jupiter',
    'Mercury',
  ],
  7: <String>[
    'Venus',
    'Mars',
  ],
  8: <String>[
    'Saturn',
    'Jupiter',
  ],
  9: <String>[
    'Mars',
    'Venus',
  ],
  10: <String>[
    'Mercury',
    'Saturn',
  ],
  11: <String>[
    'Jupiter',
    'Mercury',
  ],
};

const List<int> oddFooted = <int>[
  0,
  1,
  2,
  6,
  7,
  8,
];

const Map<int, int> kcdYears = <int, int>{
  0: 7,
  1: 16,
  2: 9,
  3: 21,
  4: 5,
  5: 9,
  6: 16,
  7: 7,
  8: 10,
  9: 4,
  10: 4,
  11: 10,
};

const List<int> savyaNaks = <int>[
  0,
  1,
  2,
  6,
  7,
  8,
  12,
  13,
  14,
  18,
  19,
  20,
  24,
  25,
  26,
];

const Map<int, List<int>> savyaSeqs = <int, List<int>>{
  1: <int>[
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
  ],
  2: <int>[
    9,
    10,
    11,
    7,
    6,
    5,
    3,
    4,
    2,
  ],
  3: <int>[
    1,
    0,
    11,
    10,
    9,
    8,
    0,
    1,
    2,
  ],
  4: <int>[
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
  ],
};

const Map<int, List<int>> apSeqs = <int, List<int>>{
  1: <int>[
    8,
    7,
    6,
    5,
    4,
    3,
    2,
    1,
    0,
  ],
  2: <int>[
    2,
    4,
    3,
    5,
    6,
    7,
    11,
    10,
    9,
  ],
  3: <int>[
    2,
    1,
    0,
    8,
    9,
    10,
    11,
    0,
    1,
  ],
  4: <int>[
    11,
    10,
    9,
    8,
    7,
    6,
    5,
    4,
    3,
  ],
};

const Map<String, double> tajikaDeeptamsha = <String, double>{
  'Sun': 15.0,
  'Moon': 12.0,
  'Mars': 8.0,
  'Mercury': 7.0,
  'Jupiter': 9.0,
  'Venus': 7.0,
  'Saturn': 9.0,
  'Rahu': 0.0,
  'Ketu': 0.0,
};

const List<String> tajikaSpeedOrder = <String>[
  'Moon',
  'Mercury',
  'Venus',
  'Sun',
  'Mars',
  'Jupiter',
  'Saturn',
];

const Map<int, List<int>> moonLagnaVedha = <int, List<int>>{
  1: <int>[
    12,
  ],
  2: <int>[
    11,
  ],
  3: <int>[
    10,
  ],
  4: <int>[
    9,
  ],
  5: <int>[
    8,
  ],
  6: <int>[
    7,
  ],
  7: <int>[
    6,
  ],
  8: <int>[
    5,
  ],
  9: <int>[
    4,
  ],
  10: <int>[
    3,
  ],
  11: <int>[
    2,
  ],
  12: <int>[
    1,
  ],
};

const Map<int, List<int>> lagnaVedha = <int, List<int>>{
  1: <int>[
    12,
    8,
  ],
  2: <int>[
    11,
    7,
  ],
  3: <int>[
    10,
    6,
  ],
  4: <int>[
    9,
    5,
  ],
  5: <int>[
    8,
    4,
  ],
  6: <int>[
    7,
    3,
  ],
  7: <int>[
    6,
    2,
  ],
  8: <int>[
    5,
    1,
  ],
  9: <int>[
    4,
    12,
  ],
  10: <int>[
    3,
    11,
  ],
  11: <int>[
    2,
    10,
  ],
  12: <int>[
    1,
    9,
  ],
};

const Map<(String, String), String> vipreetVedhaPairs =
    <(String, String), String>{
  ('Saturn', 'Mars'):
      'Vipreet Vedha - Saturn transit benefits despite Mars vedha',
  ('Mars', 'Saturn'):
      'Vipreet Vedha - Mars transit benefits despite Saturn vedha',
  ('Rahu', 'Ketu'): 'Vipreet Vedha - Rahu transit benefits despite Ketu vedha',
  ('Ketu', 'Rahu'): 'Vipreet Vedha - Ketu transit benefits despite Rahu vedha',
};

const Map<String, List<String>> transitMoorthy = <String, List<String>>{
  'Divya': <String>[
    'Ashwini',
    'Mrigashirsha',
    'Punarvasu',
    'Pushya',
    'Hasta',
    'Swati',
    'Anuradha',
    'Uttarashadha',
    'Uttarabhadra',
    'Revati',
  ],
  'Nara': <String>[
    'Bharani',
    'Rohini',
    'Ardra',
    'Punarvasu',
    'Purva Phalguni',
    'Uttara Phalguni',
    'Chitra',
    'Vishakha',
    'Jyeshtha',
    'Mula',
    'Purvashadha',
    'Shravana',
    'Dhanishta',
    'Shatabhisha',
    'Purva Bhadrapada',
  ],
  'Preta': <String>[
    'Ashlesha',
    'Magha',
    'Chitra',
    'Vishakha',
    'Jyeshtha',
    'Mula',
  ],
};

const List<String> kakshyaLordsSequence = <String>[
  'Saturn',
  'Jupiter',
  'Mars',
  'Sun',
  'Venus',
  'Mercury',
  'Moon',
  'Lagna',
];

const double kakshyaSpanDegrees = 3.75;

const Map<String, int> ashtakavargaTransitThresholds = <String, int>{
  'excellent': 8,
  'good': 6,
  'average': 4,
  'poor': 2,
  'bad': 0,
};

const Map<String, String> saturnDestructionRules = <String, String>{
  '6th_lord_house':
      'Saturn transiting 6th lord\'s sign destroys that house\'s significations',
  '8th_lord_house':
      'Saturn transiting 8th lord\'s sign destroys that house\'s significations',
  'trine_from_6l':
      'Saturn in trine (5/9) from 6th lord destroys significations',
  'trine_from_8l':
      'Saturn in trine (5/9) from 8th lord destroys significations',
};

const List<(String, int)> lkDashaSeq = <(String, int)>[
  ('Jupiter', 6),
  ('Sun', 2),
  ('Moon', 1),
  ('Venus', 3),
  ('Mars', 6),
  ('Mercury', 2),
  ('Saturn', 6),
  ('Rahu', 6),
  ('Ketu', 3),
];

const Map<String, int> kpAspects = <String, int>{
  'Conjunction': 0,
  'Opposition': 180,
  'Trine': 120,
  'Square': 90,
  'Sextile': 60,
  'Semi Sextile': 30,
  'Quincunx': 150,
  'Semi Square': 45,
  'Sesquiquadrate': 135,
  'Quintile': 72,
  'Biquintile': 144,
};

const List<String> shadbalaGrahas = <String>[
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
];

const List<String> chaldeanOrder = <String>[
  'Sun',
  'Venus',
  'Mercury',
  'Moon',
  'Saturn',
  'Jupiter',
  'Mars',
];

const Map<String, double> bimbaMana = <String, double>{
  'Jupiter': 190.4,
  'Saturn': 158.0,
  'Venus': 16.6,
  'Mars': 9.4,
  'Mercury': 6.6,
};

const Map<String, double> deepExaltationDegrees = <String, double>{
  'Sun': 10.0,
  'Moon': 3.0,
  'Mars': 28.0,
  'Mercury': 15.0,
  'Jupiter': 5.0,
  'Venus': 27.0,
  'Saturn': 20.0,
};

const Map<String, String> lalKitabDebtRemedies = <String, String>{
  'Pitra Rin':
      'Collect money from all family members (blood relatives) and donate the sum to a temple/religious place on the same day.',
  'Matru Rin':
      'Collect silver from family members and flow it in running water.',
  'Bhratri Rin':
      'Collect money from family members and donate to noble causes or charity.',
  'Stri Rin': 'Collect money from family members and feed 100 cows at once.',
  'Putra Rin':
      'Tie a yellow thread/turban (or donate yellow cloth) in a temple.',
  'Swa Rin': 'Observe fasts or perform Surya Yagna/Havan.',
  'Daiva Rin': 'Throw a coconut in running water or donate to a temple.',
  'Nirdayata Rin': 'Feed fish/ants or serve the physically distinct/disabled.',
  'Ajanma Rin':
      'Donate a coconut in a temple or running water on behalf of others.',
};

const Map<String, int> vargaViswaPoints = <String, int>{
  'Own': 20,
  'GreatFriend': 18,
  'Friend': 15,
  'Neutral': 10,
  'Enemy': 7,
  'GreatEnemy': 5,
  'Debilitated': 5,
};

const Map<String, Object> vimshopakaWeights = <String, Object>{
  'Shadvarga': <int, int>{
    1: 6,
    2: 2,
    3: 4,
    9: 5,
    12: 2,
    30: 1,
  },
  'Saptavarga': <int, num>{
    1: 5,
    2: 2,
    3: 3,
    7: 1,
    9: 2.5,
    12: 4.5,
    30: 2,
  },
  'Dashavarga': <int, num>{
    1: 3,
    2: 1.5,
    3: 1.5,
    7: 1.5,
    9: 1.5,
    10: 1.5,
    12: 1.5,
    16: 1.5,
    30: 1.5,
    60: 5,
  },
  'Shodashavarga': <int, num>{
    1: 3.5,
    2: 1,
    3: 1,
    4: 0.5,
    7: 0.5,
    9: 3,
    10: 0.5,
    12: 0.5,
    16: 2,
    20: 0.5,
    24: 0.5,
    27: 0.5,
    30: 1,
    40: 0.5,
    45: 0.5,
    60: 4,
  },
};

const List<(String, int)> ashtottariOrder = <(String, int)>[
  ('Sun', 6),
  ('Moon', 15),
  ('Mars', 8),
  ('Mercury', 17),
  ('Saturn', 10),
  ('Jupiter', 19),
  ('Rahu', 12),
  ('Venus', 21),
];

const List<(String, int)> shodashottariOrder = <(String, int)>[
  ('Sun', 11),
  ('Mars', 12),
  ('Jupiter', 13),
  ('Saturn', 14),
  ('Ketu', 15),
  ('Moon', 16),
  ('Mercury', 17),
  ('Venus', 18),
];

const List<(String, int)> dwisaptatiOrder = <(String, int)>[
  ('Sun', 9),
  ('Moon', 9),
  ('Mars', 9),
  ('Mercury', 9),
  ('Jupiter', 9),
  ('Venus', 9),
  ('Saturn', 9),
  ('Rahu', 9),
];

const List<(String, int)> dwadashottariOrder = <(String, int)>[
  ('Sun', 7),
  ('Jupiter', 9),
  ('Ketu', 11),
  ('Mercury', 13),
  ('Rahu', 15),
  ('Mars', 17),
  ('Saturn', 19),
  ('Moon', 21),
];

const List<(String, int)> shatTrimshatOrder = <(String, int)>[
  ('Moon', 1),
  ('Sun', 2),
  ('Jupiter', 3),
  ('Mars', 4),
  ('Mercury', 5),
  ('Saturn', 6),
  ('Venus', 7),
  ('Rahu', 8),
];

const List<(String, int)> panchottariOrder = <(String, int)>[
  ('Sun', 12),
  ('Mercury', 13),
  ('Saturn', 14),
  ('Mars', 15),
  ('Venus', 16),
  ('Moon', 17),
  ('Jupiter', 18),
];

const List<(String, int)> shatabdikaOrder = <(String, int)>[
  ('Sun', 5),
  ('Moon', 5),
  ('Venus', 10),
  ('Mercury', 10),
  ('Jupiter', 20),
  ('Mars', 20),
  ('Saturn', 30),
];

const List<(String, int)> chaturashitiOrder = <(String, int)>[
  ('Sun', 12),
  ('Moon', 12),
  ('Mars', 12),
  ('Mercury', 12),
  ('Jupiter', 12),
  ('Venus', 12),
  ('Saturn', 12),
];

const Map<String, List<String>> vargaDeities = <String, List<String>>{
  'D2': <String>[
    'Deva',
    'Pitri',
  ],
  'D3': <String>[
    'Narada',
    'Agastya',
    'Durvasa',
  ],
  'D4': <String>[
    'Vishnu',
    'Chandra',
    'Marichi',
    'Tvashta',
    'Dhata',
    'Shiva',
    'Ravi',
    'Yama',
    'Yaksha',
    'Gandharva',
    'Kaala',
    'Varuna',
  ],
  'D7': <String>[
    'Kshara',
    'Ksheera',
    'Dadhi',
    'Ghrita',
    'Ikshu',
    'Madhu',
    'Suddha Jala',
  ],
  'D9': <String>[
    'Deva',
    'Manushya',
    'Rakshasa',
  ],
  'D10': <String>[
    'Indra',
    'Agni',
    'Yama',
    'Rakshasa',
    'Varuna',
    'Vayu',
    'Kubera',
    'Isana',
    'Brahma',
    'Ananta',
  ],
  'D12': <String>[
    'Ganesha',
    'Ashvini Kumar',
    'Yama',
    'Sarpa',
  ],
  'D16': <String>[
    'Brahma',
    'Vishnu',
    'Shiva',
    'Surya',
  ],
  'D20': <String>[
    'Kali',
    'Gauri',
    'Jaya',
    'Lakshmi',
  ],
  'D24': <String>[
    'Skanda',
    'Parashudhara',
    'Anala',
    'Vishwakarma',
    'Bhaga',
    'Mitra',
    'Maya',
    'Antaka',
    'Vrishadhwaja',
    'Govinda',
    'Madana',
    'Bhima',
  ],
  'D27': <String>[
    'Dasra',
    'Yama',
    'Vahni',
    'Brahma',
    'Chandra',
    'Isa',
    'Aditi',
    'Jiva',
    'Ahi',
    'Pitra',
    'Bhaga',
    'Aryama',
    'Savita',
    'Tvashta',
    'Vayu',
    'Indragni',
    'Mitra',
    'Indra',
    'Nirriti',
    'Apah',
    'Viswadeva',
    'Vishnu',
    'Vasu',
    'Varuna',
    'Ajaikapata',
    'Ahirbudhnya',
    'Pusha',
  ],
  'D30': <String>[
    'Agni',
    'Vayu',
    'Indra',
    'Kubera',
    'Isana',
  ],
  'D40': <String>[
    'Vishnu',
    'Chandra',
  ],
  'D45': <String>[
    'Brahma',
    'Shiva',
    'Vishnu',
  ],
  'D60': <String>[
    'Ghora',
    'Rakshasa',
    'Deva',
    'Kubera',
    'Yaksha',
    'Kinnara',
    'Bhrashta',
    'Kulaghna',
    'Garala',
    'Agni',
    'Maya',
    'Purishaka',
    'Apampati',
    'Marut',
    'Kaala',
    'Sarpa',
    'Amrita',
    'Indu',
    'Mridu',
    'Komala',
    'Heramba',
    'Brahma',
    'Vishnu',
    'Maheshwara',
    'Deva',
    'Ardra',
    'Kalinasha',
    'Kshitish',
    'Kamalakara',
    'Gulika',
    'Mrityu',
    'Kaala',
    'Daavagni',
    'Ghora',
    'Yama',
    'Kantaka',
    'Sudha',
    'Amrita',
    'Poornachandra',
    'Vishadagdha',
    'Kulnash',
    'Vamshakshaya',
    'Utpata',
    'Kaala',
    'Saumya',
    'Komala',
    'Sheetala',
    'Karaladamshtra',
    'Chandramukha',
    'Praveena',
    'Kaalpavaka',
    'Dandayudha',
    'Nirmala',
    'Saumya',
    'Krura',
    'Atisheetala',
    'Amrita',
    'Payodhi',
    'Bhramana',
    'Chandrarekha',
  ],
};

const Map<int, Map<String, int>> mrityuBhagaTable = <int, Map<String, int>>{
  0: <String, int>{
    'Lagna': 1,
    'Sun': 20,
    'Moon': 26,
    'Mars': 19,
    'Mercury': 15,
    'Jupiter': 19,
    'Venus': 28,
    'Saturn': 10,
    'Rahu': 14,
    'Ketu': 8,
    'Gulika': 23,
  },
  1: <String, int>{
    'Lagna': 9,
    'Sun': 9,
    'Moon': 12,
    'Mars': 18,
    'Mercury': 14,
    'Jupiter': 29,
    'Venus': 15,
    'Saturn': 4,
    'Rahu': 13,
    'Ketu': 18,
    'Gulika': 24,
  },
  2: <String, int>{
    'Lagna': 21,
    'Sun': 12,
    'Moon': 13,
    'Mars': 25,
    'Mercury': 13,
    'Jupiter': 12,
    'Venus': 11,
    'Saturn': 7,
    'Rahu': 12,
    'Ketu': 20,
    'Gulika': 11,
  },
  3: <String, int>{
    'Lagna': 22,
    'Sun': 6,
    'Moon': 25,
    'Mars': 23,
    'Mercury': 12,
    'Jupiter': 27,
    'Venus': 17,
    'Saturn': 9,
    'Rahu': 11,
    'Ketu': 12,
    'Gulika': 12,
  },
  4: <String, int>{
    'Lagna': 25,
    'Sun': 8,
    'Moon': 24,
    'Mars': 29,
    'Mercury': 8,
    'Jupiter': 6,
    'Venus': 10,
    'Saturn': 12,
    'Rahu': 24,
    'Ketu': 21,
    'Gulika': 13,
  },
  5: <String, int>{
    'Lagna': 2,
    'Sun': 24,
    'Moon': 11,
    'Mars': 28,
    'Mercury': 18,
    'Jupiter': 4,
    'Venus': 23,
    'Saturn': 16,
    'Rahu': 23,
    'Ketu': 22,
    'Gulika': 14,
  },
  6: <String, int>{
    'Lagna': 4,
    'Sun': 16,
    'Moon': 26,
    'Mars': 14,
    'Mercury': 20,
    'Jupiter': 23,
    'Venus': 4,
    'Saturn': 3,
    'Rahu': 22,
    'Ketu': 23,
    'Gulika': 8,
  },
  7: <String, int>{
    'Lagna': 23,
    'Sun': 17,
    'Moon': 14,
    'Mars': 21,
    'Mercury': 10,
    'Jupiter': 10,
    'Venus': 6,
    'Saturn': 18,
    'Rahu': 21,
    'Ketu': 24,
    'Gulika': 18,
  },
  8: <String, int>{
    'Lagna': 18,
    'Sun': 22,
    'Moon': 13,
    'Mars': 2,
    'Mercury': 21,
    'Jupiter': 17,
    'Venus': 27,
    'Saturn': 28,
    'Rahu': 12,
    'Ketu': 11,
    'Gulika': 22,
  },
  9: <String, int>{
    'Lagna': 20,
    'Sun': 2,
    'Moon': 25,
    'Mars': 15,
    'Mercury': 22,
    'Jupiter': 11,
    'Venus': 12,
    'Saturn': 14,
    'Rahu': 20,
    'Ketu': 12,
    'Gulika': 12,
  },
  10: <String, int>{
    'Lagna': 24,
    'Sun': 3,
    'Moon': 5,
    'Mars': 11,
    'Mercury': 7,
    'Jupiter': 15,
    'Venus': 29,
    'Saturn': 13,
    'Rahu': 18,
    'Ketu': 13,
    'Gulika': 21,
  },
  11: <String, int>{
    'Lagna': 10,
    'Sun': 23,
    'Moon': 12,
    'Mars': 6,
    'Mercury': 5,
    'Jupiter': 28,
    'Venus': 19,
    'Saturn': 15,
    'Rahu': 8,
    'Ketu': 14,
    'Gulika': 22,
  },
};

const Map<int, int> pushkaraBhagaSigns = <int, int>{
  0: 21,
  1: 14,
  2: 24,
  3: 7,
  4: 16,
  5: 19,
  6: 20,
  7: 3,
  8: 14,
  9: 7,
  10: 24,
  11: 27,
};

const Map<String, List<int>> pushkaraNavamsaParts = <String, List<int>>{
  'Fire': <int>[
    7,
    9,
  ],
  'Earth': <int>[
    3,
    5,
  ],
  'Air': <int>[
    6,
    8,
  ],
  'Water': <int>[
    1,
    3,
  ],
};

const List<String> grahaSamayaNames = <String>[
  'Snana',
  'Vastradharana',
  'Pundradharana',
  'Japa',
  'Pooja',
  'Agnihotra',
  'Upasana',
  'Bhojana',
  'Bhramana',
  'Rathasthita',
  'Rajyasthita',
  'Sabha',
  'Nidra',
  'Madhya',
  'Krodha',
  'Vyasana',
  'Dukha',
  'Peeda',
  'Mara',
  'Vyadhi',
  'Bandhana',
  'Kalaha',
  'Parihasa',
  'Sukha',
  'Hasya',
  'Kirti',
  'Santosha',
];

const List<String> nadiAmsaNames = <String>[
  'Vasudha',
  'Vaishnavi',
  'Brahmi',
  'Kaalakoota',
  'Shaankari',
  'Sudhaakari',
  'Samaa',
  'Saumyaa',
  'Surah',
  'Maya',
  'Manohara',
  'Maadhavi',
  'Manjuswanaa',
  'Ghoraa',
  'Kumbhini',
  'Kutilaa',
  'Prabhaa',
  'Para',
  'Payaswini',
  'Maalaa',
  'Jagati',
  'Jarjharaa',
  'Dhruvaa',
  'Musalaa',
  'Mudgaraa',
  'Paashaa',
  'Champakaa',
  'Daamakaa',
  'Mahi',
  'Kalusha',
  'Kamala',
  'Kaantaa',
  'Kaalaa',
  'Karikaraa',
  'Kshamaa',
  'Durdharaa',
  'Durbhaga',
  'Vishwaa',
  'Visheernaa',
  'Vicata',
  'Avila',
  'Vibhramaa',
  'Sukhadaa',
  'Snigdhaa',
  'Sodaraa',
  'Surasundari',
  'Amritaplaavini',
  'Kaaraa',
  'Kaamadhruk',
  'Dundubhi',
  'Gahvaraa',
  'Kundini',
  'Raudraa',
  'Vishaakhyaa',
  'Vishanaashini',
  'Nirmadaa',
  'Sheetalaa',
  'Nimnaa',
  'Preeta',
  'Priyavardhini',
  'Maanaghnaa',
  'Durbhaga',
  'Chitra',
  'Chitrini',
  'Chiranjeevi',
  'Bhoopaa',
  'Gadaharaa',
  'Naalaa',
  'Nalini',
  'Nirmala',
  'Nadi',
  'Sudhaamritaamshu',
  'Kalushankuraa',
  'Trailokyamohankari',
  'Mahaamaari',
  'Susheetalaa',
  'Sukhadaa',
  'Suprabhaa',
  'Shobhaa',
  'Shobhanaa',
  'Shivadaa',
  'Shiva',
  'Balaa',
  'Jwaalaa',
  'Kaala',
  'Gaadhaa',
  'Nootanaa',
  'Sumanoharaa',
  'Somavalli',
  'Somali',
  'Mangala',
  'Medha',
  'Shudhaa',
  'Mokshaapavargaa',
  'Valayaa',
  'Navaneetha',
  'Nishaachari',
  'Nivrutti',
  'Nigadaa',
  'Sarah',
  'Sangeeta',
  'Saamadaa',
  'Samaa',
  'Vishwambharaa',
  'Kumari',
  'Kokilaa',
  'Kunjaraakriti',
  'Aindraa',
  'Swaahaa',
  'Swaraa',
  'Brahmi',
  'Preeta',
  'Rakshajalaaplavaa',
  'Vaaruni',
  'Madira',
  'Maitri',
  'Haarini',
  'Harini',
  'Marut',
  'Dhananjyaa',
  'Dhanakari',
  'Dhanadaa',
  'Kachchhapa',
  'Ambuja',
  'Maanshani',
  'Shoolini',
  'Raudri',
  'Shiva',
  'Shivakari',
  'Kalaa',
  'Kundaa',
  'Mukunda',
  'Bharata',
  'Hasitaa',
  'Kadalee',
  'Smara',
  'Kandalaa',
  'Kokilaa',
  'Paapaa',
  'Kaamini',
  'Kalashodbhavaa',
  'Veeraprasoo',
  'Sangara',
  'Shatayagnaa',
  'Shatavari',
  'Pravihaa',
  'Patalini',
  'Naagaa',
  'Pankajaa',
  'Parameshwari',
];

const List<String> sageNadiList = <String>[
  'Agastya',
  'Angirasa',
  'Atri',
  'Bharadvaja',
  'Bhrigu',
  'Bhargava',
  'Gautama',
  'Jamadagni',
  'Kakabhushundi',
  'Kaushika',
  'Visvamitra',
  'Kratu',
  'Pulastya',
  'Shuka',
  'Valmiki',
  'Vasistha',
  'Vyasa',
  'Kasyapa',
  'Saptarishi',
  'Narada',
  'Markandeya',
  'Kapila',
  'Garga',
  'Parasara',
  'Arundhati',
  'Durvasa',
];

const List<String> nonSageNadiList = <String>[
  'Shiva',
  'Ganesha',
  'Skanda',
  'Meenakshi',
  'Nandi',
  'Brahma',
  'Surya',
  'Chandra',
  'Kuja',
  'Budha',
  'Guru',
  'Shukra',
  'Shani',
  'Jiva',
  'Bhogar',
  'Dhruva',
  'Chandra_Kala',
];

const Map<String, Map<String, String>> wearingRituals =
    <String, Map<String, String>>{
  'Sun': <String, String>{
    'Day': 'Sunday',
    'Metal': 'Gold or Copper',
    'Finger': 'Ring Finger',
    'Mantra': 'Om Ghrini Suryaya Namah',
  },
  'Moon': <String, String>{
    'Day': 'Monday',
    'Metal': 'Silver',
    'Finger': 'Little or Ring Finger',
    'Mantra': 'Om Som Somaya Namah',
  },
  'Mars': <String, String>{
    'Day': 'Tuesday',
    'Metal': 'Gold or Copper',
    'Finger': 'Ring Finger',
    'Mantra': 'Om Ang Angarakaya Namah',
  },
  'Mercury': <String, String>{
    'Day': 'Wednesday',
    'Metal': 'Gold or Silver',
    'Finger': 'Little Finger',
    'Mantra': 'Om Bum Budhaya Namah',
  },
  'Jupiter': <String, String>{
    'Day': 'Thursday',
    'Metal': 'Gold',
    'Finger': 'Index Finger',
    'Mantra': 'Om Brim Brihaspataye Namah',
  },
  'Venus': <String, String>{
    'Day': 'Friday',
    'Metal': 'Silver or Platinum',
    'Finger': 'Middle or Little Finger',
    'Mantra': 'Om Shum Shukraya Namah',
  },
  'Saturn': <String, String>{
    'Day': 'Saturday',
    'Metal': 'Silver, Iron, or Panchdhatu',
    'Finger': 'Middle Finger',
    'Mantra': 'Om Sham Shanaischaraya Namah',
  },
  'Rahu': <String, String>{
    'Day': 'Saturday or Wednesday',
    'Metal': 'Ashtadhatu or Silver',
    'Finger': 'Middle Finger',
    'Mantra': 'Om Ram Rahave Namah',
  },
  'Ketu': <String, String>{
    'Day': 'Tuesday',
    'Metal': 'Panchdhatu or Silver',
    'Finger': 'Middle or Ring Finger',
    'Mantra': 'Om Kem Ketave Namah',
  },
};

const Map<String, List<String>> uparatnas = <String, List<String>>{
  'Sun': <String>[
    'Red Spinel',
    'Red Garnet',
    'Rubellite',
  ],
  'Moon': <String>[
    'Moonstone',
    'Cultured Pearl',
    'White Coral',
  ],
  'Mars': <String>[
    'Red Agate',
    'Carnelian',
    'Bloodstone',
  ],
  'Mercury': <String>[
    'Peridot',
    'Green Tourmaline',
    'Tsavorite',
    'Green Jade',
  ],
  'Jupiter': <String>[
    'Citrine',
    'Yellow Topaz',
    'Golden Beryl',
  ],
  'Venus': <String>[
    'White Zircon',
    'White Topaz',
    'Opal',
    'White Quartz',
  ],
  'Saturn': <String>[
    'Amethyst',
    'Iolite',
    'Blue Tourmaline',
    'Lapis Lazuli',
  ],
  'Rahu': <String>[
    'Orange Zircon',
    'Spessartite',
    'Brown Tourmaline',
  ],
  'Ketu': <String>[
    'Tiger\'s Eye',
    'Turquoise',
    'Chrysoberyl',
  ],
};

const Map<String, List<String>> antagonisticGems = <String, List<String>>{
  'Ruby (Manikya)': <String>[
    'Diamond (Heera) or White Sapphire',
    'Blue Sapphire (Neelam)',
    'Hessonite (Gomed)',
    'Cat\'s Eye (Lehsuniya)',
  ],
  'Natural Pearl (Moti)': <String>[
    'Hessonite (Gomed)',
    'Cat\'s Eye (Lehsuniya)',
    'Blue Sapphire (Neelam)',
  ],
  'Red Coral (Moonga)': <String>[
    'Emerald (Panna)',
    'Diamond (Heera) or White Sapphire',
    'Blue Sapphire (Neelam)',
    'Hessonite (Gomed)',
    'Cat\'s Eye (Lehsuniya)',
  ],
  'Emerald (Panna)': <String>[
    'Natural Pearl (Moti)',
    'Red Coral (Moonga)',
  ],
  'Yellow Sapphire (Pukhraj)': <String>[
    'Diamond (Heera) or White Sapphire',
    'Emerald (Panna)',
  ],
  'Diamond (Heera) or White Sapphire': <String>[
    'Ruby (Manikya)',
    'Natural Pearl (Moti)',
    'Red Coral (Moonga)',
    'Yellow Sapphire (Pukhraj)',
  ],
  'Blue Sapphire (Neelam)': <String>[
    'Ruby (Manikya)',
    'Natural Pearl (Moti)',
    'Red Coral (Moonga)',
  ],
  'Hessonite (Gomed)': <String>[
    'Ruby (Manikya)',
    'Natural Pearl (Moti)',
    'Red Coral (Moonga)',
    'Yellow Sapphire (Pukhraj)',
  ],
  'Cat\'s Eye (Lehsuniya)': <String>[
    'Ruby (Manikya)',
    'Natural Pearl (Moti)',
    'Red Coral (Moonga)',
  ],
};

const Map<String, String> gemstones = <String, String>{
  'Sun': 'Ruby (Manikya)',
  'Moon': 'Natural Pearl (Moti)',
  'Mars': 'Red Coral (Moonga)',
  'Mercury': 'Emerald (Panna)',
  'Jupiter': 'Yellow Sapphire (Pukhraj)',
  'Venus': 'Diamond (Heera) or White Sapphire',
  'Saturn': 'Blue Sapphire (Neelam)',
  'Rahu': 'Hessonite (Gomed)',
  'Ketu': 'Cat\'s Eye (Lehsuniya)',
};

const Map<int, Map<String, Object>> chandrabalaHouses =
    <int, Map<String, Object>>{
  1: <String, Object>{
    'nature': 'Auspicious',
    'effect': 'Happiness & satisfaction',
    'good': true,
  },
  2: <String, Object>{
    'nature': 'Inauspicious',
    'effect': 'Financial loss',
    'good': false,
  },
  3: <String, Object>{
    'nature': 'Auspicious',
    'effect': 'Courage & victory',
    'good': true,
  },
  4: <String, Object>{
    'nature': 'Inauspicious',
    'effect': 'Fear & anxiety',
    'good': false,
  },
  5: <String, Object>{
    'nature': 'Inauspicious',
    'effect': 'Loss of position',
    'good': false,
  },
  6: <String, Object>{
    'nature': 'Auspicious',
    'effect': 'Defeat of enemies',
    'good': true,
  },
  7: <String, Object>{
    'nature': 'Auspicious',
    'effect': 'Success & fulfillment',
    'good': true,
  },
  8: <String, Object>{
    'nature': 'Very Inauspicious',
    'effect': 'Ashtama Chandra — danger, illness, emotional instability',
    'good': false,
  },
  9: <String, Object>{
    'nature': 'Inauspicious',
    'effect': 'Mental disturbance',
    'good': false,
  },
  10: <String, Object>{
    'nature': 'Auspicious',
    'effect': 'Success in career & endeavors',
    'good': true,
  },
  11: <String, Object>{
    'nature': 'Auspicious',
    'effect': 'Gains & profits',
    'good': true,
  },
  12: <String, Object>{
    'nature': 'Inauspicious',
    'effect': 'Expenditure & loss',
    'good': false,
  },
};

const Map<int, Map<String, Object>> navataraNames = <int, Map<String, Object>>{
  1: <String, Object>{
    'name': 'Janma',
    'english': 'Birth Star',
    'nature': 'Neutral',
    'auspicious': false,
  },
  2: <String, Object>{
    'name': 'Sampat',
    'english': 'Wealth Star',
    'nature': 'Auspicious',
    'auspicious': true,
  },
  3: <String, Object>{
    'name': 'Vipat',
    'english': 'Danger Star',
    'nature': 'Inauspicious',
    'auspicious': false,
  },
  4: <String, Object>{
    'name': 'Kshema',
    'english': 'Well-being Star',
    'nature': 'Auspicious',
    'auspicious': true,
  },
  5: <String, Object>{
    'name': 'Pratyak',
    'english': 'Obstruction Star',
    'nature': 'Inauspicious',
    'auspicious': false,
  },
  6: <String, Object>{
    'name': 'Sadhana',
    'english': 'Achievement Star',
    'nature': 'Auspicious',
    'auspicious': true,
  },
  7: <String, Object>{
    'name': 'Naidhana',
    'english': 'Destruction Star',
    'nature': 'Very Inauspicious',
    'auspicious': false,
  },
  8: <String, Object>{
    'name': 'Mitra',
    'english': 'Friendly Star',
    'nature': 'Auspicious',
    'auspicious': true,
  },
  9: <String, Object>{
    'name': 'Parama Mitra',
    'english': 'Best Friend Star',
    'nature': 'Most Auspicious',
    'auspicious': true,
  },
};

const Map<int, String> prashnaHouseMeanings = <int, String>{
  1: 'Self, body, health, appearance, character of querent',
  2: 'Wealth, family, speech, food, possessions',
  3: 'Siblings, courage, communication, short travel',
  4: 'Mother, land, vehicles, home, happiness, education',
  5: 'Children, intelligence, mantras, past merit (purva punya)',
  6: 'Enemies, disease, debts, obstacles, servants, litigation',
  7: 'Spouse, business partner, trade, missing person, war',
  8: 'Death, longevity, hidden things, inheritance, occult',
  9: 'Father, guru, dharma, fortune, long-distance travel, pilgrimage',
  10: 'Career, karma, authority, government, public life',
  11: 'Gains, fulfillment, elder siblings, income, desires',
  12: 'Loss, expenditure, imprisonment, moksha, foreign lands',
};

const Map<String, String> prashnaTimingDoshas = <String, String>{
  'rahu_kaal': 'Question asked during Rahu Kaal — answer unreliable',
  'gulika_kaal': 'Question asked during Gulika Kaal — inauspicious, deceived',
  'yamaganda': 'Question asked during Yamaganda — delays & obstacles in result',
  'ashtama_chandra':
      'Moon in 8th from natal — mental confusion, wrong question',
  'naidhana_tara': 'Transit in Naidhana Tara — destructive forces active',
};

const Map<String, Map<String, String>> mookPrashnaRules =
    <String, Map<String, String>>{
  'Left (Ida)': <String, String>{
    'answer_tendency': 'YES — favorable outcome',
    'querent_condition':
        'Querent is calm, question relates to gentle/creative matters',
    'success_probability': 'High for constructive queries',
  },
  'Right (Pingala)': <String, String>{
    'answer_tendency': 'YES with effort — outcome requires action',
    'querent_condition':
        'Querent is agitated, question relates to conflict/competition',
    'success_probability': 'High for aggressive/assertive queries',
  },
  'Sushumna (Both)': <String, String>{
    'answer_tendency': 'VOID — question dismissed',
    'querent_condition': 'Question is invalid or the querent is not serious',
    'success_probability': 'None — rephrase or re-time the question',
  },
};

const Map<String, Map<String, String>> directionalSignificators =
    <String, Map<String, String>>{
  'E': <String, String>{
    'planet': 'Sun',
    'nature': 'Royal authority, father, government',
    'element': 'Fire',
  },
  'SE': <String, String>{
    'planet': 'Venus',
    'nature': 'Romance, luxury, women, art',
    'element': 'Fire',
  },
  'S': <String, String>{
    'planet': 'Mars',
    'nature': 'Conflict, surgery, land, brothers',
    'element': 'Fire',
  },
  'SW': <String, String>{
    'planet': 'Rahu',
    'nature': 'Hidden forces, foreign, unconventional',
    'element': 'Earth',
  },
  'W': <String, String>{
    'planet': 'Saturn',
    'nature': 'Labor, servants, delays, longevity',
    'element': 'Air',
  },
  'NW': <String, String>{
    'planet': 'Moon',
    'nature': 'Mind, mother, travel, fluids',
    'element': 'Air',
  },
  'N': <String, String>{
    'planet': 'Mercury',
    'nature': 'Commerce, speech, intellect, youth',
    'element': 'Water',
  },
  'NE': <String, String>{
    'planet': 'Jupiter',
    'nature': 'Wisdom, dharma, children, guru',
    'element': 'Water',
  },
};

const Map<int, Map<String, String>> rashiNature = <int, Map<String, String>>{
  0: <String, String>{
    'mobility': 'Chara (Movable)',
    'element': 'Fire',
    'gender': 'Male',
  },
  1: <String, String>{
    'mobility': 'Sthira (Fixed)',
    'element': 'Earth',
    'gender': 'Female',
  },
  2: <String, String>{
    'mobility': 'Dvisvabhava (Dual)',
    'element': 'Air',
    'gender': 'Male',
  },
  3: <String, String>{
    'mobility': 'Chara (Movable)',
    'element': 'Water',
    'gender': 'Female',
  },
  4: <String, String>{
    'mobility': 'Sthira (Fixed)',
    'element': 'Fire',
    'gender': 'Male',
  },
  5: <String, String>{
    'mobility': 'Dvisvabhava (Dual)',
    'element': 'Earth',
    'gender': 'Female',
  },
  6: <String, String>{
    'mobility': 'Chara (Movable)',
    'element': 'Air',
    'gender': 'Male',
  },
  7: <String, String>{
    'mobility': 'Sthira (Fixed)',
    'element': 'Water',
    'gender': 'Female',
  },
  8: <String, String>{
    'mobility': 'Dvisvabhava (Dual)',
    'element': 'Fire',
    'gender': 'Male',
  },
  9: <String, String>{
    'mobility': 'Chara (Movable)',
    'element': 'Earth',
    'gender': 'Female',
  },
  10: <String, String>{
    'mobility': 'Sthira (Fixed)',
    'element': 'Air',
    'gender': 'Male',
  },
  11: <String, String>{
    'mobility': 'Dvisvabhava (Dual)',
    'element': 'Water',
    'gender': 'Female',
  },
};

const List<String> rashiNames = <String>[
  'Mesha (Aries)',
  'Vrishabha (Taurus)',
  'Mithuna (Gemini)',
  'Karka (Cancer)',
  'Simha (Leo)',
  'Kanya (Virgo)',
  'Tula (Libra)',
  'Vrischika (Scorpio)',
  'Dhanu (Sagittarius)',
  'Makara (Capricorn)',
  'Kumbha (Aquarius)',
  'Meena (Pisces)',
];

const List<int> maleficTithis = <int>[
  4,
  9,
  14,
  19,
  24,
  29,
];

const Map<String, (List<String>, List<String>)> directionalOmens =
    <String, (List<String>, List<String>)>{
  'East': (
    <String>[
      'horse',
      'white',
      'flower',
      'umbrella',
    ],
    <String>[
      'dog',
      'net',
      'hunter',
    ]
  ),
  'South': (
    <String>[
      'corpse',
      'flesh',
      'fire',
    ],
    <String>[
      'weapon',
      'torture',
      'crying',
    ]
  ),
  'West': (
    <String>[
      'virgin',
      'curd',
      'milk',
    ],
    <String>[
      'liquor',
      'hermaphrodite',
      'weapon',
    ]
  ),
  'North': (
    <String>[
      'cow',
      'brahmana',
      'sadhu',
      'bell',
    ],
    <String>[
      'plough',
      'wicked',
      'seat',
    ]
  ),
  'Left': (
    <String>[
      'jackal',
      'cuckoo',
      'mongoose',
      'peacock',
    ],
    <String>[
      'snake',
      'cat',
    ]
  ),
  'Right': (
    <String>[
      'snake',
      'cat',
    ],
    <String>[
      'jackal',
      'mongoose',
    ]
  ),
};

const Map<String, Map<String, Object>> commodityRules =
    <String, Map<String, Object>>{
  'Gold': <String, Object>{
    'rulers': <String>[
      'Sun',
      'Jupiter',
    ],
    'teji_trigger': 'Malefics in Leo/Sagittarius',
  },
  'Silver': <String, Object>{
    'rulers': <String>[
      'Moon',
      'Venus',
    ],
    'teji_trigger': 'Venus in Cancer/Taurus',
  },
  'Copper': <String, Object>{
    'rulers': <String>[
      'Mars',
    ],
    'teji_trigger': 'Mars in Aries/Scorpio',
  },
  'Iron': <String, Object>{
    'rulers': <String>[
      'Saturn',
    ],
    'teji_trigger': 'Saturn retro/in Aquarius',
  },
  'Lead/Zinc': <String, Object>{
    'rulers': <String>[
      'Rahu',
    ],
    'teji_trigger': 'Rahu in Gemini',
  },
  'Grains (Wheat/Rice)': <String, Object>{
    'rulers': <String>[
      'Jupiter',
      'Moon',
    ],
    'teji_trigger': 'Jupiter in 1/4/7/10',
  },
  'Pulses': <String, Object>{
    'rulers': <String>[
      'Mars',
    ],
    'teji_trigger': 'Mars in Taurus',
  },
  'Oil/Gas': <String, Object>{
    'rulers': <String>[
      'Saturn',
      'Rahu',
    ],
    'teji_trigger': 'Saturn in Air signs',
  },
  'Silk/Textiles': <String, Object>{
    'rulers': <String>[
      'Venus',
    ],
    'teji_trigger': 'Venus in Pisces',
  },
  'Sugar/Sweets': <String, Object>{
    'rulers': <String>[
      'Venus',
      'Jupiter',
    ],
    'teji_trigger': 'Benefics in Gemini',
  },
  'Spices': <String, Object>{
    'rulers': <String>[
      'Mars',
      'Sun',
    ],
    'teji_trigger': 'Sun in Virgo',
  },
  'Gems': <String, Object>{
    'rulers': <String>[
      'Sun',
      'Venus',
    ],
    'teji_trigger': 'Sun in Libra (Mandi) or Leo (Teji)',
  },
  'Chemicals': <String, Object>{
    'rulers': <String>[
      'Rahu',
      'Mars',
    ],
    'teji_trigger': 'Rahu in Aries',
  },
  'Cattle': <String, Object>{
    'rulers': <String>[
      'Moon',
      'Venus',
    ],
    'teji_trigger': 'Moon in Taurus',
  },
  'Horses': <String, Object>{
    'rulers': <String>[
      'Mars',
      'Jupiter',
    ],
    'teji_trigger': 'Mars in Dhanu',
  },
  'Flowers': <String, Object>{
    'rulers': <String>[
      'Venus',
    ],
    'teji_trigger': 'Venus in Pushya',
  },
  'Medicines': <String, Object>{
    'rulers': <String>[
      'Sun',
      'Moon',
    ],
    'teji_trigger': 'Sun in Aquarius',
  },
  'Perfumes': <String, Object>{
    'rulers': <String>[
      'Venus',
    ],
    'teji_trigger': 'Venus in Karka',
  },
  'Sandalwood': <String, Object>{
    'rulers': <String>[
      'Jupiter',
    ],
    'teji_trigger': 'Jupiter in Scorpio',
  },
  'Ivory': <String, Object>{
    'rulers': <String>[
      'Sun',
      'Mercury',
    ],
    'teji_trigger': 'Mercury in Leo',
  },
  'Slaves/Labor': <String, Object>{
    'rulers': <String>[
      'Saturn',
    ],
    'teji_trigger': 'Saturn in Makara',
  },
  'Salt': <String, Object>{
    'rulers': <String>[
      'Moon',
    ],
    'teji_trigger': 'Moon in Scorpio',
  },
};

const Map<String, Map<String, Object>> bhukampaMandalas =
    <String, Map<String, Object>>{
  'Vāyu': <String, Object>{
    'nak_indices': <int>[
      0,
      5,
      7,
      12,
      13,
      14,
      15,
    ],
    'omens': 'Dust storms, violent winds, dim sun',
    'effect': 'Crop failure, breathing issues, famine',
  },
  'Agni': <String, Object>{
    'nak_indices': <int>[
      1,
      2,
      8,
      10,
      11,
      16,
      25,
    ],
    'omens': 'Fiery skies, meteors, glowing horizons',
    'effect': 'Fires, drought, military conflict, royal unrest',
  },
  'Indra': <String, Object>{
    'nak_indices': <int>[
      3,
      17,
      18,
      21,
      22,
      23,
      27,
    ],
    'omens': 'Thunder without rain, rainbow at night',
    'effect': 'Destruction of elitist structures, harm to leaders',
  },
  'Varuṇa': <String, Object>{
    'nak_indices': <int>[
      6,
      9,
      19,
      20,
      24,
      26,
      27,
    ],
    'omens': 'Rainbows, sea turbulence, unusual cloud shapes',
    'effect': 'Heavy floods, oceanic prosperity, health of people',
  },
};

const Map<String, Map<String, Object>> kurmaChakraMappings =
    <String, Map<String, Object>>{
  'Central (Madhyadeśa)': <String, Object>{
    'nak_indices': <int>[
      17,
      18,
      19,
    ],
    'global_regions':
        'Central parts of continents, Middle East, Central Africa',
    'national_regions': 'Central Asia, Egypt, Iraq, Saudi Arabia',
    'local_regions':
        'Central India, Madhya Pradesh, Uttar Pradesh (partial), Delhi-NCR',
  },
  'East (Pūrva)': <String, Object>{
    'nak_indices': <int>[
      20,
      21,
      22,
    ],
    'global_regions': 'Eastern Hemisphere, East Asia, Far East',
    'national_regions': 'China, Japan, Koreas, Eastern Russia',
    'local_regions': 'Bengal, Odisha, Assam, Bihar, Eastern UP',
  },
  'South-East (Āgneya)': <String, Object>{
    'nak_indices': <int>[
      23,
      24,
      25,
    ],
    'global_regions': 'South-East Asia, Oceania, Australia/New Zealand',
    'national_regions': 'Indonesia, Philippines, Malaysia, Thailand, Australia',
    'local_regions': 'Andhra Pradesh, Coastal Odisha, Andaman Islands',
  },
  'South (Dakṣiṇa)': <String, Object>{
    'nak_indices': <int>[
      26,
      0,
      1,
    ],
    'global_regions': 'Southern Hemisphere, South America, Southern Africa',
    'national_regions': 'Peru, Chile, Ecuador, South Africa, Sri Lanka',
    'local_regions': 'Tamil Nadu, Kerala, Karnataka',
  },
  'South-West (Nairṛtha)': <String, Object>{
    'nak_indices': <int>[
      2,
      3,
      4,
    ],
    'global_regions': 'South-Western borders, South-West Africa',
    'national_regions': 'Brazil, Argentina, West African nations',
    'local_regions': 'Maharashtra, Goa, Konkan coast, Gujarat (South)',
  },
  'West (Paśchima)': <String, Object>{
    'nak_indices': <int>[
      5,
      6,
      7,
    ],
    'global_regions': 'Western Hemisphere, North America, Western Europe',
    'national_regions': 'USA, Canada, UK, France, Spain, Iran, Pakistan',
    'local_regions': 'Gujarat (West), Rajasthan (West), Punjab (West)',
  },
  'North-West (Vāyavya)': <String, Object>{
    'nak_indices': <int>[
      8,
      9,
      10,
    ],
    'global_regions': 'North-Western vast lands, Northern Europe, Greenland',
    'national_regions': 'Afghanistan, Central Asian \'Stans\', Scandinavia',
    'local_regions': 'Punjab (North), Haryana, Kashmir borders',
  },
  'North (Uttara)': <String, Object>{
    'nak_indices': <int>[
      11,
      12,
      13,
    ],
    'global_regions': 'Arctic/Sub-Arctic regions, Northern Asia',
    'national_regions': 'Russia (North), Northern China, Mongolia',
    'local_regions': 'Himalayan belt, Kashmir, Ladakh, Tibet',
  },
  'North-East (Aiśānya)': <String, Object>{
    'nak_indices': <int>[
      14,
      15,
      16,
    ],
    'global_regions': 'North-Eastern Eurasia',
    'national_regions': 'Nepal, Bhutan, Tibet (East)',
    'local_regions': 'Sikkim, North-East India, Arunachal Pradesh',
  },
};

const Map<String, Map<String, List<String>>> kurmaChakraPlanetaryEffects =
    <String, Map<String, List<String>>>{
  'Malefics': <String, List<String>>{
    'planets': <String>[
      'Saturn',
      'Mars',
      'Rahu',
      'Ketu',
      'Sun',
    ],
    'impact_descriptors': <String>[
      'Severe destruction and hardship',
      'Political instability and leadership crises',
      'High risk of natural disasters (earthquakes, tremors, tsunamis)',
      'War, border conflicts, or military tension',
      'Economic downturn and disruption of trade',
      'Famine or agricultural failure',
    ],
  },
  'Benefics': <String, List<String>>{
    'planets': <String>[
      'Jupiter',
      'Venus',
      'Mercury',
      'Moon',
    ],
    'impact_descriptors': <String>[
      'Economic growth and prosperity',
      'Agricultural success and food abundance',
      'Peaceful relations and diplomatic success',
      'Heavy but auspicious rainfall',
      'Stability in leadership and public contentment',
      'Flourishing of arts and culture',
    ],
  },
};

const Map<int, Map<String, Object>> eclipseEffectsBySign =
    <int, Map<String, Object>>{
  0: <String, Object>{
    'sign': 'Mesha',
    'affected_regions': <String>[
      'Pañchāla',
      'Kaliṅga',
      'Kāśmīra',
    ],
    'peoples': <String>[
      'Warriors',
      'Hunters',
    ],
    'crops': <String>[
      'Wheat',
      'Barley',
    ],
    'general_effect': 'Fire disasters, suffering for warriors',
  },
  1: <String, Object>{
    'sign': 'Vṛṣabha',
    'affected_regions': <String>[
      'Kuru',
      'Pañchāla',
    ],
    'peoples': <String>[
      'Shepherds',
      'Traders',
    ],
    'crops': <String>[
      'Rice',
      'Sugarcane',
    ],
    'general_effect': 'Loss of cattle, agricultural hardship',
  },
  2: <String, Object>{
    'sign': 'Mithuna',
    'affected_regions': <String>[
      'Yamunā banks',
      'Virāṭa',
    ],
    'peoples': <String>[
      'Artists',
      'Royalty',
    ],
    'crops': <String>[
      'Cotton',
    ],
    'general_effect': 'Harm to royalty and artists',
  },
  3: <String, Object>{
    'sign': 'Karka',
    'affected_regions': <String>[
      'Vaṅga',
      'Kosala',
    ],
    'peoples': <String>[
      'Fishermen',
      'Wrestlers',
    ],
    'crops': <String>[
      'Paddy',
    ],
    'general_effect': 'Food grain threats, regional affliction',
  },
  4: <String, Object>{
    'sign': 'Siṃha',
    'affected_regions': <String>[
      'Vidarbha',
      'Kaliṅga',
    ],
    'peoples': <String>[
      'Kings',
      'Forest dwellers',
    ],
    'crops': <String>[
      'Wild herbs',
    ],
    'general_effect': 'General destruction, royal suffering',
  },
  5: <String, Object>{
    'sign': 'Kanyā',
    'affected_regions': <String>[
      'Sindhu',
      'Sauvīra',
    ],
    'peoples': <String>[
      'Women',
      'Artisans',
      'Scribes',
    ],
    'crops': <String>[
      'Sesame',
    ],
    'general_effect': 'Harm to women and artisans',
  },
  6: <String, Object>{
    'sign': 'Tulā',
    'affected_regions': <String>[
      'Avantī',
      'Maru',
    ],
    'peoples': <String>[
      'Merchants',
      'Weavers',
    ],
    'crops': <String>[
      'Flowers',
    ],
    'general_effect': 'Trading class suffering',
  },
  7: <String, Object>{
    'sign': 'Vṛśchika',
    'affected_regions': <String>[
      'Madra',
      'Choḷa',
    ],
    'peoples': <String>[
      'Soldiers',
      'Poison-dealers',
    ],
    'crops': <String>[
      'Medicinals',
    ],
    'general_effect': 'Venomous threats, military conflicts',
  },
  8: <String, Object>{
    'sign': 'Dhanu',
    'affected_regions': <String>[
      'Pārata',
      'Śaka',
    ],
    'peoples': <String>[
      'Horse-riders',
      'Priests',
    ],
    'crops': <String>[
      'Fruits',
    ],
    'general_effect': 'Affliction for travelers and archers',
  },
  9: <String, Object>{
    'sign': 'Makara',
    'affected_regions': <String>[
      'Madra',
      'Kulūta',
    ],
    'peoples': <String>[
      'Laborers',
      'Farmers',
    ],
    'crops': <String>[
      'Roots',
    ],
    'general_effect': 'Agricultural hardship, labor suffering',
  },
  10: <String, Object>{
    'sign': 'Kumbha',
    'affected_regions': <String>[
      'Māṇḍavya',
      'Tuṣāra',
    ],
    'peoples': <String>[
      'Water-men',
      'Foreigners',
    ],
    'crops': <String>[
      'Sugarcane',
    ],
    'general_effect': 'Flooding, foreigner suffering',
  },
  11: <String, Object>{
    'sign': 'Mīna',
    'affected_regions': <String>[
      'Kāśmīra',
      'Cīna',
    ],
    'peoples': <String>[
      'Fishermen',
      'Ascetics',
    ],
    'crops': <String>[
      'Aquatic produce',
    ],
    'general_effect': 'Maritime disasters, ascetic suffering',
  },
};

const Map<String, double> idealProportions = <String, double>{
  'face_length_angulas': 12.0,
  'forehead_height_angulas': 4.0,
  'nose_length_angulas': 4.0,
  'chin_to_nose_angulas': 4.0,
  'ear_length_angulas': 4.0,
  'eye_length_angulas': 2.0,
  'mouth_width_angulas': 4.0,
};

const Map<String, String> deathSigns = <String, String>{
  'cannot_see_eyebrow_shadow': 'Death predicted in 9 days',
  'cannot_hear_sound_when_ears_closed': 'Death predicted in 7 days',
  'tongue_appears_black': 'Death predicted in 6 months',
  'note': 'These are observational signs, not chart-computed',
};

const Map<String, String> genderPrediction = <String, String>{
  'ida_dominant': 'Female child predicted',
  'pingala_dominant': 'Male child predicted',
  'sushumna_dominant': 'Indeterminate / Napumsaka (neither) / miscarriage risk',
  'note':
      'Requires observation of active Nadi at the exact moment of conception',
};

const Map<String, String> longevityRules = <String, String>{
  'continuous_pingala_16_prahars':
      'Life expectancy: approximately 2 more years',
  'continuous_pingala_3_days_nights':
      'Life expectancy: approximately 1 more year',
  'continuous_pingala_1_month': 'Life expectancy: approximately 2 more days',
  'continuous_sushumna_5_ghatis':
      'Indicates immediate death / extremely critical condition',
  'ideal_pattern':
      'Left (Ida) flows during day, Right (Pingala) at night → long life',
  'daily_breath_count':
      '21,600 breaths per 24 hours (15 per minute) is the ideal rate',
  'note':
      'These rules require real-time breath observation and cannot be computed from a birth chart',
};

const Map<String, Object> prashnaRules = <String, Object>{
  'question_from_active_side':
      'YES — The desired object/outcome will be attained (Siddhi)',
  'question_from_inactive_side':
      'NO — The desired outcome will not be fulfilled',
  'question_during_sushumna':
      'VOID — There is no valid question; the query itself is empty',
  'question_direction_match': <String, List<String>>{
    'Left (Ida)': <String>[
      'South',
      'West',
    ],
    'Right (Pingala)': <String>[
      'East',
      'North',
    ],
  },
};

const Map<String, Map<String, Object>> nadiActivityMatrix =
    <String, Map<String, Object>>{
  'Left (Ida)': <String, Object>{
    'nature': 'Lunar/Chandra Swara — gentle, creative, nurturing',
    'suitable_activities': <String>[
      'Meditation & spiritual pursuits',
      'Charity & acts of service',
      'Healing & administering medicine',
      'Learning, study & teaching',
      'Long-distance travel',
      'Wearing new ornaments/clothes',
      'Treaty signing & peace-making',
      'Marriage & auspicious rites',
      'Building temples & religious works',
      'Cultivating land & agriculture',
      'Singing, music & art',
      'Emotional conversations',
    ],
    'unsuitable_for': 'Warfare, confrontation, harsh or cruel tasks',
    'verse_ref':
        'Verse 113: All works performed during lunar swara are successful',
  },
  'Right (Pingala)': <String, Object>{
    'nature': 'Solar/Surya Swara — active, assertive, physical',
    'suitable_activities': <String>[
      'Warfare & combat',
      'Physical exercise & sports',
      'Studying scriptures (intensive study)',
      'Hunting & controlling animals',
      'Debate & argumentation',
      'Short-distance travel',
      'Eating & drinking',
      'Harsh or difficult tasks',
      'Gambling & competitive ventures',
      'Administrative & governmental work',
    ],
    'unsuitable_for':
        'Gentle activities, healing, peace-making, spiritual rites',
    'verse_ref':
        'Verse 123: Cruel, harsh, and dynamic works succeed during solar swara',
  },
  'Sushumna (Both)': <String, Object>{
    'nature': 'Transition/Void — highly spiritual, worldly-inactive',
    'suitable_activities': <String>[
      'Worship & devotion only',
      'Meditation & Yoga',
    ],
    'unsuitable_for': 'ALL worldly activities — will not succeed',
    'verse_ref':
        'Sushumna flow occurs briefly during Nadi transitions; avoid all mundane work',
  },
};

const Map<String, Map<String, Object>> tattvaActivityMatrix =
    <String, Map<String, Object>>{
  'Vayu (Air)': <String, Object>{
    'nature': 'Inauspicious for material work',
    'suitable_activities': <String>[
      'Uchatan (driving away/separation)',
      'Physical exercise & training',
      'Movement & short travel',
      'Mantra for protection',
    ],
    'unsuitable_for':
        'Stable endeavors, new beginnings, financial transactions',
    'general_outcome': 'More negative than positive results expected',
    'special_rule': 'If Air flows in Ida Nadi, it becomes auspicious',
  },
  'Tejas (Fire)': <String, Object>{
    'nature': 'Mixed — sharp/destructive work',
    'suitable_activities': <String>[
      'Warfare & competition',
      'Difficult tasks requiring aggression',
      'Fire oblations (specific Homas)',
      'Metallurgy & forge work',
      'Debate & confrontation',
      'Administration of poison/medicine',
    ],
    'unsuitable_for': 'Peaceful work, charity, marriage, new ventures',
    'general_outcome':
        'Loss or damage likely for peaceful activities; success for sharp work',
    'special_rule':
        'If Fire flows in Ida (Left) Nadi, it is auspicious; otherwise destructive',
  },
  'Prithvi (Earth)': <String, Object>{
    'nature': 'Most Auspicious — stable & grounding',
    'suitable_activities': <String>[
      'Long-distance travel',
      'Charity & donations',
      'Marriage & auspicious ceremonies',
      'Installing deities (Murti Pratishtha)',
      'Starting education & study',
      'Entering new homes/cities/villages',
      'Agriculture (sowing seeds, land purchase)',
      'Trade & business dealings',
      'Treaty agreements & friendships',
      'Wearing new clothes/ornaments',
      'Coronation & meeting officials',
      'Singing, dancing, music',
      'Collecting wealth & grains',
      'Starting construction (wells, tanks, buildings)',
    ],
    'unsuitable_for': 'Nothing — all work undertaken is fruitful',
    'general_outcome': 'All works expected to succeed',
    'special_rule':
        'Most positive and optimistic Tattva; favorable in both Nadis',
  },
  'Aap (Water)': <String, Object>{
    'nature': 'Auspicious — growth & movement',
    'suitable_activities': <String>[
      'Short-term activities yielding quick results',
      'Mental work & creative projects',
      'Healing & cleansing rituals',
      'Peaceful negotiations',
      'Water-related ceremonies',
      'Administering medicine & treatment',
      'Planting & nurturing growth',
    ],
    'unsuitable_for':
        'May yield mediocre results for long-term material ventures',
    'general_outcome': 'Auspicious; traveler will return safely',
    'special_rule':
        'If Water flows in Ida Nadi → abundant rains & good crops predicted',
  },
  'Akasha (Ether)': <String, Object>{
    'nature': 'Inauspicious for all material work',
    'suitable_activities': <String>[
      'Meditation & spiritual practice',
      'Worship & devotion',
      'Yoga & Pranayama',
      'Contemplation of Brahman',
    ],
    'unsuitable_for':
        'ALL material ventures — will not bring any material gain',
    'general_outcome': 'Ordinary or nil results for worldly activities',
    'special_rule':
        'In Prashna (questioning): if Akasha flows, \'there is NO question at all\'',
  },
};

const Map<String, Map<String, Object>> nadiAuspiciousDirections =
    <String, Map<String, Object>>{
  'Left (Ida)': <String, Object>{
    'auspicious': <String>[
      'South',
      'West',
    ],
    'inauspicious': <String>[
      'North',
      'East',
    ],
    'travel_note':
        'Long-distance travel is auspicious during Ida flow (Verse 113).',
  },
  'Right (Pingala)': <String, Object>{
    'auspicious': <String>[
      'East',
      'North',
    ],
    'inauspicious': <String>[
      'South',
      'West',
    ],
    'travel_note':
        'Short-distance travel and assertive journeys are auspicious during Pingala flow (Verse 123).',
  },
};

const Map<String, Map<String, Object>> tattvaBreathLength =
    <String, Map<String, Object>>{
  'Vayu (Air)': <String, Object>{
    'fingers': 8,
    'inches': 6,
    'quality': 'Acidic/Sour taste, Blue/Grey, Circular shape on mirror',
  },
  'Tejas (Fire)': <String, Object>{
    'fingers': 4,
    'inches': 3,
    'quality': 'Pungent/Hot taste, Red, Triangular shape on mirror',
  },
  'Prithvi (Earth)': <String, Object>{
    'fingers': 12,
    'inches': 9,
    'quality': 'Sweet taste, Yellow, Square shape on mirror',
  },
  'Aap (Water)': <String, Object>{
    'fingers': 16,
    'inches': 12,
    'quality': 'Salty taste, White, Half-moon shape on mirror',
  },
  'Akasha (Ether)': <String, Object>{
    'fingers': 0,
    'inches': 0,
    'quality': 'Bitter taste, Black/Indistinct, Scattered dots on mirror',
  },
};

const Map<String, Map<String, Object>> entranceAuspiciousness =
    <String, Map<String, Object>>{
  'N': <String, Object>{
    'overall': 'Auspicious',
    'best_padas': <int>[
      4,
      5,
    ],
    'deity': 'Kubera (Wealth)',
  },
  'NE': <String, Object>{
    'overall': 'Most Auspicious',
    'best_padas': <int>[
      1,
    ],
    'deity': 'Isha (Divine Grace)',
  },
  'E': <String, Object>{
    'overall': 'Auspicious',
    'best_padas': <int>[
      4,
      5,
    ],
    'deity': 'Indra (Power)',
  },
  'SE': <String, Object>{
    'overall': 'Neutral/Caution',
    'best_padas': <int>[
      4,
    ],
    'deity': 'Agni (Fire)',
  },
  'S': <String, Object>{
    'overall': 'Inauspicious (mostly)',
    'best_padas': <int>[
      4,
    ],
    'deity': 'Yama (Death)',
  },
  'SW': <String, Object>{
    'overall': 'Inauspicious',
    'best_padas': <Object?>[],
    'deity': 'Nirrti (Destruction)',
  },
  'W': <String, Object>{
    'overall': 'Neutral',
    'best_padas': <int>[
      4,
      5,
    ],
    'deity': 'Varuna (Water)',
  },
  'NW': <String, Object>{
    'overall': 'Neutral/Caution',
    'best_padas': <int>[
      4,
    ],
    'deity': 'Vayu (Wind)',
  },
};

const Map<String, Map<String, Object>> roomPlacementRules =
    <String, Map<String, Object>>{
  'NE (Ishanya)': <String, Object>{
    'recommended': <String>[
      'Puja Room / Temple',
      'Meditation Room',
      'Water Tank / Well',
    ],
    'avoid': <String>[
      'Toilet',
      'Kitchen',
      'Heavy Storage',
    ],
    'reason': 'Most sacred direction — abode of Isha; water element zone',
  },
  'N (Uttara)': <String, Object>{
    'recommended': <String>[
      'Treasury / Vault',
      'Living Room',
      'Open Space',
    ],
    'avoid': <String>[
      'Kitchen',
      'Toilet',
    ],
    'reason': 'Kubera\'s direction — keep open for wealth flow',
  },
  'NW (Vayavya)': <String, Object>{
    'recommended': <String>[
      'Guest Room',
      'Granary / Storage',
      'Garage / Vehicle Storage',
    ],
    'avoid': <String>[
      'Master Bedroom',
      'Puja Room',
    ],
    'reason': 'Vayu (Wind) zone — transient occupancy, storage',
  },
  'E (Purva)': <String, Object>{
    'recommended': <String>[
      'Main Entrance',
      'Study / Library',
      'Bath / Washroom',
    ],
    'avoid': <String>[
      'Toilet (septic)',
    ],
    'reason': 'Surya/Indra direction — morning sunlight, knowledge, vitality',
  },
  'Center (Brahma)': <String, Object>{
    'recommended': <String>[
      'Open Courtyard (Chowk)',
      'Brahmasthan — keep open & clear',
    ],
    'avoid': <String>[
      'ANY construction — pillars, walls, stairs, toilets',
    ],
    'reason': 'Brahmasthan must remain unobstructed — cosmic navel',
  },
  'W (Paschima)': <String, Object>{
    'recommended': <String>[
      'Dining Room',
      'Children\'s Room',
      'Study',
    ],
    'avoid': <String>[
      'Main Entrance',
    ],
    'reason': 'Varuna\'s direction — evening calm, moderation',
  },
  'SE (Agneya)': <String, Object>{
    'recommended': <String>[
      'Kitchen',
      'Fire Pit / Havan Kund',
      'Electrical Room',
    ],
    'avoid': <String>[
      'Water Tank',
      'Bedroom',
      'Puja Room',
    ],
    'reason': 'Agni (Fire) direction — cooking, transformation',
  },
  'S (Dakshina)': <String, Object>{
    'recommended': <String>[
      'Bedroom',
      'Store Room',
      'Heavy Furniture',
    ],
    'avoid': <String>[
      'Main Entrance',
      'Water Tank',
    ],
    'reason': 'Yama\'s direction — rest, heaviness, stability',
  },
  'SW (Nairutya)': <String, Object>{
    'recommended': <String>[
      'Master Bedroom',
      'Owner\'s Study',
      'Heavy Storage',
    ],
    'avoid': <String>[
      'Kitchen',
      'Main Entrance',
      'Children\'s Room',
    ],
    'reason':
        'Nirrti\'s direction — stability, authority, heaviest construction here',
  },
};

const Map<String, Map<String, Object>> marmaPoints =
    <String, Map<String, Object>>{
  'Brahma_Marma': <String, Object>{
    'location': 'Center of plot',
    'fraction': (0.5, 0.5),
    'severity': 'Most critical — never obstruct',
  },
  'NE_Marma': <String, Object>{
    'location': 'NE corner junction',
    'fraction': (0.0, 0.0),
    'severity': 'Highly sensitive — keep open/water',
  },
  'NW_Marma': <String, Object>{
    'location': 'NW corner junction',
    'fraction': (0.0, 1.0),
    'severity': 'Sensitive — air element zone',
  },
  'SE_Marma': <String, Object>{
    'location': 'SE corner junction',
    'fraction': (1.0, 0.0),
    'severity': 'Sensitive — fire element zone',
  },
  'SW_Marma': <String, Object>{
    'location': 'SW corner junction',
    'fraction': (1.0, 1.0),
    'severity': 'Sensitive — earth element zone',
  },
  'N_Marma': <String, Object>{
    'location': 'Center of North wall',
    'fraction': (0.0, 0.5),
    'severity': 'Moderate',
  },
  'S_Marma': <String, Object>{
    'location': 'Center of South wall',
    'fraction': (1.0, 0.5),
    'severity': 'Moderate',
  },
  'E_Marma': <String, Object>{
    'location': 'Center of East wall',
    'fraction': (0.5, 0.0),
    'severity': 'Moderate',
  },
  'W_Marma': <String, Object>{
    'location': 'Center of West wall',
    'fraction': (0.5, 1.0),
    'severity': 'Moderate',
  },
};

const Map<String, Map<String, String>> vastuPurushaGridZones =
    <String, Map<String, String>>{
  'NE (Ishanya)': <String, String>{
    'deity': 'Isha / Parjanya',
    'element': 'Water',
    'planet': 'Jupiter',
  },
  'N (Uttara)': <String, String>{
    'deity': 'Kubera / Soma',
    'element': 'Water',
    'planet': 'Mercury',
  },
  'NW (Vayavya)': <String, String>{
    'deity': 'Vayu / Antariksha',
    'element': 'Air',
    'planet': 'Moon',
  },
  'E (Purva)': <String, String>{
    'deity': 'Indra / Surya',
    'element': 'Fire',
    'planet': 'Sun',
  },
  'Center (Brahma)': <String, String>{
    'deity': 'Brahma (9 padas)',
    'element': 'Akasha',
    'planet': 'None',
  },
  'W (Paschima)': <String, String>{
    'deity': 'Varuna',
    'element': 'Water',
    'planet': 'Saturn',
  },
  'SE (Agneya)': <String, String>{
    'deity': 'Agni / Vithi',
    'element': 'Fire',
    'planet': 'Venus',
  },
  'S (Dakshina)': <String, String>{
    'deity': 'Yama / Gandharva',
    'element': 'Earth',
    'planet': 'Mars',
  },
  'SW (Nairutya)': <String, String>{
    'deity': 'Nirrti / Pitri',
    'element': 'Earth',
    'planet': 'Rahu',
  },
};

const String brahmaCenter = 'Brahma (Brahmasthan — 9 central padas)';

const List<String> innerDeities13 = <String>[
  'Apa (Water)',
  'Apavatsa',
  'Savitra',
  'Savitri',
  'Vivasvan',
  'Aryama',
  'Mitra',
  'Rajyakshma',
  'Prithvidhara',
  'Indra (Inner)',
  'Jaya',
  'Rudra',
  'Isha (Inner)',
];

const List<String> outerDeities32 = <String>[
  'Shikhi (Isha)',
  'Parjanya',
  'Jayanta',
  'Mahendra (Indra)',
  'Surya',
  'Satya',
  'Bhrisha',
  'Antariksha (Akash)',
  'Vayu',
  'Pusha',
  'Vitatha',
  'Brihatsakshatha',
  'Yama',
  'Gandharva',
  'Bhringiraja',
  'Mriga',
  'Pitrugana (Pitra)',
  'Dauvarika',
  'Sugreeva',
  'Pushpadanta',
  'Jalaadhusha (Varuna)',
  'Asura',
  'Shosha (Sesha)',
  'Papayakshma (Paapa)',
  'Roga',
  'Ahi (Naga)',
  'Mukhya',
  'Bhallata',
  'Soma (Kubera)',
  'Sarpa (Bhujanga)',
  'Aditi',
  'Diti',
];

const Map<int, Map<String, String>> sankrantiNamesVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'Ghora',
    'prediction':
        'Extremely harsh and severe. Unyielding leadership, strict and oppressive laws, potential droughts, and an overall difficult survival year for the common masses. Leaders exhibit a lack of empathy, focusing entirely on state power and militarization over public welfare.',
  },
  1: <String, String>{
    'name': 'Dhvankshi',
    'prediction':
        'A period marked by deception, shadows, and mental instability among the populace. Increased crime rates, widespread confusion regarding government policies, and potential scandals involving high-ranking officials. The public sphere is clouded by misinformation and lack of clarity.',
  },
  2: <String, String>{
    'name': 'Mahodari',
    'prediction':
        'Translates to \'large-bellied\', symbolizing insatiable greed. This indicates rampant inflation, corporate hoarding of essential resources, and severe economic disparities. While billionaires and massive corporations prosper greatly, the working class struggles to meet daily nutritional and financial needs.',
  },
  3: <String, String>{
    'name': 'Manda',
    'prediction':
        'Signifies a highly sluggish, delayed, but ultimately stable period. Bureaucracy moves at a glacial pace, and economic growth is extremely slow. However, this slowness prevents major catastrophic collisions, requiring immense patience from the public. Long-term investments fare better than short-term trading.',
  },
  4: <String, String>{
    'name': 'Mandakini',
    'prediction':
        'Represents a soft, gentle, and steadily flowing energy similar to a calm, holy river. It brings a slow spreading of auspiciousness, spiritual awakening, and steady, sustainable economic growth. The period favors scholars, religious leaders, and those involved in traditional healing and education.',
  },
  5: <String, String>{
    'name': 'Mishra',
    'prediction':
        'A highly mixed and fluctuating bag of results. The year brings a blend of sudden economic windfalls and unexpected diplomatic crises. Weather patterns will be highly unpredictable, affecting agriculture. Geopolitically, there will be a heavy reliance on compromises and constantly shifting alliances.',
  },
  6: <String, String>{
    'name': 'Rakshasi',
    'prediction':
        'A fiercely demonic and destructive energy warning of intense, aggressive warfare and widespread cruelty. Warns of major geographical and political upheavals, violent border clashes, and a surge in dictatorial power grabs. It brings immense suffering to the masses and a complete breakdown of diplomatic relations.',
  },
};

const Map<String, Map<String, String>> sankrantiVehicleKarana =
    <String, Map<String, String>>{
  'Bava': <String, String>{
    'name': 'Simha (Lion)',
    'prediction':
        'The lion embodies fierce, apex-predator royalty and absolute power. As a Sankranti vehicle, it strongly indicates that geopolitical leaders will roar with authority, displaying aggressive war-mongering tendencies and refusing to back down from border disputes. National defense budgets will skyrocket, and draconian laws may be enacted to maintain strict order. While the state appears unbreakably strong to external enemies, the internal populace may feel the heavy, uncompromising paw of their rulers.',
  },
  'Balava': <String, String>{
    'name': 'Vyaghra (Tiger)',
    'prediction':
        'The tiger symbolizes stealth, solitary power, and sudden, devastating strikes. In mundane astrology, this warns of unpredictable terrorist attacks, unannounced economic sanctions, and sudden diplomatic betrayals. The market forces become wild and untamed, with fierce competition leading to corporate takeovers. The political climate becomes highly volatile, where sudden actions replace planned, diplomatic discourse.',
  },
  'Kaulava': <String, String>{
    'name': 'Varaaha (Boar)',
    'prediction':
        'The boar represents the unearthing of deep-rooted issues and the aggressive pursuit of hidden wealth. It signifies a period of massive infrastructural digging, unearthing of historical scandals, and a heavy focus on mining and oil exploration. Agriculturally, root crops will see immense yields. However, it also indicates stubborn, head-down geopolitical standoffs where parties refuse to negotiate, much like a charging boar.',
  },
  'Taitila': <String, String>{
    'name': 'Gardabha (Donkey)',
    'prediction':
        'The donkey symbolizes extreme burden, slow movement, and a lack of refinement. When it is the Sankranti vehicle, it foreshadows an incredibly difficult year for the working class and daily wage laborers, who will bear the heavy brunt of economic downturns. Societal progress completely stalls, and there is a pervasive atmosphere of laziness and bureaucratic apathy among the ruling elite. It points towards a general economic slowdown and a lack of significant national achievements.',
  },
  'Gara': <String, String>{
    'name': 'Gaja (Elephant)',
    'prediction':
        'The elephant is the classic symbol of majestic royal procession, immense strength, and long-term memory. It acts as an incredibly auspicious sign for the nation, promising massive, though slow-moving, economic growth and unparalleled structural stability. It brings abundant, timely rainfall ensuring excellent agricultural harvests. Governance, guided by deep wisdom and long-term planning, leads to prosperity and satisfaction among the general public.',
  },
  'Vanija': <String, String>{
    'name': 'Vrisha (Bull)',
    'prediction':
        'The bull signifies raw agricultural power, fertility, and a stubborn adherence to traditional societal structures. It indicates a massive boom in the stock market (bullish trends) and substantial prosperity for the farming and dairy sectors. Politically, conservative and orthodox values will dominate the national narrative. The workforce becomes highly productive, driving steady, reliable GDP growth with a focus on tangible assets rather than speculative investments.',
  },
  'Vishti': <String, String>{
    'name': 'Ashwa (Horse)',
    'prediction':
        'The horse represents incredible speed, stamina, and swift transportation. As a vehicle, it dictates a year defined by very rapid technological advancements, booming aerospace industries, and high-speed infrastructural developments. Geopolitically, it warns of extremely swift military deployments and fast-paced, highly volatile trade negotiations. The pace of life accelerates dramatically, bringing prosperity but also high societal stress and burnout.',
  },
  'Shakuni': <String, String>{
    'name': 'Kaka (Crow)',
    'prediction':
        'The crow is a classic omen of scavenging, illness, and communication from the underworld. It is a highly inauspicious vehicle that warns of the widespread transmission of diseases, pestilence affecting crops, and public dissatisfaction. Political scavenging becomes the norm, with leaders capitalizing on tragedies. It indicates an atmosphere of paranoia, espionage, and the spread of dark, malicious rumors across the continent.',
  },
  'Chatushpada': <String, String>{
    'name': 'Vrisha (Bull)',
    'prediction':
        'The bull signifies raw agricultural power, fertility, and a stubborn adherence to traditional societal structures. It indicates a massive boom in the stock market (bullish trends) and substantial prosperity for the farming and dairy sectors. Politically, conservative and orthodox values will dominate the national narrative. The workforce becomes highly productive, driving steady, reliable GDP growth with a focus on tangible assets rather than speculative investments.',
  },
  'Naga': <String, String>{
    'name': 'Sarpa (Serpent)',
    'prediction':
        'The serpent points to hidden agendas, underground wealth, poison, and shedding of the old. It symbolizes a period rife with international espionage, state-sponsored assassinations, and secret diplomatic treaties. Economically, it can bring sudden discoveries of underground wealth like oil or rare earth minerals. However, it also warns of biological hazards, toxic leaks, and a general atmosphere of political deceit and betrayal.',
  },
  'Kintughna': <String, String>{
    'name': 'Ashwa (Horse)',
    'prediction':
        'The horse represents incredible speed, stamina, and swift transportation. As a vehicle, it dictates a year defined by very rapid technological advancements, booming aerospace industries, and high-speed infrastructural developments. Geopolitically, it warns of extremely swift military deployments and fast-paced, highly volatile trade negotiations. The pace of life accelerates dramatically, bringing prosperity but also high societal stress and burnout.',
  },
};

const Map<int, Map<String, String>> sankrantiVastraVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'Rakta (Red)',
    'prediction':
        'Red symbolizes surging energy, celebration, but primarily intense passion and aggression. In mundane terms, a Red Vastra year warns of literal bloodshed, heightened military conflicts, surgical strikes, and a sharp spike in fatal accidents. Inflation rates will aggressively rise. Societally, it signifies a highly spiritual yet volatile period where the energy of the masses is easily ignited into protests or revolutions.',
  },
  1: <String, String>{
    'name': 'Shukla (White)',
    'prediction':
        'White strongly signifies peace, purity, and diplomatic resolutions. When Sankranti dons white, nations will actively pursue de-escalation of conflicts and sign historic peace treaties. Economically, it promises massive prosperity in the dairy, silver, and educational sectors. The general public mood leans towards spiritual balance, devotion, and a cooling of previously heated political rhetorics.',
  },
  2: <String, String>{
    'name': 'Rakta (Red)',
    'prediction':
        'Red symbolizes surging energy, celebration, but primarily intense passion and aggression. In mundane terms, a Red Vastra year warns of literal bloodshed, heightened military conflicts, surgical strikes, and a sharp spike in fatal accidents. Inflation rates will aggressively rise. Societally, it signifies a highly spiritual yet volatile period where the energy of the masses is easily ignited into protests or revolutions.',
  },
  3: <String, String>{
    'name': 'Pita/Harita (Yellow/Green)',
    'prediction':
        'A dual-colored attire representing both the Sun\'s bright warmth and the Earth\'s fertility. Yellow is considered extremely auspicious, symbolizing an abundant agricultural harvest, environmental focus, and a major revival of Dharmic and cultural traditions. It attracts the blessings of nature, resulting in overflowing granaries, highly positive economic indicators, and a general aura of natural abundance.',
  },
  4: <String, String>{
    'name': 'Pita (Yellow)',
    'prediction':
        'Pure yellow signifies the unbridled grace of Jupiter and the Sun. This is an incredibly auspicious period indicating a massive boom in gold, banking, and financial markets. It strongly favors scholars, universities, and religious institutions. The government will enact beneficial educational frameworks, and there will be an overarching atmosphere of societal contentment and intellectual growth.',
  },
  5: <String, String>{
    'name': 'Shukla/Chitra (White/Multicolor)',
    'prediction':
        'A dazzling, multicolored appearance focuses strongly on the arts, entertainment, luxury, and fashion industries. There will be a massive surge in female empowerment movements and leadership. Diplomatic relations will be handled with high elegance and cultural exchange. It indicates a wealthy society deeply immersed in artistic pursuit, glamorous events, and the acquisition of luxury goods.',
  },
  6: <String, String>{
    'name': 'Krishna (Black/Blue)',
    'prediction':
        'Black is a highly nuanced color in Sankranti lore. While traditionally warning of sorrow, disease, and the unearthing of dark political secrets, it also acts as a powerful shield that absorbs the harshness of the elements. It indicates a booming demand for deep-earth commodities like iron, coal, and oil. The period demands immense practicality, endurance, and grounding to survive cold, harsh economic realities.',
  },
};

const Map<int, Map<String, String>> sankrantiBhakshanaNakCategory =
    <int, Map<String, String>>{
  1: <String, String>{
    'name': 'Apupa (Pua/Sweets)',
    'prediction':
        'Signifies a society indulging in extreme luxury, celebration, and culinary delights. Sugarcane and bakery industries will see unprecedented economic booms. The general populace will experience a joyous, stable period marked by continuous festivity, weddings, and high consumer spending on non-essential, comforting goods.',
  },
  2: <String, String>{
    'name': 'Paayasa (Kheer)',
    'prediction':
        'Represents the ultimate traditional offering of sweetness and dairy. It promises incredible abundance for dairy farmers and the widespread availability of pure nourishment. The healthcare sector shifts focus towards wellness, Ayurveda, and preventative healing. A societal sweetness prevails, smoothing over past political or communal frictions.',
  },
  3: <String, String>{
    'name': 'Dugdha (Milk)',
    'prediction':
        'Milk signifies raw, liquid vitality and foundation. A year of milk indicates major national programs aimed at child nourishment, maternal health, and rapid transportation of essential goods. While dairy prospers immensely, it also implies a society that needs nurturing and tender care from its leadership.',
  },
  4: <String, String>{
    'name': 'Dahi (Curd)',
    'prediction':
        'Curd symbolizes the fermentation, cooling, and solidifying of elements. It points to a necessary cooling off of previously red-hot international geopolitical tensions. While some domestic relationships or trade pacts may \'sour\' slightly during the transition, the ultimate result is a satisfying stability and settling of the domestic economy.',
  },
  5: <String, String>{
    'name': 'Odana (Rice/Khichdi)',
    'prediction':
        'A mixed dish of rice and lentils highlights a survivalist yet nourishing period. The nation\'s primary focus will shift intensely toward agricultural output, food security, and combating seasonal viral shifts through traditional Ayurvedic healing. The government will likely prioritize staple grain production and distribution to ensure no citizen goes hungry.',
  },
  6: <String, String>{
    'name': 'Mamsa (Meat/Spicy)',
    'prediction':
        'A harsh, purely survival-driven indicator. It acts as a severe warning of potential famine conditions, severe droughts affecting crop yields, and possible loss of national livestock due to disease. The economy shifts to a stark, bare-minimum survival mode, and martial law or military rationing of resources is a distinct possibility.',
  },
  7: <String, String>{
    'name': 'Ghrita (Ghee)',
    'prediction':
        'Ghee is the fuel of sacred fires and supreme wealth. This points to a year of massive religious spending, the performance of enormous national Yagnas (rituals), and unbridled wealth accumulation at the very top of society. It also heralds a highly fertile period, both demographically and agriculturally, though it may trigger lipid-related health crises among the elite.',
  },
};

const Map<String, Map<String, String>> sankrantiCasteNavamsha =
    <String, Map<String, String>>{
  'Water': <String, String>{
    'name': 'Brahmin',
    'prediction':
        'The ruling intellectual class—scientists, supreme court judges, religious leaders, and leading scholars—will completely dictate national policy. Laws passed this year will focus heavily on educational reform, ethical frameworks, and scientific research. However, it risks creating an overly theoretical governance that ignores practical implementation.',
  },
  'Fire': <String, String>{
    'name': 'Kshatriya',
    'prediction':
        'Military generals, defense contractors, and bold, aggressive political leaders will take absolute center stage. The nation\'s budget will heavily pivot towards defense, border security, and law enforcement. The executive branch will wield immense power, often choosing swift, forceful action over prolonged democratic debate.',
  },
  'Earth': <String, String>{
    'name': 'Vaishya',
    'prediction':
        'Corporate billionaires, stock market manipulators, merchant guilds, and central bankers are the true rulers of the year. Every major national decision will be weighed entirely on its GDP impact. Trade treaties dominate foreign policy. While this creates massive wealth generation, it completely subjugates environmental and labor concerns.',
  },
  'Air': <String, String>{
    'name': 'Shudra',
    'prediction':
        'The working class, labor unions, gig-economy workers, and the general foundational masses will rise to become the most impactful voice in the nation. Mass strikes, unionization efforts, and populist political movements will dictate the terms for the elites. It is a year of the common people demanding their rightful share of the nation\'s progress.',
  },
};

const Map<String, Map<String, String>> sankrantiAvasthaTithi =
    <String, Map<String, String>>{
  'Nanda': <String, String>{
    'name': 'Sitting (Upavishta)',
    'prediction':
        'A state of deliberation, consolidation of power, and stable, seated governance.',
  },
  'Bhadra': <String, String>{
    'name': 'Sitting (Upavishta)',
    'prediction':
        'Focus on public welfare, judicial stability, and seating new legislation.',
  },
  'Jaya': <String, String>{
    'name': 'Sitting (Upavishta)',
    'prediction':
        'Completion of major projects and a resting phase of satisfaction and review.',
  },
  'Rikta': <String, String>{
    'name': 'Standing (Urdhwa)',
    'prediction':
        'The ruling forces are hyper-alert, active, and ready for immediate action or confrontation.',
  },
  'Purna': <String, String>{
    'name': 'Sitting (Upavishta)',
    'prediction':
        'A state of fulfilled treasury, total consolidation, and deep economic stability.',
  },
};

const Map<int, Map<String, String>> sankrantiAyudhaVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'Khadga (Sword)',
    'prediction':
        'Open combat, cutting of diplomatic ties, and decisive, sharp governmental actions.',
  },
  1: <String, String>{
    'name': 'Paasha (Noose)',
    'prediction':
        'Entrapment, secret arrests, political scandals, and economic strangulation/sanctions.',
  },
  2: <String, String>{
    'name': 'Shula (Spear)',
    'prediction':
        'Piercing pain, border skirmishes, and definitive strikes against enemies.',
  },
  3: <String, String>{
    'name': 'Gada (Club)',
    'prediction':
        'Stronger national defense, upholding honor against border conflicts, inflation in heavy machinery.',
  },
  4: <String, String>{
    'name': 'Dhanush (Bow)',
    'prediction':
        'Long-range planning, aerospace/missile defense focus, and achieving goals from a distance.',
  },
  5: <String, String>{
    'name': 'Vajra (Thunderbolt)',
    'prediction':
        'Sudden, shocking events, electrical/technological breakthroughs, and unpredictable weather.',
  },
  6: <String, String>{
    'name': 'Parigha (Iron Mace)',
    'prediction':
        'Blunt force trauma, destruction of property, crushing of rebellions, and harsh realities.',
  },
};

const Map<int, Map<String, String>> sankrantiLepanaVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'Raktachandana (Red Sandal)',
    'prediction':
        'Rising medical costs, intense passions, and high activity in defense sectors.',
  },
  1: <String, String>{
    'name': 'Kasturi (Musk)',
    'prediction':
        'A pervasive focus on luxury, arts, emotional ties, and sensual satisfaction.',
  },
  2: <String, String>{
    'name': 'Kunkuma (Saffron)',
    'prediction':
        'Rapid spread of orthodox religious sentiments and nationalistic fervor.',
  },
  3: <String, String>{
    'name': 'Gorochana (Yellow Pigment)',
    'prediction':
        'Creation of a protective aura, boom in Ayurvedic healing, and widespread auspicious events.',
  },
  4: <String, String>{
    'name': 'Chandana (Sandalwood)',
    'prediction':
        'A spread of peace, spiritual calm, and cooling appeasement policies to settle unrest.',
  },
  5: <String, String>{
    'name': 'Kasturi (Musk)',
    'prediction':
        'High society indulgence, growth in cosmetic industries, and pleasure-seeking trends.',
  },
  6: <String, String>{
    'name': 'Kajjala (Collyrium)',
    'prediction':
        'Spread of dark secrets, espionage, focus on the occult, and rise in pollution.',
  },
};

const Map<int, Map<String, String>> sankrantiBhushanaVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'Manikya (Ruby)',
    'prediction':
        'Strong focus on restoring royal prestige and strengthening central government authority.',
  },
  1: <String, String>{
    'name': 'Mukta (Pearl)',
    'prediction':
        'Emphasis on water resources, mass emotional wellbeing, and soft foreign policy.',
  },
  2: <String, String>{
    'name': 'Pravala (Coral)',
    'prediction':
        'Surge in military expenditure, real estate deals, and heavy infrastructure development.',
  },
  3: <String, String>{
    'name': 'Marakata (Emerald)',
    'prediction':
        'Massive boom in financial markets, trade, journalism, and sweeping educational reforms.',
  },
  4: <String, String>{
    'name': 'Pushparaga (Topaz)',
    'prediction':
        'Expansion of religion and spirituality, banking sector prosperity, and demand for ethics.',
  },
  5: <String, String>{
    'name': 'Vajra (Diamond)',
    'prediction':
        'Boom in the luxury sector, entertainment, women\'s empowerment, and cinema industries.',
  },
  6: <String, String>{
    'name': 'Nila (Sapphire)',
    'prediction':
        'Focus on strict labor laws, mining, heavy industries, and highly structured progress.',
  },
};

const Map<int, Map<String, String>> sankrantiPushpaVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'Padma (Lotus)',
    'prediction':
        'Symbolizes the rise of national glory, purity amidst geopolitical mud, and spiritual awakening.',
  },
  1: <String, String>{
    'name': 'Kumuda (White Lily)',
    'prediction':
        'Represents purity, lunar calm, and a period where night-time economies prosper.',
  },
  2: <String, String>{
    'name': 'Japa (Hibiscus)',
    'prediction':
        'Indicates the worshipping of fierce deities, aggressive nationalism, and forceful assertions.',
  },
  3: <String, String>{
    'name': 'Champaka (Champa)',
    'prediction':
        'Brings sweetness in diplomatic ties, focus on perfumery aesthetics, and joyful alliances.',
  },
  4: <String, String>{
    'name': 'Malti (Jasmine)',
    'prediction':
        'Highlights traditional celebrations, gentle economic progress, and a peaceful societal mood.',
  },
  5: <String, String>{
    'name': 'Mendhi',
    'prediction':
        'A surge in marriages, auspicious ceremonies, and a booming event-planning industry.',
  },
  6: <String, String>{
    'name': 'Neelkamal (Blue Lotus)',
    'prediction':
        'Focus turns to the occult, philosophical studies, and slow-blooming scientific results.',
  },
};

const Map<int, Map<String, String>> sankrantiPatraVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'Tamra (Copper)',
    'prediction':
        'Signifies a strict focus on public health, traditional medicine, and enduring foundational strength.',
  },
  1: <String, String>{
    'name': 'Rajata (Silver)',
    'prediction':
        'Indicates an increase in cash liquidity, dairy surplus, and general economic fairness.',
  },
  2: <String, String>{
    'name': 'Tamra (Copper)',
    'prediction':
        'Strict focus on public health, traditional medicine, and enduring foundational strength.',
  },
  3: <String, String>{
    'name': 'Kamsya (Bronze)',
    'prediction':
        'Represents middle-class stability, balanced economic growth, and practical utility.',
  },
  4: <String, String>{
    'name': 'Suvarna (Gold)',
    'prediction':
        'Extreme wealth accumulation at the top, high inflation for luxury goods, and an elite economy.',
  },
  5: <String, String>{
    'name': 'Rajata (Silver)',
    'prediction':
        'Increase in cash liquidity, dairy surplus, and general economic fairness.',
  },
  6: <String, String>{
    'name': 'Lauha (Iron/Earthen)',
    'prediction':
        'Focus shifts to heavy machinery, dealing with labor shortages, and surviving struggles.',
  },
};

const Map<int, Map<String, String>> sankrantiPaanaVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'Jala (Water)',
    'prediction':
        'Focus on basic hydration, potential water scarcity issues or heavy floods depending on location.',
  },
  1: <String, String>{
    'name': 'Ikshurasa (Sugarcane Juice)',
    'prediction':
        'Sweetness in society, excellent agricultural yield of cash crops, and general satisfaction.',
  },
  2: <String, String>{
    'name': 'Madya (Wine/Liquor)',
    'prediction':
        'Rise in intoxication, moral decline, potential pharmaceutical growth but societal stress.',
  },
  3: <String, String>{
    'name': 'Dugdha (Milk)',
    'prediction':
        'Prosperity for dairy farmers, focus on children\'s health, and pure nourishment for the masses.',
  },
  4: <String, String>{
    'name': 'Madhu (Honey)',
    'prediction':
        'High medicinal focus, natural wealth, sweetness in diplomatic speech, and healing.',
  },
  5: <String, String>{
    'name': 'Takra (Buttermilk)',
    'prediction':
        'Cooling off of international tempers, agricultural satisfaction, and easy policies.',
  },
  6: <String, String>{
    'name': 'Taila (Oil)',
    'prediction':
        'Extremely high demand and prices for crude oil and edible oils. Potential international oil crises.',
  },
};

const Map<int, Map<String, String>> sankrantiChatraVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'Tamra (Copper)',
    'prediction':
        'A protective shield of traditional medicine and aggressive law enforcement covering the state.',
  },
  1: <String, String>{
    'name': 'Mukti (Pearl)',
    'prediction':
        'Protection from oceanic storms and a general emotional safety net for the public.',
  },
  2: <String, String>{
    'name': 'Rakta (Red)',
    'prediction':
        'A shield of war-footing militarization, aggressive defensive postures, and martial law.',
  },
  3: <String, String>{
    'name': 'Suvarna (Gold)',
    'prediction':
        'The ruling class consolidates power and wealth, providing an elitist protective economic umbrella.',
  },
  4: <String, String>{
    'name': 'Pushpa (Floral)',
    'prediction':
        'Environmental protection policies and soft-power diplomacy act as the state\'s main defense.',
  },
  5: <String, String>{
    'name': 'Rajata (Silver)',
    'prediction':
        'Economic protectionism, focus on liquidity, and social welfare programs shielding the poor.',
  },
  6: <String, String>{
    'name': 'Krishna (Black)',
    'prediction':
        'Dark times requiring severe rationing, protection against famine, and a focus on bare survival.',
  },
};

const Map<int, Map<String, String>> sankrantiGamanVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'East',
    'prediction':
        'Geopolitical shifts occur where the entity travels. The Eastern regions will face turmoil or sudden loss.',
  },
  1: <String, String>{
    'name': 'South-West',
    'prediction':
        'Turmoil or forced changes will impact the South-Western territories or borders.',
  },
  2: <String, String>{
    'name': 'South',
    'prediction':
        'Major destructive changes or upheavals will concentrate in the Southern hemisphere or states.',
  },
  3: <String, String>{
    'name': 'West',
    'prediction':
        'Geopolitical tension, struggles, and significant transformative pressure will fall upon Western nations.',
  },
  4: <String, String>{
    'name': 'North',
    'prediction':
        'Changes and potential turmoil will be focused on Northern border regions and geopolitical entities.',
  },
  5: <String, String>{
    'name': 'South-East',
    'prediction':
        'Focus of disruption and forced change shifts to South-Eastern nations and territories.',
  },
  6: <String, String>{
    'name': 'North-West',
    'prediction':
        'Heavy turmoil, border clashes, or political instability expected in the North-Western regions.',
  },
};

const Map<int, Map<String, String>> sankrantiDrishtiVara =
    <int, Map<String, String>>{
  0: <String, String>{
    'name': 'North-West',
    'prediction':
        'The North-Western regions will experience relative peace, happiness, and targeted development.',
  },
  1: <String, String>{
    'name': 'North-East',
    'prediction':
        'The North-Eastern lands will see spiritual awakening and financial prosperity.',
  },
  2: <String, String>{
    'name': 'North',
    'prediction':
        'Northern border regions and states will experience a period of happiness, calm, and economic focus.',
  },
  3: <String, String>{
    'name': 'East',
    'prediction':
        'The Eastern nations and states will benefit from structural stability and economic treaties.',
  },
  4: <String, String>{
    'name': 'South',
    'prediction':
        'The Southern hemisphere and southern states will see increased focus and prosperity.',
  },
  5: <String, String>{
    'name': 'North-West',
    'prediction':
        'The North-Western areas will enjoy artistic and agricultural booming.',
  },
  6: <String, String>{
    'name': 'South-East',
    'prediction':
        'The South-Eastern regions will see heavy industrial and infrastructural investments.',
  },
};

const List<String> bhriguPlanets = <String>[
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

const Map<int, Map<String, String>> bphsFunctionalNature =
    <int, Map<String, String>>{
  0: <String, String>{
    'Sun': 'Benefic',
    'Moon': 'Neutral',
    'Mars': 'Neutral',
    'Mercury': 'Malefic',
    'Jupiter': 'Benefic',
    'Venus': 'Malefic',
    'Saturn': 'Malefic',
  },
  1: <String, String>{
    'Sun': 'Neutral',
    'Moon': 'Malefic',
    'Mars': 'Neutral',
    'Mercury': 'Benefic',
    'Jupiter': 'Malefic',
    'Venus': 'Malefic',
    'Saturn': 'Yogakaraka (Benefic)',
  },
  2: <String, String>{
    'Sun': 'Malefic',
    'Moon': 'Neutral',
    'Mars': 'Malefic',
    'Mercury': 'Neutral',
    'Jupiter': 'Malefic (Kendradhipati Dosha)',
    'Venus': 'Benefic',
    'Saturn': 'Neutral',
  },
  3: <String, String>{
    'Sun': 'Neutral',
    'Moon': 'Neutral',
    'Mars': 'Yogakaraka (Benefic)',
    'Mercury': 'Malefic',
    'Jupiter': 'Benefic',
    'Venus': 'Malefic',
    'Saturn': 'Malefic',
  },
  4: <String, String>{
    'Sun': 'Neutral',
    'Moon': 'Neutral',
    'Mars': 'Yogakaraka (Benefic)',
    'Mercury': 'Malefic',
    'Jupiter': 'Neutral',
    'Venus': 'Malefic',
    'Saturn': 'Malefic',
  },
  5: <String, String>{
    'Sun': 'Neutral',
    'Moon': 'Malefic',
    'Mars': 'Malefic',
    'Mercury': 'Neutral',
    'Jupiter': 'Malefic (Kendradhipati Dosha)',
    'Venus': 'Benefic',
    'Saturn': 'Neutral',
  },
  6: <String, String>{
    'Sun': 'Malefic',
    'Moon': 'Neutral',
    'Mars': 'Malefic',
    'Mercury': 'Benefic',
    'Jupiter': 'Malefic',
    'Venus': 'Neutral',
    'Saturn': 'Yogakaraka (Benefic)',
  },
  7: <String, String>{
    'Sun': 'Benefic',
    'Moon': 'Benefic',
    'Mars': 'Neutral',
    'Mercury': 'Malefic',
    'Jupiter': 'Benefic',
    'Venus': 'Malefic',
    'Saturn': 'Malefic',
  },
  8: <String, String>{
    'Sun': 'Benefic',
    'Moon': 'Neutral',
    'Mars': 'Benefic',
    'Mercury': 'Malefic (Kendradhipati Dosha)',
    'Jupiter': 'Neutral',
    'Venus': 'Malefic',
    'Saturn': 'Malefic',
  },
  9: <String, String>{
    'Sun': 'Neutral',
    'Moon': 'Malefic',
    'Mars': 'Malefic',
    'Mercury': 'Benefic',
    'Jupiter': 'Malefic',
    'Venus': 'Yogakaraka (Benefic)',
    'Saturn': 'Neutral',
  },
  10: <String, String>{
    'Sun': 'Neutral',
    'Moon': 'Malefic',
    'Mars': 'Malefic',
    'Mercury': 'Neutral',
    'Jupiter': 'Malefic',
    'Venus': 'Yogakaraka (Benefic)',
    'Saturn': 'Neutral',
  },
  11: <String, String>{
    'Sun': 'Malefic',
    'Moon': 'Benefic',
    'Mars': 'Benefic',
    'Mercury': 'Malefic (Kendradhipati Dosha)',
    'Jupiter': 'Neutral',
    'Venus': 'Malefic',
    'Saturn': 'Malefic',
  },
};

const Map<String, List<LalKitabRemedy>> commonRemedies =
    <String, List<LalKitabRemedy>>{
  'Sun': <LalKitabRemedy>[
    LalKitabRemedy('Throw wheat/copper coin in running water.', 'General',
        'Sun', null, 43),
    LalKitabRemedy(
        'Do not accept wheat/jaggery as charity.', 'General', 'Sun', null, 43),
  ],
  'Moon': <LalKitabRemedy>[
    LalKitabRemedy(
        'Keep a vessel of water at bedside at night, pour in roots of Kikar tree in morning.',
        'General',
        'Moon',
        null,
        43),
  ],
  'Mars': <LalKitabRemedy>[
    LalKitabRemedy('Float Batasha (sugar drops) in running water.', 'General',
        'Mars', null, 43),
  ],
};

const Map<String, double> deepExaltation = <String, double>{
  'Sun': 10.0,
  'Moon': 3.0,
  'Mars': 28.0,
  'Mercury': 15.0,
  'Jupiter': 5.0,
  'Venus': 27.0,
  'Saturn': 20.0,
};

const Map<String, double> deepDebilitation = <String, double>{
  'Sun': 190.0,
  'Moon': 183.0,
  'Mars': 208.0,
  'Mercury': 195.0,
  'Jupiter': 185.0,
  'Venus': 207.0,
  'Saturn': 200.0,
};

const Map<String, double> maxRays = <String, double>{
  'Sun': 10.0,
  'Moon': 9.0,
  'Mars': 5.0,
  'Mercury': 5.0,
  'Jupiter': 7.0,
  'Venus': 8.0,
  'Saturn': 5.0,
};

const Map<String, String> planetDoshas = <String, String>{
  'Sun': 'Pitta (Fire/Bile)',
  'Moon': 'Kapha (Water/Phlegm)',
  'Mars': 'Pitta (Fire/Bile)',
  'Mercury': 'Tridosha (Mixed)',
  'Jupiter': 'Kapha (Phlegm/Ether)',
  'Venus': 'Kapha (Water/Phlegm)',
  'Saturn': 'Vata (Air/Wind)',
  'Rahu': 'Vata (Air/Wind)',
  'Ketu': 'Vata (Air/Wind)',
};

const Map<int, Map<String, String>> kalaPurusha = <int, Map<String, String>>{
  0: <String, String>{
    'body_region': 'Head, Brain, Cranium',
    'sign': 'Aries',
  },
  1: <String, String>{
    'body_region': 'Face, Neck, Throat, Right Eye',
    'sign': 'Taurus',
  },
  2: <String, String>{
    'body_region': 'Shoulders, Arms, Hands, Upper Chest, Lungs',
    'sign': 'Gemini',
  },
  3: <String, String>{
    'body_region': 'Chest, Breast, Stomach, Ribs',
    'sign': 'Cancer',
  },
  4: <String, String>{
    'body_region': 'Heart, Upper Back, Spine, Aorta',
    'sign': 'Leo',
  },
  5: <String, String>{
    'body_region': 'Intestines, Lower Abdomen, Digestive Tract, Navel',
    'sign': 'Virgo',
  },
  6: <String, String>{
    'body_region': 'Kidneys, Lumbar Region, Lower Back, Bladder',
    'sign': 'Libra',
  },
  7: <String, String>{
    'body_region':
        'Reproductive Organs, Rectum, Pelvic Region, Excretory System',
    'sign': 'Scorpio',
  },
  8: <String, String>{
    'body_region': 'Hips, Thighs, Sciatic Nerve, Liver',
    'sign': 'Sagittarius',
  },
  9: <String, String>{
    'body_region': 'Knees, Joints, Bones, Skeletal Structure',
    'sign': 'Capricorn',
  },
  10: <String, String>{
    'body_region': 'Calves, Shins, Ankles, Circulation System',
    'sign': 'Aquarius',
  },
  11: <String, String>{
    'body_region': 'Feet, Toes, Lymphatic System',
    'sign': 'Pisces',
  },
};

const Map<String, Map<String, String>> saptaDhatus =
    <String, Map<String, String>>{
  'Sun': <String, String>{
    'dhatu': 'Asthi (Bones)',
    'tissue_function':
        'Structural framework, skeletal strength, calcium metabolism',
  },
  'Moon': <String, String>{
    'dhatu': 'Rakta (Blood)',
    'tissue_function':
        'Circulation, hormonal balance, emotional fluidity, menstrual health',
  },
  'Mars': <String, String>{
    'dhatu': 'Majja (Bone Marrow/Nerve)',
    'tissue_function':
        'Immunity, neural function, reflexive energy, marrow production',
  },
  'Mercury': <String, String>{
    'dhatu': 'Rasa (Plasma/Lymph)',
    'tissue_function':
        'Nutrient transport, skin sensitivity, hydration, intellectual processing',
  },
  'Jupiter': <String, String>{
    'dhatu': 'Meda (Fat/Adipose)',
    'tissue_function':
        'Energy storage, hormonal cushioning, organ protection, liver function',
  },
  'Venus': <String, String>{
    'dhatu': 'Shukra (Reproductive/Semen)',
    'tissue_function':
        'Fertility, sexual vitality, hormonal balance, creative energy',
  },
  'Saturn': <String, String>{
    'dhatu': 'Mamsa (Muscle Tissue)',
    'tissue_function':
        'Muscular strength, body stability, joint support, physical endurance',
  },
};

const Map<String, Map<String, Object>> planetaryPathologies =
    <String, Map<String, Object>>{
  'Sun': <String, Object>{
    'afflicted_diseases': <String>[
      'Hridaya Roga (heart diseases & cardiac weakness)',
      'Netra Roga (eye diseases, especially right eye)',
      'Asthi Bhagna & Asthi Kshaya (bone fractures & bone degeneration)',
      'Raktachapa Vriddhi (high blood pressure)',
      'Shirahshula (headaches & migraines)',
      'Jwara & Ushna Vikara (fevers & heat-related disorders, Pitta imbalance)',
      'Pittaja Vikara (bile disorders & liver inflammation)',
      'Khalitya (hair thinning & baldness)',
      'Amlapitta & Parinama Shula (gastric ulcers & acid disorders)',
    ],
    'body_rulership':
        'Hridaya (Heart), Netra (Eyes), Shira (Head), Asthi (Bones), Udara (Stomach)',
  },
  'Moon': <String, Object>{
    'afflicted_diseases': <String>[
      'Unmada & Mano Roga (mental disorders, Vishada/depression, anxiety)',
      'Nidra Vikara (sleep disorders — Anidra/insomnia, Atinidra/excess sleep)',
      'Shotha (fluid retention & edema)',
      'Kasa, Pratishyaya & Kaphaja Vikara (cold, cough & respiratory mucus)',
      'Pandu Roga (anemia & blood deficiency)',
      'Artava Vikara (menstrual irregularities & uterine disorders)',
      'Mutraghata & Vrikka Roga (kidney & bladder dysfunction)',
      'Galaganda (goitre/thyroid swelling)',
      'Urdhvanga Roga (diseases of the upper body — allergies & sensitivities)',
    ],
    'body_rulership':
        'Manas (Mind), Rakta (Blood), Stana (Breasts), Garbhashaya (Uterus), Udara (Stomach), Rasa (Lymph), Vama Netra (Left Eye)',
  },
  'Mars': <String, Object>{
    'afflicted_diseases': <String>[
      'Aghataja Vrana (accidents, burns, cuts & surgical wounds)',
      'Rakta Pitta & Raktaja Vikara (blood disorders, hemorrhage, Raktachapa/blood pressure)',
      'Mamsa Shula & Shotha (muscular pain & inflammation)',
      'Pidika, Visarpa & Pittaja Kushtha (boils, erysipelas & Pitta skin rashes)',
      'Vishama Jwara (acute inflammatory fevers)',
      'Arsha, Bhagandara & Gudaja Roga (piles, fistula & rectal diseases)',
      'Shiro Abhighata (head injuries & concussions)',
      'Upadamsha & Mutrakricchra (genital infections & urinary disorders)',
      'Yakrit Vikara & Pittaja Roga (liver inflammation & bile excess)',
    ],
    'body_rulership':
        'Rakta (Blood), Mamsa (Muscles), Majja (Marrow), Shira (Head), Upastha (Genitals), Guda (Rectum)',
  },
  'Mercury': <String, Object>{
    'afflicted_diseases': <String>[
      'Vataja Naadi Vikara (nervous disorders — tremors, tics, nerve pain)',
      'Vakya Dosha & Minmina (speech impediments & stammering)',
      'Kushtha Roga (skin diseases — Vicharchika/eczema, Kitibha/psoriasis, Shvitra/vitiligo)',
      'Shvasa & Tamaka Shvasa (asthma & respiratory spasms)',
      'Grahani Roga & Adhmana (intestinal disorders, flatulence & bloating)',
      'Chittodvega & Anavasthita Chitta (mental restlessness & inability to concentrate)',
      'Galaganda (goitre/thyroid swelling)',
      'Smriti Bhramsha (memory loss & cognitive impairment)',
      'Nasaroga & Pratishyaya (nasal & sinus afflictions)',
    ],
    'body_rulership':
        'Naadi (Nervous System), Tvak (Skin), Phupphusa (Lungs), Antra (Intestines), Jihva (Tongue), Hasta (Hands)',
  },
  'Jupiter': <String, Object>{
    'afflicted_diseases': <String>[
      'Sthaulya & Medoroga (obesity & excessive fat accumulation)',
      'Prameha & Madhumeha (urinary/sugar disorders including Madhumeha/diabetes)',
      'Yakrit Vriddhi & Yakrit Roga (liver enlargement & liver diseases)',
      'Kamala & Pittashaya Roga (jaundice & gallbladder problems)',
      'Granthi & Arbuda (tumors & abnormal growths)',
      'Karna Roga & Badhirya (ear diseases & hearing impairment)',
      'Prameha Poorvarupa (early-stage sugar metabolism disorders)',
      'Pliha Roga (spleen disorders)',
      'Meda Dhatu Dushti (fat tissue vitiation & lipid disorders)',
    ],
    'body_rulership':
        'Yakrit (Liver), Meda (Fat), Pliha (Spleen), Karna (Ears), Uru (Thighs), Agnyashaya (Pancreas)',
  },
  'Venus': <String, Object>{
    'afflicted_diseases': <String>[
      'Vandhyatva & Artava Kshaya (infertility & reproductive disorders)',
      'Upadamsha & Phiranga (venereal diseases)',
      'Ashmari & Vrikka Roga (kidney stones & renal disorders)',
      'Prameha & Ikshurasa Meha (sugar-related urinary disorders, Kapha excess)',
      'Mutrakricchra (painful/difficult urination)',
      'Dhatukshaya & Shukra Vikara (tissue depletion & reproductive fluid disorders)',
      'Kantha Roga & Tundikeri (throat diseases & tonsillar swelling)',
      'Mukha Roga & Vyanga (facial diseases & blemishes)',
      'Netra Roga — Vama Netra (eye disorders, left eye weakness)',
    ],
    'body_rulership':
        'Vrikka (Kidneys), Shukrashaya (Reproductive Organs), Mukha (Face), Kantha (Throat), Netra (Eyes)',
  },
  'Saturn': <String, Object>{
    'afflicted_diseases': <String>[
      'Chirakari Roga (chronic & long-term degenerative conditions)',
      'Sandhigata Vata & Amavata (arthritis, rheumatism & joint pain)',
      'Pakshavadha & Kampavata (paralysis, tremors & nerve degeneration)',
      'Danta Roga & Dantavestha (dental problems & gum diseases)',
      'Vishada & Dainya (depression, melancholia & chronic fatigue/Klaibyata)',
      'Vibandha (constipation & bowel obstruction)',
      'Siraja Granthi (varicose veins & venous disorders)',
      'Asthi Kshaya & Majja Kshaya (bone & marrow depletion)',
      'Arbuda — Chirakari (chronic, slow-developing tumors/malignancies)',
      'Sheeta Vikara & Vataja Nanatmaja (cold extremities & Vata disorders)',
    ],
    'body_rulership':
        'Asthi (Bones), Danta (Teeth), Naadi (Nerves), Sandhi (Joints), Janu (Knees), Jangha (Legs), Kesha (Hair)',
  },
  'Rahu': <String, Object>{
    'afflicted_diseases': <String>[
      'Ajnata Roga (mysterious & hard-to-diagnose ailments)',
      'Visha Vikara (poisoning — Dushi Visha/cumulative toxins, Anna Visha/food poison)',
      'Bhaya Roga & Unmada (phobias, obsessions & psychotic episodes)',
      'Apasmara (epilepsy & sudden seizures)',
      'Aupsargika Roga & Janapadodhvamsa (infectious spread & epidemics)',
      'Kotha & Agantuja Kushtha (sudden, unexplained skin eruptions)',
      'Bhrama & Moha (hallucinations & delusional states)',
      'Sarpa Damsha & Keeta Damsha (snake bites & insect bites)',
      'Krimi Roga (parasitic infections & worm infestations)',
      'Madatyaya & Pana Vikara (harmful habits — intoxication & substance excess)',
    ],
    'body_rulership':
        'Manas-Sharira (psychic body), Tvak (Skin), Antra-Krimi (intestinal parasites), Vyadhikshamatva (immunity)',
  },
  'Ketu': <String, Object>{
    'afflicted_diseases': <String>[
      'Agantuja Roga (sudden, unexplained illnesses)',
      'Agni-Shastra Abhighata (injuries from fire or sharp instruments)',
      'Manasa-Sharira Vikara & Karma Roga (psychosomatic & karmic diseases)',
      'Mahamari (epidemics of unknown origin)',
      'Krimi Roga — Purishaja (intestinal worms & parasites)',
      'Vishama Jwara — Agantuja (sudden-onset fevers of external origin)',
      'Bhutavidya Vikara (spiritual afflictions & possession symptoms)',
      'Paada Roga & Adho-Anga Vikara (foot injuries & lower extremity diseases)',
      'Oja Kshaya (depletion of vital essence / immunity collapse)',
      'Naadi Kshata & Vata Nanatmaja (nerve damage & neuropathic conditions)',
    ],
    'body_rulership':
        'Paada (Feet), Kati-Pradesha (lower spine), Naadi (Nerves), Sukshma Sharira (subtle/psychic body)',
  },
};

const Map<int, String> houseHealthSignifications = <int, String>{
  1: 'Overall constitution, head, brain, vitality, physical appearance',
  2: 'Face, right eye, teeth, mouth, speech disorders, food poisoning',
  3: 'Shoulders, arms, ears, throat, upper respiratory system, courage',
  4: 'Chest, lungs, heart, breast, emotional health, stomach lining',
  5: 'Stomach, upper abdomen, mind/intellect, heart (secondary), spleen',
  6: 'Diseases, immunity, intestines, digestive disorders, enemies of health, wounds, debts',
  7: 'Kidneys, lower abdomen, bladder, reproductive tract, sexual health',
  8: 'Chronic diseases, death, longevity crisis, genitals, rectum, pelvic region, hidden illnesses',
  9: 'Hips, thighs, arterial system, sciatic nerve, vitality reserve',
  10: 'Knees, joints, back, spine, skeletal framework, career-related stress ailments',
  11: 'Calves, shins, left ear, circulatory system, income (financial health)',
  12: 'Feet, left eye, hospitalization, confinement, sleep disorders, spiritual problems, bed pleasures',
};

const List<List<String>> bphsDrekkanaMatrix = <List<String>>[
  <String>[
    'Head',
    'Neck',
    'Pelvis',
  ],
  <String>[
    'Right Eye',
    'Right Shoulder',
    'Organ of Generation',
  ],
  <String>[
    'Right Ear',
    'Right Arm',
    'Right Testicle/Ovary',
  ],
  <String>[
    'Right Nostril',
    'Right Side of Body',
    'Right Thigh',
  ],
  <String>[
    'Right Cheek',
    'Right Heart',
    'Right Knee',
  ],
  <String>[
    'Right Jaw',
    'Right Lung/Breast',
    'Left Calf',
  ],
  <String>[
    'Mouth',
    'Navel',
    'Legs/Feet',
  ],
  <String>[
    'Left Jaw',
    'Left Lung/Breast',
    'Left Calf',
  ],
  <String>[
    'Left Cheek',
    'Left Heart',
    'Left Knee',
  ],
  <String>[
    'Left Nostril',
    'Left Side of Body',
    'Left Thigh',
  ],
  <String>[
    'Left Ear',
    'Left Arm',
    'Left Testicle/Ovary',
  ],
  <String>[
    'Left Eye',
    'Left Shoulder',
    'Anus',
  ],
];

const Map<int, List<String>> dualLords = <int, List<String>>{
  7: <String>[
    'Mars',
    'Ketu',
  ],
  10: <String>[
    'Saturn',
    'Rahu',
  ],
};

const Map<String, int> katapayadiMap = <String, int>{
  'क': 1,
  'ख': 2,
  'ग': 3,
  'घ': 4,
  'ङ': 5,
  'च': 6,
  'छ': 7,
  'ज': 8,
  'झ': 9,
  'ञ': 0,
  'ट': 1,
  'ठ': 2,
  'ड': 3,
  'ढ': 4,
  'ण': 5,
  'त': 6,
  'थ': 7,
  'द': 8,
  'ध': 9,
  'न': 0,
  'प': 1,
  'फ': 2,
  'ब': 3,
  'भ': 4,
  'म': 5,
  'य': 1,
  'र': 2,
  'ल': 3,
  'व': 4,
  'श': 5,
  'ष': 6,
  'स': 7,
  'ह': 8,
  'ka': 1,
  'kha': 2,
  'ga': 3,
  'gha': 4,
  'nga': 5,
  'cha': 6,
  'chha': 7,
  'ja': 8,
  'jha': 9,
  'nya': 0,
  'ta': 1,
  'tha': 2,
  'da': 3,
  'dha': 4,
  'na': 5,
  'pa': 1,
  'pha': 2,
  'ba': 3,
  'bha': 4,
  'ma': 5,
  'ya': 1,
  'ra': 2,
  'la': 3,
  'va': 4,
  'sha': 5,
  'sha2': 6,
  'sa': 7,
  'ha': 8,
};

const Map<String, int> planetOrders = <String, int>{
  'Sun': 6,
  'Moon': 9,
  'Mars': 5,
  'Mercury': 8,
  'Jupiter': 4,
  'Venus': 7,
  'Saturn': 3,
  'Rahu': 8,
  'Ketu': 9,
};

const double angulaPerHasta = 24;

const Map<int, Map<String, Object>> aayaResults = <int, Map<String, Object>>{
  0: <String, Object>{
    'name': 'Dhvaja',
    'effect': 'Victory, Fame',
    'auspicious': true,
  },
  1: <String, Object>{
    'name': 'Dhumra',
    'effect': 'Smoke, Sorrow',
    'auspicious': false,
  },
  2: <String, Object>{
    'name': 'Simha',
    'effect': 'Lion, Power',
    'auspicious': true,
  },
  3: <String, Object>{
    'name': 'Shvana',
    'effect': 'Dog, Quarrels',
    'auspicious': false,
  },
  4: <String, Object>{
    'name': 'Vrishabha',
    'effect': 'Bull, Prosperity',
    'auspicious': true,
  },
  5: <String, Object>{
    'name': 'Khara',
    'effect': 'Donkey, Toil',
    'auspicious': false,
  },
  6: <String, Object>{
    'name': 'Gaja',
    'effect': 'Elephant, Wealth',
    'auspicious': true,
  },
  7: <String, Object>{
    'name': 'Kaka',
    'effect': 'Crow, Theft',
    'auspicious': false,
  },
  8: <String, Object>{
    'name': 'Simha',
    'effect': 'Lion, Courage',
    'auspicious': true,
  },
  9: <String, Object>{
    'name': 'Shvana',
    'effect': 'Dog, Conflicts',
    'auspicious': false,
  },
  10: <String, Object>{
    'name': 'Vrishabha',
    'effect': 'Bull, Growth',
    'auspicious': true,
  },
  11: <String, Object>{
    'name': 'Khara',
    'effect': 'Donkey, Loss',
    'auspicious': false,
  },
};

const Map<int, Map<String, Object>> yoniResults = <int, Map<String, Object>>{
  0: <String, Object>{
    'name': 'Kita',
    'direction': 'None',
    'auspicious': false,
  },
  1: <String, Object>{
    'name': 'Dhvaja',
    'direction': 'East',
    'auspicious': true,
  },
  2: <String, Object>{
    'name': 'Simha',
    'direction': 'South-East',
    'auspicious': false,
  },
  3: <String, Object>{
    'name': 'Vrishabha',
    'direction': 'South',
    'auspicious': true,
  },
  4: <String, Object>{
    'name': 'Kita',
    'direction': 'South-West',
    'auspicious': false,
  },
  5: <String, Object>{
    'name': 'Gaja',
    'direction': 'West',
    'auspicious': true,
  },
  6: <String, Object>{
    'name': 'Kaka',
    'direction': 'North-West',
    'auspicious': false,
  },
  7: <String, Object>{
    'name': 'Dhvaja',
    'direction': 'North',
    'auspicious': true,
  },
};

const Map<int, Object> varaResults = <int, Object>{
  0: <String, Object>{
    'name': 'Ravivara',
    'weekday': 'Sunday',
    'auspicious': false,
    'risk': 'fire',
  },
  1: <String, Object?>{
    'name': 'Somavara',
    'weekday': 'Monday',
    'auspicious': true,
    'risk': null,
  },
  2: <String, Object>{
    'name': 'Mangalavara',
    'weekday': 'Tuesday',
    'auspicious': false,
    'risk': 'fire',
  },
  3: <String, Object?>{
    'name': 'Budhavara',
    'weekday': 'Wednesday',
    'auspicious': true,
    'risk': null,
  },
  4: <String, Object?>{
    'name': 'Guruvara',
    'weekday': 'Thursday',
    'auspicious': true,
    'risk': null,
  },
  5: <String, Object?>{
    'name': 'Shukravara',
    'weekday': 'Friday',
    'auspicious': true,
    'risk': null,
  },
  6: <String, Object>{
    'name': 'Shanivara',
    'weekday': 'Saturday',
    'auspicious': false,
    'risk': 'loss',
  },
};

const Map<int, Map<String, Object>> amshaResults = <int, Map<String, Object>>{
  0: <String, Object>{
    'name': 'Indra',
    'quality': 'Power',
    'auspicious': true,
  },
  1: <String, Object>{
    'name': 'Yama',
    'quality': 'Death',
    'auspicious': false,
  },
  2: <String, Object>{
    'name': 'Raja',
    'quality': 'Royalty',
    'auspicious': true,
  },
  3: <String, Object>{
    'name': 'Brahma',
    'quality': 'Creator',
    'auspicious': true,
  },
  4: <String, Object>{
    'name': 'Chandra',
    'quality': 'Moon',
    'auspicious': true,
  },
  5: <String, Object>{
    'name': 'Mangala',
    'quality': 'Mars',
    'auspicious': false,
  },
  6: <String, Object>{
    'name': 'Kuja',
    'quality': 'Mars',
    'auspicious': false,
  },
  7: <String, Object>{
    'name': 'Shubha',
    'quality': 'Auspicious',
    'auspicious': true,
  },
  8: <String, Object>{
    'name': 'Agni',
    'quality': 'Fire Risk',
    'auspicious': false,
  },
};

const List<String> pakshiNames = <String>[
  'Vulture',
  'Owl',
  'Crow',
  'Cock',
  'Peacock',
];

const List<String> activityNames = <String>[
  'Rule',
  'Eat',
  'Walk',
  'Sleep',
  'Die',
];

const List<(int, int, int)> shuklaPakshiRanges = <(int, int, int)>[
  (1, 5, 0),
  (6, 11, 1),
  (12, 17, 2),
  (18, 22, 3),
  (23, 27, 4),
];

const List<(int, int, int)> krishnaPakshiRanges = <(int, int, int)>[
  (1, 5, 4),
  (6, 11, 3),
  (12, 17, 2),
  (18, 22, 1),
  (23, 27, 0),
];

const Map<int, List<int>> shuklaDayMatrix = <int, List<int>>{
  0: <int>[
    0,
    1,
    2,
    3,
    4,
  ],
  1: <int>[
    3,
    4,
    0,
    1,
    2,
  ],
  2: <int>[
    4,
    0,
    1,
    2,
    3,
  ],
  3: <int>[
    1,
    2,
    3,
    4,
    0,
  ],
  4: <int>[
    2,
    3,
    4,
    0,
    1,
  ],
};

const Map<int, List<int>> shuklaDayMatrixMon = <int, List<int>>{
  0: <int>[
    1,
    2,
    3,
    4,
    0,
  ],
  1: <int>[
    0,
    1,
    2,
    3,
    4,
  ],
  2: <int>[
    2,
    3,
    4,
    0,
    1,
  ],
  3: <int>[
    3,
    4,
    0,
    1,
    2,
  ],
  4: <int>[
    4,
    0,
    1,
    2,
    3,
  ],
};

const Map<int, List<int>> shuklaDayMatrixTue = <int, List<int>>{
  0: <int>[
    2,
    3,
    4,
    0,
    1,
  ],
  1: <int>[
    4,
    0,
    1,
    2,
    3,
  ],
  2: <int>[
    0,
    1,
    2,
    3,
    4,
  ],
  3: <int>[
    2,
    3,
    4,
    0,
    1,
  ],
  4: <int>[
    1,
    2,
    3,
    4,
    0,
  ],
};

const Map<int, List<int>> shuklaDayMatrixWed = <int, List<int>>{
  0: <int>[
    4,
    0,
    1,
    2,
    3,
  ],
  1: <int>[
    2,
    3,
    4,
    0,
    1,
  ],
  2: <int>[
    1,
    2,
    3,
    4,
    0,
  ],
  3: <int>[
    0,
    1,
    2,
    3,
    4,
  ],
  4: <int>[
    3,
    4,
    0,
    1,
    2,
  ],
};

const Map<int, List<int>> shuklaDayMatrixThu = <int, List<int>>{
  0: <int>[
    3,
    4,
    0,
    1,
    2,
  ],
  1: <int>[
    1,
    2,
    3,
    4,
    0,
  ],
  2: <int>[
    2,
    3,
    4,
    0,
    1,
  ],
  3: <int>[
    4,
    0,
    1,
    2,
    3,
  ],
  4: <int>[
    0,
    1,
    2,
    3,
    4,
  ],
};

const Map<int, List<int>> shuklaDayMatrixFri = <int, List<int>>{
  0: <int>[
    4,
    0,
    1,
    2,
    3,
  ],
  1: <int>[
    1,
    2,
    3,
    4,
    0,
  ],
  2: <int>[
    3,
    4,
    0,
    1,
    2,
  ],
  3: <int>[
    2,
    3,
    4,
    0,
    1,
  ],
  4: <int>[
    0,
    1,
    2,
    3,
    4,
  ],
};

const Map<int, List<int>> shuklaDayMatrixSat = <int, List<int>>{
  0: <int>[
    3,
    4,
    0,
    1,
    2,
  ],
  1: <int>[
    1,
    2,
    3,
    4,
    0,
  ],
  2: <int>[
    4,
    0,
    1,
    2,
    3,
  ],
  3: <int>[
    2,
    3,
    4,
    0,
    1,
  ],
  4: <int>[
    0,
    1,
    2,
    3,
    4,
  ],
};

const Map<String, String> fatalDiseasesD30 = <String, String>{
  'Sun':
      'Heart failure, severe fever, sudden cardiac arrest, or fire-related accidents (Pitta/Fiery).',
  'Moon':
      'Drowning, severe fluid buildup (edema), tuberculosis, or blood/lymphatic failure (Kapha/Watery).',
  'Mars':
      'Surgical trauma, weapons, extreme inflammation, blood loss, or violent accidents (Pitta/Fiery).',
  'Mercury':
      'Nervous system collapse, severe respiratory failure, or brain stroke.',
  'Jupiter':
      'Multi-organ failure, complications from tumors/growths, or severe metabolic exhaustion (Kapha).',
  'Venus':
      'Kidney failure, venereal diseases, or severe glandular complications (Kapha).',
  'Saturn':
      'Chronic wasting diseases (cancer, paralysis), starvation, or intense enduring pain (Vata/Airy).',
  'Rahu':
      'Undiagnosable poisoning, snake bites, sudden catastrophic accidents, or allergic anaphylaxis.',
  'Ketu':
      'Assassination, mysterious epidemics, fatal diagnostic errors, or decapitation/amputation shock.',
};

const Map<String, String> acuteDeathModifiers = <String, String>{
  'D11_8th_Malefic':
      'Indicates a high probability of an unnatural, violent, or sudden destructive end.',
  'D16_8th_Afflicted_4th_Lord':
      'Strongly points towards fatal vehicular accidents or extreme blunt trauma.',
};

const Map<String, String> deathLocations = <String, String>{
  'Movable':
      'Death occurs in a foreign land, in transit, or far away from the ancestral home.',
  'Fixed':
      'Death occurs at home, in the individual\'s own bed, or in a very familiar, stationary environment.',
  'Dual':
      'Death occurs on a journey to a specific destination or in a public facility like a hospital.',
  'Watery_Sign':
      'Near a river, ocean, bathroom, or in a hospital bed with IVs/fluids.',
  'Fiery_Sign': 'Near kitchens, electrical environments, or hot outdoors.',
  'Airy_Sign': 'High altitudes, open plains, or while flying.',
  'Earthy_Sign':
      'In a forest, garden, basement, or directly connected to the ground.',
};

const Map<int, Map<String, String>> d60KarmaDeities =
    <int, Map<String, String>>{
  1: <String, String>{
    'name': 'Ghoraya',
    'meaning':
        'Terrible. A painful, terrifying physical exit resulting from heavy past-life violence debts.',
  },
  2: <String, String>{
    'name': 'Rakshasaya',
    'meaning':
        'Demonic. Sudden violence, murder, or intense spiritual possession/agony at the end.',
  },
  3: <String, String>{
    'name': 'Devaya',
    'meaning':
        'Divine. A peaceful, highly conscious, and spiritually elevated transition.',
  },
  4: <String, String>{
    'name': 'Kuberaya',
    'meaning':
        'Wealthy. Death surrounded by intense material wealth, inheritances, or in absolute luxury.',
  },
  5: <String, String>{
    'name': 'Yaksha',
    'meaning':
        'Guardian. Passing away while protecting someone or guarding a secret/treasure.',
  },
  6: <String, String>{
    'name': 'Kinnara',
    'meaning':
        'Celestial Musician. A gentle slipping away, perhaps surrounded by music or chanting.',
  },
  7: <String, String>{
    'name': 'Bhrashta',
    'meaning':
        'Fallen. Death in exile, disgrace, or separated from all family and societal honor.',
  },
  8: <String, String>{
    'name': 'Kulaghna',
    'meaning':
        'Family Destroyer. A death that uniquely triggers the collapse of the immediate family structure.',
  },
  9: <String, String>{
    'name': 'Garala',
    'meaning':
        'Poison. Retribution via toxic substances, modern chemical treatments, or venom.',
  },
  10: <String, String>{
    'name': 'Agni',
    'meaning':
        'Fire. Direct karmic debt paid through fire, burns, or intense acute fever.',
  },
  11: <String, String>{
    'name': 'Maya',
    'meaning':
        'Illusion. Passing away in a state of dementia, coma, or complete detachment from reality.',
  },
  12: <String, String>{
    'name': 'Purishaka',
    'meaning':
        'Filth. Death in extremely unhygienic conditions or from severe bowel/rectal diseases.',
  },
  13: <String, String>{
    'name': 'Apampati',
    'meaning':
        'Lord of Waters. Karmic release through drowning or massive bodily fluid failure.',
  },
  14: <String, String>{
    'name': 'Marutvan',
    'meaning':
        'Wind God. Sudden stroke, asphyxiation, or falling from a high altitude.',
  },
  15: <String, String>{
    'name': 'Kaala',
    'meaning':
        'Time. A destined, natural death occurring exactly at the predetermined hour. Old age.',
  },
  16: <String, String>{
    'name': 'Sarpa',
    'meaning':
        'Serpent. Assassination, betrayal, or death caused by hidden, creeping diseases (cancer).',
  },
  17: <String, String>{
    'name': 'Amrita',
    'meaning':
        'Nectar. A highly auspicious, painless exit leading to immediate upper-realm ascension.',
  },
  18: <String, String>{
    'name': 'Indu',
    'meaning': 'Moon. A peaceful, quiet, and cool passing, often during sleep.',
  },
  19: <String, String>{
    'name': 'Mridu',
    'meaning':
        'Soft. Gradual and soft drifting into the afterlife with minimal physical pain.',
  },
  20: <String, String>{
    'name': 'Komala',
    'meaning':
        'Tender. Surrounded by immense love and emotional care during the final moments.',
  },
  21: <String, String>{
    'name': 'Heramba',
    'meaning':
        'Ganesha. A death that removes a massive obstacle for the surviving lineage.',
  },
  22: <String, String>{
    'name': 'Brahma',
    'meaning':
        'Creator. The soul exits having successfully built a lasting legacy or foundation.',
  },
  23: <String, String>{
    'name': 'Vishnu',
    'meaning':
        'Sustainer. Supreme Moksha. Absolute spiritual liberation and protection at the end.',
  },
  24: <String, String>{
    'name': 'Maheshwara',
    'meaning':
        'Destroyer. Complete ego obliteration. A harsh physical end but massive spiritual upgrading.',
  },
  25: <String, String>{
    'name': 'Deva',
    'meaning':
        'Shining One. Enlightenment at the exact moment of physical death.',
  },
  26: <String, String>{
    'name': 'Ardra',
    'meaning':
        'Moist/Tearful. A passing surrounded by intense, inconsolable grief from survivors.',
  },
  27: <String, String>{
    'name': 'Kalinasha',
    'meaning':
        'Destroyer of Strife. Their death miraculously ends a long-standing family feud or war.',
  },
  28: <String, String>{
    'name': 'Kshitisha',
    'meaning':
        'Ruler of Earth. Death in a position of supreme worldly power or political climax.',
  },
  29: <String, String>{
    'name': 'Kamalakara',
    'meaning':
        'Lotus Pond. Beautiful, serene exit near peaceful aesthetic or natural environments.',
  },
  30: <String, String>{
    'name': 'Gulika',
    'meaning':
        'Son of Saturn. A highly delayed, painful, and obstinate disease process marking heavy karma.',
  },
  31: <String, String>{
    'name': 'Mrityu',
    'meaning':
        'Death Personified. Terrifying or overwhelmingly final presence; sudden and undeniable end.',
  },
  32: <String, String>{
    'name': 'Kaala',
    'meaning':
        'Time. Exactly predestined. The culmination of a specific time-bound curse or boon.',
  },
  33: <String, String>{
    'name': 'Davagni',
    'meaning':
        'Forest Fire. Mass casualty events, epidemics, or dying alongside many others.',
  },
  34: <String, String>{
    'name': 'Ghora',
    'meaning':
        'Dreadful. Excruciating physical degradation before the soul is permitted to leave.',
  },
  35: <String, String>{
    'name': 'Yama',
    'meaning':
        'God of Justice. Sudden heart failure; exactly proportional to the native\'s actions in life.',
  },
  36: <String, String>{
    'name': 'Kantaka',
    'meaning':
        'Thorn. Choking, asphyxiation, or death caused by a small, sharp piercing object or injury.',
  },
  37: <String, String>{
    'name': 'Sudha',
    'meaning':
        'Nectar/Moksha. Instantaneous spiritual illumination bridging the transition.',
  },
  38: <String, String>{
    'name': 'Amrita',
    'meaning':
        'Immortal. The native\'s name reaches absolute immortality immediately following their passing.',
  },
  39: <String, String>{
    'name': 'PurnaChandra',
    'meaning':
        'Full Moon. Dying in the absolute fullness of life, leaving nothing undone.',
  },
  40: <String, String>{
    'name': 'Vishadgdha',
    'meaning':
        'Consumed by Poison. Sepsis, massive infection, or surgical intoxication.',
  },
  41: <String, String>{
    'name': 'Kulanasha',
    'meaning':
        'End of Lineage. The death marks the absolute end of the family bloodline.',
  },
  42: <String, String>{
    'name': 'Vamshakshaya',
    'meaning':
        'Decay of Dynasty. Passing away after witnessing the complete loss of family wealth/status.',
  },
  43: <String, String>{
    'name': 'Utpata',
    'meaning':
        'Calamity. Cosmic phenomenons (earthquakes/storms) occurring during the transition.',
  },
  44: <String, String>{
    'name': 'Kaalarupa',
    'meaning':
        'Form of Time. The body turns completely black or incredibly aged right before passing.',
  },
  45: <String, String>{
    'name': 'Saumya',
    'meaning':
        'Gentle. Exiting easily without disturbing anyone or causing any worldly burden.',
  },
  46: <String, String>{
    'name': 'Komal',
    'meaning':
        'Delicate. The physical body becomes extraordinarily frail and glass-like at the end.',
  },
  47: <String, String>{
    'name': 'Shitala',
    'meaning':
        'Cold. Freezing to death or passing from severe hypothermia/chills.',
  },
  48: <String, String>{
    'name': 'Karaladamstra',
    'meaning':
        'Fierce Teeth. Mutilation, animal attacks, or extreme vehicle/machinery accidents.',
  },
  49: <String, String>{
    'name': 'Chandramukhi',
    'meaning':
        'Moon Faced. The face glows with unmistakable peace post-mortem.',
  },
  50: <String, String>{
    'name': 'Praveena',
    'meaning':
        'Expert/Skillful. Passing away while actively engaged in one\'s highest masterful life skill.',
  },
  51: <String, String>{
    'name': 'Kaalagni',
    'meaning':
        'Fires of Time. Total consumption of the physical form; typically requiring massive cremation.',
  },
  52: <String, String>{
    'name': 'Dandayudha',
    'meaning':
        'Staff Weapon. Death via state execution, police action, or governmental punishment.',
  },
  53: <String, String>{
    'name': 'Nirmala',
    'meaning':
        'Pure. Complete absolvement of all sins recorded in the astral body at death.',
  },
  54: <String, String>{
    'name': 'Saumya',
    'meaning':
        'Auspicious. Giving away all wealth and possessions joyfully right before dying.',
  },
  55: <String, String>{
    'name': 'Krura',
    'meaning':
        'Cruel. Subjected to intense medical malpractice, torture, or cruelty at the end.',
  },
  56: <String, String>{
    'name': 'Atishitala',
    'meaning':
        'Extremely Cold. Complete lymphatic shutdown, lifelessness setting in hours before actual death.',
  },
  57: <String, String>{
    'name': 'Amrita',
    'meaning':
        'Divine Drink. The soul is greeted instantly by spiritual guardians/ancestors.',
  },
  58: <String, String>{
    'name': 'Payodhi',
    'meaning':
        'Ocean. Lost at sea, or passing away in a foreign land across an ocean with no body recovered.',
  },
  59: <String, String>{
    'name': 'Brahmana',
    'meaning':
        'Seeker of Truth. Dying in a state of deep meditation or while listening to scriptures.',
  },
  60: <String, String>{
    'name': 'Indurekha',
    'meaning':
        'Crescent Moon. A subtle, almost unnoticed passing in the quiet hours of the early dawn.',
  },
};

const int scoreTithiAtKarmakala = 1000;

const int scoreTithiDuringDay = 750;

const int scoreTithiDuringNight = 250;

const int scoreTithiAtSunrise = 500;

const int scoreTithiEndAtSunrise = 100;

const int scoreWeekdayMatch = 300;

const int scoreNakshatraMatch = 400;

const int scoreVriddhiFirstDay = 50;

const int scoreKshayaPenalty = -100;

const int ghatikaInMinutes = 24;

const int palaInSeconds = 24;

const double secondsPerHour = 3600;

const int pradoshaMinutes = 144;

const int arunodayaMinutes = 96;

const List<int> universalBadTithis = <int>[
  4,
  9,
  14,
];

const Map<String, Map<String, int>> varaTithiYogas = <String, Map<String, int>>{
  'Mrityu': <String, int>{
    'Sunday': 1,
    'Monday': 6,
    'Tuesday': 11,
    'Wednesday': 2,
    'Thursday': 7,
    'Friday': 12,
    'Saturday': 3,
  },
  'Dagdha': <String, int>{
    'Sunday': 12,
    'Monday': 11,
    'Tuesday': 5,
    'Wednesday': 3,
    'Thursday': 6,
    'Friday': 8,
    'Saturday': 9,
  },
  'Visha': <String, int>{
    'Sunday': 4,
    'Monday': 6,
    'Tuesday': 7,
    'Wednesday': 2,
    'Thursday': 8,
    'Friday': 9,
    'Saturday': 7,
  },
};
