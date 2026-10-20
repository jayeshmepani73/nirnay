// GENERATED from astrology `astrology/knowledge/houses.py` by tool/astrology_parity/py_to_dart_data.py. Do not edit.
/// Data port of `astrology.knowledge.houses`.
///
/// Astrological Knowledge Base - Houses (Bhavas)
///
/// Sources (used in entity data):
/// - BPHS (Brihat Parashara Hora Shastra) - Chapter 11 (House significations)
/// - Jaimini Sutras - Argala, Karakas, Arudha Padas
/// - Garga Hora - House effects and significations
/// - Lomasa Samhita - Life events and dialogue with Sujanma
/// - Vyasa Hora - Rising time of the soul (Udaya-Kala)
/// - Suka Nadi - Deep psychological and life event patterns
/// - Bharadvaja Nadi - Thumb impressions and life chapters
/// - Bhrigu Nadi - Karmic indicators, past-life links
/// - Kasyapa Hora - Hora Lordship and prediction timing
/// - Visvamitra Nadi - Karmic foundations and early life
/// - Atri Hora/Nadi - Intellectual sparks and daily debts
/// - Agastya Nadi - Spiritual insights, karmic observations
/// - Saptarshi Nadi - Karmic patterns and parental karma
///
/// This file contains an extremely detailed knowledge base for the 12 Astrological Houses,
/// including significations, classical descriptions, psychological/physical attributes,
/// and karmic indicators.
// ignore_for_file: constant_identifier_names, lines_longer_than_80_chars
library;

