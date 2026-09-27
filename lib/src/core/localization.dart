// Generated from panchang-core Localization.php (Chandra + 10.8 festival subset).
// ignore_for_file: lines_longer_than_80_chars

enum PanchangLocale {
  en,
  hi,
  gu;

  String get code => name;

  String get label => switch (this) {
        PanchangLocale.en => 'English',
        PanchangLocale.hi => 'Hindi',
        PanchangLocale.gu => 'Gujarati',
      };

  static PanchangLocale parse(Object? raw) {
    final value = raw?.toString() ?? 'en';
    return PanchangLocale.values.firstWhere(
      (item) => item.name == value,
      orElse: () => PanchangLocale.en,
    );
  }
}

enum FestivalTradition {
  smarta,
  vaishnava;

  String get code => switch (this) {
        FestivalTradition.smarta => 'Smarta',
        FestivalTradition.vaishnava => 'Vaishnava',
      };

  String get label => switch (this) {
        FestivalTradition.smarta => 'Smarta',
        FestivalTradition.vaishnava => 'Vaishnava',
      };

  static FestivalTradition parse(Object? raw) {
    final value = (raw?.toString() ?? 'Vaishnava').toLowerCase();
    if (value == 'smarta') return FestivalTradition.smarta;
    return FestivalTradition.vaishnava;
  }
}

