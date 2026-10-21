// GENERATED from astrology `astrology/panchanga/festival_family_orchestrator.py` class constants by tool/astrology_parity/gen_class_constants.py. Do not edit.
/// Class constants of `astrology/panchanga/festival_family_orchestrator.py`.
library;

const Map<String, Map<String, Object>> festivalFamilies =
    <String, Map<String, Object>>{
  'holi': <String, Object>{
    'name': 'Holi Family',
    'sequence': <Map<String, Object>>[
      <String, Object>{
        'name': 'Holika Dahan',
        'offset': 0,
        'rule_key': 'holika_dahan',
        'time_of_day': 'night',
        'tithi_requirement': 'must_be_active',
      },
      <String, Object>{
        'name': 'Holi (Dhuleti)',
        'offset': 1,
        'rule_key': 'holi',
        'time_of_day': 'day',
        'tithi_requirement': 'next_day',
      },
    ],
    'exception_logic': 'holika_dahan_night_priority',
  },
  'diwali': <String, Object>{
    'name': 'Diwali Family',
    'sequence': <Map<String, Object>>[
      <String, Object>{
        'name': 'Dhanteras',
        'offset': -2,
        'rule_key': 'dhanteras',
        'time_of_day': 'pradosha',
      },
      <String, Object>{
        'name': 'Naraka Chaturdashi',
        'offset': -1,
        'rule_key': 'naraka_chaturdashi',
        'time_of_day': 'sunrise',
      },
      <String, Object>{
        'name': 'Diwali / Lakshmi Puja',
        'offset': 0,
        'rule_key': 'diwali',
        'time_of_day': 'pradosha',
      },
      <String, Object>{
        'name': 'Govardhan Puja',
        'offset': 1,
        'rule_key': 'govardhan_puja',
        'time_of_day': 'day',
      },
      <String, Object>{
        'name': 'Bhai Dooj',
        'offset': 2,
        'rule_key': 'bhai_dooj',
        'time_of_day': 'aparahna',
      },
    ],
    'exception_logic': 'diwali_sequence',
  },
  'janmashtami': <String, Object>{
    'name': 'Janmashtami Family',
    'sequence': <Map<String, Object>>[
      <String, Object>{
        'name': 'Krishna Janmashtami',
        'offset': 0,
        'rule_key': 'janmashtami',
        'time_of_day': 'nishita',
        'tradition_variants': <String>[
          'Smarta',
          'Vaishnava',
        ],
      },
      <String, Object>{
        'name': 'Dahi Handi',
        'offset': 1,
        'rule_key': 'dahi_handi',
        'time_of_day': 'day',
      },
    ],
    'exception_logic': 'janmashtami_tradition_split',
  },
  'navratri': <String, Object>{
    'name': 'Navratri Family',
    'sequence': <Map<String, Object>>[
      <String, Object>{
        'name': 'Ghatasthapana',
        'offset': 0,
        'rule_key': 'ghatasthapana',
        'time_of_day': 'madhyahna',
      },
      <String, Object>{
        'name': 'Day 2',
        'offset': 1,
        'rule_key': 'navratri_day_2',
        'time_of_day': 'day',
      },
      <String, Object>{
        'name': 'Day 3',
        'offset': 2,
        'rule_key': 'navratri_day_3',
        'time_of_day': 'day',
      },
      <String, Object>{
        'name': 'Day 4',
        'offset': 3,
        'rule_key': 'navratri_day_4',
        'time_of_day': 'day',
      },
      <String, Object>{
        'name': 'Day 5',
        'offset': 4,
        'rule_key': 'navratri_day_5',
        'time_of_day': 'day',
      },
      <String, Object>{
        'name': 'Day 6',
        'offset': 5,
        'rule_key': 'navratri_day_6',
        'time_of_day': 'day',
      },
      <String, Object>{
        'name': 'Durga Ashtami',
        'offset': 6,
        'rule_key': 'durga_ashtami',
        'time_of_day': 'tithi_transition',
      },
      <String, Object>{
        'name': 'Maha Navami',
        'offset': 7,
        'rule_key': 'maha_navami',
        'time_of_day': 'tithi_transition',
      },
      <String, Object>{
        'name': 'Vijayadashami',
        'offset': 8,
        'rule_key': 'vijayadashami',
        'time_of_day': 'aparahna',
      },
    ],
    'exception_logic': 'navratri_sequence',
  },
  'pitru_paksha': <String, Object>{
    'name': 'Pitru Paksha (Shraddha)',
    'offsets_are_nominal': true,
    'sequence': <Map<String, Object>>[
      <String, Object>{
        'name': 'Pratipada Shraddha',
        'offset': 0,
        'rule_key': 'pitru_pratipada',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Dwitiya Shraddha',
        'offset': 1,
        'rule_key': 'pitru_dwitiya',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Tritiya Shraddha',
        'offset': 2,
        'rule_key': 'pitru_tritiya',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Chaturthi Shraddha',
        'offset': 3,
        'rule_key': 'pitru_chaturthi',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Panchami Shraddha',
        'offset': 4,
        'rule_key': 'pitru_panchami',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Shashthi Shraddha',
        'offset': 5,
        'rule_key': 'pitru_shashthi',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Saptami Shraddha',
        'offset': 6,
        'rule_key': 'pitru_saptami',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Ashtami Shraddha',
        'offset': 7,
        'rule_key': 'pitru_ashtami',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Navami Shraddha',
        'offset': 8,
        'rule_key': 'pitru_navami',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Dashami Shraddha',
        'offset': 9,
        'rule_key': 'pitru_dashami',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Ekadashi Shraddha',
        'offset': 10,
        'rule_key': 'pitru_ekadashi',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Dwadashi Shraddha',
        'offset': 11,
        'rule_key': 'pitru_dwadashi',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Trayodashi Shraddha',
        'offset': 12,
        'rule_key': 'pitru_trayodashi',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Chaturdashi Shraddha',
        'offset': 13,
        'rule_key': 'pitru_chaturdashi',
        'time_of_day': 'aparahna',
      },
      <String, Object>{
        'name': 'Sarva Pitru Amavasya',
        'offset': 14,
        'rule_key': 'sarva_pitru_amavasya',
        'time_of_day': 'aparahna',
      },
    ],
    'exception_logic': 'pitru_paksha_sequence',
  },
  'chhath': <String, Object>{
    'name': 'Chhath Puja',
    'sequence': <Map<String, Object>>[
      <String, Object>{
        'name': 'Nahay Khay',
        'offset': 0,
        'rule_key': 'chhath_day1',
        'time_of_day': 'day',
      },
      <String, Object>{
        'name': 'Kharna',
        'offset': 1,
        'rule_key': 'chhath_kharna',
        'time_of_day': 'sunset',
      },
      <String, Object>{
        'name': 'Sandhya Arghya',
        'offset': 2,
        'rule_key': 'chhath_sandhya',
        'time_of_day': 'sunset',
      },
      <String, Object>{
        'name': 'Usha Arghya',
        'offset': 3,
        'rule_key': 'chhath_usha',
        'time_of_day': 'sunrise',
      },
    ],
    'exception_logic': 'chhath_sequence',
  },
};

