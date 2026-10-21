// GENERATED from astrology `astrology/panchanga/shraddha/shannavati_catalog.py` class constants by tool/astrology_parity/gen_class_constants.py. Do not edit.
/// Class constants of `astrology/panchanga/shraddha/shannavati_catalog.py`.
library;

const Map<String, int> nominalCounts = <String, int>{
  'amavasya': 12,
  'yugadi': 4,
  'manvadi': 14,
  'sankranti': 12,
  'vaidhriti': 12,
  'vyatipata': 12,
  'mahalaya': 15,
  'ashtaka': 5,
  'anvashtaka': 5,
  'purvedyu': 5,
};

const List<String> amavasyaMonths = <String>[
  'Chaitra',
  'Vaishakha',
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

const Map<String, int> nityaYogaWindowIndices = <String, int>{
  'vyatipata': 17,
  'vaidhriti': 27,
};

const Map<int, Map<String, String>> sankrantis = <int, Map<String, String>>{
  0: <String, String>{
    'key': 'mesha',
    'name': 'Mesha Sankranti',
  },
  1: <String, String>{
    'key': 'vrishabha',
    'name': 'Vrishabha Sankranti',
  },
  2: <String, String>{
    'key': 'mithuna',
    'name': 'Mithuna Sankranti',
  },
  3: <String, String>{
    'key': 'karka',
    'name': 'Karka Sankranti',
  },
  4: <String, String>{
    'key': 'simha',
    'name': 'Simha Sankranti',
  },
  5: <String, String>{
    'key': 'kanya',
    'name': 'Kanya Sankranti',
  },
  6: <String, String>{
    'key': 'tula',
    'name': 'Tula Sankranti',
  },
  7: <String, String>{
    'key': 'vrischika',
    'name': 'Vrischika Sankranti',
  },
  8: <String, String>{
    'key': 'dhanu',
    'name': 'Dhanu Sankranti',
  },
  9: <String, String>{
    'key': 'makara',
    'name': 'Makara Sankranti',
  },
  10: <String, String>{
    'key': 'kumbha',
    'name': 'Kumbha Sankranti',
  },
  11: <String, String>{
    'key': 'meena',
    'name': 'Meena Sankranti',
  },
};

const List<Map<String, Object>> yugadiDharmaSindhu = <Map<String, Object>>[
  <String, Object>{
    'id': 'shannavati.yugadi.kartika_shukla_navami',
    'label': 'Krita/Satya Yugadi Shraddha',
    'aliases': <String>[
      'Sata Yuga Diwas',
      'Satya Yuga Diwas',
      'Krita Yuga Diwas',
      'Akshaya Navami',
    ],
    'month_amanta': 'Kartika',
    'month_purnimanta': 'Kartika',
    'paksha': 'Shukla',
    'tithi': 9,
    'karmakala': 'purvahna',
  },
  <String, Object>{
    'id': 'shannavati.yugadi.vaishakha_shukla_tritiya',
    'label': 'Treta Yugadi Shraddha',
    'aliases': <String>[
      'Treta Yuga Diwas',
      'Akshaya Tritiya',
    ],
    'month_amanta': 'Vaishakha',
    'month_purnimanta': 'Vaishakha',
    'paksha': 'Shukla',
    'tithi': 3,
    'karmakala': 'purvahna',
  },
  <String, Object>{
    'id': 'shannavati.yugadi.maghakrishna_amavasya',
    'label': 'Magha Krishna Amavasya Yugadi Shraddha',
    'aliases': <String>[
      'Dwapara Yuga Diwas',
      'Dvapara Yugadi',
      'Mauni Amavasya',
    ],
    'month_amanta': 'Magha',
    'month_purnimanta': 'Phalguna',
    'paksha': 'Krishna',
    'tithi': 15,
    'karmakala': 'aparahna',
  },
  <String, Object>{
    'id': 'shannavati.yugadi.bhadrapada_krishna_trayodashi',
    'label': 'Bhadrapada Krishna Trayodashi Yugadi Shraddha',
    'aliases': <String>[
      'Kali Yuga Diwas',
      'Kali Yugadi',
    ],
    'month_amanta': 'Bhadrapada',
    'month_purnimanta': 'Ashvina',
    'paksha': 'Krishna',
    'tithi': 13,
    'karmakala': 'aparahna',
  },
];

const List<Map<String, Object>> manvadiDharmaSindhu = <Map<String, Object>>[
  <String, Object>{
    'id': 'shannavati.manvadi.01',
    'label': 'Manvadi Shraddha - Chaitra Shukla Tritiya',
    'aliases': <String>[
      'Swayambhuva Manvadi',
    ],
    'month_amanta': 'Chaitra',
    'month_purnimanta': 'Chaitra',
    'paksha': 'Shukla',
    'tithi': 3,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.02',
    'label': 'Manvadi Shraddha - Chaitra Purnima',
    'aliases': <String>[
      'Swarochisha Manvadi',
    ],
    'month_amanta': 'Chaitra',
    'month_purnimanta': 'Chaitra',
    'paksha': 'Shukla',
    'tithi': 15,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.03',
    'label': 'Manvadi Shraddha - Jyeshtha Purnima',
    'aliases': <String>[
      'Vaivaswata Manvadi',
    ],
    'month_amanta': 'Jyeshtha',
    'month_purnimanta': 'Jyeshtha',
    'paksha': 'Shukla',
    'tithi': 15,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.04',
    'label': 'Manvadi Shraddha - Ashadha Shukla Dashami',
    'aliases': <String>[
      'Raivata Manvadi',
    ],
    'month_amanta': 'Ashadha',
    'month_purnimanta': 'Ashadha',
    'paksha': 'Shukla',
    'tithi': 10,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.05',
    'label': 'Manvadi Shraddha - Ashadha Purnima',
    'aliases': <String>[
      'Chakshusha Manvadi',
    ],
    'month_amanta': 'Ashadha',
    'month_purnimanta': 'Ashadha',
    'paksha': 'Shukla',
    'tithi': 15,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.06',
    'label': 'Manvadi Shraddha - Shravana Krishna Ashtami',
    'aliases': <String>[
      'Indra Savarni Manvadi',
      'Bhadrapada Krishna Ashtami Manvadi',
    ],
    'month_amanta': 'Shravana',
    'month_purnimanta': 'Bhadrapada',
    'paksha': 'Krishna',
    'tithi': 8,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.07',
    'label': 'Manvadi Shraddha - Bhadrapada Shukla Tritiya',
    'aliases': <String>[
      'Rudra Savarni Manvadi',
    ],
    'month_amanta': 'Bhadrapada',
    'month_purnimanta': 'Bhadrapada',
    'paksha': 'Shukla',
    'tithi': 3,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.08',
    'label': 'Manvadi Shraddha - Ashvina Shukla Navami',
    'aliases': <String>[
      'Daksha Savarni Manvadi',
    ],
    'month_amanta': 'Ashvina',
    'month_purnimanta': 'Ashvina',
    'paksha': 'Shukla',
    'tithi': 9,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.09',
    'label': 'Manvadi Shraddha - Kartika Shukla Dwadashi',
    'aliases': <String>[
      'Tamasa Manvadi',
    ],
    'month_amanta': 'Kartika',
    'month_purnimanta': 'Kartika',
    'paksha': 'Shukla',
    'tithi': 12,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.10',
    'label': 'Manvadi Shraddha - Kartika Purnima',
    'aliases': <String>[
      'Uttama Manvadi',
    ],
    'month_amanta': 'Kartika',
    'month_purnimanta': 'Kartika',
    'paksha': 'Shukla',
    'tithi': 15,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.11',
    'label': 'Manvadi Shraddha - Pausha Shukla Ekadashi',
    'aliases': <String>[
      'Dharma Savarni Manvadi',
    ],
    'month_amanta': 'Pausha',
    'month_purnimanta': 'Pausha',
    'paksha': 'Shukla',
    'tithi': 11,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.12',
    'label': 'Manvadi Shraddha - Magha Shukla Saptami',
    'aliases': <String>[
      'Brahma Savarni Manvadi',
    ],
    'month_amanta': 'Magha',
    'month_purnimanta': 'Magha',
    'paksha': 'Shukla',
    'tithi': 7,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.13',
    'label': 'Manvadi Shraddha - Phalguna Purnima',
    'aliases': <String>[
      'Savarni Manvadi',
    ],
    'month_amanta': 'Phalguna',
    'month_purnimanta': 'Phalguna',
    'paksha': 'Shukla',
    'tithi': 15,
  },
  <String, Object>{
    'id': 'shannavati.manvadi.14',
    'label': 'Manvadi Shraddha - Phalguna Amavasya',
    'aliases': <String>[
      'Phalguna Amavasya Manvadi',
    ],
    'month_amanta': 'Phalguna',
    'month_purnimanta': 'Chaitra',
    'paksha': 'Krishna',
    'tithi': 15,
  },
];

const List<Map<String, Object>> manvadiModernNamed = <Map<String, Object>>[
  <String, Object>{
    'name': 'Swayambhuva Manvadi',
    'month_amanta': 'Chaitra',
    'month_purnimanta': 'Chaitra',
    'paksha': 'Shukla',
    'tithi': 3,
  },
  <String, Object>{
    'name': 'Swarochisha Manvadi',
    'month_amanta': 'Chaitra',
    'month_purnimanta': 'Chaitra',
    'paksha': 'Shukla',
    'tithi': 15,
  },
  <String, Object>{
    'name': 'Vaivaswata Manvadi',
    'month_amanta': 'Jyeshtha',
    'month_purnimanta': 'Jyeshtha',
    'paksha': 'Shukla',
    'tithi': 15,
  },
  <String, Object>{
    'name': 'Raivata Manvadi',
    'month_amanta': 'Ashadha',
    'month_purnimanta': 'Ashadha',
    'paksha': 'Shukla',
    'tithi': 10,
  },
  <String, Object>{
    'name': 'Chakshusha Manvadi',
    'month_amanta': 'Ashadha',
    'month_purnimanta': 'Ashadha',
    'paksha': 'Shukla',
    'tithi': 15,
  },
  <String, Object>{
    'name': 'Indra Savarni Manvadi',
    'month_amanta': 'Shravana',
    'month_purnimanta': 'Bhadrapada',
    'paksha': 'Krishna',
    'tithi': 8,
  },
  <String, Object>{
    'name': 'Daiva Savarni Manvadi',
    'month_amanta': 'Shravana',
    'month_purnimanta': 'Bhadrapada',
    'paksha': 'Krishna',
    'tithi': 15,
  },
  <String, Object>{
    'name': 'Rudra Savarni Manvadi',
    'month_amanta': 'Bhadrapada',
    'month_purnimanta': 'Bhadrapada',
    'paksha': 'Shukla',
    'tithi': 3,
  },
  <String, Object>{
    'name': 'Daksha Savarni Manvadi',
    'month_amanta': 'Ashvina',
    'month_purnimanta': 'Ashvina',
    'paksha': 'Shukla',
    'tithi': 9,
  },
  <String, Object>{
    'name': 'Tamasa Manvadi',
    'month_amanta': 'Kartika',
    'month_purnimanta': 'Kartika',
    'paksha': 'Shukla',
    'tithi': 12,
  },
  <String, Object>{
    'name': 'Uttama Manvadi',
    'month_amanta': 'Kartika',
    'month_purnimanta': 'Kartika',
    'paksha': 'Shukla',
    'tithi': 15,
  },
  <String, Object>{
    'name': 'Dharma Savarni Manvadi',
    'month_amanta': 'Pausha',
    'month_purnimanta': 'Pausha',
    'paksha': 'Shukla',
    'tithi': 11,
  },
  <String, Object>{
    'name': 'Brahma Savarni Manvadi',
    'month_amanta': 'Magha',
    'month_purnimanta': 'Magha',
    'paksha': 'Shukla',
    'tithi': 7,
  },
  <String, Object>{
    'name': 'Savarni Manvadi',
    'month_amanta': 'Phalguna',
    'month_purnimanta': 'Phalguna',
    'paksha': 'Shukla',
    'tithi': 15,
  },
];

const List<Map<String, String>> ashtakaMonths = <Map<String, String>>[
  <String, String>{
    'key': 'bhadrapada',
    'name': 'Bhadrapada',
    'month_amanta': 'Bhadrapada',
    'month_purnimanta': 'Ashvina',
  },
  <String, String>{
    'key': 'margashirsha',
    'name': 'Margashirsha',
    'month_amanta': 'Margashirsha',
    'month_purnimanta': 'Pausha',
  },
  <String, String>{
    'key': 'pausha',
    'name': 'Pausha',
    'month_amanta': 'Pausha',
    'month_purnimanta': 'Magha',
  },
  <String, String>{
    'key': 'magha',
    'name': 'Magha',
    'month_amanta': 'Magha',
    'month_purnimanta': 'Phalguna',
  },
  <String, String>{
    'key': 'phalguna',
    'name': 'Phalguna',
    'month_amanta': 'Phalguna',
    'month_purnimanta': 'Chaitra',
  },
];
