/// Human labels for the Activities tab. Engine and spec ids never reach the
/// screen: every id shown goes through one of these tables, and anything a
/// table does not name goes through [plainLabel].
library;

import 'package:flutter/material.dart';

/// A readable form of an id the tables do not name: separators become
/// spaces, camel case is split and the first letter is capitalised.
String plainLabel(String id) {
  final spaced = id
      .replaceAll(RegExp('[_.]+'), ' ')
      .replaceAllMapped(RegExp('([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (spaced.isEmpty) {
    return spaced;
  }
  return spaced[0].toUpperCase() + spaced.substring(1);
}

/// Name, one-line meaning and icon of an activity.
class ActivityLabel {
  const ActivityLabel(this.name, this.meaning, this.icon);
  final String name;
  final String meaning;
  final IconData icon;
}

const Map<String, ActivityLabel> activityLabels = {
  'sagai_vagdana':
      ActivityLabel('Sagai', 'Betrothal (vagdana)', Icons.handshake_outlined),
  'simantonnayana': ActivityLabel(
      'Simant', 'Simantonnayana, pregnancy rite', Icons.pregnant_woman),
  'chhathi_shashthi_puja': ActivityLabel(
      'Chhathi', 'Shashthi puja after a birth', Icons.child_friendly_outlined),
  'griha_pravesh_new': ActivityLabel('Griha pravesh: new house',
      'First entry into a new house', Icons.home_outlined),
  'griha_pravesh_after_travel': ActivityLabel('Griha pravesh: after travel',
      'Entering home on return from a journey', Icons.home_work_outlined),
  'griha_pravesh_old': ActivityLabel('Griha pravesh: old house',
      'Entering an old, rebuilt or emergency house', Icons.house_outlined),
  'vivah': ActivityLabel('Vivah', 'Marriage', Icons.favorite_outline),
  'travel': ActivityLabel(
      'Travel', 'Yatra, setting out on a journey', Icons.flight_takeoff),
  'pumsavana': ActivityLabel(
      'Pumsavana', 'Pregnancy rite for the child', Icons.spa_outlined),
  'garbhadhana':
      ActivityLabel('Garbhadhana', 'Conception rite', Icons.favorite_border),
  'jatakarma':
      ActivityLabel('Jatakarma', 'Birth rite', Icons.baby_changing_station),
  'namkarana':
      ActivityLabel('Namkaran', 'Naming ceremony', Icons.badge_outlined),
  'nishkramana': ActivityLabel(
      'Nishkramana', "Baby's first outing", Icons.wb_sunny_outlined),
  'annaprashana': ActivityLabel(
      'Annaprashan', 'First solid food', Icons.rice_bowl_outlined),
  'mundan_chudakarana':
      ActivityLabel('Mundan', 'Chudakarana, first haircut', Icons.content_cut),
  'karnavedha':
      ActivityLabel('Karnavedha', 'Ear piercing', Icons.hearing_outlined),
  'vidyarambha': ActivityLabel(
      'Vidyarambha', 'Start of learning', Icons.menu_book_outlined),
  'upanayana':
      ActivityLabel('Upanayana', 'Sacred thread ceremony', Icons.all_inclusive),
  'keshanta': ActivityLabel('Keshanta', 'First shave', Icons.face_outlined),
  'samavartana':
      ActivityLabel('Samavartana', 'End of studentship', Icons.school_outlined),
  'bhoomi_pujan_shilanyas': ActivityLabel(
      'Bhoomi pujan', 'Ground breaking and foundation stone', Icons.foundation),
  'vastu_shanti': ActivityLabel(
      'Vastu shanti', 'House pacification rite', Icons.other_houses_outlined),
  'property_purchase': ActivityLabel(
      'Property purchase', 'Buying land or a house', Icons.landscape_outlined),
  'vehicle_purchase': ActivityLabel(
      'Vehicle purchase', 'Buying a vehicle', Icons.directions_car_outlined),
  'gold_jewellery_purchase': ActivityLabel(
      'Gold purchase', 'Buying gold and jewellery', Icons.diamond_outlined),
  'business_shop_opening': ActivityLabel('Business opening',
      'Opening a business or shop', Icons.storefront_outlined),
  'new_job': ActivityLabel('New job', 'Starting a new job', Icons.work_outline),
  'contracts': ActivityLabel(
      'Contracts', 'Agreements and alliances', Icons.description_outlined),
  'surgery_medical': ActivityLabel('Surgery', 'Surgery and medical procedures',
      Icons.medical_services_outlined),
  'starting_medicine': ActivityLabel('Starting medicine',
      'Beginning a course of medicine', Icons.medication_outlined),
  'sowing': ActivityLabel('Sowing', 'Sowing seed', Icons.grass),
  'harvest': ActivityLabel('Harvest', 'Reaping the crop', Icons.agriculture),
  'well_digging': ActivityLabel(
      'Well digging', 'Digging a well', Icons.water_drop_outlined),
  'idol_pratishtha': ActivityLabel(
      'Pratishtha', 'Consecrating a deity image', Icons.temple_hindu_outlined),
  'yajna_havan': ActivityLabel(
      'Yajna and havan', 'Fire ritual', Icons.local_fire_department_outlined),
  'diksha': ActivityLabel('Diksha', 'Initiation', Icons.self_improvement),
  'loans': ActivityLabel(
      'Loans', 'Lending and borrowing', Icons.account_balance_outlined),
  'legal_matters':
      ActivityLabel('Legal matters', 'Disputes and cases', Icons.gavel),
  'cradling': ActivityLabel(
      'Cradling', 'Placing the baby in the cradle', Icons.crib_outlined),
  'upaveshana': ActivityLabel(
      'Upaveshana', "Baby's first sitting", Icons.event_seat_outlined),
  'tree_planting':
      ActivityLabel('Tree planting', 'Planting trees', Icons.park_outlined),
  'ploughing': ActivityLabel(
      'Ploughing', 'First ploughing of the field', Icons.agriculture_outlined),
  'grain_storage': ActivityLabel(
      'Grain storage', 'Storing the harvest', Icons.inventory_2_outlined),
  'new_grain_eating': ActivityLabel('Eating new grain',
      'Navanna, first meal of the new crop', Icons.bakery_dining_outlined),
  'new_clothes': ActivityLabel(
      'New clothes', 'Wearing new clothes', Icons.checkroom_outlined),
  'jewellery_wearing': ActivityLabel('Wearing jewellery',
      'First wearing of new jewellery', Icons.auto_awesome_outlined),
  'jewellery_manufacture': ActivityLabel(
      'Making jewellery', 'Jewellery manufacture', Icons.construction_outlined),
  'cattle_trade':
      ActivityLabel('Cattle trade', 'Buying and selling cattle', Icons.pets),
  'debt_repayment': ActivityLabel(
      'Repaying debt', 'Clearing a debt', Icons.payments_outlined),
  'shaving': ActivityLabel(
      'Shaving', 'Shaving and hair cutting', Icons.face_retouching_natural),
  'medicine_preparation': ActivityLabel(
      'Preparing medicine', 'Making medicines', Icons.science_outlined),
  'bath_after_illness': ActivityLabel(
      'Bath after illness', 'Recovery bath', Icons.bathtub_outlined),
  'bride_entry': ActivityLabel('Bride entry',
      "Vadhu pravesh, the bride's first entry", Icons.door_front_door_outlined),
  'dviragamana': ActivityLabel(
      'Dviragamana',
      "The bride's second coming to her husband's home",
      Icons.transfer_within_a_station),
  'royal_coronation': ActivityLabel(
      'Coronation', 'Rajyabhisheka', Icons.workspace_premium_outlined),
  'vedarambha': ActivityLabel(
      'Vedarambha', 'Start of Vedic study', Icons.auto_stories_outlined),
  'upakarma': ActivityLabel(
      'Upakarma', 'Annual renewal of Vedic study', Icons.autorenew),
  'boat_building':
      ActivityLabel('Boat building', 'Building a boat', Icons.sailing_outlined),
  'coin_minting':
      ActivityLabel('Coin minting', 'Striking coins', Icons.toll_outlined),
};

ActivityLabel activityLabel(String id) =>
    activityLabels[id] ??
    ActivityLabel(plainLabel(id), '', Icons.event_available_outlined);

/// The verdict groups shown on the list.
enum Verdict {
  allowed('Allowed'),
  qualified('Allowed with conditions'),
  cancelled('Prohibition lifted'),
  forbidden('Forbidden'),
  variants('Tradition variants'),
  notStated('Not stated in texts'),
  missingInput('Missing input'),
  undetermined('Not decided'),
  invalid('Check inputs');

  const Verdict(this.label);
  final String label;

  Color color(ColorScheme scheme) => switch (this) {
        allowed || qualified || cancelled => const Color(0xFF2E7D32),
        forbidden => scheme.error,
        variants => const Color(0xFF8E44AD),
        notStated => scheme.outline,
        missingInput => const Color(0xFFB26A00),
        undetermined => scheme.outline,
        invalid => scheme.error,
      };

  IconData get icon => switch (this) {
        allowed => Icons.check_circle_outline,
        qualified => Icons.check_circle_outline,
        cancelled => Icons.check_circle_outline,
        forbidden => Icons.block,
        variants => Icons.call_split,
        notStated => Icons.remove_circle_outline,
        missingInput => Icons.edit_note,
        undetermined => Icons.help_outline,
        invalid => Icons.error_outline,
      };
}

/// The list group of an engine status and reason.
Verdict verdictOf(String? status, String? reason) => switch (status) {
      'ALLOWED' => Verdict.allowed,
      'QUALIFIED' => Verdict.qualified,
      'CANCELLED' => Verdict.cancelled,
      'FORBIDDEN' => Verdict.forbidden,
      'VARIANT' => Verdict.variants,
      'NOT_STATED' => Verdict.notStated,
      'INVALID_INPUT' => Verdict.invalid,
      _ => reason == 'ACTIVITY_MISSING_FACT_IN_VOTING_PROFILE' ||
              reason == 'MISSING_FACT'
          ? Verdict.missingInput
          : Verdict.undetermined,
    };

/// Plain-language meaning of an engine reason.
const Map<String, String> reasonLabels = {
  'ACTIVITY_VOTING_PROFILES_AGREE': 'Every deciding source gives this result',
  'ACTIVITY_PROFILES_DISAGREE': 'The deciding sources give different results',
  'ACTIVITY_VOTING_PROFILES_SILENT':
      'The deciding sources say nothing about this moment',
  'ACTIVITY_MISSING_FACT_IN_VOTING_PROFILE':
      'A deciding source needs details you have not entered',
  'ACTIVITY_NO_CERTIFIED_PROFILE':
      'No source for this activity is fully extracted, so the app does not '
          'decide',
  'ACTIVITY_NO_GATING_TEXT': 'The texts give no timing rule for this activity',
  'ALLOW_OR_REQUIREMENT_SATISFIED': "The text's conditions are met",
  'REQUIREMENT_UNMET': 'A condition the text requires is not met',
  'FORBID_MATCHED': 'A prohibition in the text applies',
  'FORBIDDEN_BY_EXECUTABLE_RULE_IN_UNCERTIFIED_PROFILE':
      'An explicit prohibition applies (source only partly extracted)',
  'NO_APPLICABLE_RULE': 'No rule of this text applies to this moment',
  'ALL_APPLICABLE_RULES_SILENT': 'The rules that apply say nothing here',
  'MISSING_FACT': 'Needs details you have not entered',
  'PROFILE_NOT_CERTIFIED': 'This source is not fully extracted',
  'PROFILE_EXCLUDED_BY_FLAG':
      'Modern or documentary source, hidden by your rule options',
  'PROFILE_HAS_NO_GATING_CONDITION': 'This text gives no timing rule',
  'PROFILE_EVIDENCE_PAIR_SUPPORT_UNRESOLVED':
      'Its deciding verse pairing is unresolved',
  'PROFILE_EVIDENCE_ADJACENT_VERSE_SWITCHED_OFF':
      'Its deciding evidence is an adjacent-verse pairing, switched off',
  'COUNTING_ORIGIN_NOT_STATED': 'Counting origin not stated in text',
  'VARIANT_OUTCOMES_DIFFER': 'The tradition readings give different results',
  'PROHIBITION_CANCELLED_IN_SOURCE': 'A prohibition is lifted by the same text',
  'VARIANT_COMBINATION_LIMIT': 'Too many tradition combinations to evaluate',
  'INVALID_FACTS': 'Some entered details are not valid',
  'INVALID_CONFIG': 'The rule options are not valid',
  'UNKNOWN_ACTIVITY': 'Unknown activity',
};

String reasonLabel(String? r) =>
    r == null ? '' : reasonLabels[r] ?? plainLabel(r.toLowerCase());

const Map<String, String> statusLabels = {
  'ALLOWED': 'Allowed',
  'FORBIDDEN': 'Forbidden',
  'QUALIFIED': 'Allowed with conditions',
  'VARIANT': 'Readings differ',
  'NOT_STATED': 'Not stated',
  'CANCELLED': 'Prohibition lifted',
  'UNKNOWN': 'Not decided',
  'INVALID_INPUT': 'Check inputs',
};

String statusLabel(String? s) =>
    s == null ? '' : statusLabels[s] ?? plainLabel(s.toLowerCase());

/// Outcome of one rule of a source.
const Map<String, String> outcomeLabels = {
  'ALLOW_MATCHED': 'Recommends this moment',
  'ALLOW_NOT_MATCHED': 'Recommendation not met',
  'FORBID_MATCHED': 'Prohibits this moment',
  'FORBID_NOT_TRIGGERED': 'Prohibition does not apply',
  'REQUIREMENT_MET': 'Requirement met',
  'REQUIREMENT_UNMET': 'Requirement not met',
  'QUALIFIED_MATCHED': 'Allowed with a condition',
  'QUALIFIED_NOT_MATCHED': 'Conditional allowance not met',
  'MISSING_FACT': 'Needs details',
  'NOT_APPLICABLE': 'Not for this rite',
  'SKIPPED_BY_FLAG': 'Switched off in rule options',
  'DISABLED': 'Not in the chosen tradition',
  'GUARD_TRUE': 'Exception applies',
  'GUARD_FALSE': 'Exception does not apply',
  'GUARD_UNKNOWN': 'Exception needs details',
  'CANCELLED': 'Prohibition lifted',
};

String outcomeLabel(String? o) =>
    o == null ? '' : outcomeLabels[o] ?? plainLabel(o.toLowerCase());

/// How decisive an outcome is, for ordering and colour.
int outcomeWeight(String? o) => switch (o) {
      'FORBID_MATCHED' || 'REQUIREMENT_UNMET' => 0,
      'MISSING_FACT' || 'GUARD_UNKNOWN' => 1,
      'ALLOW_MATCHED' ||
      'REQUIREMENT_MET' ||
      'QUALIFIED_MATCHED' ||
      'CANCELLED' ||
      'GUARD_TRUE' =>
        2,
      _ => 3,
    };

const Map<String, String> certificateLabels = {
  'COMPLETE': 'Fully extracted',
  'PARTIAL': 'Partly extracted',
  'UNRESOLVED': 'Not resolved',
  'NO_RESOLVING_EVIDENCE': 'No deciding evidence',
  'NO_GATING_CONDITION': 'Gives no timing rule',
  'NO_DECIDING_EVIDENCE_PAIR_SUPPORT_UNRESOLVED':
      'Deciding verse pairing unresolved',
  'NO_DECIDING_EVIDENCE_ADJACENT_VERSE_TAGS_OFF':
      'Adjacent-verse evidence switched off',
};

String certificateLabel(String? c) =>
    c == null ? '' : certificateLabels[c] ?? plainLabel(c.toLowerCase());

const Map<String, String> sourceClassLabels = {
  'jyotisha': 'Jyotisha',
  'smriti': 'Smriti',
  'purana': 'Purana',
  'nibandha': 'Nibandha',
  'custom': 'Custom',
  'shruti': 'Shruti',
};

/// "Root text" or "Commentary", with the edition when there are several.
String profileSubtitle(Map<String, Object?> meta) {
  final layer = meta['layer'] == 'commentary' ? 'Commentary' : 'Root text';
  final ed = meta['edition_family'] as String?;
  final edition = switch (ed) {
    null || 'single' => null,
    '1910_claimed_typed' => '1910 edition, typed copy',
    '1885_naval_kishore_scan' => '1885 Naval Kishore print, scan',
    _ => plainLabel(ed),
  };
  final classes = [
    for (final c in (meta['source_classes'] as List<Object?>?) ?? const [])
      sourceClassLabels['$c'] ?? plainLabel('$c'),
  ];
  return [
    layer,
    if (edition != null) edition,
    if (classes.isNotEmpty) classes.join(', '),
    if (meta['mediated_quotation'] == true) 'quoted in a later work',
    if (meta['modern_or_documentary'] == true) 'modern or documentary',
  ].join(' · ');
}

/// What a record is about (its normalised factor).
const Map<String, String> factorLabels = {
  'abhijit': 'Abhijit',
  'adhika_masa': 'Adhika masa',
  'age': 'Age',
  'apavada': 'Exception',
  'ayana': 'Ayana',
  'bhadra': 'Bhadra',
  'calendar_recording': 'Calendar note',
  'chandra_bala': 'Moon strength',
  'chandra_vasa': 'Moon direction',
  'chaturmas': 'Chaturmas',
  'deity': 'Deity',
  'disha_shool': 'Disha shool',
  'dur_muhurta': 'Durmuhurta',
  'dwi_tri_pushkara': 'Dvi and Tri pushkara',
  'eclipses': 'Eclipse',
  'event_relative_day': 'Day count from the event',
  'ganda_moola': 'Ganda moola',
  'gulika': 'Gulika',
  'guru_shukra_asta': 'Jupiter or Venus combust',
  'hora': 'Hora',
  'karana': 'Karana',
  'lagna': 'Lagna',
  'lagna_shuddhi': 'Lagna purity',
  'masa': 'Month',
  'nakshatra': 'Nakshatra',
  'other_doshas': 'Other doshas',
  'paksha': 'Paksha',
  'panchaka': 'Panchaka',
  'pitru_paksha': 'Pitru paksha',
  'procedure': 'Procedure',
  'rahu_kala': 'Rahu kaal',
  'regional': 'Regional custom',
  'ritual_direction': 'Direction',
  'ritual_location': 'Place',
  'ritu': 'Season',
  'scope': 'Who and which rite',
  'sequence': 'Order of rites',
  'tara_bala': 'Tara bala',
  'time_of_day': 'Time of day',
  'tithi': 'Tithi',
  'vara': 'Weekday',
  'varjyam': 'Varjyam',
  'yoga': 'Yoga',
  'yamaganda': 'Yamaganda',
  'choghadiya': 'Choghadiya',
  'holashtak': 'Holashtak',
  'kharmas': 'Kharmas',
};

String factorLabel(String? f) =>
    f == null ? '' : factorLabels[f] ?? plainLabel(f);

/// Input fields: label and a short help line.
const Map<String, (String, String)> fieldLabels = {
  'abhijit.active': ('Within Abhijit', 'Is the moment inside Abhijit muhurta?'),
  'ayana': ('Ayana', ''),
  'birth.civil_date': ("Child's birth date", 'Date of birth of the child'),
  'birth.day_ordinal': ('Day since birth', ''),
  'candidate.civil_date': ('Date of the rite', ''),
  'child.sex': ('Child', ''),
  'circumstance.cow_gift_performed': ('Gift of a cow made', ''),
  'circumstance.death_in_either_family_after_vagdana': (
    'Death in either family after betrothal',
    ''
  ),
  'circumstance.famine_realm_collapse_or_parental_danger': (
    'Famine, collapse of the realm or danger to the parents',
    ''
  ),
  'circumstance.shanti_performed': ('Shanti rite performed', ''),
  'circumstance.vagdana_redone': ('Betrothal done again', ''),
  'custom.prescribes_candidate': ('Family custom prescribes this moment', ''),
  'custom.selected_relative_day': (
    'Day number your family custom names',
    'For example 6 or 7, counted as your custom counts'
  ),
  'day.is_surya_sankranti': ('Day of a solar sankranti', ''),
  'entry.is_urgent': ('Entry is urgent', ''),
  'gift.is_food': ('The gift is food', ''),
  'girl.is_praudha': ('The bride is of mature age', ''),
  'godhuli.active': ('Within Godhuli', 'Is the moment in the cow-dust hour?'),
  'karana.name': ('Karana', ''),
  'lagna.category': ('Kind of lagna sign', 'Movable, fixed or dual'),
  'lagna.degree_in_sign': ('Lagna degree in its sign', ''),
  'lagna.sign': ('Lagna', ''),
  'masa.name': ('Month', ''),
  'nakshatra.name': ('Nakshatra', ''),
  'named_window.source_profile': ('Named window of a source', ''),
  'navamsha.sign': ('Navamsha of the lagna', ''),
  'paksha': ('Paksha', ''),
  'panchaka.namespace': ('Panchaka reckoning', ''),
  'panchaka.remainder': ('Panchaka remainder', 'Remainder 0 to 8'),
  'pregnancy.delivered': ('Already delivered', ''),
  'pregnancy.is_first': ('First pregnancy', ''),
  'pregnancy.month_ordinal': ('Month of pregnancy', '1 to 10'),
  'pregnancy.month_system': ('How the pregnancy months are counted', ''),
  'pregnancy.quickening_occurred': ('Quickening felt', ''),
  'remedy.weekday_food_taken': ('Weekday remedy food taken', ''),
  'rite.omitted_before_birth': ('Rite was missed before the birth', ''),
  'ritu': ('Season', ''),
  'ritual.holding_son': ('Holding a son during the rite', ''),
  'ritual.nandimukha_on_previous_day': (
    'Nandimukha shraddha done the previous day',
    ''
  ),
  'ritual.pumsavana_previously_performed': ('Pumsavana already done', ''),
  'scope.actor': ('Who acts', ''),
  'scope.performer': ('Who performs the rite', ''),
  'scope.stage': ('Rite', 'Which part of the activity'),
  'simanta.performed_in_earlier_pregnancy': (
    'Simant done in an earlier pregnancy',
    ''
  ),
  'simanta.samskara_view': ('Simant is a rite of', ''),
  'source.authority_branch': ('Authority followed', ''),
  'sun.sign': ('Sun sign', ''),
  'time.day_or_night': ('Day or night', ''),
  'time.named_segments': (
    'Named part of the day',
    'The named periods the moment falls in; the texts do not give their '
        'boundaries'
  ),
  'tithi.is_amavasya': ('Amavasya', ''),
  'tithi.is_purnima': ('Purnima', ''),
  'tithi.ordinal': ('Tithi', ''),
  'travel.direction': ('Direction of travel', ''),
  'travel.is_necessary': ('The journey is necessary', ''),
  'travel.is_same_day_town_to_town': ('Same-day trip, town to town', ''),
  'travel.is_same_day_village_to_village': (
    'Same-day trip, village to village',
    ''
  ),
  'travel.months_since_previous_departure': (
    'Months since the previous departure',
    ''
  ),
  'travel.named_departure_period': ('Named time of departure', ''),
  'travel.previous_departure_civil_date': (
    'Date of the previous departure',
    'When the previous journey began'
  ),
  'travel.return_entry_civil_date': ('Date you entered home on return', ''),
  'travel.years_since_previous_departure': (
    'Years since the previous departure',
    ''
  ),
  'vara': ('Weekday', ''),
  'yoga.name': ('Yoga', ''),
  'yoga.namespace': ('Yoga list followed', ''),
};

String fieldLabel(String f) => fieldLabels[f]?.$1 ?? plainLabel(f);
String fieldHelp(String f) => fieldLabels[f]?.$2 ?? '';

/// Value labels of the spec's enum and referenced values.
const Map<String, String> valueLabels = {
  // scope.stage
  'bali_and_food_gift': 'Bali offering and food gift',
  'birth_impurity_exemption': 'Exemption from birth impurity',
  'birth_impurity_gift_exchange': 'Gifts during birth impurity',
  'brhat_oblations': 'Brihat oblations',
  'bride_carried_away': 'Bride carried away',
  'bride_gift_cows_taken': 'Cows of the bride gift taken',
  'departure': 'Departure',
  'dohale_jevan_as_described': 'Dohale jevan',
  'dvandva_entry': 'Dvandva entry',
  'entry': 'Entry on arrival',
  'generic_purchase': 'Purchase',
  'gold_gift': 'Gift of gold',
  'jivanti_fifth_day': 'Jivanti worship on the fifth day',
  'kanya_samvarana': 'Kanya samvarana',
  'kanya_varana': 'Kanya varana, asking for the bride',
  'kanyapradana': 'Kanyadaan',
  'marriage': 'Marriage',
  'marriage_after_vagdana': 'Marriage after the betrothal',
  'neonatal_shashthi': 'Sixth-day worship after the birth',
  'new_house_entry': 'Entering the new house',
  'old_or_emergency_entry': 'Entering an old house, or in an emergency',
  'rathantara_oblations': 'Rathantara oblations',
  're_vagdana_after_death': 'Betrothal again after a death',
  'rebuilt_old_house': 'Entering a rebuilt old house',
  'sandhana_friendship_alliance': 'Sandhana, a friendship alliance',
  'sapurva_return_entry': 'Entering home on return',
  'selling_for_profit': 'Selling for profit',
  'seventh_day_vighnesha_protection': 'Seventh-day Vighnesha protection',
  'simanta': 'Simant, parting of the hair',
  'simanta_day_bath': 'Bath on the Simant day',
  'simanta_postpartum_missed': 'Simant missed before the delivery',
  'sixth_night_protection': 'Sixth-night protection',
  'vagdana': 'Vagdana, the betrothal',
  'vamadevya_oblations': 'Vamadevya oblations',
  'vara_varana': 'Vara varana, choosing the groom',
  'varana_wooing': 'Varana, the wooing',
  // other enums
  'son': 'Son',
  'daughter': 'Daughter',
  'movable': 'Movable',
  'fixed': 'Fixed',
  'dual': 'Dual',
  'solar': 'Solar months',
  'lunar': 'Lunar months',
  'savana': 'Savana (30-day) months',
  'unspecified_by_caller': 'Not specified',
  'king': 'A king',
  'other': 'Anyone else',
  'father': 'The father',
  'other_pure_performer': 'Another qualified performer',
  'woman_samskara': 'the woman',
  'foetus_samskara': 'the child in the womb',
  'day': 'Day',
  'night': 'Night',
  'east': 'East',
  'south': 'South',
  'west': 'West',
  'north': 'North',
  'abhijit': 'Abhijit',
  'dawn': 'Dawn',
  'godhuli': 'Godhuli',
  'midnight': 'Midnight',
  'afternoon': 'Afternoon',
  'first_watch_of_night': 'First watch of the night',
  'first_yama_of_night': 'First yama of the night',
  'forenoon': 'Forenoon',
  'midday': 'Midday',
  'pradosha': 'Pradosha',
  'pratah': 'Pratah, early morning',
  'purvaratra': 'Purvaratra, early night',
  'sayahna': 'Sayahna, evening',
  'usas': 'Ushas, before sunrise',
  'Narada1906_29_144': 'Narada Samhita (1906) 29.144',
  'Raman_arithmetic_mod9': 'Raman, remainder of 9',
  'Raman_printed_marriage_yoga_list': "Raman's printed marriage yoga list",
  'Nirnayasindhu_quoted_Mandavya_disciples':
      'Nirnayasindhu quoting the disciples of Mandavya',
  'Nirnayasindhu_quoted_Raibhya': 'Nirnayasindhu quoting Raibhya',
  'Raman_some_Chaitra_authorities': 'Raman: authorities starting at Chaitra',
  'Raman_some_Pausha_authorities': 'Raman: authorities starting at Pausha',
  'PurvaPhalguni': 'Purva Phalguni',
  'UttaraPhalguni': 'Uttara Phalguni',
  'PurvaAshadha': 'Purva Ashadha',
  'UttaraAshadha': 'Uttara Ashadha',
  'PurvaBhadrapada': 'Purva Bhadrapada',
  'UttaraBhadrapada': 'Uttara Bhadrapada',
};

String valueLabel(Object? v) => switch (v) {
      null => 'Not set',
      true => 'Yes',
      false => 'No',
      final String s => valueLabels[s] ?? plainLabel(s),
      final List<Object?> l =>
        l.isEmpty ? 'None' : l.map(valueLabel).join(', '),
      final Map<Object?, Object?> m when m.containsKey('numerator') =>
        '${m['numerator']}/${m['denominator']}',
      _ => '$v',
    };

/// The spec's rule options (config.json optional flags).
const Map<String, (String, String)> flagLabels = {
  'include_modern_and_documentary_profiles': (
    'Include modern and documentary sources',
    'Drik-style almanacs and encyclopaedias vote too'
  ),
  'include_adjacent_verse_tags': (
    'Use adjacent-verse pairings',
    'A verse paired with the activity by its neighbour may decide'
  ),
  'include_cross_source_definitions': (
    'Use definitions from other works',
    'Class terms (e.g. fixed nakshatras) defined in another text may decide'
  ),
  'include_cross_source_readings': (
    'Use cross-source label alignment',
    'Readings aligned with another work may decide'
  ),
  'include_synonym_gloss_decodings': (
    'Use synonym and gloss decodings',
    'Words decoded through synonyms or glosses may decide'
  ),
  'apply_in_source_edges': (
    'Apply exceptions stated in the same text',
    "A text's own exceptions and cancellations"
  ),
  'apply_newentry_navamsha_exception': (
    'New-house Taurus navamsha exception',
    'The exception for entering a new house'
  ),
  'apply_short_travel_panchaka_exception': (
    'Short-trip panchaka exception',
    'Same-day trips are exempt from panchaka'
  ),
  'apply_dikshula_remedy_cancellations': (
    'Disha shool remedies',
    'A remedy food cancels the direction prohibition'
  ),
  'enable_profile_local_permissions': (
    'Permissions stated inside a source',
    'A source may allow what it otherwise restricts'
  ),
};

String flagLabel(String f) => flagLabels[f]?.$1 ?? plainLabel(f);
String flagHelp(String f) => flagLabels[f]?.$2 ?? '';

/// Labels of the evidence fields of a record.
const Map<String, String> quoteKindLabels = {
  'VQ': 'Verbatim quotation',
  'TRANSCRIBED': 'Transcribed quotation',
  'Interp.': 'Our reading of the passage',
};

const Map<String, String> sourceStatusLabels = {
  'P': 'Typed edition',
  'T': 'Checked against the printed page',
  'W': 'Not independently checked',
};

/// A spec token such as `RAMAN_PRINTED_DHRUVA` or `WINDOW-008` as words
/// ("Raman printed dhruva", "Window 8"); short all-capital words
/// (abbreviations) stay as written.
String tokenLabel(String token) {
  final words = <String>[];
  for (final raw in token.split(RegExp('[_-]+'))) {
    for (final m in RegExp(r'[A-Za-z]+|\d+').allMatches(raw)) {
      final w = m[0]!;
      if (RegExp(r'^\d+$').hasMatch(w)) {
        words.add('${int.parse(w)}');
      } else if (w.length <= 2 && w == w.toUpperCase()) {
        words.add(w);
      } else {
        words.add(w.toLowerCase());
      }
    }
  }
  final s = words.join(' ');
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

final _token = RegExp(r'^[A-Z0-9]+([_-][A-Z0-9]+)+$');
final _edgeId = RegExp(',? with in-source edge [A-Z0-9-]+ applied');
const _signClass = {
  'chara_sign': 'movable sign',
  'sthira_sign': 'fixed sign',
  'ubhaya_sign': 'dual sign',
};

/// A label written by the spec for people, with the internal ids and
/// tokens it sometimes carries replaced by words.
String specText(String s) {
  if (_token.hasMatch(s)) {
    return tokenLabel(s);
  }
  var out = s.replaceAll(_edgeId, ", with the source's own exception applied");
  for (final e in _signClass.entries) {
    out = out.replaceAll(e.key, e.value);
  }
  return out.replaceAllMapped(
      RegExp(r'=([A-Z]{2}(\+[A-Z]{2})*|SPLIT)\b'),
      (m) => m[1] == 'SPLIT'
          ? ' (split reading)'
          : ' per ${m[1]!.split('+').join(', ')}');
}
