/// Port of `astrology/enums.py`.
///
/// Python `IntEnum` members become Dart enhanced enums carrying `value`;
/// `Cls(value)` becomes `Cls.of(value)`, which throws [PyValueError] for an
/// unknown value as Python raises `ValueError`.
library;

import 'py_compat.dart';

enum CalendarType {
  amanta('Amanta', 'Amanta'),
  purnimanta('Purnimanta', 'Purnimanta');

  const CalendarType(this.value, this.name_);
  final String value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static CalendarType of(String value) {
    for (final m in CalendarType.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid CalendarType');
  }
}

enum Vara {
  sunday(0, 'Sunday'),
  monday(1, 'Monday'),
  tuesday(2, 'Tuesday'),
  wednesday(3, 'Wednesday'),
  thursday(4, 'Thursday'),
  friday(5, 'Friday'),
  saturday(6, 'Saturday');

  const Vara(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Vara of(int value) {
    for (final m in Vara.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Vara');
  }

  String getName() => name_;
}

enum Tithi {
  shuklaPratipada(1, 'ShuklaPratipada'),
  shuklaDwitiya(2, 'ShuklaDwitiya'),
  shuklaTritiya(3, 'ShuklaTritiya'),
  shuklaChaturthi(4, 'ShuklaChaturthi'),
  shuklaPanchami(5, 'ShuklaPanchami'),
  shuklaShashthi(6, 'ShuklaShashthi'),
  shuklaSaptami(7, 'ShuklaSaptami'),
  shuklaAshtami(8, 'ShuklaAshtami'),
  shuklaNavami(9, 'ShuklaNavami'),
  shuklaDashami(10, 'ShuklaDashami'),
  shuklaEkadashi(11, 'ShuklaEkadashi'),
  shuklaDwadashi(12, 'ShuklaDwadashi'),
  shuklaTrayodashi(13, 'ShuklaTrayodashi'),
  shuklaChaturdashi(14, 'ShuklaChaturdashi'),
  purnima(15, 'Purnima'),
  krishnaPratipada(16, 'KrishnaPratipada'),
  krishnaDwitiya(17, 'KrishnaDwitiya'),
  krishnaTritiya(18, 'KrishnaTritiya'),
  krishnaChaturthi(19, 'KrishnaChaturthi'),
  krishnaPanchami(20, 'KrishnaPanchami'),
  krishnaShashthi(21, 'KrishnaShashthi'),
  krishnaSaptami(22, 'KrishnaSaptami'),
  krishnaAshtami(23, 'KrishnaAshtami'),
  krishnaNavami(24, 'KrishnaNavami'),
  krishnaDashami(25, 'KrishnaDashami'),
  krishnaEkadashi(26, 'KrishnaEkadashi'),
  krishnaDwadashi(27, 'KrishnaDwadashi'),
  krishnaTrayodashi(28, 'KrishnaTrayodashi'),
  krishnaChaturdashi(29, 'KrishnaChaturdashi'),
  amavasya(30, 'Amavasya');

  const Tithi(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Tithi of(int value) {
    for (final m in Tithi.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Tithi');
  }

  String getName() {
    const names = [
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
    return names[value - 1];
  }

  Paksha getPaksha() => value <= 15 ? Paksha.shukla : Paksha.krishna;

  int getNormalizedIndex() => value <= 15 ? value : value - 15;

  static Tithi fromAngle(double angle) {
    final normalized = pyMod(angle, 360);
    final index = pyInt(pyFloorDiv(normalized, 12)) + 1;
    return Tithi.of(index);
  }

  static double getFractionRemainingAtAngle(double angle) {
    final normalized = pyMod(angle, 360);
    return 1.0 - (pyMod(normalized, 12) / 12.0);
  }
}

enum Paksha {
  shukla(0, 'Shukla'),
  krishna(1, 'Krishna');

  const Paksha(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Paksha of(int value) {
    for (final m in Paksha.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Paksha');
  }

  String getName() =>
      this == Paksha.shukla ? 'Bright Half (waxing)' : 'Dark Half (waning)';

  String getDescription() => this == Paksha.shukla
      ? 'Waxing moon fortnight (bright half)'
      : 'Waning moon fortnight (dark half)';
}

enum Nakshatra {
  ashwini(0, 'Ashwini'),
  bharani(1, 'Bharani'),
  krittika(2, 'Krittika'),
  rohini(3, 'Rohini'),
  mrigashirsha(4, 'Mrigashirsha'),
  ardra(5, 'Ardra'),
  punarvasu(6, 'Punarvasu'),
  pushya(7, 'Pushya'),
  ashlesha(8, 'Ashlesha'),
  magha(9, 'Magha'),
  purvaPhalguni(10, 'PurvaPhalguni'),
  uttaraPhalguni(11, 'UttaraPhalguni'),
  hasta(12, 'Hasta'),
  chitra(13, 'Chitra'),
  swati(14, 'Swati'),
  vishakha(15, 'Vishakha'),
  anuradha(16, 'Anuradha'),
  jyeshtha(17, 'Jyeshtha'),
  mula(18, 'Mula'),
  purvaAshadha(19, 'PurvaAshadha'),
  uttaraAshadha(20, 'UttaraAshadha'),
  shravana(21, 'Shravana'),
  dhanishta(22, 'Dhanishta'),
  shatabhisha(23, 'Shatabhisha'),
  purvaBhadrapada(24, 'PurvaBhadrapada'),
  uttaraBhadrapada(25, 'UttaraBhadrapada'),
  revati(26, 'Revati');

  const Nakshatra(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Nakshatra of(int value) {
    for (final m in Nakshatra.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Nakshatra');
  }

  String getName() {
    const items = [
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
    return items[value];
  }

  String getDeity() {
    const items = [
      'Ashwini Kumars',
      'Yama',
      'Agni',
      'Brahma',
      'Soma',
      'Rudra',
      'Aditi',
      'Brihaspati',
      'Nagas',
      'Pitris',
      'Bhaga',
      'Aryaman',
      'Savitar',
      'Vishvakarma',
      'Vayu',
      'Indra-Agni',
      'Mitra',
      'Indra',
      'Nirriti',
      'Apas',
      'Vishvadevas',
      'Vishnu',
      'Vasus',
      'Varuna',
      'Aja Ekapada',
      'Ahir Budhnya',
      'Pushan',
    ];
    return items[value];
  }

  String getSymbol() {
    const items = [
      'Horse Head',
      'Yoni',
      'Knife',
      'Cart',
      'Deer Head',
      'Teardrop',
      'Bow',
      'Cow Udder',
      'Serpent',
      'Royal Throne',
      'Bed',
      'Bed',
      'Hand',
      'Pearl',
      'Coral',
      'Triumphal Gateway',
      'Lotus',
      'Earring',
      'Bunch of Roots',
      'Winnowing Basket',
      'Elephant Tusk',
      'Three Footprints',
      'Drum',
      'Thousand Stars',
      'Sword',
      'Back Legs of Bed',
      'Fish',
    ];
    return items[value];
  }

  String getRulingPlanet() {
    // Using Vimshottari order: Ketu, Venus, Sun, Moon, Mars, Rahu, Jupiter, Saturn, Mercury
    const planets = [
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
    return planets[pyIntMod(value, 9)];
  }

  static Nakshatra fromLongitude(double longitude) {
    final index = pyInt(pyFloorDiv(pyMod(longitude, 360), 360.0 / 27.0));
    return Nakshatra.of(index);
  }

  static int getPada(double longitude) {
    final normalized = pyMod(longitude, 360);
    const span = 360.0 / 27.0;
    final progress = pyMod(normalized, span);
    return pyInt(pyFloorDiv(progress, span / 4.0)) + 1;
  }
}

enum Yoga {
  vishkumbha(0, 'Vishkumbha'),
  priti(1, 'Priti'),
  ayushman(2, 'Ayushman'),
  saubhagya(3, 'Saubhagya'),
  shobhana(4, 'Shobhana'),
  atiganda(5, 'Atiganda'),
  sukarma(6, 'Sukarma'),
  dhriti(7, 'Dhriti'),
  shula(8, 'Shula'),
  ganda(9, 'Ganda'),
  vriddhi(10, 'Vriddhi'),
  dhruva(11, 'Dhruva'),
  vyaghata(12, 'Vyaghata'),
  harshana(13, 'Harshana'),
  vajra(14, 'Vajra'),
  siddhi(15, 'Siddhi'),
  vyatipata(16, 'Vyatipata'),
  variyana(17, 'Variyana'),
  parigha(18, 'Parigha'),
  shiva(19, 'Shiva'),
  siddha(20, 'Siddha'),
  sadhya(21, 'Sadhya'),
  shubha(22, 'Shubha'),
  shukla(23, 'Shukla'),
  brahma(24, 'Brahma'),
  indra(25, 'Indra'),
  vaidhriti(26, 'Vaidhriti');

  const Yoga(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Yoga of(int value) {
    for (final m in Yoga.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Yoga');
  }

  String getName() => name_;

  static Yoga fromAngle(double angle) {
    final index = pyInt(pyFloorDiv(pyMod(angle, 360), 360.0 / 27.0));
    return Yoga.of(index);
  }
}

enum Karana {
  bava(1, 'Bava'),
  balava(2, 'Balava'),
  kaulava(3, 'Kaulava'),
  taitila(4, 'Taitila'),
  gara(5, 'Gara'),
  vanija(6, 'Vanija'),
  vishti(7, 'Vishti'),
  shakuni(8, 'Shakuni'),
  chatushpada(9, 'Chatushpada'),
  naga(10, 'Naga'),
  kintughna(11, 'Kintughna');

  const Karana(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Karana of(int value) {
    for (final m in Karana.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Karana');
  }

  String getName() => name_;

  static Karana fromTithi(int tithiIndex, double fraction) {
    final kIdx = (tithiIndex - 1) * 2 + (fraction < 0.5 ? 0 : 1) + 1;

    if (kIdx == 1) {
      return Karana.kintughna;
    }
    if (2 <= kIdx && kIdx <= 57) {
      return Karana.of(pyIntMod(kIdx - 2, 7) + 1);
    }
    if (kIdx == 58) {
      return Karana.shakuni;
    }
    if (kIdx == 59) {
      return Karana.chatushpada;
    }
    return Karana.naga;
  }
}

enum Masa {
  chaitra(0, 'Chaitra'),
  vaishakha(1, 'Vaishakha'),
  jyeshtha(2, 'Jyeshtha'),
  ashadha(3, 'Ashadha'),
  shravana(4, 'Shravana'),
  bhadrapada(5, 'Bhadrapada'),
  ashvina(6, 'Ashvina'),
  kartika(7, 'Kartika'),
  margashirsha(8, 'Margashirsha'),
  pausha(9, 'Pausha'),
  magha(10, 'Magha'),
  phalguna(11, 'Phalguna');

  const Masa(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Masa of(int value) {
    for (final m in Masa.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Masa');
  }

  String getName() => name_;
}

enum Ritu {
  vasanta(0, 'Vasanta'),
  grishma(1, 'Grishma'),
  varsha(2, 'Varsha'),
  sharad(3, 'Sharad'),
  hemanta(4, 'Hemanta'),
  shishira(5, 'Shishira');

  const Ritu(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Ritu of(int value) {
    for (final m in Ritu.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Ritu');
  }

  String getName() => name_;
}

enum Samvatsara {
  prabhava(0, 'Prabhava'),
  vibhava(1, 'Vibhava'),
  shukla(2, 'Shukla'),
  pramoda(3, 'Pramoda'),
  prajapati(4, 'Prajapati'),
  angirasa(5, 'Angirasa'),
  srimukha(6, 'Srimukha'),
  bhava(7, 'Bhava'),
  yuva(8, 'Yuva'),
  dhata(9, 'Dhata'),
  ishvara(10, 'Ishvara'),
  bahudhanya(11, 'Bahudhanya'),
  pramathi(12, 'Pramathi'),
  vikrama(13, 'Vikrama'),
  vrisha(14, 'Vrisha'),
  chitrabhanu(15, 'Chitrabhanu'),
  svabhanu(16, 'Svabhanu'),
  tarana(17, 'Tarana'),
  parthiva(18, 'Parthiva'),
  vyaya(19, 'Vyaya'),
  sarvajit(20, 'Sarvajit'),
  sarvadhari(21, 'Sarvadhari'),
  virodhi(22, 'Virodhi'),
  vikriti(23, 'Vikriti'),
  khara(24, 'Khara'),
  nandana(25, 'Nandana'),
  vijaya(26, 'Vijaya'),
  jaya(27, 'Jaya'),
  manmatha(28, 'Manmatha'),
  durmukhi(29, 'Durmukhi'),
  hevilambi(30, 'Hevilambi'),
  vilambi(31, 'Vilambi'),
  vikari(32, 'Vikari'),
  sharvari(33, 'Sharvari'),
  plava(34, 'Plava'),
  shubhakritu(35, 'Shubhakritu'),
  shobhakritu(36, 'Shobhakritu'),
  krodhi(37, 'Krodhi'),
  vishvavasu(38, 'Vishvavasu'),
  parabhava(39, 'Parabhava'),
  plavanga(40, 'Plavanga'),
  kilaka(41, 'Kilaka'),
  saumya(42, 'Saumya'),
  sadharana(43, 'Sadharana'),
  virodhikritu(44, 'Virodhikritu'),
  paritapi(45, 'Paritapi'),
  pramadi(46, 'Pramadi'),
  ananda(47, 'Ananda'),
  rakshasa(48, 'Rakshasa'),
  nala(49, 'Nala'),
  pingala(50, 'Pingala'),
  kalayukti(51, 'Kalayukti'),
  siddharthi(52, 'Siddharthi'),
  raudri(53, 'Raudri'),
  durmati(54, 'Durmati'),
  dundubhi(55, 'Dundubhi'),
  rudhirodgari(56, 'Rudhirodgari'),
  raktakshi(57, 'Raktakshi'),
  krodhana(58, 'Krodhana'),
  akshaya(59, 'Akshaya');

  const Samvatsara(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Samvatsara of(int value) {
    for (final m in Samvatsara.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Samvatsara');
  }

  String getName() => name_;
}

enum Muhurta {
  rudra(0, 'Rudra'),
  ahi(1, 'Ahi'),
  mitra(2, 'Mitra'),
  pitri(3, 'Pitri'),
  vasu(4, 'Vasu'),
  udaka(5, 'Udaka'),
  vishvedeva(6, 'Vishvedeva'),
  vidhatr(7, 'Vidhatr'),
  brahma(8, 'Brahma'),
  indra(9, 'Indra'),
  indragni(10, 'Indragni'),
  nirriti(11, 'Nirriti'),
  toyapa(12, 'Toyapa'),
  aryaman(13, 'Aryaman'),
  bhaga(14, 'Bhaga'),
  isha(15, 'Isha'),
  ajapada(16, 'Ajapada'),
  ahirbudhnya(17, 'Ahirbudhnya'),
  pusha(18, 'Pusha'),
  ashvini(19, 'Ashvini'),
  yama(20, 'Yama'),
  vahni(21, 'Vahni'),
  dhatr(22, 'Dhatr'),
  chandra(23, 'Chandra'),
  aditi(24, 'Aditi'),
  ijya(25, 'Ijya'),
  vishnu(26, 'Vishnu'),
  arka(27, 'Arka'),
  tvashtr(28, 'Tvashtr'),
  vayu(29, 'Vayu');

  const Muhurta(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Muhurta of(int value) {
    for (final m in Muhurta.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Muhurta');
  }

  String getName() => name_;

  String getBaseQuality() => getMuhurtaBaseQualityMap()[value]!;

  bool isBaseAuspicious() => getBaseQuality() == 'Auspicious';

  static Map<int, String> getMuhurtaBaseQualityMap() => {
        0: 'Inauspicious', // Rudra
        1: 'Inauspicious', // Ahi
        2: 'Auspicious', // Mitra
        3: 'Inauspicious', // Pitri
        4: 'Auspicious', // Vasu
        5: 'Auspicious', // Udaka
        6: 'Auspicious', // Vishvedeva
        7: 'Auspicious', // Vidhatr
        8: 'Auspicious', // Brahma
        9: 'Auspicious', // Indra
        10: 'Inauspicious', // Indragni
        11: 'Inauspicious', // Nirriti
        12: 'Auspicious', // Toyapa
        13: 'Auspicious', // Aryaman
        14: 'Inauspicious', // Bhaga
        15: 'Inauspicious', // Isha
        16: 'Inauspicious', // Ajapada
        17: 'Auspicious', // Ahirbudhnya
        18: 'Auspicious', // Pusha
        19: 'Auspicious', // Ashvini
        20: 'Inauspicious', // Yama
        21: 'Inauspicious', // Vahni
        22: 'Auspicious', // Dhatr
        23: 'Auspicious', // Chandra
        24: 'Auspicious', // Aditi
        25: 'Auspicious', // Ijya
        26: 'Auspicious', // Vishnu
        27: 'Auspicious', // Arka
        28: 'Auspicious', // Tvashtr
        29: 'Auspicious', // Vayu
      };

  static List<int> getWeekdayDurMuhurtaIndexes(int varaIndex) =>
      const <int, List<int>>{
        0: [13],
        1: [11, 8],
        2: [3, 21],
        3: [7],
        4: [11, 5],
        5: [8, 3],
        6: [1, 15],
      }[varaIndex] ??
      <int>[];

  static List<Muhurta> getDaySequence() => [
        for (var i = 0; i < 15; i++) Muhurta.of(i),
      ];

  static List<Muhurta> getNightSequence() => [
        for (var i = 15; i < 30; i++) Muhurta.of(i),
      ];
}

enum Hora {
  sun(0, 'Sun'),
  moon(1, 'Moon'),
  mars(2, 'Mars'),
  mercury(3, 'Mercury'),
  jupiter(4, 'Jupiter'),
  venus(5, 'Venus'),
  saturn(6, 'Saturn');

  const Hora(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Hora of(int value) {
    for (final m in Hora.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Hora');
  }

  String getName() => name_;

  static List<Hora> getSequence(Vara vara) {
    const order = [
      Hora.sun,
      Hora.venus,
      Hora.mercury,
      Hora.moon,
      Hora.saturn,
      Hora.jupiter,
      Hora.mars
    ];
    const varaToOrderStart = {0: 0, 1: 3, 2: 6, 3: 2, 4: 5, 5: 1, 6: 4};
    final start = varaToOrderStart[vara.value]!;
    return [for (var i = 0; i < 24; i++) order[(start + i) % 7]];
  }
}

enum Choghadiya {
  udveg(0, 'Udveg'),
  chal(1, 'Chal'),
  labh(2, 'Labh'),
  amrit(3, 'Amrit'),
  kaal(4, 'Kaal'),
  shubh(5, 'Shubh'),
  rog(6, 'Rog');

  const Choghadiya(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Choghadiya of(int value) {
    for (final m in Choghadiya.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Choghadiya');
  }

  String getNature() {
    const items = [
      'Inauspicious',
      'Neutral',
      'Auspicious',
      'Very Auspicious',
      'Inauspicious',
      'Auspicious',
      'Inauspicious',
    ];
    return items[value];
  }

  bool isAuspicious() =>
      [Choghadiya.labh, Choghadiya.amrit, Choghadiya.shubh].contains(this);

  static List<Choghadiya> getDaySequence(Vara vara) {
    const patterns = {
      0: [
        Choghadiya.udveg,
        Choghadiya.chal,
        Choghadiya.labh,
        Choghadiya.amrit,
        Choghadiya.kaal,
        Choghadiya.shubh,
        Choghadiya.rog,
        Choghadiya.udveg
      ],
      1: [
        Choghadiya.amrit,
        Choghadiya.kaal,
        Choghadiya.shubh,
        Choghadiya.rog,
        Choghadiya.udveg,
        Choghadiya.chal,
        Choghadiya.labh,
        Choghadiya.amrit
      ],
      2: [
        Choghadiya.rog,
        Choghadiya.udveg,
        Choghadiya.chal,
        Choghadiya.labh,
        Choghadiya.amrit,
        Choghadiya.kaal,
        Choghadiya.shubh,
        Choghadiya.rog
      ],
      3: [
        Choghadiya.labh,
        Choghadiya.amrit,
        Choghadiya.kaal,
        Choghadiya.shubh,
        Choghadiya.rog,
        Choghadiya.udveg,
        Choghadiya.chal,
        Choghadiya.labh
      ],
      4: [
        Choghadiya.shubh,
        Choghadiya.rog,
        Choghadiya.udveg,
        Choghadiya.chal,
        Choghadiya.labh,
        Choghadiya.amrit,
        Choghadiya.kaal,
        Choghadiya.shubh
      ],
      5: [
        Choghadiya.chal,
        Choghadiya.labh,
        Choghadiya.amrit,
        Choghadiya.kaal,
        Choghadiya.shubh,
        Choghadiya.rog,
        Choghadiya.udveg,
        Choghadiya.chal
      ],
      6: [
        Choghadiya.kaal,
        Choghadiya.shubh,
        Choghadiya.rog,
        Choghadiya.udveg,
        Choghadiya.chal,
        Choghadiya.labh,
        Choghadiya.amrit,
        Choghadiya.kaal
      ],
    };
    return patterns[vara.value]!;
  }

  static List<Choghadiya> getNightSequence(Vara vara) {
    const patterns = {
      0: [
        Choghadiya.shubh,
        Choghadiya.amrit,
        Choghadiya.chal,
        Choghadiya.rog,
        Choghadiya.kaal,
        Choghadiya.labh,
        Choghadiya.udveg,
        Choghadiya.shubh
      ],
      1: [
        Choghadiya.chal,
        Choghadiya.rog,
        Choghadiya.kaal,
        Choghadiya.labh,
        Choghadiya.udveg,
        Choghadiya.shubh,
        Choghadiya.amrit,
        Choghadiya.chal
      ],
      2: [
        Choghadiya.kaal,
        Choghadiya.labh,
        Choghadiya.udveg,
        Choghadiya.shubh,
        Choghadiya.amrit,
        Choghadiya.chal,
        Choghadiya.rog,
        Choghadiya.kaal
      ],
      3: [
        Choghadiya.udveg,
        Choghadiya.shubh,
        Choghadiya.amrit,
        Choghadiya.chal,
        Choghadiya.rog,
        Choghadiya.kaal,
        Choghadiya.labh,
        Choghadiya.udveg
      ],
      4: [
        Choghadiya.amrit,
        Choghadiya.chal,
        Choghadiya.rog,
        Choghadiya.kaal,
        Choghadiya.labh,
        Choghadiya.udveg,
        Choghadiya.shubh,
        Choghadiya.amrit
      ],
      5: [
        Choghadiya.rog,
        Choghadiya.kaal,
        Choghadiya.labh,
        Choghadiya.udveg,
        Choghadiya.shubh,
        Choghadiya.amrit,
        Choghadiya.chal,
        Choghadiya.rog
      ],
      6: [
        Choghadiya.labh,
        Choghadiya.udveg,
        Choghadiya.shubh,
        Choghadiya.amrit,
        Choghadiya.chal,
        Choghadiya.rog,
        Choghadiya.kaal,
        Choghadiya.labh
      ],
    };
    return patterns[vara.value]!;
  }
}

enum Rasi {
  aries(0, 'Aries'),
  taurus(1, 'Taurus'),
  gemini(2, 'Gemini'),
  cancer(3, 'Cancer'),
  leo(4, 'Leo'),
  virgo(5, 'Virgo'),
  libra(6, 'Libra'),
  scorpio(7, 'Scorpio'),
  sagittarius(8, 'Sagittarius'),
  capricorn(9, 'Capricorn'),
  aquarius(10, 'Aquarius'),
  pisces(11, 'Pisces');

  const Rasi(this.value, this.name_);
  final int value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static Rasi of(int value) {
    for (final m in Rasi.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError('$value is not a valid Rasi');
  }

  String getName() {
    const items = [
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
    return items[value];
  }
}