const Map<int, Map<String, Object>> HOUSES = <int, Map<String, Object>>{
  1: <String, Object>{
    'name': 'Ascendant / Lagna',
    'sanskrit_name': 'Tanu Bhava',
    'aliases': <String>[
      'Kalpa',
      'Adya / Ādya',
      'Vartamana / Vartamāna',
      'Udaya',
      'Deha',
      'Vapu',
      'Anga / Aṅga',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Kendra (Angular House)',
        'Trikona (Trine House)',
      ],
      'secondary': <String>[
        'Dharma Bhava (House of Righteousness)',
        'Dharma Trikona (member of 1-5-9 Trine)',
        'Lagna / Tanu Sthana (House of Body)',
      ],
      'purushartha': 'Dharma',
      'quality':
          'Sign-dependent (Chara/Movable, Sthira/Fixed, or Dwiswabhava/Dual based on rising sign)',
      'cosmic_role':
          'Foundation of the horoscope; seat of incarnation in the material world',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Sun',
        'Moon',
        'Mars',
        'Mercury',
        'Jupiter',
        'Venus',
      ],
      'neutral_planets': <Object?>[],
      'unfavorable_planets': <String>[
        'Saturn',
        'Rahu',
        'Ketu',
      ],
      'note':
          'Benefics in or aspecting Lagna confer Rajayoga; malefics cause Arishta (afflictions) unless canceled',
    },
    'karaka': <String, String>{
      'Sun': 'Soul, vitality, health, constitutional strength',
      'Jupiter': 'Wisdom, body growth, righteousness, expansion',
      'Mars': 'Physical strength, courage, head/brain vitality',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Physical Body (Deha)',
        'Complexion (Varna)',
        'Head/Face/Skull',
        'Brain',
        'Overall Health',
        'Vitality (Ojas/Prana)',
        'Hair',
        'Skin Texture',
        'Physical Strength',
        'Immunity System',
        'General Appearance',
        'Stature/Built',
      ],
      'psychological': <String>[
        'Personality & Temperament',
        'Ego (Ahamkara)',
        'Self-esteem',
        'Willpower',
        'Innate Nature (Svabhava)',
        'Behavioral Tendencies',
        'Character Formation',
        'Courage',
        'Determination',
        'Mental Disposition',
        'Self-Identity & Awareness',
        'Confidence',
        'Leadership Capacity',
        'Innate Temperament (Guna)',
        'Physical Stamina',
      ],
      'material': <String>[
        'Fame (Yashas)',
        'Dignity & Respect',
        'Social Status',
        'Birth Circumstances',
        'Early Childhood Environment (0-12 years)',
        'General Happiness (Sukha)',
        'Success in Endeavors',
        'All Beginnings & Initiations',
      ],
      'spiritual': <String>[
        'The Self (Atman)',
        'Soul\'s Purpose in Incarnation',
        'Reason for Taking Birth',
        'Prarabdha Karma (Ripe Karma for this lifetime)',
        'Karmic Path & Destiny',
        'Intuition (Pratibha)',
        'Connection to Divine Will',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'The 1st House, or Tanu Bhava, represents the body, appearance, intellect, complexion, and general happiness. It is the foundation of the horoscope. If the Lord of the Ascendant is strong and well-placed, the native enjoys health, wealth, and happiness. If weak or afflicted, the native suffers physically and mentally.',
      },
      'jaimini': <String, String>{
        'description':
            'The Lagna is the seat of the soul in the material world. It is the primary factor for determining chart strength (Lagna Bala). Argalas (interventions) on the Lagna significantly alter the native\'s destiny. Benefics here or aspecting confer \'Rajayoga\' status and leadership capabilities. It is the \'Svamsa\' (Soul-sign) when viewed in Navamsha.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga states: \'From the Ascendant, know the form, color, and caste.\' A strong Lagna Lord makes the native famous and long-lived. If the Lagna is occupied by benefics, the native is handsome, learned, and wealthy. It represents the \'Janma\' (Birth) quality.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The Ascendant is the \'Pumsa\' (Male/Primary) energy of the chart. It governs the \'Vaktavya\' (Manifested speech and personality). If Mars aspects the Lagna, the native is a protector or warrior; if Mercury, a scholar.',
      },
      'atri_hora': <String, String>{
        'description':
            'The Lagna represents the \'Ichha-Shakti\' (Will-power) of the individual. It is the \'Bindu\' (Point) of manifestation of the divine spark into the physical vessel.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'Dialogue with Sujanma reveals: Ascendant Lord in 10th or 4th ensures parental happiness and handsome features. A Libra Lagna with an afflicted Sun leads to early abandonment by parents.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'The Lagna is the \'Udaya-Kala\' (Rising Time) of the soul. Its strength indicates chromosomal vigor and the \'Ojas\' available for completing the life\'s mission.',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'The \'Head\' of the Kalapurusha (Cosmic Man). Afflictions here directly impact the brain, thinking capacity, and physical vitality.',
        'suka_nadi':
            'Planets in the 1st define the \'Magic of Mind\'. Mercury here grants writing skill and bilingualism; Jupiter makes one music-fond and charitable; Venus grants mathematical mastery.',
        'kasyapa_hora':
            'The \'Hora Lord\' of the moment is the true captain. Predictions are derived from the sunrise Hora Lord\'s association with the Lagna degree.',
        'bharadvaja_nadi':
            'Thumb impressions reveal the exact degree of Lagna, determining the specific \'Kanda\' (Life Chapter) and past-life body-soul contract.',
        'karmic_insight':
            'Represents Prarabdha Karma—the specific portion of accumulated karma selected for experience in this lifetime. Indicates the general merit (punya) brought forward.',
        'past_life_link':
            'Strength of Lagna reflects spiritual evolution and karmic readiness for current life\'s challenges.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation': 'Self-focused, pioneering, identity-forming',
      'strengths': <String>[
        'Confidence',
        'Natural Leadership',
        'Vitality & Resilience',
        'Self-awareness',
        'Courage',
        'Determination',
        'Charisma',
      ],
      'weaknesses': <String>[
        'Egoism & Narcissism',
        'Impulsiveness',
        'Excessive Self-focus',
        'Identity Crisis (if afflicted)',
        'Lack of Foresight',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Head',
        'Brain',
        'Face',
        'Skull',
        'Scalp',
        'Upper Face',
      ],
      'systems': <String>[
        'Central Nervous System',
        'Immune System (Overall Vitality/Ojas)',
      ],
      'potential_diseases': <String>[
        'Headaches/Migraines',
        'Brain Disorders',
        'Mental Illness',
        'Fainting Spells',
        'General Debility/Weak Constitution',
        'Head Injuries/Accidents',
        'Skin Disorders',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_lagna_lord': <String, Object>{
        'general': 'Health, wealth, happiness, longevity',
        'detailed': <String>[
          'Strong physical constitution and high immunity',
          'Charismatic and commanding personality',
          'Clear sense of self and direction in life',
          'Natural leadership abilities',
          'Early success and fame',
          'Resilience and ability to recover from setbacks',
        ],
      },
      'weak_lagna_lord': <String, Object>{
        'general': 'Physical and mental suffering',
        'detailed': <String>[
          'Weak physical constitution or chronic illness',
          'Lack of self-confidence or identity crisis',
          'Childhood trauma or difficult birth circumstances',
          'Narcissism masking deep insecurity',
          'Impulsive behavior leading to accidents (especially head injuries)',
          'General debility and susceptibility to disease',
        ],
      },
      'neutral_expression':
          'Balanced self-awareness with moderate vitality; neither exceptionally strong nor afflicted',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Strong constitution, charisma, leadership',
        'detailed':
            'Benefics in Lagna or strong Lagna Lord: commanding presence, natural authority, radiant health, early recognition',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Weak constitution, identity crisis',
        'detailed':
            'Malefics in Lagna or debilitated Lagna Lord: chronic health issues, low self-worth, accidents, delayed recognition',
      },
      'neutral_placement': <String, String>{
        'general': 'Balanced self-expression',
        'detailed':
            'Mixed planetary influences creating moderate vitality with periodic fluctuations in confidence/health',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Internalized energy; self-perception differs from external appearance; introspective identity formation',
      'combust_effects':
          'Hidden talents; self-expression suppressed by authority figures; delayed recognition of personal strengths',
    },
    'avasthas': <String, String>{
      'deepta': 'Supreme fame, radiant personality, exceptional vitality',
      'swastha': 'Strong body, natural wellness, balanced constitution',
      'mudita': 'General happiness, joyful disposition, contentment',
      'shanta': 'Inner calm, peaceful presence, emotional stability',
      'deena': 'Low social status, feelings of inadequacy, poor self-image',
      'dukhi': 'Physical/mental suffering, chronic health issues',
      'vikala': 'Confusion about identity, lack of direction',
      'khala': 'Cruel tendencies, harsh self-expression when afflicted',
      'kopi': 'Quick anger, impulsive reactions, volatile temperament',
    },
    'yogas': <String, String>{
      'raja_yogas':
          'Benefics (Jupiter, Venus, Mercury, strong Moon) in Lagna or aspecting Lagna confer royal status, leadership, and prosperity',
      'arishta_yogas':
          'Malefics (Saturn, Mars, Rahu) in Lagna without cancellation cause health challenges, accidents, or identity struggles',
      'arishta_bhanga':
          'Cancellation of afflictions when strong benefics aspect the afflicted Lagna or its lord',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of Lagna lord or planets in Lagna bring focus on health, status rise/fall, physical changes, and identity transformations',
      'special_note':
          'Lagna-activated periods often mark major life transitions, rebirths of identity, or health crises/recoveries',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Ganesha (Remover of Obstacles to Self-Realization)',
        'secondary': 'Surya (for Vitality, Health, and Radiance)',
      },
      'gemstone':
          'Lagna Lord\'s gemstone (Lifestone) worn after proper astrological consultation',
      'mantra': 'Lagna Lord\'s bija mantra; Surya mantras for general vitality',
      'activities': <String>[
        'Daily Surya Namaskar (Sun Salutations)',
        'Maintaining physical fitness and hygiene',
        'Developing self-awareness through meditation/journaling',
        'Wearing red/copper colors to strengthen vitality',
      ],
      'donations':
          'Copper items, wheat, jaggery on Sundays for Sun-related Lagna issues',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The point of incarnation where soul enters matter; represents the \'cosmic egg\' (Brahmanda) manifesting as individual form',
      'kalapurusha':
          'The Head of the Cosmic Man—seat of consciousness directing the entire body of existence',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'The Ascendant embodies the specific karmic blueprint chosen for this lifetime\'s evolution',
      'sanchita_link':
          'Strength reflects accumulated merit from past lives available for current expression',
      'agami_potential':
          'How one handles Lagna challenges creates new karma for future births',
    },
  },
  2: <String, Object>{
    'name': 'Wealth / Family',
    'sanskrit_name': 'Dhana Bhava',
    'aliases': <String>[
      'Artha',
      'Vak',
      'Kutumba',
      'Bhukthi',
      'Nayana',
      'Swa',
      'Vitta',
      'Dravya',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Maraka Sthana (Death-Inflicting)',
        'Panapara (Succedent House)',
      ],
      'secondary': <String>[
        'Artha Bhava (Wealth House)',
        'Artha Trikona (member of 2-6-10 Wealth Trine)',
        'Dhana Bhava (House of Accumulation)',
      ],
      'purushartha': 'Artha',
      'quality': 'Maraka (Death Inflicting—12th from 3rd house of longevity)',
      'cosmic_role':
          'The storehouse of resources; interface between self and sustenance',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Moon',
        'Mercury',
        'Jupiter',
        'Venus',
      ],
      'neutral_planets': <String>[
        'Sun',
        'Saturn',
      ],
      'unfavorable_planets': <String>[
        'Mars',
        'Rahu',
        'Ketu',
      ],
      'note':
          'Benefics strengthen wealth and speech; malefics cause financial loss, family discord, or speech defects',
    },
    'karaka': <String, String>{
      'Jupiter': 'Wealth (Dhana), accumulated resources, family expansion',
      'Mercury': 'Speech (Vak), communication, early education, memory',
      'Venus': 'Family harmony, facial beauty, food enjoyment, valuables',
      'Moon': 'Nourishment, food habits, emotional connection to family',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Face (Mukha)',
        'Right Eye (Dakshina Netra)',
        'Mouth (Vadana)',
        'Teeth (Danta)',
        'Tongue (Jihva)',
        'Throat (Kantha)',
        'Neck (Griva)',
        'Nose (Nasika)',
        'Cheeks',
        'Chin',
        'Vocal Cords',
        'Speech Organs',
        'Upper Palate',
      ],
      'psychological': <String>[
        'Speech Habits & Voice Quality',
        'Truthfulness (Satya)',
        'Self-Worth & Values',
        'Acquisitiveness',
        'Memory & Retention',
        'Communication Style',
        'Verbal Expression',
        'Taste & Preferences',
        'Material Attachment',
        'Financial Mindset',
      ],
      'material': <String>[
        'Accumulated Wealth (Dhana)',
        'Liquid Assets & Cash',
        'Bank Balance & Savings',
        'Family Lineage (Kutumba)',
        'Food & Eating Habits',
        'Jewelry & Precious Metals',
        'Gems & Valuables',
        'Grains & Food Storage',
        'Primary Education (Early schooling)',
        'Movable Property',
        'Financial Stability',
        'Inheritance from Family',
      ],
      'spiritual': <String>[
        'Purity of Speech (Vak Shuddhi)',
        'Vak Siddhi (Power of Speech)',
        'Truthful Living',
        'Resources for Spiritual Practice',
        'Maintenance of Dharma through Wealth',
        'Family as Spiritual Unit',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'The 2nd House governs wealth, grains, family, death, enemies, metals, minerals, and gems. It is the house of speech and learning. If the 2nd Lord is strong in Kendra or Trikona, the native becomes wealthy. If the 2nd Lord is in 6th, 8th, or 12th, or conjunct malefics, the native suffers poverty and family troubles. Benefics here give sweet speech; malefics cause harsh or lying speech.',
      },
      'jaimini': <String, String>{
        'description':
            'The 2nd house is a Maraka Sthana (death-inflicting house) being 12th from the 3rd house of longevity. The Dhana Padam (Arudha of 2nd) shows the perception of wealth. Planets here or its lord\'s dasha can bring death-like experiences or actual danger to life. Benefics here give abundant resources and sweet speech.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga states: \'Wealth, grains, family, death, enemies, metals, and gems are to be understood from the Dhana Bhava.\' A strong 2nd house ensures the native never lacks food. Moon in 2nd makes one wealthy through gems and medicine. The house signifies all that sustains the body after birth.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'If the 2nd Lord is in the Ascendant, the native is ruthless and sensual but supports their entire family. Unhappiness from the eldest son may occur if the 2nd house is afflicted by Rahu/Mars.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'The 2nd house governs the \'Vak-Devata\' (Deity of Speech). It represents the \'sustenance energy\' available to the physical body and the accuracy of one\'s memory and vocal vibration.',
      },
      'chyavana_hora': <String, String>{
        'description':
            'Governs \'Vak\' (Speech) and \'Nayana\' (Eyes). A strong 2nd Lord makes one a great orator (Vak-Siddhi) and grants \'Nayaka\' (Leadership) qualities through persuasive communication.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 2nd house is the \'Articulate\' portal. It shows whether one\'s heritage (Kula) supports or hinders their path. If afflicted, the native may be a \'Vak-Chapala\' (Fickle speaker).',
      },
      'atri_hora': <String, String>{
        'description':
            'Represents the \'Sthiti\' (Sustainability). It is the house that maintains the life force (Prana) through the intake of food (Anna).',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'The \'Face\' of the Kalapurusha. Afflictions here directly impact speech organs, right eye, and facial features. Saturn in 2nd indicates karmic debts related to family neglect.',
        'agastya':
            'Family connections are karmic bonds—debts or credits from previous incarnations. The 2-12 relationship reveals past-life wealth karma.',
        'suka_nadi':
            'Jupiter in the 2nd creates \'Adi-Yoga\', leading to cumulative wealth. Venus here signifies birth with a \'Silver Spoon\'; Moon represents wealth through maritime trade or liquids.',
        'saptarshi_nadi':
            'Sun in 2nd indicates the father may have had two marriages. The 2nd house strength determines the \'food quality\' and ancestral heritage available to the Jeeva.',
        'kasyapa_hora':
            'The value of oral tradition and family legacy is judged here. Strength of 2nd Lord determines the ability to retain and pass on sacred knowledge.',
        'karmic_insight':
            'Shows resources earned in past lives now available for use. Wealth accumulation is seen as a continuation of previous life\'s merit (Punya).',
        'past_life_link':
            'Family members are souls with unfinished karmic business. Patterns of speech may indicate past-life vows (Mouna) or curses (Shapa).',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation': 'Resource-focused, value-driven, security-seeking',
      'strengths': <String>[
        'Eloquent Communication',
        'Financial Wisdom',
        'Strong Family Values',
        'Good Memory',
        'Truthfulness',
        'Material Security',
        'Appreciation for Beauty',
      ],
      'weaknesses': <String>[
        'Excessive Materialism',
        'Hoarding Tendency',
        'Harsh or Deceptive Speech',
        'Greed & Acquisitiveness',
        'Family Dependency',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Face',
        'Right Eye',
        'Mouth',
        'Teeth',
        'Tongue',
        'Throat',
        'Neck',
        'Nose',
        'Cheeks',
        'Chin',
      ],
      'systems': <String>[
        'Digestive System (Ingestion/Oral Phase)',
        'Vocal System',
        'Taste/Gustatory System',
      ],
      'potential_diseases': <String>[
        'Eye Infections/Vision Problems',
        'Throat Infections/Tonsillitis',
        'Dental Problems/Cavities',
        'Speech Defects/Stammering',
        'Eating Disorders',
        'Thyroid Issues',
        'Facial Paralysis',
        'Mouth Ulcers',
        'Gum Disease',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_2nd_lord': <String, Object>{
        'general':
            'Wealth, sweet speech, strong family bonds, abundant resources',
        'detailed': <String>[
          'Accumulation of great wealth and assets',
          'Eloquent, truthful, and persuasive speech',
          'Beautiful and expressive face',
          'Strong family support and lineage',
          'Excellent memory and early education',
          'Enjoyment of good food and fine dining',
          'Financial security throughout life',
          'Power of speech (Vak Siddhi) if very strong',
        ],
      },
      'weak_2nd_lord': <String, Object>{
        'general': 'Poverty, speech defects, family troubles',
        'detailed': <String>[
          'Poverty or chronic inability to save money',
          'Harsh, lying, or abusive speech',
          'Family disputes, estrangement, or broken lineage',
          'Poor eating habits, addictions, or eating disorders',
          'Eye trouble, poor vision, or right eye defects',
          'Dental decay or loss of teeth',
          'Difficulty in early education',
          'Speech impediments like stammering',
        ],
      },
      'neutral_expression':
          'Moderate wealth with average family relations; speech neither remarkable nor defective',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Great wealth, eloquent speech, family happiness',
        'detailed':
            'Benefics in 2nd or strong 2nd Lord: accumulation of wealth, beautiful voice, family prosperity, early educational success',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Financial struggle, harsh speech, family discord',
        'detailed':
            'Malefics in 2nd or weak 2nd Lord: poverty, lying or abusive speech, family separation, dental/eye problems',
      },
      'neutral_placement': <String, String>{
        'general': 'Balanced resources and communication',
        'detailed':
            'Mixed influences creating moderate wealth with periodic family tensions',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Internalized values; accumulates wealth slowly but surely; speech may be hesitant or carefully chosen; reconsiders family traditions',
      'combust_effects':
          'Hidden wealth or resources controlled by authority figures; suppressed voice or opinions dominated by others',
    },
    'avasthas': <String, String>{
      'deepta': 'Immense wealth, famous for eloquence, radiant face',
      'swastha': 'Stable finances, healthy speech organs, contented family',
      'mudita': 'Joy from wealth and family, pleasant voice',
      'shanta': 'Peaceful family life, measured speech, financial stability',
      'deena': 'Poverty, loss of family support, weak voice',
      'dukhi': 'Financial suffering, dental/eye problems, family grief',
      'vikala': 'Confusion about values, irregular eating, unclear speech',
      'khala': 'Cruel speech, deceitful with money, family betrayal',
      'kopi': 'Angry outbursts, impulsive spending, family quarrels',
    },
    'yogas': <String, String>{
      'dhana_yogas':
          'Strong 2nd lord with benefics, or 2nd lord in own/exaltation creating Dhana Yoga for wealth',
      'daridra_yogas':
          '2nd lord in 6th/8th/12th or with malefics creates Daridra Yoga for poverty',
      'maraka_effects':
          'As Maraka Sthana, planets here can inflict death or death-like experiences in their dashas, especially if 2nd lord is weak',
      'vak_siddhi':
          'Mercury or Jupiter strong in 2nd with benefic aspects grants Vak Siddhi (power of speech becoming truth)',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 2nd lord or planets in 2nd bring focus on finances, family matters, speech-related developments, and dietary changes',
      'special_note':
          '2nd house periods can be Maraka (death-inflicting) for self or family if lord is weak or afflicted; strong lords bring wealth accumulation',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Lakshmi (Goddess of Wealth)',
        'secondary': 'Saraswati (Goddess of Speech and Learning)',
      },
      'gemstone':
          'Yellow Sapphire (for Jupiter), Pearl (for Moon), or 2nd Lord\'s gemstone',
      'mantra':
          'Lakshmi mantras for wealth; Saraswati mantras for speech; 2nd Lord\'s bija mantra',
      'activities': <String>[
        'Speaking truth (Satya Vrata)',
        'Annadana (donating food)',
        'Maintaining oral hygiene',
        'Regular family gatherings',
        'Saving and investing wisely',
      ],
      'donations':
          'Food grains, yellow items on Thursday; silver items on Monday for Moon-related issues',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The storehouse that sustains life after birth; represents Annapurna\'s grace in providing sustenance',
      'kalapurusha':
          'The Face of the Cosmic Man—the expression of the self to the world through speech and appearance',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'Family born into and initial resources are karmic allocations for this lifetime',
      'sanchita_link':
          'Accumulated wealth reflects merit or demerit from past lives\' charitable/selfish acts',
      'agami_potential':
          'How one uses speech and wealth creates new karma—truthful speech and charitable giving create positive future karma',
    },
  },
  3: <String, Object>{
    'name': 'Siblings / Courage',
    'sanskrit_name': 'Sahaja Bhava',
    'aliases': <String>[
      'Vikrama',
      'Parakrama',
      'Dairya',
      'Bratru',
      'Uras',
      'Karna',
      'Dushchikya',
      'Bhratri',
      'Shaurya',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Upachaya (Improvement House)',
        'Apoklima (Cadent House)',
      ],
      'secondary': <String>[
        'Kama Bhava (Desire House)',
        'Kama Trikona (member of 3-7-11 Desire Trine)',
        'Sahaja Bhava (House of Siblings)',
      ],
      'purushartha': 'Kama',
      'quality':
          'Growth/Upachaya (improves with malefics; malefics strengthen courage)',
      'cosmic_role':
          'The battlefield of self-effort; the execution arm of desires',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Sun',
        'Moon',
        'Mars',
        'Venus',
        'Saturn',
        'Rahu',
        'Ketu',
      ],
      'neutral_planets': <String>[
        'Mercury',
        'Jupiter',
      ],
      'unfavorable_planets': <Object?>[],
      'note':
          'Malefics here strengthen courage (Upachaya principle) but may harm siblings; benefics give timidity but support siblings',
    },
    'karaka': <String, String>{
      'Mars':
          'Courage (Shaurya), valor, younger siblings, physical strength, action',
      'Mercury':
          'Communication, writing, hand skills, short journeys, intellectual hobbies',
      'Saturn': 'Longevity aspects (8th from 8th), perseverance, steady effort',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Shoulders (Skandha)',
        'Arms (Bahu)',
        'Hands (Hasta)',
        'Upper Chest (Vaksha)',
        'Right Ear (Dakshina Karna)',
        'Throat (Lower—Kantha)',
        'Lungs (Phupphusa)',
        'Collarbones',
        'Elbows',
        'Respiratory Passages',
        'Nerves of Upper Limbs',
      ],
      'psychological': <String>[
        'Courage (Shaurya)',
        'Valor (Vikrama)',
        'Initiative & Willpower',
        'Parakrama (Self-Effort)',
        'Mental Firmness',
        'Adventurousness',
        'Risk-Taking Ability',
        'Communication Style',
        'Hobbies & Interests',
        'Intellectual Curiosity',
      ],
      'material': <String>[
        'Younger Siblings (Anuja)',
        'Short Journeys (Alpayatra)',
        'Communication & Correspondence',
        'Writing & Publishing',
        'Media & Social Networks',
        'Neighbors (Padosi)',
        'Skills & Crafts (Shilpa)',
        'Documentation & Contracts',
        'Local Travel',
        'Servants & Assistants',
      ],
      'spiritual': <String>[
        'Shravana (Hearing Truth/Scriptures)',
        'Spiritual Initiation (Upadesha)',
        'Pilgrimages (Tirthayatra)',
        'Mantras (when related to Ketu)',
        'Right Use of Speech',
        'Tapas through Effort',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'From the 3rd house, understand valor, servants, brothers, sisters, initiatory instructions (Upadesha), journeys, and death of parents. Malefics here are generally good for valor (Upachaya principle) but bad for younger siblings. Benefics make one timid but are good for siblings. The 3rd house also governs ears, throat, and the power to act.',
      },
      'jaimini': <String, String>{
        'description':
            'The 3rd house is the 8th from the 8th, making it crucial for determining the mode of death and longevity. In Jaimini, Bhatru Karaka (planet with 3rd highest degree) specifically relates to 3rd house matters. The Vikramaarudha (Arudha of 3rd) shows the perception of one\'s courage and effort. Malefics here give courage and power.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga emphasizes that the 3rd house is the house of \'Self-Effort\' (Purushartha). It governs manual skills, writing ability, and the capacity to work hard. If the Sun aspects the 3rd house for Dhanu Lagna, it may affect surviving co-borns. The house of all practical abilities and worldly action.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'Represents the \'Kriya-Shakti\' (Power of Action). The 3rd house indicates the vibration of one\'s communication and the dexterity of hands in performing sacred or worldly tasks.',
      },
      'atri_hora': <String, String>{
        'description':
            'Governs the \'Pratibha\' (Intellectual Spark) and short journeys. The quality of effort (Purushartha) is determined by the relationship between the 1st and 3rd lords.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 3rd house is the \'Vikrama-Sthana\' (House of Valor). It indicates the strength of the arms and the ability to protect others. A strong Mars here makes one a \'Senani\' (Commander).',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'Sibling relationships are deeply karmic—souls with unfinished business appearing as brothers/sisters. Ketu in 3rd indicates past-life spiritual blockage from mantra misuse.',
        'agastya':
            'The effort required in this life reflects unpaid karmic debts. Courage or cowardice stems from warrior karma of past incarnations.',
        'suka_nadi':
            'Jupiter conjunct Mandi in the 3rd, especially if aspected by an afflicted Venus, indicates complicated or illicit relationships among siblings or domestic associates.',
        'bharadvaja_nadi':
            'Rules engineering, mechanics, and \'Yantra Vidya\' (Technical sciences). The 3rd house strength determines one\'s mastery over tools and technical documentation.',
        'kasyapa_hora':
            'The house of \'Upadesha\' (Instructions). The preceptor\'s early influence on the child\'s mind is judged here.',
        'karmic_insight':
            'Shows the level of effort required to overcome destiny. Strong 3rd signifies the capacity to change one\'s fate; weak 3rd means predetermined outcomes.',
        'past_life_link':
            'Siblings are often rivals or helpers from previous lives, continuing unfinished karmic cycles through communication and shared early environments.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation':
          'Action-oriented, initiative-driven, communication-focused',
      'strengths': <String>[
        'Courageous & Fearless',
        'Self-Motivated',
        'Excellent Communicator',
        'Skilled Writer',
        'Manual Dexterity',
        'Adventurous Spirit',
        'Initiative & Leadership',
      ],
      'weaknesses': <String>[
        'Reckless Risk-Taking',
        'Sibling Rivalry',
        'Nervousness or Anxiety',
        'Hearing Issues from Stubbornness',
        'Scattered Interests',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Shoulders',
        'Arms',
        'Hands',
        'Upper Chest',
        'Right Ear',
        'Lungs',
        'Throat (Lower)',
        'Collarbones',
      ],
      'systems': <String>[
        'Respiratory System',
        'Nervous System (Motor Skills)',
        'Auditory System (Right Ear)',
      ],
      'potential_diseases': <String>[
        'Hearing Loss/Ear Infections',
        'Asthma/Bronchitis',
        'Shoulder/Arm Injuries',
        'Carpal Tunnel Syndrome',
        'Thyroid Issues',
        'Nervous Disorders',
        'Respiratory Ailments',
        'Joint Stiffness',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_3rd_lord': <String, Object>{
        'general':
            'Great courage, successful efforts, harmonious siblings, excellent communication',
        'detailed': <String>[
          'Indomitable courage and adventurous spirit',
          'Success through self-effort and initiative',
          'Talent in writing, communication, or arts',
          'Harmonious relationship with younger siblings',
          'Manual dexterity and technical skills',
          'Frequent beneficial short travels',
          'Powerful voice and persuasive speech',
          'Athletic ability and physical strength',
        ],
      },
      'weak_3rd_lord': <String, Object>{
        'general':
            'Cowardice, sibling troubles, communication failures, health issues',
        'detailed': <String>[
          'Cowardice or lack of motivation',
          'Conflict with siblings or neighbors',
          'Ear infections or hearing impairment',
          'Respiratory problems and lung weakness',
          'Trouble with documentation or contracts',
          'Unnecessary wandering without purpose',
          'Weak arms or shoulder problems',
          'Failure of efforts and initiatives',
        ],
      },
      'neutral_expression':
          'Moderate courage with average sibling relations; efforts yield proportional results',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Valor, successful communication, sibling support',
        'detailed':
            'Malefics in 3rd provide courage and success through effort; strong 3rd Lord brings sibling harmony and skill mastery',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Timidity, sibling discord, respiratory issues',
        'detailed':
            'Benefics in 3rd may reduce courage (making one timid); afflicted 3rd Lord causes sibling problems and ear/lung diseases',
      },
      'neutral_placement': <String, String>{
        'general': 'Balanced effort and moderate courage',
        'detailed':
            'Mixed influences creating average initiative with periodic sibling misunderstandings',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Internalized courage; thinks before acting; delayed but well-planned initiatives; reviews past writings or communications',
      'combust_effects':
          'Courage overshadowed by authority figures; suppressed voice; siblings may be dominated by father/elders',
    },
    'avasthas': <String, String>{
      'deepta': 'Fearless warrior, famous for courage, celebrated writer',
      'swastha': 'Stable courage, healthy lungs, supportive siblings',
      'mudita':
          'Joy from hobbies, pleasant short trips, happy relationships with siblings',
      'shanta': 'Calm determination, peaceful communication, measured risks',
      'deena': 'Lack of initiative, weak lungs, strained sibling relations',
      'dukhi': 'Failed efforts, loss of siblings, ear/arm problems',
      'vikala': 'Confused communication, scattered interests, nervous energy',
      'khala': 'Cruel speech, betrayal of siblings, violent tendencies',
      'kopi': 'Rash actions, explosive anger, reckless risks',
    },
    'yogas': <String, String>{
      'vikrama_yoga':
          'Strong Mars in 3rd or 3rd lord well-placed creates Vikrama Yoga for exceptional courage',
      'sahaja_bhratri_yoga':
          'Benefics influencing 3rd with strong 3rd lord gives many helpful siblings',
      'death_indicators':
          'As 8th from 8th, 3rd house lord\'s dasha can indicate mode/circumstances of death',
      'communication_yogas':
          'Mercury strong in 3rd gives writing/media success; Venus adds artistic talent',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 3rd lord or planets in 3rd bring focus on courage, sibling matters, short travels, and communication projects',
      'special_note':
          'As Upachaya, malefic planet periods here grow in strength; 3rd lord dasha can indicate mode of death if 8th is afflicted',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Kartikeya/Skanda (Commander of Divine Army)',
        'secondary': 'Hanuman (Strength & Courage)',
      },
      'gemstone': 'Red Coral (for Mars), Emerald (for Mercury—communication)',
      'mantra':
          'Kartikeya mantras for courage; Hanuman Chalisa for strength; 3rd Lord\'s bija mantra',
      'activities': <String>[
        'Physical exercise and martial arts',
        'Writing and journaling',
        'Helping younger siblings',
        'Listening to scriptures (Shravana)',
        'Short pilgrimages',
      ],
      'donations':
          'Red items on Tuesday for Mars; green items on Wednesday for Mercury-related communication issues',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'Kartikeya\'s battlefield—the domain of courage, action, and victory through effort',
      'kalapurusha':
          'The Arms and Shoulders of the Cosmic Man—the instruments of action and execution of will',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'Siblings and the effort required in life are karmic allocations reflecting past actions',
      'sanchita_link':
          'Courage or cowardice reflects warrior karma; communication skills from past-life speech karma',
      'agami_potential':
          'Right use of courage and truthful communication creates positive future karma; helping siblings creates merit',
    },
  },
  4: <String, Object>{
    'name': 'Mother / Happiness',
    'sanskrit_name': 'Matru Bhava',
    'aliases': <String>[
      'Sukha',
      'Hibuka',
      'Ambu',
      'Vahana',
      'Griha',
      'Bandhu',
      'Vesma',
      'Patala',
      'Jalarashi',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Kendra (Angular House)',
      ],
      'secondary': <String>[
        'Moksha Bhava (House of Liberation)',
        'Bandhu Bhava (House of Relatives)',
        'Sukha Sthana (Abode of Happiness)',
      ],
      'purushartha': 'Moksha',
      'quality': 'Emotional Foundation; stability and contentment',
      'cosmic_role':
          'The heart-center; foundation of emotional security and domestic fulfillment',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Moon',
        'Mercury',
        'Jupiter',
        'Venus',
      ],
      'neutral_planets': <Object?>[],
      'unfavorable_planets': <String>[
        'Sun',
        'Mars',
        'Saturn',
        'Rahu',
        'Ketu',
      ],
      'note':
          'Benefics here give comfort, happiness, and good relations with mother; malefics cause mental anguish and domestic disturbance',
    },
    'karaka': <String, String>{
      'Moon':
          'Mother (Matru), mind, emotional peace, nourishment, maternal figures',
      'Mercury':
          'Education (Vidya), relatives, learning, memory, academic degrees',
      'Venus':
          'Vehicles (Vahana), comforts, luxury, domestic happiness, art at home',
      'Mars':
          'Land (Bhumi), property, real estate, agriculture, immovable assets',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Chest (Vaksha)',
        'Heart (Hridaya)',
        'Lungs (Phupphusa)',
        'Breasts (Stana)',
        'Diaphragm',
        'Upper Stomach',
        'Ribs',
        'Thoracic Region',
      ],
      'psychological': <String>[
        'Emotional Stability',
        'Inner Peace (Shanti)',
        'Happiness (Sukha)',
        'Comfort & Contentment',
        'Private Life',
        'Sense of Belonging',
        'Nurturing Capacity',
        'Mental Peace',
      ],
      'material': <String>[
        'Mother (Matru)',
        'Home/House (Griha)',
        'Land/Real Estate (Bhumi)',
        'Vehicles/Conveyances (Vahana)',
        'Domestic Environment',
        'Basic Education (Vidya)',
        'Agriculture (Krishi)',
        'Ancestral Property',
        'Cattle & Livestock',
        'Treasure (Nidhana)',
        'Wells & Tanks',
        'Masses/Public',
      ],
      'spiritual': <String>[
        'Devotion (Bhakti)',
        'Heart Chakra (Anahata)',
        'Spiritual Lineage',
        'End of Life Environment',
        'Moksha Path through Devotion',
        'Temple at Home',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'Conveyances, relatives, mother, happiness, treasure, lands and buildings are to be consulted through the 4th House. It is the \'Sukha Sthana\' (Abode of Happiness). Benefics here grant a large house, good vehicles, and happiness from mother. Malefics cause distress to mother and mental anguish. A strong 4th lord gives comfort; weak lord brings homelessness.',
      },
      'jaimini': <String, String>{
        'description':
            'As a Kendra (Angular) house, planets here are strong. Represents formal education (Vidya) and is crucial for academic degrees. The Matri Karaka (planet with 4th highest degree) specifically governs mother-related matters. Matri/Sukha Arudha (A4) shows how others perceive one\'s happiness and home.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga states: \'One should seek knowledge of vehicles, relatives, mother, and happiness from the Bandhu Bhava.\' It governs the native\'s capacity to feel content. It signifies homeland, ancestral property, wells, tanks, and cattle. Rahu in 4th can destroy relatives.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'Ascendant Lord in the 4th or 10th ensures parental happiness and a sensual, handsome nature. It is the seat of \'Hridaya\' (Heart) and \'Sthira Dhana\' (Fixed Assets).',
      },
      'vyasa_hora': <String, String>{
        'description':
            'The 4th house is the \'Nidhana-Sthana\' (Abode of Hidden Treasure). It represents the \'Bhakti\' (Devotion) and the internal peace of the Jiva.',
      },
      'atri_hora': <String, String>{
        'description':
            'Governs the \'Sukha\' (Happiness) and the \'Matru-Punya\' (Merit from mother). It is the house of primary education and domestic stability.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 4th house is the \'Bandhu-Sthana\' (House of Relatives). It shows the support system of the native and the capacity to possess land and vehicles.',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'The 4th house reflects karma with the mother—emotional foundation laid in childhood. Challenging placements indicate past-life karmic entanglements with maternal figures.',
        'agastya':
            'Properties and comforts are earned karma from past lives. Sun/Mars/Saturn in 4th indicates neglect of home/family in previous incarnation leading to heart issues.',
        'suka_nadi':
            'Venus in 4th bestows high status like a \'Commander-in-Chief\'. If aspected by Jupiter, the native is deeply attached to the mother, achieving immense fame and accumulating wealth.',
        'visvamitra_nadi':
            'Link between the 4th house and physical \'Vastu\'. The main entrance of the home should be aligned with the 4th Lord\'s direction for sustained prosperity.',
        'karmic_insight':
            'Strong Moon in own sign (Cancer) in 4th creates nurturing mother karma; afflicted Moon brings emotional challenges from childhood.',
        'past_life_link':
            'Mother-child bond is deeply karmic. Home and property manifest as fruits of past-life charitable acts (Dharma-Daya).',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation': 'Emotionally-centered, security-seeking, nurturing',
      'strengths': <String>[
        'Emotional Intelligence',
        'Nurturing Nature',
        'Strong Family Bonds',
        'Contentment',
        'Academic Success',
        'Property Accumulation',
        'Inner Peace',
      ],
      'weaknesses': <String>[
        'Emotional Dependency',
        'Attachment to Home',
        'Fear of Displacement',
        'Mother-Complex Issues',
        'Inability to Let Go',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Chest',
        'Heart',
        'Lungs',
        'Breasts',
        'Diaphragm',
        'Ribs',
        'Upper Stomach',
      ],
      'systems': <String>[
        'Cardiovascular System',
        'Respiratory System',
        'Lymphatic System (Chest Region)',
      ],
      'potential_diseases': <String>[
        'Heart Disease/Cardiac Issues',
        'Lung Infections/Pneumonia',
        'Breast Cancer/Tumors',
        'Emotional/Depressive Disorders',
        'Chest Pain/Angina',
        'Asthma (Chronic)',
        'Tuberculosis',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_4th_lord': <String, Object>{
        'general':
            'Great happiness, loving mother, property ownership, academic success',
        'detailed': <String>[
          'Emotional contentment and inner peace',
          'Loving and supportive relationship with mother',
          'Ownership of luxurious homes and vehicles',
          'High academic education and degrees',
          'Popularity with the masses',
          'Comfortable and peaceful old age',
          'Ancestral property inheritance',
          'Strong heart and healthy lungs',
        ],
      },
      'weak_4th_lord': <String, Object>{
        'general':
            'Mental anguish, mother troubles, property losses, educational obstacles',
        'detailed': <String>[
          'Mental anguish, depression, and restlessness',
          'Early separation from mother or mother\'s illness/death',
          'Homelessness or chronic housing problems',
          'Vehicle accidents or lack of conveyances',
          'Heart or lung diseases',
          'Interrupted education or lack of degrees',
          'Loss of ancestral property',
          'Inability to feel settled or rooted',
        ],
      },
      'neutral_expression':
          'Moderate happiness with average home life; some property but periodic domestic tensions',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Peace, comfort, maternal love, property accumulation',
        'detailed':
            'Benefics in 4th or strong 4th Lord: emotional stability, happy home, loving mother, academic success, luxury vehicles',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Unhappiness, mother issues, property disputes',
        'detailed':
            'Malefics in 4th or weak 4th Lord: mental distress, mother\'s suffering, homelessness, heart disease, education interruption',
      },
      'neutral_placement': <String, String>{
        'general': 'Balanced home life with moderate comforts',
        'detailed':
            'Mixed influences creating average domestic happiness with periodic disruptions',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Internalized emotional processing; unresolved maternal issues resurface; delays in property acquisition but eventual gains',
      'combust_effects':
          'Mother dominated by father; happiness overshadowed by authority figures; property issues due to government',
    },
    'avasthas': <String, String>{
      'deepta':
          'Immense happiness, famous mother, palatial home, excellent education',
      'swastha': 'Stable home, healthy heart, contented family life',
      'mudita': 'Joy from mother and home, pleasant domestic environment',
      'shanta':
          'Deep inner peace, spiritual home atmosphere, meditation practice',
      'deena': 'Unhappiness, weak heart, mother\'s ill health',
      'dukhi': 'Mental anguish, property losses, domestic discord',
      'vikala': 'Emotional instability, housing confusion, educational gaps',
      'khala': 'Cruel to mother, property disputes, heart of stone',
      'kopi': 'Angry home environment, domestic violence, heart inflammation',
    },
    'yogas': <String, String>{
      'sukha_yoga':
          'Strong 4th lord with benefics creates Sukha Yoga for happiness and comfort',
      'vahana_yoga':
          'Venus or 4th lord strong gives Vahana Yoga for vehicles and luxury',
      'matru_dosha':
          'Malefics afflicting 4th and Moon indicate Matru Dosha (mother troubles)',
      'griha_yoga':
          '4th lord in Kendra with benefics gives multiple properties and homes',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 4th lord or planets in 4th bring focus on mother, home, property acquisition, education, and emotional matters',
      'special_note':
          '4th house periods can bring property gains or losses; significant events involving mother; educational milestones',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Parvati/Divine Mother (Matru Shakti)',
        'secondary': 'Chandra (Moon God)',
      },
      'gemstone': 'Pearl (for Moon), Diamond (for Venus—vehicles/comfort)',
      'mantra':
          'Moon mantras (Chandra Gayatri); Durga mantras for mother protection; 4th Lord\'s bija mantra',
      'activities': <String>[
        'Respecting and serving mother',
        'Donating to educational institutions',
        'Maintaining a peaceful home environment',
        'Performing Matru Puja',
        'Planting trees (environmental connection)',
      ],
      'donations':
          'White items on Monday for Moon; rice, milk, silver to mothers or women',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The lap of the Divine Mother—representing nurturance, protection, and unconditional love',
      'kalapurusha':
          'The Chest and Heart of the Cosmic Man—the seat of emotions, love, and the center of being',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'The mother, home, and initial emotional environment are karmic allocations for this lifetime',
      'sanchita_link':
          'Property and comfort levels reflect past-life acts of charity or selfishness; heart karma from emotional actions',
      'agami_potential':
          'Nurturing others, serving mother, and creating peaceful environments creates positive future karma',
    },
  },
  5: <String, Object>{
    'name': 'Children / Intelligence',
    'sanskrit_name': 'Putra Bhava',
    'aliases': <String>[
      'Suta',
      'Buddhi',
      'Vidya',
      'Atma',
      'Pitra',
      'Mantra',
      'Poorva Punya',
      'Smriti',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Trikona (Trine House)',
        'Panapara (Succedent)',
      ],
      'secondary': <String>[
        'Dharma Bhava (House of Righteousness)',
        'Dharma Trikona (member of 1-5-9 Trine)',
        'Mantra Bhava (House of Mantras)',
        'Poorva Punya Sthana (House of Past Life Merit)',
      ],
      'purushartha': 'Dharma',
      'quality': 'Creative/Generative; auspicious Trikona',
      'cosmic_role':
          'The storehouse of accumulated merit; the creative expression of the soul',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Sun',
        'Moon',
        'Mercury',
        'Jupiter',
        'Venus',
      ],
      'neutral_planets': <String>[
        'Mars',
      ],
      'unfavorable_planets': <String>[
        'Saturn',
        'Rahu',
        'Ketu',
      ],
      'note':
          'Benefics here give intelligence and good progeny; malefics cause loss of children, mental aberration, or karmic debt',
    },
    'karaka': <String, String>{
      'Jupiter':
          'Children (Putra), wisdom (Prajna), past merit, teachers, divine grace',
      'Sun': 'Authority, fame, royalty, creative power, Atma (soul)',
      'Mercury':
          'Intelligence (Buddhi), logic, quick wit, memory, analytical ability',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Stomach (Udara)',
        'Upper Abdomen',
        'Pancreas',
        'Liver (Yakrit)',
        'Gallbladder',
        'Spleen',
        'Upper Back (Leo correspondence)',
        'Digestive Fire (Jatharagni)',
      ],
      'psychological': <String>[
        'Intelligence (Buddhi)',
        'Creativity & Artistic Talent',
        'Romance & Love Affairs',
        'Logic & Discrimination',
        'Judgment & Discernment',
        'Speculative Ability',
        'Memory (Smriti)',
        'Joy & Entertainment',
      ],
      'material': <String>[
        'Children (Progeny/Santana)',
        'Speculation (Stocks/Gambling)',
        'Royalty & Authority',
        'Ministers & Advisors',
        'Higher Learning (Creative)',
        'Entertainment & Sports',
        'Love Affairs (before marriage)',
        'Awards & Honors',
      ],
      'spiritual': <String>[
        'Mantra Siddhi (Power of Mantras)',
        'Past Life Merit (Purva Punya)',
        'Ishta Devata (Preferred Deity)',
        'Spiritual Practices (Sadhana)',
        'Devotional Worship',
        'Intuitive Wisdom',
        'Divine Grace (Anugraha)',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'From the 5th House, ascertain children, intelligence, fame, and future. It is the house of Purva Punya (past life credit). Benefics here give intelligence and good progeny. Malefics cause loss of children or mental aberration. The 5th is the Mantra Bhava—house of sacred recitations. It governs rational intelligence, creativity, and the ability to discern.',
      },
      'jaimini': <String, String>{
        'description':
            'Primary indicator of intelligence and capability to advise others (Mantri). The Putra Karaka (planet with 5th highest degree) specifically governs children and creative intelligence. The Mantresha (5th lord) in Moksha Trikonas indicates spiritual discipline. Putra Karaka placement is significant for lineage and love affairs.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga calls it the \'House of Kingship\' (Rajya)—indicating proximity to power and ability to rule. It governs digestion (Jataragni)—both food and ideas. A strong 5th house creates advisors to kings and those who guide nations.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'Dialogue with Sujanma: Ascendant Lord in the 5th house indicates respect from society and an angry temperament. May cause the loss of the first-born child but grants access to royal power and ministers.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'Represents the \'Buddhi-Yoga\'. The 5th house is where the soul\'s previous spiritual discipline (Sadhana) matures into intuitive wisdom and spontaneous creative brilliance.',
      },
      'atri_hora': <String, String>{
        'description':
            'Governs the \'Dhi\' (Intellectual faculty) and \'Santana-Punya\' (Merit regarding children). It is the house that reveals the results of one\'s past-life prayers.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 5th house is the \'Mantra-Sthana\' (House of Sacred Sounds). It indicates the capacity for devotion (Bhakti) and the ability to consult or advise others.',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'Children are past-life connections returning. Jupiter in 5th indicates spiritual wisdom from previous births. Saturn in 5th indicates past-life neglect of a child, causing delays or difficulties in childbirth now.',
        'agastya':
            'The 5th reveals karmic rewards and debts. Afflictions here manifest as blocked creativity, denied progeny, or wasted intelligence. Strong benefics indicate blessings from ancestors.',
        'suka_nadi':
            'Venus in 5th implies a love marriage with a school-mate or associate. Mercury in 5th, being a neutral eunuch planet, may limit the number of children or cause early progeny death.',
        'kasyapa_hora':
            'The house of \'Yantra\' and \'Mantra\'. A strong 5th Lord with Mercury grants mastery over complex symbols and mathematical formulas.',
        'karmic_insight':
            'The distinct storehouse of merit valid for this life. Strong 5th means the soul has earned blessings; weak 5th indicates spiritual debts to be paid through child-related service.',
        'past_life_link':
            'Children are souls from past lives with unfinished karma. Ancestral blessings and curses manifest through the health and intelligence of the offspring.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation': 'Creative, intellectual, playful, romantic',
      'strengths': <String>[
        'Brilliant Intellect',
        'Creative Genius',
        'Joy in Life',
        'Good with Children',
        'Spiritual Inclination',
        'Mantra Power',
        'Romantic Success',
      ],
      'weaknesses': <String>[
        'Gambling Tendencies',
        'Romantic Obsession',
        'Overconfidence in Speculation',
        'Pride in Intelligence',
        'Neglect of Practical Matters',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Stomach',
        'Liver',
        'Pancreas',
        'Gallbladder',
        'Spleen',
        'Upper Intestines',
        'Upper Back',
      ],
      'systems': <String>[
        'Digestive System (Jatharagni/Digestive Fire)',
        'Hepatic System',
      ],
      'potential_diseases': <String>[
        'Indigestion/Dyspepsia',
        'Diabetes Mellitus',
        'Liver Disorders/Hepatitis',
        'Stomach Ulcers',
        'Acid Reflux/GERD',
        'Pancreatic Issues',
        'Gallstones',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_5th_lord': <String, Object>{
        'general':
            'Brilliant intellect, good children, success in speculation, mantra siddhi',
        'detailed': <String>[
          'Brilliant intellect and exceptional creativity',
          'Good progeny and lasting happiness from children',
          'Success in speculation, stocks, and investments',
          'Romantic fulfillment and loving relationships',
          'Mantra Siddhi and genuine spiritual insights',
          'Ministerial or advisory positions of power',
          'Recognition and fame for talents',
          'Strong digestive fire and good health',
        ],
      },
      'weak_5th_lord': <String, Object>{
        'general':
            'Fertility issues, poor judgment, digestive problems, creative blocks',
        'detailed': <String>[
          'Loss of children, difficulty conceiving, or fertility issues',
          'Poor judgment leading to gambling losses',
          'Stomach, liver, and digestive diseases',
          'Romantic failures and heartbreak',
          'Mental confusion and lack of clarity',
          'Lack of recognition despite talent',
          'Blocked creativity and self-expression',
          'Karmic debts affecting joy in life',
        ],
      },
      'neutral_expression':
          'Moderate intelligence; some children but with challenges; average creative output',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Wisdom, good progeny, fame, creative success',
        'detailed':
            'Benefics in 5th or strong 5th Lord: brilliant children, mantra power, success in speculation, romantic happiness, ministerial positions',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Denied children, mental confusion, gambling losses',
        'detailed':
            'Malefics in 5th or weak 5th Lord: fertility problems, poor digestion, failed creativity, romantic troubles, karmic debts',
      },
      'neutral_placement': <String, String>{
        'general': 'Average intelligence with periodic creative bursts',
        'detailed':
            'Mixed influences creating moderate success in 5th house matters with some challenges',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Internalized creativity; delayed children but eventually blessed; revisiting past-life spiritual practices; inner wisdom',
      'combust_effects':
          'Creative talents overshadowed by authority; children\'s matters affected by father; ego conflicts around intelligence',
    },
    'avasthas': <String, String>{
      'deepta':
          'Extraordinary intelligence, famous children, great mantra power',
      'swastha': 'Healthy creativity, stable progeny, good digestion',
      'mudita': 'Joy from children and romance, creative fulfillment',
      'shanta': 'Peaceful wisdom, spiritual intelligence, meditative insight',
      'deena': 'Weak intellect, child health problems, digestive weakness',
      'dukhi': 'Loss of children, failed romance, creative blocks',
      'vikala': 'Confused thinking, scattered creativity, fertility anxiety',
      'khala': 'Misuse of intelligence, gambling addiction, children trouble',
      'kopi':
          'Aggressive creativity, conflicts with children, liver inflammation',
    },
    'yogas': <String, String>{
      'poorva_punya_yoga':
          'Strong 5th lord with benefics creates great past-life merit manifesting now',
      'putra_yoga': 'Jupiter and 5th lord strong gives many virtuous children',
      'mantra_siddhi_yoga':
          'Mercury and Jupiter influencing 5th gives power of mantras and speech',
      'vidya_yoga':
          'Strong 5th house gives exceptional learning ability and academic success',
      'santana_dosha':
          'Malefics afflicting 5th, its lord, and Jupiter indicate children difficulties',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 5th lord or planets in 5th bring focus on children, creativity, romance, speculation, and spiritual practices',
      'special_note':
          '5th house periods often bring childbirth, creative achievements, or spiritual initiations; connection to 9th for Dharma results',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Vishnu (Preserver), Ishta Devata (Personal Deity)',
        'secondary': 'Dattatreya (for progeny), Saraswati (for intelligence)',
      },
      'gemstone':
          'Yellow Sapphire (for Jupiter), Emerald (for Mercury—intelligence)',
      'mantra':
          'Santana Gopala mantra for children; Ishta Devata mantras; Jupiter bija mantra',
      'activities': <String>[
        'Chanting mantras (Japa Sadhana)',
        'Supporting students and education',
        'Worshipping family deity (Kula Devata)',
        'Creative pursuits and arts',
        'Caring for children',
      ],
      'donations':
          'Yellow items on Thursday for Jupiter; educational materials to students; food to children',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The throne room of the soul—where past merit is redeemed and creative power manifests',
      'kalapurusha':
          'The Stomach and Upper Abdomen of the Cosmic Man—the digestive center transforming experience into wisdom',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'Children, intelligence level, and creative capacity are karmic allocations based on past-life merit',
      'sanchita_link':
          'Accumulated wisdom and spiritual practices from many lifetimes manifest here; children reflect past-life relationships',
      'agami_potential':
          'Righteous use of intelligence, nurturing children, and spiritual practice creates future merit',
    },
  },
  6: <String, Object>{
    'name': 'Enemies / Health',
    'sanskrit_name': 'Shatru Bhava',
    'aliases': <String>[
      'Ari',
      'Roga',
      'Rina',
      'Kshata',
      'Dwesha',
      'Vighna',
      'Ripu',
      'Pratigha',
      'Vyadhi',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Dusthana (Malefic House)',
        'Upachaya (Improvement House)',
        'Apoklima (Cadent House)',
      ],
      'secondary': <String>[
        'Artha Bhava (Wealth through service/struggle)',
        'Trishadaya (member of 3-6-11 desire houses)',
      ],
      'purushartha': 'Artha',
      'quality': 'Struggle/Service; paradox of challenges leading to growth',
      'cosmic_role':
          'The arena of conflict and transformation; where enemies become teachers',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Sun',
        'Mars',
        'Saturn',
        'Rahu',
        'Ketu',
      ],
      'neutral_planets': <Object?>[],
      'unfavorable_planets': <String>[
        'Moon',
        'Mercury',
        'Jupiter',
        'Venus',
      ],
      'note':
          'Malefics here are strong (Upachaya) and destroy enemies; benefics may give poor health or debts but indicate good nature',
    },
    'karaka': <String, String>{
      'Mars': 'Enemies (Shatru), accidents, injuries, surgery, competition',
      'Saturn':
          'Disease (Roga), chronic illness, service, debts, obstacles, hard work',
      'Mercury': 'Disputes, litigation, nervous disorders',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Small Intestine (Laghu-Antra)',
        'Navel Region (Nabhi)',
        'Lower Abdomen',
        'Kidneys (Upper)',
        'Appendix',
        'Colon',
        'Waist Region',
      ],
      'psychological': <String>[
        'Competitiveness',
        'Anxiety & Worry',
        'Fear of Enemies',
        'Service Mentality',
        'Discipline & Routine',
        'Conflict Resolution',
        'Overcoming Obstacles',
      ],
      'material': <String>[
        'Diseases (Acute/Chronic)',
        'Enemies (Shatru)',
        'Debts (Rina)',
        'Litigation & Legal Issues',
        'Service & Employment',
        'Employees & Servants',
        'Theft & Losses',
        'Maternal Uncle (Matula)',
        'Pets & Small Animals',
        'Daily Routines',
      ],
      'spiritual': <String>[
        'Seva (Selfless Service)',
        'Overcoming Shadripu (Six Vices)',
        'Karma Yoga (Action without attachment)',
        'Transformation through Struggle',
        'Healing Others',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'The 6th House signifies maternal uncle, enemies, wounds, debts, and diseases. Malefics here are strong (Upachaya) and destroy enemies. Benefics may give poor health or debts, but can indicate good nature. It represents the obstacles one must overcome. BPHS describes ulcers and wounds specific to body parts by the Rasi occupying the 6th house.',
      },
      'jaimini': <String, String>{
        'description':
            'The Gnati Karaka (GK) is the planet with 6th highest longitude and represents enemies, disease, and obstacles. It governs the themes of 6th, 8th, and 12th houses. The Ari Arudha (A6) shows how enemies are perceived in the material world. Malefics in 3rd and 6th from Arudha Lagna indicate warrior nature.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga emphasizes that the 6th is the house of \'Service\'. A strong 6th house makes one a victor over all adversaries. A weak 6th house makes one a victim of disease, debt, and enemies. It is the arena where character is tested and forged.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'Represents the \'Rina-Chakra\' (Wheel of Debt). The 6th house is the alchemical laboratory where the soul transmutes suffering into service and ego into discipline.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'Dialogue with Sujanma: The 6th house is the \'Shatru-Bhava\'. If the lord of the 1st is in the 6th, the native will be plagued by enemies and debts unless fortified by benefics.',
      },
      'atri_hora': <String, String>{
        'description':
            'Reveals past-life \'Rina\' (Debts) that manifest as current diseases. Remedial acts like donating 6th-related grain or serving the sick are outlined.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 6th house is the \'Yuddha-Sthana\' (House of Battle). It indicates the strength of the digestive fire (Agni) and the power to overcome the six internal enemies (Shadripu).',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'The 6th represents \'Rinanubandha\'—karmic debts to people and society. Enemies are past-life debtors returning to settle scores. Afflicted 6th is the source of Balarishta (childhood diseases).',
        'agastya':
            'Moon in 6th indicates karma of emotional neglect—feeling what one once ignored in others. Jupiter in 6th can mean past-life disrespect to teachers, leading to liver/stomach issues.',
        'suka_nadi':
            'Mercury in 6th causes persistent \'lower abdomen\' pain and chronic ailments like piles. Jupiter here indicates \'Sastra-Chikitsa\' (Surgery) for childbirth (Cesarean birth).',
        'kasyapa_hora':
            'The timing of victory over adversaries or the worsening of health is judged by the relationship between the 6th and 1st lords.',
        'karmic_insight':
            'The Shad-Ripus (six internal enemies) are linked to this house. Overcoming these is essential for spiritual \'Jaya\' (Victory).',
        'past_life_link':
            'Prarabdha karma from previous lives manifests as current daily struggles. Enemies, diseases, and debts are karmic returns appearing as obstacles.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation':
          'Service-oriented, competitive, analytical, health-conscious',
      'strengths': <String>[
        'Resilience & Perseverance',
        'Strong Work Ethic',
        'Ability to Overcome Enemies',
        'Discipline & Routine',
        'Service to Others',
        'Health Management',
        'Problem Solving',
      ],
      'weaknesses': <String>[
        'Chronic Worry & Anxiety',
        'Victim Mentality',
        'Accumulating Enemies',
        'Health Obsession',
        'Debt Troubles',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Intestines',
        'Navel',
        'Appendix',
        'Kidneys',
        'Colon',
        'Waist',
        'Lower Abdomen',
      ],
      'systems': <String>[
        'Digestive System (Absorption/Elimination)',
        'Immune System',
        'Renal System',
      ],
      'potential_diseases': <String>[
        'Hernia',
        'Appendicitis',
        'Constipation/IBS',
        'Kidney Stones/Infections',
        'Wounds & Injuries',
        'Ulcers',
        'Inflammatory Diseases',
        'Chronic Infections',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_6th_lord': <String, Object>{
        'general':
            'Victory over enemies, freedom from disease and debt, success in service',
        'detailed': <String>[
          'Victory over enemies and competition',
          'Freedom from debt and chronic disease',
          'Success in service professions (medical, legal, military)',
          'Strong digestive fire and immune system',
          'Support from maternal relatives',
          'High discipline and work ethic',
          'Ability to serve without attachment',
          'Triumph in litigation and disputes',
        ],
      },
      'weak_6th_lord': <String, Object>{
        'general': 'Chronic problems with enemies, diseases, and debts',
        'detailed': <String>[
          'Chronic debts and poverty',
          'Incurable or nagging diseases',
          'Harassment by enemies or litigation',
          'Accidents and injuries',
          'Mental anguish from conflicts',
          'Trouble from subordinates and servants',
          'Loss in court cases',
          'Weak immune system',
        ],
      },
      'neutral_expression':
          'Periodic health issues and occasional conflicts; manageable debts with effort',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general':
            'Conquest of enemies, victory in competition, debt-free life',
        'detailed':
            'Malefics in 6th or strong 6th Lord: victory in litigation, immunity from debt, destruction of enemies, success in service professions',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Chronic suffering from enemies, diseases, and debts',
        'detailed':
            'Benefics in 6th or weak 6th Lord: poor health, debt accumulation, inability to defeat enemies, digestive issues',
      },
      'neutral_placement': <String, String>{
        'general': 'Average health with manageable conflicts',
        'detailed':
            'Mixed influences creating periodic struggles balanced with recoveries',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Internalized health awareness; chronic but hidden enemies; past debts resurface for resolution',
      'combust_effects':
          'Enemy issues connected to authority figures; health problems due to overwork; service dominated by ego',
    },
    'avasthas': <String, String>{
      'deepta':
          'Complete victory over enemies, immunity from disease, famous healer or warrior',
      'swastha': 'Good health, manageable debts, balanced competition',
      'mudita': 'Joy from service, supportive work environment, healthy pets',
      'shanta': 'Peaceful resolution of conflicts, karma yoga practice',
      'deena': 'Chronic illness, overwhelming debts, persecution by enemies',
      'dukhi': 'Severe disease, litigation losses, servitude',
      'vikala': 'Confused about enemies, health anxiety, scattered work',
      'khala':
          'Creating enemies, causing disease in others, exploiting servants',
      'kopi': 'Actively fighting enemies, inflammatory diseases, litigation',
    },
    'yogas': <String, String>{
      'viparita_raja_yoga':
          '6th lord in 8th or 12th can create Harsha Yoga—prosperity through overcoming hardship',
      'roga_yoga':
          'Afflicted 6th, its lord, and Moon indicate chronic health issues',
      'rina_yoga':
          'Weak 6th lord with malefic aspects creates persistent debt troubles',
      'shatru_hanta_yoga':
          'Mars strong in 6th gives ability to completely destroy enemies',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 6th lord or planets in 6th bring focus on health, enemies, debts, litigation, and service matters',
      'special_note':
          '6th house periods can bring health challenges, legal battles, or opportunities for service; malefic periods here often overcome problems',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Kartikeya/Skanda (Conqueror of Demons)',
        'secondary': 'Hanuman (Strength to overcome obstacles)',
      },
      'gemstone':
          'Usually avoided unless 6th Lord is benefic for Lagna; Red Coral for victory (if Mars appropriate)',
      'mantra':
          'Kartikeya mantras for enemy removal; Mahamrityunjaya for health; Hanuman Chalisa for strength',
      'activities': <String>[
        'Charity to the sick and hospitals',
        'Paying off debts promptly',
        'Serving animals',
        'Daily exercise routine',
        'Selfless service (Seva)',
      ],
      'donations':
          'Blue/black items on Saturday for Saturn; red items on Tuesday for Mars wounds/enemies',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The battlefield of karma—where Kartikeya defeats the demons of ignorance and disease',
      'kalapurusha':
          'The Intestines and Waist of the Cosmic Man—the processing center for transformation through struggle',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'Enemies, diseases, and debts are karmic allocations from past-life actions returning for resolution',
      'sanchita_link':
          'Accumulated karma of harm to others manifests as enemies; neglect of health becomes chronic disease',
      'agami_potential':
          'Selfless service, healing others, and honest debt repayment create positive future karma',
    },
  },
  7: <String, Object>{
    'name': 'Spouse / Partnership',
    'sanskrit_name': 'Kalatra Bhava',
    'aliases': <String>[
      'Yuvati',
      'Dyuna',
      'Kama',
      'Madana',
      'Jamitra',
      'Chittottha',
      'Dara',
      'Asta',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Kendra (Angular House; Vishnu Sthana)',
        'Maraka Sthana (Death-Inflicting)',
      ],
      'secondary': <String>[
        'Kama Bhava (House of Desire)',
        'Kama Trikona (member of 3-7-11 desire trine)',
        'Potential Badhaka Sthana (for Dual signs: Gemini, Virgo, Sagittarius, Pisces)',
      ],
      'purushartha': 'Kama',
      'quality': 'Kendra (powerful angular position); also Maraka nature',
      'cosmic_role':
          'The mirror of self; the arena of relationship and union with \'the other\'',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Venus',
        'Moon (when strong)',
        'Jupiter (natural benefic)',
      ],
      'neutral_planets': <String>[
        'Mercury',
        'Saturn (in some cases)',
      ],
      'unfavorable_planets': <String>[
        'Sun',
        'Mars',
        'Rahu',
        'Ketu',
      ],
      'note':
          'Benefics here give attractive spouse and marital happiness; malefics cause discord, separation, or loss of spouse',
    },
    'karaka': <String, String>{
      'Venus':
          'Spouse (general), wife, love, marriage, romance, business partnerships',
      'Jupiter':
          'Husband (in female charts), righteousness in marriage, good fortune through spouse',
      'Mars': 'Passion, sexuality (secondary karaka for physical union)',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Lower Back (Lumbar Spine)',
        'Pelvis & Hip Region',
        'Kidneys (Lower)',
        'Ovaries & Uterus (female)',
        'Prostate & Testes (male)',
        'Reproductive Organs',
        'Bladder',
      ],
      'psychological': <String>[
        'Desire & Passion',
        'Cooperation & Compromise',
        'Diplomacy & Tact',
        'Other-Orientedness',
        'Social Behavior',
        'Romantic Attachment',
        'Commitment Ability',
      ],
      'material': <String>[
        'Spouse (Wife/Husband)',
        'Marriage & Legal Union',
        'Business Partners',
        'Sexual Relations',
        'Foreign Travel',
        'Trade & Commerce',
        'Public & Society',
        'Open Enemies',
        'Legal Agreements & Contracts',
      ],
      'spiritual': <String>[
        'Divine Union (Shiva-Shakti)',
        'Tantra (Sacred Sexuality)',
        'Seeing God in Others',
        'Relationship as Spiritual Practice',
        'Balance of Masculine-Feminine',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'From the 7th, consider the wife (spouse), travel, trade, and loss of sight. It is a Maraka sthana (death-inflicting house) as it is 12th from the 8th (longevity). Benefics here give a beautiful and virtuous spouse. Malefics cause marital distress, multiple marriages, or loss of spouse.',
      },
      'jaimini': <String, String>{
        'description':
            'The Darakaraka (DK) is the planet with lowest degree and specifically signifies the spouse in Jaimini. The 7th from Upapada Lagna shows spouse\'s nature. The Darapada (A7) indicates how marriage appears to the world. Kama Kendra (7th) represents fulfillment of desires through relationships.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga says: \'The 7th governs the "Path" (travel) and shows the sunset of life (being opposite to rising Lagna).\' Sexual morality is judged here. It represents the other half and how one completes oneself through partnership.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'Dialogue with Sujanma: The 7th house is the \'Yuvati-Bhava\'. If the 7th lord is in the 1st, the native\'s character is deeply influenced by the spouse, and they may be overly sensual.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'Represents the \'Apara-Kala\' (Sunset Time) of the soul. The 7th house is the \'Darpana\' (Mirror) for the self, showing one\'s public face and interaction with \'the other\'.',
      },
      'atri_hora': <String, String>{
        'description':
            'Governs the \'Kamagni\' (Fire of Desire) and travel. It is the house that balances the individual\'s Dharma through partnership and trade.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 7th house is the \'Darapada\' (Spouse\'s place). It indicates the strength of the reproductive system and the legal validity of one\'s unions.',
      },
      'visvamitra_nadi': <String, String>{
        'description':
            'Reveals the link between the 7th house and potential material loss or gain through long travel. It is the \'Mirror House\' that reflects the soul\'s public identity.',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'The spouse is a karmic mirror—showing what the soul needs to learn. Kuja Dosha (Mars affliction) delays or denies marriage, or causes marital \'Shapa\' (Curse).',
        'agastya':
            'Ketu in 7th or conjunct Venus indicates a past-life spiritual partner returning. Rahu in 7th brings new karmic connections requiring growth.',
        'suka_nadi':
            'Mars in the 7th without benefic aspects indicates severe \'Mangal Dosha\'. Venus here makes one fond of external attractions (Karako Bhava Nashaya rule).',
        'kaka_bhusundi_nadi':
            'Reveals specific past-life marriage contracts and the recurring reasons for partnership-related spiritual tests.',
        'karmic_insight':
            'Marriage partners are often soul-mates or karmic adversaries based on \'Rinanubandha\'—the debt of previous associations.',
        'past_life_link':
            'The spouse represents a soul from previous lives with whom there is unfinished karmic business—either a blessing (Shubham) or a debt (Rinam) to resolve.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation':
          'Partnership-oriented, diplomatic, romantic, socially aware',
      'strengths': <String>[
        'Relationship Skills',
        'Diplomatic Ability',
        'Social Grace',
        'Romantic Nature',
        'Cooperation',
        'Business Acumen',
        'Charm & Attractiveness',
      ],
      'weaknesses': <String>[
        'Dependency on Others',
        'Fear of Loneliness',
        'Unhealthy Compromises',
        'Jealousy & Possessiveness',
        'Identity Loss in Relationships',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Pelvis',
        'Lumbar Spine',
        'Kidneys',
        'Reproductive Organs',
        'Bladder',
        'Lower Abdomen',
      ],
      'systems': <String>[
        'Reproductive System',
        'Urinary System',
        'Renal System',
      ],
      'potential_diseases': <String>[
        'Venereal Diseases/STIs',
        'Kidney Disorders/Failure',
        'Lower Back Pain/Sciatica',
        'Infertility',
        'Urinary Tract Infections',
        'Uterine/Ovarian Issues (female)',
        'Prostate Issues (male)',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_7th_lord': <String, Object>{
        'general':
            'Happy marriage, attractive spouse, success in partnerships and trade',
        'detailed': <String>[
          'Happy and prosperous marriage',
          'Beautiful and supportive spouse',
          'Success in business partnerships',
          'Diplomatic skills and popularity',
          'Profitable foreign travels',
          'Personal charm and magnetism',
          'Victory over open enemies',
          'Healthy reproductive system',
        ],
      },
      'weak_7th_lord': <String, Object>{
        'general': 'Marital problems, loss of spouse, partnership failures',
        'detailed': <String>[
          'Marital discord or divorce',
          'Loss of spouse or prolonged bachelorhood',
          'Sexual problems or diseases',
          'Public disgrace or scandal',
          'Losses in partnerships and business',
          'Exile or aimless wandering',
          'Kidney and reproductive health issues',
          'Death-like experiences during Maraka periods',
        ],
      },
      'neutral_expression':
          'Average married life with periodic adjustments; some partnerships succeed while others fail',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Blessed marriage, harmonious partnerships, social success',
        'detailed':
            'Benefics in 7th or strong 7th Lord: loving spouse, fruitful partnerships, success in trade, diplomatic recognition, healthy sexuality',
      },
      'unfavorable_placement': <String, String>{
        'general':
            'Troubled relationships, marital failure, partnership losses',
        'detailed':
            'Malefics in 7th or weak 7th Lord: spouse difficulties, multiple marriages, business losses, public enemies, lower back/kidney issues',
      },
      'neutral_placement': <String, String>{
        'general': 'Marriage with both joys and challenges',
        'detailed':
            'Mixed influences creating functional but imperfect partnerships requiring effort',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Delayed marriage; revisiting past relationships; internalized relationship needs; unconventional partnerships',
      'combust_effects':
          'Spouse overshadowed by authority/father; ego conflicts in marriage; partnerships affected by pride',
    },
    'avasthas': <String, String>{
      'deepta':
          'Exceptional marriage, famous spouse, great success in partnerships',
      'swastha': 'Healthy, stable marriage and partnerships',
      'mudita': 'Joy from spouse and relationships, romantic fulfillment',
      'shanta': 'Peaceful, spiritualized union with spouse',
      'deena': 'Weak spouse, unhappy marriage, partnership struggles',
      'dukhi': 'Separation or loss of spouse, partnership failures',
      'vikala': 'Confused about relationships, unstable partnerships',
      'khala': 'Exploitative relationships, using partners for gain',
      'kopi':
          'Conflicts with spouse, angry partnerships, legal battles with partners',
    },
    'yogas': <String, String>{
      'kalatra_yoga':
          'Strong 7th lord with Venus gives blessed marriage and attractive spouse',
      'shubha_kartari':
          'Benefics surrounding 7th protect marriage from difficulties',
      'kuja_dosha':
          'Mars in 1st, 4th, 7th, 8th, or 12th from Lagna/Moon/Venus creates marriage obstacles',
      'vivaha_yoga':
          '7th lord and Venus strong with benefic aspects give timely, happy marriage',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 7th lord or planets in 7th bring focus on marriage, partnerships, and relationship matters; also Maraka effects possible',
      'special_note':
          '7th house periods bring marriage, business partnerships, or marital challenges; careful attention to health during Maraka periods',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Lakshmi-Narayana (Divine Couple), Shiva-Parvati',
        'secondary': 'Kamadeva (God of Love), Rati (Goddess of Passion)',
      },
      'gemstone':
          'Diamond (for Venus), Yellow Sapphire (Jupiter—for husband in female chart)',
      'mantra':
          'Venus bija mantra; Kalatraveer mantras; Vivaha karyasiddhi mantras',
      'activities': <String>[
        'Honoring spouse with love and respect',
        'Practicing marital fidelity',
        'Donating clothes and perfumes',
        'Charitable acts for married couples',
        'Performing Vivaha/marriage ceremonies in temples',
      ],
      'donations':
          'White items on Friday for Venus; silk garments; perfumes and flowers',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The court of Kamadeva—where desire meets fulfillment through sacred union; the Ardhanarishvara (half-male, half-female) principle',
      'kalapurusha':
          'The Pelvis and Lower Abdomen of the Cosmic Man—the seat of reproductive power and union with \'the other\'',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'The spouse and nature of marriage are karmic allocations; the partner mirrors what the soul needs for evolution',
      'sanchita_link':
          'Past-life relationships return for completion; accumulated karma in partnerships manifests as marital patterns',
      'agami_potential':
          'Treating spouse with love, honoring commitments, and ethical partnerships create positive future karma',
    },
  },
  8: <String, Object>{
    'name': 'Longevity / Transformation',
    'sanskrit_name': 'Randhra Bhava',
    'aliases': <String>[
      'Ayu',
      'Mrityu',
      'Chidra',
      'Vinasha',
      'Ashta',
      'Parabhav',
      'Mangalya',
      'Nidhana',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Dusthana (Malefic House)',
        'Panapara (Succedent House)',
      ],
      'secondary': <String>[
        'Moksha Bhava (Liberation House)',
        'Moksha Trikona (member of 4-8-12 Moksha trine)',
      ],
      'purushartha': 'Moksha',
      'quality': 'Hidden/Occult; transformation and regeneration',
      'cosmic_role':
          'The gateway between worlds; where death meets rebirth and karma meets liberation',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Ketu (liberation)',
        'Saturn (when strong—longevity)',
      ],
      'neutral_planets': <String>[
        'Venus',
      ],
      'unfavorable_planets': <String>[
        'Sun',
        'Moon',
        'Mars',
        'Mercury',
        'Jupiter',
        'Rahu',
      ],
      'note':
          'Malefics here shorten life unless well aspected; benefics can give peaceful death; Ketu here gives occult knowledge',
    },
    'karaka': <String, String>{
      'Saturn': 'Longevity (Ayu), chronic illness, death, karma',
      'Mars':
          'Sudden events, accidents, surgery, transformation through crisis',
      'Ketu': 'Occult knowledge, liberation, past-life karma discharge',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'External Genitals',
        'Anus & Rectum',
        'Excretory Organs',
        'Pelvic Bones',
        'Chronic Ailments',
        'Hidden/Internal Organs',
      ],
      'psychological': <String>[
        'Fear & Anxiety',
        'Secrets & Hidden Matters',
        'Deep Introspection',
        'Research & Investigation',
        'Intensity & Obsession',
        'Psychological Depth',
        'Transformation of Mind',
      ],
      'material': <String>[
        'Longevity (Ayu)',
        'Mode of Death',
        'Inheritance & Legacies',
        'Wills & Insurance',
        'Sudden Events & Accidents',
        'Bankruptcy & Sudden Losses',
        'Scandals & Secrets',
        'Underground Resources',
        'Spouse\'s Wealth (2nd from 7th)',
        'Taxes & Debts to Society',
      ],
      'spiritual': <String>[
        'Occult Knowledge (Gupta Vidya)',
        'Tantra & Mantra',
        'Astrology & Divination',
        'Kundalini Awakening',
        'Samadhi (Deep Trance)',
        'Transformation of Consciousness',
        'Moksha (Liberation)',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'The 8th House signifies longevity, battle, enemies, forts, dead wealth (inheritance), and knowledge of past and future. It is the house of mystery. Malefics here shorten life unless well aspected. Benefics give a peaceful death. It governs chronic and hidden diseases.',
      },
      'jaimini': <String, String>{
        'description':
            'Crucial for Ayurdaya (longevity) calculation through Kakshya methods. It represents the break in the physical cycle. The 8th from Arudha Lagna shows sudden events. Also governs sudden financial gains like lotteries and inheritances.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga calls it the \'House of Holes\' (Chidra Bhava). It represents vulnerability and vital points (Marma). Planets here lose their strength to protect the native, except Saturn who gains strength as the karaka for longevity.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'The timing of \'exit\' (death) and \'Nisheka\' (conception) are derived from the longitude of Saturn and Gulika relative to the 8th house. Governs \'Gupta Vidya\' (Hidden sciences).',
      },
      'vyasa_hora': <String, String>{
        'description':
            'The 8th house is the \'Garbha\' (Womb) of the next life. It contains the seed of the future body, revealed through the soul\'s mastery over fear and secrets during the current life.',
      },
      'atri_hora': <String, String>{
        'description':
            'Governs the \'Gupta\' (Hidden) and \'Mrityu\' (Death). It is the house that determines the length of the life-breath (Prana) and the nature of one\'s departure.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 8th house is the \'Randhra-Sthana\' (Aperture). It shows the vulnerability of the physical body and the hidden strengths of the soul in crisis.',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'The house of Sanchita Karma (accumulated karma) discharge. Major source of chronic, undiagnosable diseases. Shows transformation necessary for spiritual progress.',
        'agastya':
            'Rahu and Ketu here reveal past-life karma strongly. Ketu in 8th indicates mastery of occult from past lives; Rahu indicates new karmic lessons through life-threatening events.',
        'suka_nadi':
            'Mars in the 8th house indicates short lifespan for children and a propensity for parental property disputes or loss thereof.',
        'kapila_nadi':
            'A giver of Tantric and Mantra skills if Ketu resides here. Signifies the \'Transformation of Jataragni\'—the inner alchemical fire.',
        'kasyapa_hora':
            'Longevity checks are primary. Interaction of 8th Lord with 1st and 10th lords determines the \'Ayu-Khanda\' (Life Block).',
        'karmic_insight':
            'Shows the cause of death in past life and unfinished karmic business. The 8th house absorbs and transforms all \'Kuta\' (Hidden) karma pending discharge.',
        'past_life_link':
            'Mode of death and sudden events are direct returns of past-life \'Akaala\' (Untimely) actions or spiritual neglect.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation': 'Deep, secretive, transformative, intense, occult-minded',
      'strengths': <String>[
        'Psychological Depth',
        'Transformative Power',
        'Occult Abilities',
        'Research Skills',
        'Resilience in Crisis',
        'Intuitive Insight',
        'Ability to Regenerate',
      ],
      'weaknesses': <String>[
        'Chronic Fear & Anxiety',
        'Secretiveness',
        'Obsessive Tendencies',
        'Trust Issues',
        'Morbid Preoccupations',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Genitals (External)',
        'Anus',
        'Rectum',
        'Colon',
        'Pelvic Bones',
        'Excretory Organs',
      ],
      'systems': <String>[
        'Excretory System',
        'Reproductive System (External)',
        'Lymphatic System',
      ],
      'potential_diseases': <String>[
        'Piles/Hemorrhoids',
        'Fistula',
        'Venereal Diseases',
        'Chronic Structural Pain',
        'Incurable/Mysterious Diseases',
        'Tumors & Cancer',
        'Sexual Disorders',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_8th_lord': <String, Object>{
        'general': 'Long life, inheritance, occult powers, success in research',
        'detailed': <String>[
          'Long life and vitality (if Saturn/8th Lord strong)',
          'Inheritance and unearned wealth',
          'Deep intuitive and occult powers',
          'Success in research and investigation',
          'Sexual magnetism and tantric abilities',
          'Knowledge of past and future (divination)',
          'Resilience in transformative crises',
          'Spiritual liberation potential',
        ],
      },
      'weak_8th_lord': <String, Object>{
        'general': 'Short life, chronic illness, sudden losses, scandals',
        'detailed': <String>[
          'Short life or unnatural/untimely death',
          'Chronic and long-term illnesses',
          'Sudden bankruptcy or loss of wealth',
          'Scandals and public humiliation',
          'Accidents and multiple surgeries',
          'Sexual dysfunction or diseases',
          'Psychological trauma and fear',
          'Blocked spiritual progress',
        ],
      },
      'neutral_expression':
          'Average lifespan with periodic transformative crises; some inheritance but with complications',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Long life, inheritance, occult success',
        'detailed':
            'Strong 8th Lord or Ketu well-placed: longevity, wealth from others, psychic powers, spiritual breakthroughs, success in occult sciences',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Health crises, sudden losses, karmic suffering',
        'detailed':
            'Afflicted 8th Lord or malefics in 8th: chronic illness, sudden accidents, inheritance disputes, sexual problems, untimely death risk',
      },
      'neutral_placement': <String, String>{
        'general': 'Life with some mysteries and transformations',
        'detailed':
            'Mixed influences creating periodic crises balanced with recovery and regeneration',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Internalized transformation; revisiting past-life karma; delayed but deep occult understanding; hidden chronic conditions',
      'combust_effects':
          'Ego struggles around death and transformation; authority issues affecting inheritance; hidden conflicts',
    },
    'avasthas': <String, String>{
      'deepta':
          'Great longevity, profound occult powers, famous for transformation work',
      'swastha':
          'Healthy vitality, manageable transformations, stable inheritance',
      'mudita': 'Joy from occult studies, positive sudden events',
      'shanta': 'Peaceful acceptance of mortality, spiritual liberation',
      'deena': 'Chronic illness, fear of death, blocked transformation',
      'dukhi': 'Suffering from hidden causes, loss of inheritance',
      'vikala': 'Confusion about mortality, scattered occult interests',
      'khala': 'Misuse of occult powers, causing harm through secrets',
      'kopi': 'Violent transformations, accidents, surgical crises',
    },
    'yogas': <String, String>{
      'viparita_raja_yoga':
          '8th lord in 6th or 12th creates Sarala Yoga—prosperity through transformation and overcoming hidden obstacles',
      'ayu_yoga':
          'Strong Saturn and 8th lord with benefic aspects give long and healthy life',
      'tantric_yoga':
          'Ketu in 8th with spiritual influences gives occult mastery and Kundalini awakening',
      'mrityu_yoga':
          'Severely afflicted 8th, its lord, and Saturn indicate life-threatening conditions',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 8th lord or planets in 8th bring focus on transformation, sudden events, inheritance, health crises, and occult matters',
      'special_note':
          '8th house periods bring major life transformations, potential health issues, inheritance matters, or spiritual breakthroughs; often marks endings and new beginnings',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Maha Mrityunjaya (Shiva as Conqueror of Death)',
        'secondary':
            'Bhairava (Fierce aspect of Shiva), Kali Ma (Transformation Goddess)',
      },
      'gemstone':
          'Cat\'s Eye/Lehsunia (for Ketu), Blue Sapphire (for Saturn—longevity) with caution',
      'mantra':
          'Maha Mrityunjaya mantra; Kali beej mantra; Saturn/Shani mantras for longevity',
      'activities': <String>[
        'Regular meditation on impermanence',
        'Studying astrology and occult sciences',
        'Respecting and serving the dead (Pitru seva)',
        'Practicing Tantra under proper guidance',
        'Regular health checkups',
      ],
      'donations':
          'Black items on Saturday for Saturn; food and clothes to the needy on Tuesdays',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The cremation ground of Shiva—where ego dies and consciousness is reborn; the domain of Bhairava and Kali',
      'kalapurusha':
          'The External Genitals and Excretory Organs of the Cosmic Man—the organs of elimination and transformation',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'Longevity, mode of death, and transformative events are karmic allocations from accumulated past actions',
      'sanchita_link':
          'The 8th is the discharge point for Sanchita (stored) karma; chronic conditions result from past-life patterns',
      'agami_potential':
          'Accepting transformation, practicing occult ethically, and respecting mortality creates positive future karma',
    },
  },
  9: <String, Object>{
    'name': 'Luck / Dharma',
    'sanskrit_name': 'Dharma Bhava',
    'aliases': <String>[
      'Bhagya',
      'Pitri',
      'Guru',
      'Tapa',
      'Puja',
      'Daiva',
      'Shubha',
      'Acharya',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Trikona (Trine House)',
        'Apoklima (Cadent House)',
      ],
      'secondary': <String>[
        'Dharma Bhava (House of Righteousness)',
        'Dharma Trikona (member of 1-5-9 trine)',
        'Potential Badhaka Sthana (for Fixed signs: Taurus, Leo, Scorpio, Aquarius)',
      ],
      'purushartha': 'Dharma',
      'quality': 'Grace/Protection; the strongest Trikona',
      'cosmic_role':
          'The gateway to divine grace; where karma becomes destiny and merit manifests as fortune',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Sun',
        'Moon',
        'Mercury',
        'Jupiter',
        'Venus',
      ],
      'neutral_planets': <String>[
        'Mars',
      ],
      'unfavorable_planets': <String>[
        'Saturn',
        'Rahu',
        'Ketu',
      ],
      'note':
          'Benefics here make native fortunate and religious; malefics can afflict luck, father, or spiritual path',
    },
    'karaka': <String, String>{
      'Jupiter':
          'Guru, fortune (Bhagya), wisdom, higher learning, divine grace',
      'Sun': 'Father (Pitri), dharma, righteousness, authority, soul nature',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Thighs (Uru)',
        'Hips',
        'Femoral Arteries',
        'Bone Marrow',
        'Sciatic Nerve',
      ],
      'psychological': <String>[
        'Faith & Optimism',
        'Morality & Ethics',
        'Wisdom & Philosophy',
        'Broad-mindedness',
        'Religious Inclination',
        'Spiritual Aspiration',
      ],
      'material': <String>[
        'Luck & Fortune (Bhagya)',
        'Father (Pitri)',
        'Guru & Teachers',
        'Long Distance Journeys',
        'Higher Education',
        'Religion & Temples',
        'Law & Justice',
        'Charity & Donations',
        'Publishing & Preaching',
      ],
      'spiritual': <String>[
        'Dharma (Righteous Path)',
        'Divine Grace (Ishwara Kripa)',
        'Past Life Merit (Purva Punya)',
        'Tapas (Austerity/Meditation)',
        'Diksha (Spiritual Initiation)',
        'Pilgrimage (Tirtha Yatra)',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'The 9th House signifies fortune, religion, preceptor (Guru), father, and auspiciousness. It is the strongest Trikona. Lord Vishnu resides here, fixing one\'s dharma. Benefics here make the native fortunate, religious, and respected by kings. It destroys penury.',
      },
      'jaimini': <String, String>{
        'description':
            'Shows the nature of one\'s mantra and deity worship. Pitri Karaka (planet with 4th highest degree) governs father and guru. The 9th from Arudha Lagna shows one\'s fortune as perceived by the world. Planets here essentially support the Lagna.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga states: \'Without the 9th house, effort (3rd) is fruitless.\' It represents divine support and protection. Sun in 9th gives \'Pitri Dhana\' (Father\'s wealth) and royal favors. The 9th is the bridge between human effort and divine will.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'The house of Father and Guru. If the 9th Lord is strong, \'Daiva-Bala\' (Divine strength) protects the native from all calamities associated with the 8th house.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'Signifies the \'Bhagya\' (Luck) that is the fruit of intense \'Tapassya\' (Penance) in past lives. Governs long pilgrimages and the maturation of spiritual wisdom.',
      },
      'atri_hora': <String, String>{
        'description':
            'Governs the \'Dharma-Patha\' (Path of Righteousness) and \'Guru-Kripa\' (Grace of the Preceptor). It is the house that reveals the soul\'s alignment with cosmic law.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 9th house is the \'Bhagya-Sthana\' (House of Fortune). It indicates the protective grace of ancestors (Pitris) and the merit of past-life sacrifices.',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'The absolute measure of Punya (merit) from past lives. Afflictions here curse the native with bad luck (Daiva Dosha). The 9th shows what spiritual debts remain from previous births.',
        'agastya':
            'Father and Guru are karmic guides appearing again from past lives to assist the soul\'s evolution. The quality of 9th house determines the caliber of spiritual guidance received.',
        'saptarshi_nadi':
            'High-level spiritual dharma manifest through the 9th. It indicates the possibility of \'Diksha\' (Initiation) from a genuine lineage.',
        'kasyapa_hora':
            'Fortune timing is judged here. Blessing of \'Kuladevata\' (Family Deity) is essential for 9th house results to manifest fully.',
        'karmic_insight':
            'The 9th represents accumulated spiritual merit available for use. A strong 9th indicates the soul has earned divine support; a weak 9th suggests spiritual debts needing resolution.',
        'past_life_link':
            'Father, Guru, and religious opportunities are karmic rewards from previous righteous actions performed across multiple incarnations.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation':
          'Philosophical, optimistic, religious, truth-seeking, ethical',
      'strengths': <String>[
        'Wisdom & Insight',
        'Faith & Optimism',
        'Moral Strength',
        'Ability to Inspire',
        'Philosophical Depth',
        'Generosity',
        'Respect for Tradition',
      ],
      'weaknesses': <String>[
        'Religious Dogmatism',
        'Over-idealism',
        'Disconnection from Reality',
        'Arrogance about Beliefs',
        'Impractical Idealism',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Thighs',
        'Hips',
        'Femur',
        'Sciatic Nerve',
        'Arterial System (lower)',
      ],
      'systems': <String>[
        'Arterial Circulation (Lower body)',
        'Skeletal System (Femur/Hips)',
      ],
      'potential_diseases': <String>[
        'Sciatica',
        'Hip Fractures',
        'Paralysis of Legs',
        'Tumors in Thighs',
        'Arterial Blockages',
        'Bone Marrow Disorders',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_9th_lord': <String, Object>{
        'general':
            'Divine grace, good fortune, wise guidance from father and guru',
        'detailed': <String>[
          'Divine grace and extreme good luck',
          'Wisdom and philosophical depth',
          'Guidance from a true Guru',
          'Supportive and successful father',
          'Long distance travel and pilgrimages',
          'Charitable and righteous nature',
          'Success in higher education and law',
          'Recognition from authority',
        ],
      },
      'weak_9th_lord': <String, Object>{
        'general': 'Misfortune, lack of guidance, spiritual struggles',
        'detailed': <String>[
          'Bad luck and persistent misfortune',
          'Loss of father or Guru',
          'Irreligious or dogmatic nature',
          'Legal troubles and injustice',
          'Hip and thigh injuries',
          'Struggle without reward',
          'Blocked higher education',
          'Spiritual confusion',
        ],
      },
      'neutral_expression':
          'Average fortune with periodic blessings; some guidance but incomplete',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Blessed life, wise guidance, spiritual success',
        'detailed':
            'Strong 9th Lord or Jupiter well-placed: divine protection, fortunate life, respected father, true Guru, successful pilgrimages, higher learning',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Struggle for fortune, father problems, spiritual darkness',
        'detailed':
            'Afflicted 9th Lord or malefics in 9th: bad luck, loss of father, false gurus, legal problems, failed higher education, hip issues',
      },
      'neutral_placement': <String, String>{
        'general': 'Life with average luck and periodic blessings',
        'detailed':
            'Mixed influences creating some fortune balanced with struggles',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Internalized spirituality; father from past life; delayed but profound Guru connection; revisiting religious beliefs',
      'combust_effects':
          'Father overshadowed by ego; dharma struggles; authority conflicts affect fortune',
    },
    'avasthas': <String, String>{
      'deepta':
          'Exceptional fortune, famous Guru, celebrated father, great religious influence',
      'swastha':
          'Good luck, supportive father and teachers, steady spiritual path',
      'mudita':
          'Joy from pilgrimage, dharma fulfillment, blessings from elders',
      'shanta': 'Peaceful spiritual life, detached wisdom, tranquil fortune',
      'deena': 'Poor luck, weak father, lacking Guru guidance',
      'dukhi': 'Misfortune, loss of father or teacher',
      'vikala': 'Confusion about dharma, scattered spiritual path',
      'khala': 'Misusing religious position, false preaching',
      'kopi': 'Conflict with father or Guru, religious disputes',
    },
    'yogas': <String, String>{
      'dharma_karmadhipati_yoga':
          '9th and 10th lords together create powerful Raja Yoga for success and dharma',
      'guru_yoga':
          'Jupiter strong in 9th gives exceptional fortune and spiritual blessing',
      'bhagya_yoga':
          'Strong 9th lord with benefic aspects gives lifelong good luck',
      'pitru_dosha':
          'Afflicted 9th/Sun/Pitru Karaka creates father problems and ancestral karma issues',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 9th lord or planets in 9th bring focus on fortune, father, Guru, higher education, pilgrimage, and dharmic matters',
      'special_note':
          '9th house periods bring increased luck, spiritual opportunities, long journeys, and connection with teachers; generally protective and fortunate periods',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Vishnu (Preserver), Guru/Jupiter (Brihaspati)',
        'secondary': 'Dakshinamurthy (Silent Teacher), Ishta Devata',
      },
      'gemstone': 'Yellow Sapphire/Pukhraj (for Jupiter)',
      'mantra': 'Guru beej mantra; Vishnu Sahasranama; Guru Gayatri',
      'activities': <String>[
        'Respecting elders and Gurus',
        'Undertaking pilgrimages',
        'Following one\'s Dharma sincerely',
        'Charitable donations',
        'Studying scriptures',
      ],
      'donations':
          'Yellow items on Thursday for Jupiter; service to Brahmins and teachers',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The abode of Vishnu—the Preserver and Protector of Dharma; the realm of Brihaspati (Jupiter), teacher of the gods',
      'kalapurusha':
          'The Thighs of the Cosmic Man—the pillars that support forward movement and righteous action',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'Fortune, father, and Guru are karmic allocations based on accumulated merit from past righteous actions',
      'sanchita_link':
          'Past-life pious acts become current-life luck; spiritual service becomes divine protection',
      'agami_potential':
          'Righteous conduct, honoring teachers, and charitable acts create positive future karma and enhanced fortune',
    },
  },
  10: <String, Object>{
    'name': 'Career / Karma',
    'sanskrit_name': 'Karma Bhava',
    'aliases': <String>[
      'Rajya',
      'Mana',
      'Vyapara',
      'Agnya',
      'Meshurana',
      'Kirtana',
      'Swarga',
      'Dasama',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Kendra (Angular House; Vishnu Sthana)',
      ],
      'secondary': <String>[
        'Artha Bhava (Wealth House)',
        'Artha Trikona (member of 2-6-10 wealth trine)',
      ],
      'purushartha': 'Artha',
      'quality': 'Zenith/Action; the highest point of the chart (Midheaven)',
      'cosmic_role':
          'The stage of public action; where individual karma manifests as worldly accomplishment',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Sun',
        'Mars',
        'Mercury',
        'Jupiter',
        'Saturn',
        'Rahu',
      ],
      'neutral_planets': <String>[
        'Moon',
        'Venus',
      ],
      'unfavorable_planets': <String>[
        'Ketu',
      ],
      'note':
          'Planets here are strong at the zenith; benefics give success effortlessly, malefics give success through hard work',
    },
    'karaka': <String, String>{
      'Sun': 'Power, fame, authority, government, leadership',
      'Saturn': 'Karma, work, profession, discipline, structure',
      'Mercury': 'Trade, commerce, business communication',
      'Jupiter': 'Growth, expansion, ethics in profession',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Knees (Janu)',
        'Middle Spine',
        'Joints (major)',
        'Bones (weight-bearing)',
      ],
      'psychological': <String>[
        'Ambition & Drive',
        'Status Consciousness',
        'Responsibility & Duty',
        'Authority Orientation',
        'Public Image Awareness',
        'Leadership Qualities',
      ],
      'material': <String>[
        'Profession & Career',
        'Fame & Reputation',
        'Status & Honor',
        'Government & Authority',
        'Father (South Indian tradition)',
        'Promotion & Recognition',
        'Commerce & Trade',
        'Administration & Management',
        'Kingdom/Organization',
      ],
      'spiritual': <String>[
        'Karma Yoga (Selfless Action)',
        'Dharma in Society',
        'Life Purpose (External/Social)',
        'Service through Profession',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'The 10th House rules kingship, place, profession, honor, father (according to some), and sky. It is the highest point of the zodiac (Zenith/Midheaven). Planets here are strong and give specific effects related to activity. Benefics give success effortlessly; malefics give success through hard work.',
      },
      'jaimini': <String, String>{
        'description':
            'Determines the source of livelihood (Vritti). The planet influencing the 10th from Lagna, Moon, or Sun indicates the profession. The 10th from Karakamsa is crucial for determining professional inclinations. Specific planetary placements from Karakamsa indicate types of professions.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga calls it the \'Agnya\' (Command) sthana. A strong 10th house gives the power to command others. It signifies the lasting mark one leaves on the world and the authority one wields in society.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'The preeminent house for the Sun. Ascendant Lord in the 10th ensures massive professional success and an exceptionally handsome appearance.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'Representing \'Karmasu\' (Activity). It is the soul\'s manifestation through visible labor. Strength here indicates the capacity to sustain \'Marga\' (Path) in the physical world.',
      },
      'atri_hora': <String, String>{
        'description':
            'Governs the \'Karma-Siddhi\' (Success in actions) and \'Rajya-Kripa\' (Royal or governmental favor). It is the house that determines the visibility of one\'s efforts.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 10th house is the \'Karma-Sthana\' (House of Action). It indicates the endurance of the knees and the ability to maintain one\'s status in the world.',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'Saturn as karaka for profession delivers results of past deeds. The 10th represents Kriyamana Karma (actions being performed now). Afflictions create career instability.',
        'agastya':
            'Ketu in 10th indicates past-life abandonment of duties, manifesting as career confusion. Rahu in 10th shows unfulfilled past-life ambitions returning as intense drive.',
        'narada_nadi':
            'Saturn is the primary Karaka here. The 10th House indicates the \'Vritti\' (Profession) and the soul\'s contribution to the \'Kala-Chakra\' (Wheel of Time).',
        'kasyapa_hora':
            'The rise and fall in status is seen through the 10th Lord\'s placement in the \'Dasamsa\' (D10) chart as narrated to Sujanma.',
        'karmic_insight':
            'Unfinished professional tasks from past lives are taken up again. The profession chosen often relates to past-life skills and debts.',
        'past_life_link':
            'Curses from past-life employers or authority figures can manifest as career blocks or job losses. Recognition in this life is the fruit of past-life selfless service.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation':
          'Achievement-oriented, status-conscious, responsible, ambitious, duty-bound',
      'strengths': <String>[
        'Leadership Ability',
        'Professional Competence',
        'Responsibility & Reliability',
        'Ambition & Drive',
        'Public Speaking',
        'Authority Management',
        'Goal Achievement',
      ],
      'weaknesses': <String>[
        'Workaholism',
        'Status Obsession',
        'Neglecting Personal Life',
        'Authoritarian Tendencies',
        'Career-Identity Fusion',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Knees',
        'Patella',
        'Major Joints',
        'Middle Spine',
        'Weight-bearing Bones',
      ],
      'systems': <String>[
        'Skeletal System (Structure)',
        'Joint System',
      ],
      'potential_diseases': <String>[
        'Arthritis',
        'Knee Injuries/Surgery',
        'Joint Pain/Stiffness',
        'Spinal Issues (middle)',
        'Bone Disorders',
        'Patella Problems',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_10th_lord': <String, Object>{
        'general': 'High status, professional success, fame, government favor',
        'detailed': <String>[
          'High status and professional success',
          'Fame and public recognition',
          'Government favor and authority',
          'Leadership positions',
          'Success in trade and commerce',
          'Dutiful and respected life',
          'Power to command',
          'Strong knees and joints',
        ],
      },
      'weak_10th_lord': <String, Object>{
        'general': 'Career struggles, loss of honor, professional instability',
        'detailed': <String>[
          'Loss of honor or disgrace',
          'Unemployment or career instability',
          'Trouble from government or authority',
          'Knee and joint problems',
          'Lack of purpose or direction',
          'Scandals in public life',
          'Failure to achieve recognition',
          'Work without reward',
        ],
      },
      'neutral_expression':
          'Average career with periodic successes and challenges; some recognition but incomplete',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Professional success, fame, authority, respected position',
        'detailed':
            'Strong 10th Lord or Sun/Saturn well-placed: career achievement, government position, leadership, public honor, lasting legacy',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Career failure, disgrace, professional instability',
        'detailed':
            'Afflicted 10th Lord or malefics in 10th: job loss, public shame, government troubles, lack of recognition, knee problems',
      },
      'neutral_placement': <String, String>{
        'general': 'Career with mixed results',
        'detailed':
            'Mixed influences creating some achievement balanced with struggles',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Unconventional career path; revisiting past profession; internalized ambition; delayed recognition',
      'combust_effects':
          'Career overshadowed by ego or authority figures; profession connected to father; power struggles',
    },
    'avasthas': <String, String>{
      'deepta': 'Exceptional fame, powerful position, lasting legacy',
      'swastha': 'Steady career, good reputation, stable authority',
      'mudita': 'Joy from work, professional satisfaction, honored position',
      'shanta': 'Peaceful career, karma yoga practice, detached action',
      'deena': 'Career struggles, weak authority, lacking recognition',
      'dukhi': 'Professional failure, loss of position',
      'vikala': 'Career confusion, scattered professional path',
      'khala': 'Misusing power, corrupt authority',
      'kopi': 'Conflicts with superiors, professional battles',
    },
    'yogas': <String, String>{
      'raja_yoga':
          '10th lord with 9th lord or benefics creates powerful success and authority',
      'dharma_karmadhipati_yoga':
          '9th and 10th lords in mutual conjunction/aspect gives great success in righteous endeavors',
      'parvata_yoga':
          'Benefics in Kendras with 10th lord strong creates mountain-like stability and fame',
      'amala_yoga':
          'Benefic in 10th from Lagna or Moon gives spotless fame and reputation',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 10th lord or planets in 10th bring focus on career, profession, fame, authority, and public life',
      'special_note':
          '10th house periods bring career peaks or challenges, promotions or demotions, public recognition or scrutiny; Saturn periods here often indicate hard work bearing fruit',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Matsya Avatar (Vishnu), Saturn/Shani',
        'secondary':
            'Sun/Surya (for authority), Hanuman (for success through effort)',
      },
      'gemstone':
          'Blue Sapphire/Neelam (for Saturn—if favorable), Ruby (for Sun—authority)',
      'mantra':
          'Saturn beej mantra; Gayatri mantra (for Sun); Vishnu Sahasranama',
      'activities': <String>[
        'Working hard and diligently',
        'Fulfilling professional duties',
        'Respecting authority and elders',
        'Karma Yoga practice',
        'Charitable service to workers',
      ],
      'donations':
          'Black/blue items on Saturday for Saturn; wheat and copper on Sunday for Sun',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The throne of the king—where Vishnu in Matsya form preserves cosmic order through righteous action',
      'kalapurusha':
          'The Knees of the Cosmic Man—the joints that bend in service yet support the entire structure',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'Profession and public position are karmic allocations based on past actions; career reflects accumulated karma',
      'sanchita_link':
          'Kriyamana Karma (actions now being performed) is primarily represented here; current actions create future destiny',
      'agami_potential':
          'Ethical professional conduct, karma yoga practice, and service through work create positive future karma',
    },
  },
  11: <String, Object>{
    'name': 'Gains / Income',
    'sanskrit_name': 'Labha Bhava',
    'aliases': <String>[
      'Aya',
      'Agamana',
      'Siddhi',
      'Vibhava',
      'Prapti',
      'Agraja',
      'Ekadasha',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Upachaya (Improvement House)',
        'Panapara (Succedent House)',
      ],
      'secondary': <String>[
        'Kama Bhava (Desire House)',
        'Kama Trikona (member of 3-7-11 desire trine)',
        'Potential Badhaka Sthana (for Moveable signs: Aries, Cancer, Libra, Capricorn)',
      ],
      'purushartha': 'Kama',
      'quality':
          'Expansive/Fulfilling; highest Upachaya where all planets give good results',
      'cosmic_role':
          'The treasury of fulfilled desires; where karma bears fruit and efforts yield rewards',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Sun',
        'Moon',
        'Mars',
        'Mercury',
        'Jupiter',
        'Venus',
        'Saturn',
        'Rahu',
        'Ketu',
      ],
      'neutral_planets': <Object?>[],
      'unfavorable_planets': <Object?>[],
      'note':
          'All planets are generally auspicious here as it is the highest Upachaya; even malefics give wealth and gains',
    },
    'karaka': <String, String>{
      'Jupiter': 'Elder siblings (Agraja), gains, abundance, expansion',
      'Saturn': 'Persistent gains through effort, long-term rewards',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Calves (Jangha)',
        'Shins',
        'Ankles',
        'Left Ear',
      ],
      'psychological': <String>[
        'Hope & Aspirations',
        'Goal-orientation',
        'Social Nature',
        'Optimism',
        'Ambition for Material Success',
        'Greed (when afflicted)',
      ],
      'material': <String>[
        'Income & Gains (Labha)',
        'Profits & Rewards',
        'Elder Siblings',
        'Friends & Social Network',
        'Awards & Honors',
        'Fulfillment of Desires',
        'Easy Money & Windfalls',
        'Patronage & Support',
      ],
      'spiritual': <String>[
        'Community Service',
        'Universal Brotherhood',
        'Siddhi (Spiritual Powers—occasional)',
        'Collective Consciousness',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'The 11th House signifies all kinds of gains, earnings, elder brother, and realization of hopes. Planets here are generally auspicious as it is the highest Upachaya. Even malefics here give wealth. The 11th lord in Kendra or Trikona promises many gains.',
      },
      'jaimini': <String, String>{
        'description':
            'The 11th is the house of \'Hara\' (destruction) of the 12th (Loss), hence it is gain. Argala from 11th obstructs the 12th. It shows the source of gains. The Upapada\'s 11th indicates gains through spouse\'s connections.',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga says: \'The Labha Bhava is the house of fulfillment.\' Jupiter in 11th with Saturn/Mercury gives long life and immense wealth. Whatever is promised by the chart comes to fruition here.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'Dialogue with Sujanma: The 11th house is the \'Labha-Bhava\'. Any planet here, whether benefic or malefic, tends to provide gains and fulfillment of desires. It is the house of \'Siddhi\'.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'The 11th represents the \'Labha-Vidya\' (Science of Gains). It is the house where \'Prana\' expands into social influence and collective prosperity.',
      },
      'atri_hora': <String, String>{
        'description':
            'Reveals windfall gains (Akasmat Labha) as rewards for past-life charitable and religious acts performed in secret. It governs the \'Labha-Sukha\'.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 11th house is the \'Aya-Sthana\' (House of Income). It indicates the endurance of the calves and the ability to attract wealth from various sources.',
      },
      'kasyapa_hora': <String, String>{
        'description':
            'Causative of supportive factors from unexpected sources or even former enemies if the 11th Lord is favorably aspected by its dispositor.',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'The fruits of labor (Karma Phala) manifest here. The 11th represents desire fulfillment; malefics here still offer support. Friends and elder siblings are karmic allies.',
        'agastya':
            'The 11th shows desires from past lives continuing to influence. It reveals which desires are divinely supported and which require karmic resolution.',
        'saptarshi_nadi':
            'The house of \'Desires\'—if afflicted, the \'Jeeva\' suffers from unfulfilled ambitions despite external wealth. Strength here indicates \'Labha\' from collective efforts.',
        'karmic_insight':
            'What an individual receives as reward comes through this house. Past-life pious actions manifest as helpful friends and windfall gains here.',
        'past_life_link':
            'Friends and elder siblings are often souls from past lives returning to provide support or complete shared karmic goals.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation':
          'Aspirational, social, goal-oriented, network-focused, hopeful',
      'strengths': <String>[
        'Social Intelligence',
        'Goal Achievement',
        'Networking Ability',
        'Optimism & Hope',
        'Ability to Attract Support',
        'Financial Acumen',
        'Collaborative Skills',
      ],
      'weaknesses': <String>[
        'Excessive Materialism',
        'Greed & Dissatisfaction',
        'Over-reliance on Others',
        'Superficial Friendships',
        'Unfulfilled Cravings',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Calves',
        'Shins',
        'Left Ear',
        'Ankles',
        'Lower Legs',
      ],
      'systems': <String>[
        'Circulatory System (Peripheral)',
        'Locomotive System (Lower legs)',
      ],
      'potential_diseases': <String>[
        'Varicose Veins',
        'Leg Pains/Cramps',
        'Ear Infections/Hearing Issues',
        'Circulatory Problems',
        'Ankle Injuries',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_11th_lord': <String, Object>{
        'general':
            'Great wealth, fulfilled desires, helpful friends, supportive siblings',
        'detailed': <String>[
          'Great wealth and multiple income sources',
          'Fulfillment of all desires',
          'Helpful and influential friends',
          'Support from elder siblings',
          'Awards and honors',
          'Success in all undertakings',
          'Strong social network',
          'Healthy calves and circulation',
        ],
      },
      'weak_11th_lord': <String, Object>{
        'general': 'Blocked income, treacherous friends, sibling troubles',
        'detailed': <String>[
          'Fluctuating or blocked income',
          'Treacherous or unreliable friends',
          'Trouble to or from elder siblings',
          'Ear ailments and hearing issues',
          'Greed and materialism without satisfaction',
          'Unsatisfied cravings and unfulfilled desires',
          'Failed collaborations',
          'Circulatory problems in legs',
        ],
      },
      'neutral_expression':
          'Average gains with periodic windfall; some supportive friends but mixed network',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Abundant gains, fulfilled aspirations, strong network',
        'detailed':
            'Strong 11th Lord or Jupiter well-placed: wealth from multiple sources, desire fulfillment, influential friends, supportive elder siblings, awards and recognition',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Blocked gains, broken friendships, unfulfilled desires',
        'detailed':
            'Afflicted 11th Lord: income problems, false friends, sibling conflicts, unsatisfied cravings, ear troubles',
      },
      'neutral_placement': <String, String>{
        'general': 'Moderate gains with some friendships',
        'detailed':
            'Mixed influences creating periodic gains balanced with disappointments',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Gains from past efforts; revisiting old friendships; delayed but eventual fulfillment; internalized aspirations',
      'combust_effects':
          'Ego affecting friendships; gains connected to authority; desires overshadowed by self-interest',
    },
    'avasthas': <String, String>{
      'deepta': 'Exceptional gains, famous friends, all desires fulfilled',
      'swastha': 'Steady income, loyal friends, supportive siblings',
      'mudita': 'Joy from gains, happy social life, satisfied desires',
      'shanta': 'Peaceful contentment, detached from material desires',
      'deena': 'Poor gains, weak friendships, unsuccessful aspirations',
      'dukhi': 'Loss of income, betrayal by friends',
      'vikala': 'Scattered aspirations, unreliable network',
      'khala': 'Greed, exploiting friendships for gain',
      'kopi': 'Conflicts with friends or siblings, competitive gains',
    },
    'yogas': <String, String>{
      'dhana_yoga':
          '11th lord with 2nd and 9th lords creates exceptional wealth',
      'labha_yoga': '11th lord in own house or exalted gives continuous gains',
      'siddhi_yoga':
          'Benefics in 11th give spiritual powers alongside material gains',
      'mitra_yoga':
          'Strong 11th with benefic influences gives loyal and helpful friends',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 11th lord or planets in 11th bring focus on gains, income, friendships, elder siblings, and desire fulfillment',
      'special_note':
          '11th house periods are generally favorable for material gains, networking, and achievement of goals; even malefic periods here tend to bring some financial benefit',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary': 'Kubera (Lord of Wealth), Maha Lakshmi',
        'secondary': 'Jupiter/Brihaspati, Vishnu (for sustenance)',
      },
      'gemstone': 'Yellow Sapphire/Pukhraj (for Jupiter)',
      'mantra': 'Kubera mantra; Lakshmi mantra; Jupiter beej mantra',
      'activities': <String>[
        'Expanding social network positively',
        'Charity to community groups',
        'Treating friends with loyalty',
        'Caring for elder siblings',
        'Humanitarian activities',
      ],
      'donations':
          'Yellow items on Thursday for Jupiter; donations to community organizations',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'The treasury of Kubera—where all desires find fulfillment and efforts yield rewards',
      'kalapurusha':
          'The Calves of the Cosmic Man—the support system that enables forward movement toward goals',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'Gains, friendships, and elder siblings are karmic allocations based on past merit; what flows to us reflects accumulated good karma',
      'sanchita_link':
          'The fruits of past labor (Karma Phala) manifest through this house; past-life generosity returns as current-life gains',
      'agami_potential':
          'Generous sharing, loyal friendships, and supporting others\' aspirations create positive future karma of abundance',
    },
  },
  12: <String, Object>{
    'name': 'Loss / Liberation',
    'sanskrit_name': 'Vyaya Bhava',
    'aliases': <String>[
      'Moksha',
      'Rina',
      'Antya',
      'Prantya',
      'Sayana',
      'Bandha',
      'Dvadasha',
      'Sayana Sukha',
    ],
    'classifications': <String, Object>{
      'primary': <String>[
        'Dusthana (Malefic House)',
        'Apoklima (Cadent House)',
      ],
      'secondary': <String>[
        'Moksha Bhava (Liberation House)',
        'Moksha Trikona (member of 4-8-12 Moksha trine)',
      ],
      'purushartha': 'Moksha',
      'quality': 'Dissolution/Isolation; the final frontier before rebirth',
      'cosmic_role':
          'The gateway to the infinite; where ego dissolves and soul prepares for liberation or next incarnation',
    },
    'planetary_relations': <String, Object>{
      'favorable_planets': <String>[
        'Venus',
        'Saturn (renunciation)',
        'Ketu (liberation)',
      ],
      'neutral_planets': <Object?>[],
      'unfavorable_planets': <String>[
        'Sun',
        'Moon',
        'Mars',
        'Mercury',
        'Jupiter',
        'Rahu',
      ],
      'note':
          'Benefics here give good sleep and bed pleasures; malefics indicate imprisonment, heavy expenses, or spiritual struggles',
    },
    'karaka': <String, String>{
      'Saturn': 'Sorrow, loss, renunciation, isolation, detachment',
      'Venus':
          'Bed pleasures (Shayana Sukha), comfort in seclusion, foreign enjoyments',
      'Ketu':
          'Moksha (liberation), spiritual enlightenment, past-life connections',
    },
    'significations': <String, List<String>>{
      'physical': <String>[
        'Feet (Pada)',
        'Left Eye',
        'Sleep & Dream State',
        'Sexual Energy (Expenditure)',
      ],
      'psychological': <String>[
        'Detachment & Renunciation',
        'Escapism & Fantasy',
        'Dreams & Subconscious',
        'Solitude & Isolation',
        'Spiritual Yearning',
        'Hidden Mind',
      ],
      'material': <String>[
        'Expenses & Losses',
        'Hospitals & Asylums',
        'Prisons & Confinement',
        'Foreign Lands & Settlement Abroad',
        'Bed Pleasures (Shayana Sukha)',
        'Charity (Dana)',
        'Secret Enemies',
        'Exile & Isolation',
      ],
      'spiritual': <String>[
        'Moksha (Final Liberation)',
        'Meditation & Contemplation',
        'Ashrams & Monasteries',
        'Enlightenment',
        'Astral Travel & Dreams',
        'Ishta Devata (Chosen Deity)',
      ],
    },
    'classical_perspectives': <String, Map<String, String>>{
      'bphs': <String, String>{
        'citation': 'Brihat Parashara Hora Shastra, Chapter 11',
        'description':
            'The 12th House signifies expenses, history of enemies, one\'s own death (nature of), sleep, and bedding. It is the house of \'Vyaya\' (Decay/Loss). Benefics here give good sleep and bed pleasures (Shayana Sukha). Malefics indicate hellish mind, imprisonment, or heavy expenses.',
      },
      'jaimini': <String, String>{
        'description':
            'Crucial for determining Ishta Devata (12th from Karakamsa). It shows the path of the soul after death. The Upapada Lagna is calculated from the 12th lord and indicates marriage patterns. Also signifies \'Pada\' (Feet/Abode).',
      },
      'garga_hora': <String, String>{
        'description':
            'Garga calls it the \'House of Final Exit\'. It indicates how one leaves the world and what one leaves behind. It governs \'Sayana\'—sexual enjoyment and sleep. The soul\'s final journey begins here.',
      },
      'agastya_nadi': <String, String>{
        'description':
            'Represents \'Moksha\' (Liberation) and the state of \'Sayana Sukha\'. A strong 12th Lord is essential for spiritual renunciation and the ending of the rebirth cycle.',
      },
      'lomasa_samhita': <String, String>{
        'description':
            'Dialogue with Sujanma: The 12th house is the \'Vyaya-Bhava\'. If the 12th lord is in the 12th, the native will be religious, a spent-thrift, and will enjoy bed-pleasures. It is the house that determines the soul\'s next destination.',
      },
      'vyasa_hora': <String, String>{
        'description':
            'The 12th house is the \'Moksha-Dwara\' (Gate of Liberation). It represents the dissolution of all material bonds and the soul\'s preparation for its ultimate merge with the divine.',
      },
      'atri_hora': <String, String>{
        'description':
            'Governs the \'Dana\' (Charity) and \'Vyaya\' (Expenditure). It is the house that shows whether one\'s resources are used for the betterment of others or wasted in frivolous pursuits.',
      },
      'shaunaka_hora': <String, String>{
        'description':
            'The 12th house is the \'Antya-Sthana\' (The End). It indicates the strength of the feet and the capacity for isolation and detachment from the worldly maya.',
      },
      'nadi_traditions': <String, String>{
        'bhrigu':
            'The house of karmic dissolution. Afflictions here cause insomnia and foot defects. The 12th reveals secrets about losses, foreign connections, spirituality, and hidden enemies.',
        'agastya':
            'Jupiter in 12th indicates a soul\'s path towards silent wisdom and spiritual surrender, often as rectification for past misused knowledge.',
        'suka_nadi':
            'Mars in the 12th house suggests the possibility of two wives or treachery from professional associates. Benefic aspects here signify a peaceful or heroic death.',
        'visvamitra_nadi':
            'Direct link to foreign lands and isolation. Signifies the \'Exit\' point of the \'Prana\' from the current physical body.',
        'karmic_insight':
            'The 12th is the final arena of karmic settlement. Unresolved patterns from past lives manifest here as losses or high spiritual yearning.',
        'past_life_link':
            'Indicates the nature of the previous death or the state \'between\' lives. Foreign connections often have deep past-life origins.',
      },
    },
    'psychological_profile': <String, Object>{
      'orientation':
          'Introspective, escapist, spiritual, isolated, transcendent',
      'strengths': <String>[
        'Spiritual Depth',
        'Compassion & Charity',
        'Ability to Let Go',
        'Imaginative & Dreamy',
        'Comfortable with Solitude',
        'Meditative Mind',
        'Surrender to Higher Will',
      ],
      'weaknesses': <String>[
        'Escapism & Avoidance',
        'Self-undoing Tendencies',
        'Addiction Proneness',
        'Hidden Enemies Creation',
        'Disconnection from Reality',
        'Excessive Loss or Expenditure',
      ],
    },
    'physiodynamics': <String, List<String>>{
      'body_parts': <String>[
        'Feet',
        'Toes',
        'Left Eye',
        'Lymphatic Vessels',
      ],
      'systems': <String>[
        'Lymphatic System',
        'Sleep/Dream Cycle',
      ],
      'potential_diseases': <String>[
        'Insomnia/Sleep Disorders',
        'Foot Injuries/Diseases',
        'Left Eye Defects',
        'Psychological Disorders',
        'Addictions',
        'Institutionalization',
      ],
    },
    'dignity_effects': <String, Object>{
      'strong_12th_lord': <String, Object>{
        'general':
            'Spiritual liberation, foreign success, bed pleasures, charitable nature',
        'detailed': <String>[
          'Spiritual liberation and enlightenment',
          'Foreign residency or successful travel abroad',
          'Sexual fulfillment (bed pleasures)',
          'Charitable and generous nature',
          'Good sleep and meaningful dreams',
          'Success in foreign lands',
          'Peaceful end of life',
          'Strong intuition and meditation ability',
        ],
      },
      'weak_12th_lord': <String, Object>{
        'general': 'Imprisonment, heavy losses, insomnia, addiction',
        'detailed': <String>[
          'Imprisonment or institutional confinement',
          'Heavy financial losses and expenses',
          'Insomnia and nightmares',
          'Addictions and self-destructive vices',
          'Secret enemies and hidden plots',
          'Left eye or foot problems',
          'Exile or forced separation',
          'Blocked spiritual progress',
        ],
      },
      'neutral_expression':
          'Average expenses with some foreign connections; periodic need for solitude; mixed sleep patterns',
    },
    'placement_effects': <String, Map<String, String>>{
      'favorable_placement': <String, String>{
        'general': 'Moksha potential, foreign success, bed comfort',
        'detailed':
            'Strong 12th Lord or Ketu well-placed: spiritual liberation, foreign settlement, bed pleasures, charity brings blessings, peaceful sleep',
      },
      'unfavorable_placement': <String, String>{
        'general': 'Losses, confinement, hidden enemies, spiritual obstacles',
        'detailed':
            'Afflicted 12th Lord or malefics in 12th: heavy expenses, imprisonment, secret enemies, insomnia, addiction, separation from birthplace',
      },
      'neutral_placement': <String, String>{
        'general': 'Life with some losses and some spiritual opportunities',
        'detailed':
            'Mixed influences creating periodic expenses balanced with occasional spiritual insights',
      },
    },
    'planetary_conditions': <String, String>{
      'retrograde_effects':
          'Past-life karma strongly active; revisiting old debts; internalized spiritual seeking; delayed but profound liberation',
      'combust_effects':
          'Ego affecting spiritual growth; expenses connected to authority; hidden conflicts with self',
    },
    'avasthas': <String, String>{
      'deepta':
          'Great spiritual attainment, famous for renunciation, liberation in this lifetime',
      'swastha': 'Good sleep, comfortable isolation, balanced expenses',
      'mudita':
          'Joy from meditation, pleasant dreams, happy foreign experiences',
      'shanta':
          'Peaceful detachment, spiritual contentment, graceful surrender',
      'deena': 'Heavy losses, disturbed sleep, struggling spiritually',
      'dukhi': 'Imprisonment or confinement, deep sorrow',
      'vikala': 'Confusion about spiritual path, scattered losses',
      'khala': 'Creating secret enemies, manipulating from shadows',
      'kopi': 'Conflicts in foreign lands, institutional troubles',
    },
    'yogas': <String, String>{
      'viparita_raja_yoga':
          '12th lord in 6th or 8th creates Vimala Yoga—success through renunciation, liberation from debts and enemies',
      'moksha_yoga':
          'Ketu in 12th with spiritual influences gives final liberation potential',
      'tapasvi_yoga':
          'Saturn, Venus, and Ketu conjunction related to 12th gives spiritual discipline and renunciation',
      'foreign_settlement_yoga':
          '12th lord connected with 9th indicates permanent foreign settlement',
    },
    'dasha_effects': <String, String>{
      'vimshottari':
          'Periods of 12th lord or planets in 12th bring focus on expenses, foreign matters, isolation, spiritual pursuits, and subconscious patterns',
      'special_note':
          '12th house periods often bring endings, separations, foreign opportunities, and spiritual awakenings; can indicate hospitalization or retreat but also profound meditation experiences',
    },
    'remedial_measures': <String, Object>{
      'deity': <String, String>{
        'primary':
            'Vishnu (Anantasayana—reclining on cosmic serpent), Shiva (Renunciation)',
        'secondary': 'Ketu (Moksha karaka), Ishta Devata as revealed by chart',
      },
      'gemstone':
          'Cat\'s Eye/Lehsunia (for Ketu—liberation), Hessonite/Gomed with caution',
      'mantra':
          'Vishnu mantras; Ketu beej mantra; Shiva panchakshari for renunciation',
      'activities': <String>[
        'Regular charity (Dana) without expectation',
        'Meditation and contemplation practices',
        'Maintaining sleep hygiene',
        'Visiting foreign lands or ashrams',
        'Serving the confined or hospitalized',
      ],
      'donations':
          'Multicolored blankets for Ketu; donations to monasteries and hospitals',
    },
    'mythological_dimension': <String, String>{
      'puranic_symbolism':
          'Vishnu reclining on Ananta (the cosmic serpent) in the ocean of milk—where creation rests before dissolution and rebirth',
      'kalapurusha':
          'The Feet of the Cosmic Man—the foundation that touches the earth and carries the body\'s karma forward',
    },
    'karmic_framework': <String, String>{
      'prarabdha_karma':
          'Losses, foreign connections, and spiritual opportunities are karmic allocations for final soul evolution',
      'sanchita_link':
          'The accumulated karma of many lifetimes dissolves here; the 12th is the final arena of karmic settlement before rebirth',
      'agami_potential':
          'Charitable giving, spiritual practice, and graceful surrender create positive karma for liberation or fortunate rebirth',
    },
  },
};
