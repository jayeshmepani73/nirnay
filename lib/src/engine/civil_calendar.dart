class CivilCalendarService {
  static Map<String, dynamic> getSamvat(int year, int month) {
    int vikramSamvat = (month < 4) ? (year + 56) : (year + 57);
    int sakaSamvat = (month < 4) ? (year - 79) : (year - 78);
    return {'Vikram_Samvat': vikramSamvat, 'Saka_Samvat': sakaSamvat};
  }

  static int getKaliSamvat(int vikramSamvat) {
    return vikramSamvat + 3044;
  }

  static int getGujaratiSamvat(int vikramSamvat, int amantaMonthIndex) {
    return amantaMonthIndex >= 7
        ? vikramSamvat
        : vikramSamvat - 1; // Kartika (7) is New Year
  }

  static String getSamvatsara(int vikramSamvat) {
    const names = [
      'Prabhava',
      'Vibhava',
      'Shukla',
      'Pramoda',
      'Prajapati',
      'Angirasa',
      'Shrimukha',
      'Bhava',
      'Yuva',
      'Dhatri',
      'Ishvara',
      'Bahudhanya',
      'Pramathi',
      'Vikrama',
      'Vrusha',
      'Chitrabhanu',
      'Subhanu',
      'Tarana',
      'Parthiva',
      'Vyaya',
      'Sarvajit',
      'Sarvadhari',
      'Virodhi',
      'Vikruti',
      'Khara',
      'Nandana',
      'Vijaya',
      'Jaya',
      'Manmatha',
      'Durmukha',
      'Hevilambi',
      'Vilambi',
      'Vikari',
      'Sharvari',
      'Plava',
      'Shubhakrut',
      'Shobhakrut',
      'Krodhi',
      'Vishvavasu',
      'Parabhava',
      'Plavanga',
      'Kilaka',
      'Saumya',
      'Sadharana',
      'Virodhikrut',
      'Paridhavi',
      'Pramadi',
      'Ananda',
      'Rakshasa',
      'Nala',
      'Pingala',
      'Kalayukti',
      'Siddharthi',
      'Raudri',
      'Durmati',
      'Dundubhi',
      'Rudhirodgari',
      'Raktaksha',
      'Krodhana',
      'Akshaya'
    ];
    // Based on Surya Siddhanta approx 60-year Jovian cycle relative to Kali Yuga
    int index = ((vikramSamvat - 135 + 11) % 60 + 60) % 60;
    return names[index];
  }

  static String getSamvatsaraNorth(int vikramSamvat) {
    const names = [
      'Prabhava',
      'Vibhava',
      'Shukla',
      'Pramoda',
      'Prajapati',
      'Angirasa',
      'Shrimukha',
      'Bhava',
      'Yuva',
      'Dhatri',
      'Ishvara',
      'Bahudhanya',
      'Pramathi',
      'Vikrama',
      'Vrusha',
      'Chitrabhanu',
      'Subhanu',
      'Tarana',
      'Parthiva',
      'Vyaya',
      'Sarvajit',
      'Sarvadhari',
      'Virodhi',
      'Vikruti',
      'Khara',
      'Nandana',
      'Vijaya',
      'Jaya',
      'Manmatha',
      'Durmukha',
      'Hevilambi',
      'Vilambi',
      'Vikari',
      'Sharvari',
      'Plava',
      'Shubhakrut',
      'Shobhakrut',
      'Krodhi',
      'Vishvavasu',
      'Parabhava',
      'Plavanga',
      'Kilaka',
      'Saumya',
      'Sadharana',
      'Virodhikrut',
      'Paridhavi',
      'Pramadi',
      'Ananda',
      'Rakshasa',
      'Nala',
      'Pingala',
      'Kalayukti',
      'Siddharthi',
      'Raudri',
      'Durmati',
      'Dundubhi',
      'Rudhirodgari',
      'Raktaksha',
      'Krodhana',
      'Akshaya'
    ];
    int index = ((vikramSamvat + 9) % 60 + 60) % 60;
    return names[index];
  }

  static String getAyana(double sunLon) {
    if (sunLon >= 90.0 && sunLon < 270.0) {
      return 'Dakshinayana';
    } else {
      return 'Uttarayana';
    }
  }

  static String getRitu(double sunLon) {
    final normalized = sunLon % 360.0;
    final longitude = normalized < 0.0 ? normalized + 360.0 : normalized;
    final rituIndex = (((longitude + 30.0) % 360.0) / 60.0).floor();
    switch (rituIndex) {
      case 0:
        return 'Vasanta';
      case 1:
        return 'Grishma';
      case 2:
        return 'Varsha';
      case 3:
        return 'Sharad';
      case 4:
        return 'Hemanta';
      case 5:
        return 'Shishira';
      default:
        return '';
    }
  }
}
