import 'package:intl/intl.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';

class OutputFormatter {
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy hh:mm:ss a');
  static final DateFormat _timeFormat = DateFormat('hh:mm:ss a');
  static final DateFormat _localDateOnlyFormat = DateFormat('yyyy-MM-dd');
  static const Map<String, String> _compactMonthNames = {
    'Chaitra': 'Chaitra',
    'Vaishakha': 'Vaishakh',
    'Jyeshtha': 'Jeth',
    'Ashadha': 'Ashadh',
    'Shravana': 'Shravan',
    'Bhadrapada': 'Bhadrapad',
    'Ashvina': 'Ashwin',
    'Kartika': 'Kartik',
    'Margashirsha': 'Margshirsh',
    'Pausha': 'Paush',
    'Magha': 'Magh',
    'Phalguna': 'Phalgun',
  };

  static String formatJdIso(JmeEph jme, double jd,
      {Duration offset = const Duration(hours: 5, minutes: 30)}) {
    if (jd == 0.0) return '';
    final utcDate = jme.jdToUtcDateTime(jd);
    final localDate = utcDate.add(offset); // Default IST
    return _dateFormat.format(localDate);
  }

  static String formatJdTime(JmeEph jme, double jd,
      {Duration offset = const Duration(hours: 5, minutes: 30)}) {
    if (jd == 0.0) return '';
    final utcDate = jme.jdToUtcDateTime(jd);
    final localDate = utcDate.add(offset);
    return _timeFormat.format(localDate);
  }

  static String formatJdLocalDate(JmeEph jme, double jd,
      {Duration offset = const Duration(hours: 5, minutes: 30)}) {
    if (jd == 0.0) return '';
    final utcDate = jme.jdToUtcDateTime(jd);
    final localDate = utcDate.add(offset);
    return _localDateOnlyFormat.format(localDate);
  }

  static String tithiName(int index) {
    const names = [
      'Pratipada',
      'Dvitiya',
      'Tritiya',
      'Chaturthi',
      'Panchami',
      'Shashthi',
      'Saptami',
      'Ashtami',
      'Navami',
      'Dashami',
      'Ekadashi',
      'Dvadashi',
      'Trayodashi',
      'Chaturdashi',
      'Purnima'
    ];
    if (index > 15) index -= 15;
    if (index == 0) return 'Amavasya';

    final base = names[index - 1];
    return index == 15 ? base : '$base Lunar Day';
  }

  static const List<String> _tithiLabelsEn = [
    '',
    'First Lunar Day of Bright Half',
    'Second Lunar Day of Bright Half',
    'Third Lunar Day of Bright Half',
    'Fourth Lunar Day of Bright Half',
    'Fifth Lunar Day of Bright Half',
    'Sixth Lunar Day of Bright Half',
    'Seventh Lunar Day of Bright Half',
    'Eighth Lunar Day of Bright Half',
    'Ninth Lunar Day of Bright Half',
    'Tenth Lunar Day of Bright Half',
    'Eleventh Lunar Day of Bright Half',
    'Twelfth Lunar Day of Bright Half',
    'Thirteenth Lunar Day of Bright Half',
    'Fourteenth Lunar Day of Bright Half',
    'Full Moon',
    'First Lunar Day of Dark Half',
    'Second Lunar Day of Dark Half',
    'Third Lunar Day of Dark Half',
    'Fourth Lunar Day of Dark Half',
    'Fifth Lunar Day of Dark Half',
    'Sixth Lunar Day of Dark Half',
    'Seventh Lunar Day of Dark Half',
    'Eighth Lunar Day of Dark Half',
    'Ninth Lunar Day of Dark Half',
    'Tenth Lunar Day of Dark Half',
    'Eleventh Lunar Day of Dark Half',
    'Twelfth Lunar Day of Dark Half',
    'Thirteenth Lunar Day of Dark Half',
    'Fourteenth Lunar Day of Dark Half',
    'New Moon',
  ];

  /// English tithi label from panchang-core's Tithi localization table (1..30).
  static String tithiLabelEn(int index) => _tithiLabelsEn[index];

