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
    int index = (vikramSamvat - 14) % 60;
    if (index < 0) index += 60;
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
    int index = (vikramSamvat + 14) % 60;
    if (index < 0) index += 60;
    return names[index];
  }
}