const Map<String, Map<String, String>> _stringMaps = {
  'en': {
    'EASILY_VISIBLE': 'Easily visible',
    'chandra_darshana_application_crescent_candidate':
        'Application first-crescent candidate by the 12-degree proxy',
    'chandra_darshana_application_crescent_candidate_with_nibandha_indication':
        'Application first-crescent candidate with Dvitiya Aparahna indication',
    'chandra_darshana_gate_dharma_sindhu_aparahna':
        'Pratipada early exception: Dvitiya covers Aparahna for at least 3 muhurtas',
    'chandra_darshana_gate_dharma_sindhu_pradosha':
        'Pratipada early exception: Dvitiya covers Pradosha for at least 6 muhurtas',
    'chandra_darshana_gate_modern_yallop_tn69':
        'Modern Yallop TN69 q-model, minimum category B',
    'chandra_darshana_gate_nirnayamrita_kshaya':
        'Kshaya Pratipada day-2 deferral',
    'chandra_darshana_gate_ss10_1':
        'Waxing ecliptic separation at least 12 degrees at local sunset',
    'chandra_darshana_hybrid_candidate_rejected':
        'Hybrid Chandra Darshana candidate rejected by one or more gates',
    'chandra_darshana_hybrid_engine_description':
        'Hybrid Chandra Darshana engine using modern Yallop visibility with classical corroboration',
    'chandra_darshana_nibandha_tithi_indication_astronomical_proxy_divergence':
        'Dvitiya Aparahna indication present, but the astronomical proxy does not pass',
    'chandra_darshana_no_post_sunset_horizon_window':
        'No post-sunset Moon viewing window',
    'chandra_darshana_success_dvitiya_modern_ss10_only':
        'Hybrid Chandra Darshana selected on the Dvitiya default path by Yallop and SS 10.1',
    'chandra_darshana_success_dvitiya_with_dharma_sindhu_corroboration':
        'Hybrid Chandra Darshana selected on Dvitiya with Dharma Sindhu corroboration',
    'chandra_darshana_success_hybrid_modern_ss10_only':
        'Hybrid Chandra Darshana selected by the modern plus SS 10.1 gates',
    'chandra_darshana_success_pratipada_early_exception':
        'Hybrid Chandra Darshana selected by the Pratipada early-exception path',
    'chandra_darshana_twelve_bhaga_proxy_not_passed':
        'Sun-Moon separation below the 12-degree modern proxy threshold for SS 10.1 twelve-bhaga',
    'chandra_darshana_visibility': 'sunset to moonset visibility',
    'govardhan_kshaya_pratipada_sthula_chandra_darshana_amavasya_viddha_day':
        'Govardhan: Kshaya Pratipada — keep Amavasya-viddha day',
    'source_sensitive_monthly_chandra_darshana_first_crescent':
        'source-sensitive monthly Chandra Darshana first-crescent model',
  },
  'hi': {
    'EASILY_VISIBLE': 'आसानी से दृश्य',
    'chandra_darshana_application_crescent_candidate':
        '12-अंश संकेत से अनुप्रयोग प्रथम चंद्ररेखा उम्मीदवार',
    'chandra_darshana_application_crescent_candidate_with_nibandha_indication':
        'द्वितीया अपराह्न संकेत सहित अनुप्रयोग प्रथम चंद्ररेखा उम्मीदवार',
    'chandra_darshana_gate_dharma_sindhu_aparahna':
        'प्रतिपदा प्रारंभिक अपवाद: द्वितीया अपराह्न में कम से कम 3 मुहूर्त',
    'chandra_darshana_gate_dharma_sindhu_pradosha':
        'प्रतिपदा प्रारंभिक अपवाद: द्वितीया प्रदोष में कम से कम 6 मुहूर्त',
    'chandra_darshana_gate_modern_yallop_tn69':
        'आधुनिक यालोप TN69 q-मॉडल, न्यूनतम श्रेणी B',
    'chandra_darshana_gate_nirnayamrita_kshaya':
        'क्षय प्रतिपदा पर दूसरे दिन का स्थानांतरण',
    'chandra_darshana_gate_ss10_1':
        'स्थानीय सूर्यास्त पर वर्धमान क्रांतिवृत्त अंतर कम से कम 12 अंश',
    'chandra_darshana_hybrid_candidate_rejected':
        'हाइब्रिड चंद्र दर्शन उम्मीदवार एक या अधिक गेटों से अस्वीकृत',
    'chandra_darshana_hybrid_engine_description':
        'आधुनिक यालोप दृश्यता और शास्त्रीय समर्थन वाला हाइब्रिड चंद्र दर्शन इंजन',
    'chandra_darshana_nibandha_tithi_indication_astronomical_proxy_divergence':
        'द्वितीया अपराह्न संकेत है, पर खगोलीय संकेत उत्तीर्ण नहीं',
    'chandra_darshana_no_post_sunset_horizon_window':
        'सूर्यास्त के बाद चंद्र दर्शन की क्षितिज अवधि नहीं',
    'chandra_darshana_success_dvitiya_modern_ss10_only':
        'यालोप और SS 10.1 द्वारा द्वितीया डिफॉल्ट मार्ग पर हाइब्रिड चंद्र दर्शन चयनित',
    'chandra_darshana_success_dvitiya_with_dharma_sindhu_corroboration':
        'धर्मसिन्धु समर्थन सहित द्वितीया पर हाइब्रिड चंद्र दर्शन चयनित',
    'chandra_darshana_success_hybrid_modern_ss10_only':
        'आधुनिक और SS 10.1 गेटों द्वारा हाइब्रिड चंद्र दर्शन चयनित',
    'chandra_darshana_success_pratipada_early_exception':
        'प्रतिपदा प्रारंभिक-अपवाद मार्ग से हाइब्रिड चंद्र दर्शन चयनित',
    'chandra_darshana_twelve_bhaga_proxy_not_passed':
        'सूर्य-चंद्र दूरी SS 10.1 बारह-भाग के आधुनिक 12-अंश संकेत सीमा से कम',
    'chandra_darshana_visibility': 'सूर्यास्त से चंद्रास्त तक दर्शन काल',
    'govardhan_kshaya_pratipada_sthula_chandra_darshana_amavasya_viddha_day':
        'गोवर्धन: क्षय प्रतिपदा — अमावस्या-विद्ध दिन रखें',
    'source_sensitive_monthly_chandra_darshana_first_crescent':
        'स्रोत-संवेदी मासिक चंद्र दर्शन प्रथम चंद्ररेखा मॉडल',
  },
  'gu': {
    'EASILY_VISIBLE': 'સહેલાઈથી દેખાય',
    'chandra_darshana_application_crescent_candidate':
        '12-અંશ સંકેતથી એપ્લિકેશન પ્રથમ ચંદ્રરેખા ઉમેદવાર',
    'chandra_darshana_application_crescent_candidate_with_nibandha_indication':
        'દ્વિતીયા અપરાહ્ન સંકેત સાથે એપ્લિકેશન પ્રથમ ચંદ્રરેખા ઉમેદવાર',
    'chandra_darshana_gate_dharma_sindhu_aparahna':
        'પ્રતિપદા પ્રારંભિક અપવાદ: દ્વિતીયા અપરાહ્નમાં ઓછામાં ઓછા 3 મુહૂર્ત',
    'chandra_darshana_gate_dharma_sindhu_pradosha':
        'પ્રતિપદા પ્રારંભિક અપવાદ: દ્વિતીયા પ્રદોષમાં ઓછામાં ઓછા 6 મુહૂર્ત',
    'chandra_darshana_gate_modern_yallop_tn69':
        'આધુનિક યાલોપ TN69 q-મૉડલ, ન્યૂનતમ શ્રેણી B',
    'chandra_darshana_gate_nirnayamrita_kshaya':
        'ક્ષય પ્રતિપદા પર બીજા દિવસનું સ્થાનાંતરણ',
    'chandra_darshana_gate_ss10_1':
        'સ્થાનિક સૂર્યાસ્તે વર્ધમાન ક્રાંતિવૃત્ત અંતર ઓછામાં ઓછું 12 અંશ',
    'chandra_darshana_hybrid_candidate_rejected':
        'હાઇબ્રિડ ચંદ્રદર્શન ઉમેદવાર એક અથવા વધુ ગેટથી નકારાયો',
    'chandra_darshana_hybrid_engine_description':
        'આધુનિક યાલોપ દૃશ્યતા અને શાસ્ત્રીય સમર્થનવાળું હાઇબ્રિડ ચંદ્રદર્શન એન્જિન',
    'chandra_darshana_nibandha_tithi_indication_astronomical_proxy_divergence':
        'દ્વિતીયા અપરાહ્ન સંકેત છે, પણ ખગોળીય સંકેત પસાર થતો નથી',
    'chandra_darshana_no_post_sunset_horizon_window':
        'સૂર્યાસ્ત પછી ચંદ્રદર્શન માટે ક્ષિતિજ અવધિ નથી',
    'chandra_darshana_success_dvitiya_modern_ss10_only':
        'યાલોપ અને SS 10.1 દ્વારા દ્વિતીયા ડિફોલ્ટ માર્ગ પર હાઇબ્રિડ ચંદ્રદર્શન પસંદ થયું',
    'chandra_darshana_success_dvitiya_with_dharma_sindhu_corroboration':
        'ધર્મસિંધુ સમર્થન સાથે દ્વિતીયા પર હાઇબ્રિડ ચંદ્રદર્શન પસંદ થયું',
    'chandra_darshana_success_hybrid_modern_ss10_only':
        'આધુનિક અને SS 10.1 ગેટથી હાઇબ્રિડ ચંદ્રદર્શન પસંદ થયું',
    'chandra_darshana_success_pratipada_early_exception':
        'પ્રતિપદા પ્રારંભિક-અપવાદ માર્ગથી હાઇબ્રિડ ચંદ્રદર્શન પસંદ થયું',
    'chandra_darshana_twelve_bhaga_proxy_not_passed':
        'સૂર્ય-ચંદ્ર અંતર SS 10.1 બાર-ભાગના આધુનિક 12-અંશ સંકેત સીમાથી ઓછું',
    'chandra_darshana_visibility': 'સૂર્યાસ્તથી ચંદ્રાસ્ત સુધીનો દર્શન સમય',
    'govardhan_kshaya_pratipada_sthula_chandra_darshana_amavasya_viddha_day':
        'ગોવર્ધન: ક્ષય પ્રતિપદા — અમાવાસ્યા-વિદ્ધા દિવસ રાખો',
    'source_sensitive_monthly_chandra_darshana_first_crescent':
        'સ્રોત-સંવેદી માસિક ચંદ્રદર્શન પ્રથમ ચંદ્રરેખા મોડેલ',
  },
};