  static String tithiNameEn(int index) {
    final idx = index > 15 ? index - 15 : index;
    final paksha = index <= 15 ? 'Shukla' : 'Krishna';

    const names = [
      'Pratipada',
      'Dvitiya',
      'Tritiya',
      'Chaturthi',
      'Panchami',
      'Shashthi',
      'Saptami',
      'Ashtami',
      'Navami',
      'Dashami',
      'Ekadashi',
      'Dvadashi',
      'Trayodashi',
      'Chaturdashi',
    ];

    if (index == 15) return 'Purnima';
    if (index == 30 || index == 0) return 'Amavasya';

    return '${names[idx - 1]} ($paksha $idx)';
  }

  static String tithiAlias(int index) {
    if (index == 15) return 'Purnima';
    if (index == 30 || index == 0) return 'Amavasya';
    return '';
  }

  // Add specific aliases if needed, otherwise return empty
  static String nakshatraAlias(int index) => '';

  static String nakshatraName(int index) {
    const names = [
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
      'Jyeshtha',
      'Mula',
      'Purva Ashadha',
      'Uttara Ashadha',
      'Shravana',
      'Dhanishtha',
      'Shatabhisha',
      'Purva Bhadrapada',
      'Uttara Bhadrapada',
      'Revati'
    ];
    return names[index % 27];
  }

  static String yogaName(int index) {
    const names = [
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
      'Vaidhriti'
    ];
    return names[index % 27];
  }

  static String karanaName(int index) {
    // 1 to 60 mapped to Karana names
    const movable = [
      'Bava',
      'Balava',
      'Kaulava',
      'Taitila',
      'Gara',
      'Vanija',
      'Vishti'
    ];
    if (index == 1) return 'Kintughna';
    if (index == 58) return 'Shakuni';
    if (index == 59) return 'Chatushpada';
    if (index == 60) return 'Naga';
    return movable[((index - 2) % 7)];
  }

  static String signName(int index) {
    const names = [
      'Mesha',
      'Vrishabha',
      'Mithuna',
      'Karka',
      'Simha',
      'Kanya',
      'Tula',
      'Vrischika',
      'Dhanu',
      'Makara',
      'Kumbha',
      'Meena'
    ];
    return names[index % 12];
  }

  static String compactLunarMonthName(
    String rawMonthName, {
    bool useNijPrefix = false,
  }) {
    final isAdhika = rawMonthName.contains('(Intercalary)');
    final isKshaya = rawMonthName.contains('(Decayed)');
    final baseName = rawMonthName
        .replaceAll(' (Intercalary)', '')
        .replaceAll(' (Decayed)', '');
    final compactBase = _compactMonthNames[baseName] ?? baseName;

    if (isAdhika) {
      return 'Adhik $compactBase';
    }
    if (isKshaya) {
      return 'Kshaya $compactBase';
    }
    if (useNijPrefix) {
      return 'Nij $compactBase';
    }

    return compactBase;
  }

  static String fullLunarMonthName(
    String rawMonthName, {
    bool useNijPrefix = false,
  }) {
    final isAdhika = rawMonthName.contains('(Intercalary)');
    final isKshaya = rawMonthName.contains('(Decayed)');
    final baseName = rawMonthName
        .replaceAll(' (Intercalary)', '')
        .replaceAll(' (Decayed)', '');

    if (isAdhika) {
      return 'Adhik $baseName';
    }
    if (isKshaya) {
      return 'Kshaya $baseName';
    }
    if (useNijPrefix) {
      return 'Nij $baseName';
    }

    return baseName;
  }

  static String bareTithiName(String rawTithiName) {
    final idx = rawTithiName.indexOf(' (');
    if (idx > 0) {
      return rawTithiName.substring(0, idx);
    }
    return rawTithiName.replaceAll(' Lunar Day', '');
  }

  static String pakshaNameEn(String paksha) =>
      paksha == 'Shukla' ? 'Bright Half (waxing)' : 'Dark Half (waning)';

  static String nakshatraPadaName(int zeroBasedPadaIndex) {
    final nakshatraIndex = zeroBasedPadaIndex ~/ 4;
    final pada = (zeroBasedPadaIndex % 4) + 1;
    return '${nakshatraName(nakshatraIndex)} Pada $pada';
  }
}