const Map<String, Map<String, String>> exceptionLogic =
    <String, Map<String, String>>{
  'holika_dahan_night_priority': <String, String>{
    'description':
        'Holika Dahan must occur on night when Purnima is active, even if Purnima sunrise is next day',
    'logic':
        'if (purnima_active_night_day1 && purnima_not_active_night_day2) => holika_day1',
  },
  'diwali_sequence': <String, String>{
    'description':
        'Diwali family follows strict tithi sequence with pradosh timing',
    'logic': 'sequence_based_on_tithi',
  },
  'janmashtami_tradition_split': <String, String>{
    'description':
        'Smarta observes on Ashtami sunrise, Vaishnava on Ashtami+Nishita+Rohini',
    'logic': 'tradition_based_selection',
  },
  'navratri_sequence': <String, String>{
    'description':
        'Navratri shell is Pratipada to Navami with Dashami parana; Vijayadashami uses Dashami-in-Aparahna priority',
    'logic': 'pratipada_to_navami_with_dashami_parana',
  },
  'pitru_paksha_sequence': <String, String>{
    'description':
        'Mahalaya Ṣaṇṇavati sequence is Bhadrapada Krishna Pratipada through Amavasya; executable selection is tithi/Aparahna based, not fixed-date offsets.',
    'logic': 'shannavati_mahalaya_tithi_aparahna',
  },
  'chhath_sequence': <String, String>{
    'description': 'Chhath is 4-day sequence with specific timing for each day',
    'logic': 'fixed_sequence',
  },
};