const Map<String, Map<String, String>> _festivalMaps = {
  'en': {
    'Adhika Chandra Darshana': 'Adhika Chandra Darshana',
    'Bali Pratipada': 'Bali Pratipada',
    'Bhadrapada Amavasya': 'Bhadrapada Amavasya',
    'Chandra Darshana': 'Chandra Darshana',
    'Govardhan Puja': 'Govardhan Puja',
    'Karva Chauth': 'Karva Chauth',
    'Kasumba Chhath': 'Kasumba Chhath',
    'Mahalaya Amavasya': 'Mahalaya Amavasya',
    'Shani Jayanti': 'Shani Jayanti',
    'Thai Poosam': 'Thai Poosam',
    'Vamana Jayanti': 'Vamana Jayanti',
    'Vat Savitri Vrat': 'Vat Savitri Vrat',
  },
  'hi': {
    'Adhika Chandra Darshana': 'अधिक चन्द्र दर्शन',
    'Bali Pratipada': 'बलि प्रतिपदा',
    'Bhadrapada Amavasya': 'भाद्रपद अमावस्या',
    'Chandra Darshana': 'चंद्र दर्शन',
    'Govardhan Puja': 'गोवर्धन पूजा',
    'Karva Chauth': 'करवा चौथ',
    'Kasumba Chhath': 'कसुम्बा छठ',
    'Mahalaya Amavasya': 'महालय अमावस्या',
    'Shani Jayanti': 'शनि जयंती',
    'Thai Poosam': 'थाई पूसम',
    'Vamana Jayanti': 'वामन जयंती',
    'Vat Savitri Vrat': 'वट सावित्री व्रत',
  },
  'gu': {
    'Adhika Chandra Darshana': 'અધિક ચંદ્ર દર્શન',
    'Bali Pratipada': 'બલિ પ્રતિપદા',
    'Bhadrapada Amavasya': 'ભાદરવી અમાસ',
    'Chandra Darshana': 'ચંદ્ર દર્શન',
    'Govardhan Puja': 'ગોવર્ધન પૂજા',
    'Karva Chauth': 'કરવા ચોથ',
    'Kasumba Chhath': 'કસુંબા છઠ',
    'Mahalaya Amavasya': 'મહાલય અમાસ',
    'Shani Jayanti': 'શનિ જયંતિ',
    'Thai Poosam': 'થાઈ પૂસમ',
    'Vamana Jayanti': 'વામન જયંતિ',
    'Vat Savitri Vrat': 'વટ સાવિત્રી વ્રત',
  },
};

class Localization {
  static String translateString(String key, PanchangLocale locale) {
    final map = _stringMaps[locale.code];
    if (map == null) return key;
    return map[key] ?? (locale == PanchangLocale.en ? key : '');
  }

  static String translateFestival(String key, PanchangLocale locale) {
    final map = _festivalMaps[locale.code];
    if (map == null) return key;
    return map[key] ?? key;
  }

  static String? localizedDisplayOrNull(String key, PanchangLocale locale) {
    final translated = translateString(key, locale);
    if (translated.isEmpty) return null;
    if (locale != PanchangLocale.en && translated == key) return null;
    return translated;
  }
}
