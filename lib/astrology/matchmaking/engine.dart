// Port of astrology/matchmaking/engine.py: Ashtakoota, Dashakoota, Kuja
// dosha and the Prasna Marga XXI report, evaluated with and without the
// cancellations. Points are exact fractions.
//
// The five CSV tables under astrology/matchmaking/data are embedded below
// with their line endings normalised to \n (three of them use \r\n, which
// Python's csv reader treats the same way). None of the cells is quoted, so
// a plain comma split matches csv.reader.

// ignore_for_file: no_adjacent_strings_in_list

import '../core/py_compat.dart';
import '../core/py_fraction.dart';

const _csvGrahamaitri7x7DaivajnaManohara = '''
Interp: generated from MC 6.27-28 friendships + Daivajna-Manohara points quoted in Piyushadhara (5/4/3/1/0.5/0),Su,Mo,Ma,Me,Ju,Ve,Sa
Su,5,5,5,4,5,0,0
Mo,5,5,4,1,4,0.5,0.5
Ma,5,4,5,0.5,5,3,0.5
Me,4,1,0.5,5,0.5,5,4
Ju,5,4,5,0.5,5,0.5,3
Ve,0,0.5,3,5,0.5,5,5
Sa,0,0.5,0.5,4,3,5,5
''';

const _csvGrahamaitri7x7Maniprabha = r'''
kanya_lord\vara_lord,Su,Mo,Ma,Me,Ju,Ve,Sa
Su,5,5,5,4,5,0,0
Mo,5,5,4,2,4,1,1
Ma,5,4,5,1,5,3,1
Me,4,2,1,5,1,5,4
Ju,5,4,5,1,5,1,3
Ve,0,1,3,5,1,5,5
Sa,0,1,1,4,3,5,5
''';

const _csvNakshatraAttributes = '''
idx,nakshatra,gana[MC6.29 VQ],yoni[MC6.25-26 VQ],yoni_sex[Raman Muhurtha p82-83 TRANSCRIBED-from-OCR],nadi3[MC6.34 VQ],rajju[Kalaprakasika ch13 VQ]
1,Ashvini,Deva,Ashva,M,Adi,Pada
2,Bharani,Manushya,Gaja,M,Madhya,Kati/Ooru
3,Krittika,Rakshasa,Mesha,F,Antya,Nabhi/Udara
4,Rohini,Manushya,Sarpa,M,Antya,Kantha
5,Mrigashira,Deva,Sarpa,F,Madhya,Shiro
6,Ardra,Manushya,Shvana,F,Adi,Kantha
7,Punarvasu,Deva,Marjara,F,Adi,Nabhi/Udara
8,Pushya,Deva,Mesha,M,Madhya,Kati/Ooru
9,Ashlesha,Rakshasa,Marjara,M,Antya,Pada
10,Magha,Rakshasa,Mushaka,M,Antya,Pada
11,PurvaPhalguni,Manushya,Mushaka,F,Madhya,Kati/Ooru
12,UttaraPhalguni,Manushya,Go,M,Adi,Nabhi/Udara
13,Hasta,Deva,Mahisha,F,Adi,Kantha
14,Chitra,Rakshasa,Vyaghra,F,Madhya,Shiro
15,Swati,Deva,Mahisha,M,Antya,Kantha
16,Vishakha,Rakshasa,Vyaghra,M,Antya,Nabhi/Udara
17,Anuradha,Deva,Mriga,F,Madhya,Kati/Ooru
18,Jyeshtha,Rakshasa,Mriga,M,Adi,Pada
19,Mula,Rakshasa,Shvana,M,Adi,Pada
20,PurvaAshadha,Manushya,Vanara,M,Madhya,Kati/Ooru
21,UttaraAshadha,Manushya,Nakula,M,Antya,Nabhi/Udara
22,Shravana,Deva,Vanara,F,Antya,Kantha
23,Dhanishtha,Rakshasa,Simha,F,Madhya,Shiro
24,Shatabhisha,Rakshasa,Ashva,F,Adi,Kantha
25,PurvaBhadrapada,Manushya,Simha,M,Adi,Nabhi/Udara
26,UttaraBhadrapada,Manushya,Go,F,Madhya,Kati/Ooru
27,Revati,Deva,Gaja,F,Antya,Pada
''';

const _csvRashiAttributes = '''
rashi,lord,varna_MC6.22[VQ],varna_Raman/Kalaprakasika[VQ],vashya_class_MC6.23+Maniprabha[VQ/TRANSCRIBED],south_vasya_signs_Raman_Muhurtha_p88[VQ]
Mesha,Ma,Kshatriya,Vaishya,Chatushpada,Simha|Vrischika
Vrishabha,Ve,Vaishya,Shudra,Chatushpada,Karka|Tula
Mithuna,Me,Shudra,Vaishya,Nara,Kanya
Karka,Mo,Brahmana,Brahmana,Jalachara,Vrischika|Dhanu
Simha,Su,Kshatriya,Kshatriya,Chatushpada,Tula
Kanya,Me,Vaishya,Shudra,Nara,Mina|Mithuna
Tula,Ve,Shudra,Kshatriya,Nara,Makara|Kanya
Vrischika,Ma,Brahmana,Brahmana,Keeta,Karka
Dhanu,Ju,Kshatriya,Kshatriya,Chatushpada,Mina
Makara,Sa,Vaishya,Shudra,Jalachara,Mesha|Kumbha
Kumbha,Sa,Shudra,Vaishya,Jalachara,Mesha
Mina,Ju,Brahmana,Brahmana,Jalachara,Makara
''';

const _csvYoni14x14Maniprabha = r'''
row\col,Ashva,Mahisha,Simha,Gaja,Mesha,Vanara,Nakula,Sarpa,Mriga,Shvana,Marjara,Mushaka,Vyaghra,Go
Ashva,4,0,2,1,3,2,2,2,2,2,2,2,1,2
Mahisha,0,4,1,1,3,2,2,1,2,2,2,2,1,3
Simha,1,1,4,0,1,1,1,2,1,1,1,2,1,1
Gaja,1,2,0,4,1,1,2,2,2,1,1,2,1,1
Mesha,2,3,1,1,4,0,3,1,3,2,1,2,1,3
Vanara,2,2,1,1,0,4,2,1,2,1,2,2,1,2
Nakula,2,2,1,2,3,2,4,0,2,1,2,2,1,2
Sarpa,1,1,2,2,1,1,0,4,1,1,1,1,2,1
Mriga,2,2,1,2,3,2,2,1,4,0,2,2,1,2
Shvana,2,2,1,1,2,1,1,1,0,4,1,1,1,1
Marjara,2,2,1,1,1,2,2,1,2,1,4,0,3,2
Mushaka,2,2,2,2,2,2,2,1,2,1,0,4,2,2
Vyaghra,1,1,1,1,1,1,1,2,1,1,3,2,4,0
Go,2,3,1,1,3,2,2,1,2,1,2,2,0,4
''';

const List<String> mmN = [
  'Ashvini', 'Bharani', 'Krittika', 'Rohini', 'Mrigashira', 'Ardra', //
  'Punarvasu', 'Pushya', 'Ashlesha', 'Magha', 'PurvaPhalguni',
  'UttaraPhalguni', 'Hasta', 'Chitra', 'Swati', 'Vishakha', 'Anuradha',
  'Jyeshtha', 'Mula', 'PurvaAshadha', 'UttaraAshadha', 'Shravana',
  'Dhanishtha', 'Shatabhisha', 'PurvaBhadrapada', 'UttaraBhadrapada',
  'Revati',
];

/// Rashi names (Python `R`).
const List<String> mmR = [
  'Mesha', 'Vrishabha', 'Mithuna', 'Karka', 'Simha', 'Kanya', 'Tula', //
  'Vrischika', 'Dhanu', 'Makara', 'Kumbha', 'Mina',
];
const List<String> _lord = [
  'Ma', 'Ve', 'Me', 'Mo', 'Su', 'Me', 'Ve', 'Ma', 'Ju', 'Sa', 'Sa', 'Ju', //
];
const List<String> _p7 = ['Su', 'Mo', 'Ma', 'Me', 'Ju', 'Ve', 'Sa'];
const List<String> _y14 = [
  'Ashva', 'Mahisha', 'Simha', 'Gaja', 'Mesha', 'Vanara', 'Nakula', //
  'Sarpa', 'Mriga', 'Shvana', 'Marjara', 'Mushaka', 'Vyaghra', 'Go',
];

List<List<String>> _rcsv(String text) => [
      for (final line in text.split('\n'))
        if (line.isNotEmpty) line.split(','),
    ];

// Python Fraction(str) for the plain integers and decimals in the tables.
PyFraction _fracStr(String s) {
  final t = s.trim();
  final dot = t.indexOf('.');
  if (dot < 0) return PyFraction(BigInt.parse(t));
  final digits = t.substring(0, dot) + t.substring(dot + 1);
  return PyFraction(
    BigInt.parse(digits),
    BigInt.from(10).pow(t.length - dot - 1),
  );
}

final Map<String, List<String>> _nak = {
  for (final r in _rcsv(_csvNakshatraAttributes).skip(1)) r[1]: r,
};
final Map<String, String> _gana = {for (final n in mmN) n: _nak[n]![2]};
final Map<String, String> _yoni = {for (final n in mmN) n: _nak[n]![3]};
final Map<String, String> _nadi3 = {for (final n in mmN) n: _nak[n]![5]};
final Map<String, String> _rajju5 = {for (final n in mmN) n: _nak[n]![6]};
final Map<String, List<String>> _ras = {
  for (final r in _rcsv(_csvRashiAttributes).skip(1)) r[0]: r,
};
final Map<String, String> _varnaMc = {for (final r in mmR) r: _ras[r]![2]};
final Map<String, String> _varnaRaman = {for (final r in mmR) r: _ras[r]![3]};
final Map<String, String> _vashyaClassMc = {
  for (final r in mmR) r: _ras[r]![4],
};

typedef _Grid = Map<String, Map<String, PyFraction>>;

_Grid _grid(String text) {
  final rows = _rcsv(text);
  final cols = rows[0].sublist(1);
  return {
    for (final row in rows.skip(1))
      row[0]: {
        for (var i = 0; i < cols.length; i++) cols[i]: _fracStr(row[i + 1]),
      },
  };
}

final _Grid _yoni14Transcribed = _grid(_csvYoni14x14Maniprabha);
final _Grid _gm7Dm = _grid(_csvGrahamaitri7x7DaivajnaManohara);
final _Grid _gm7Mp = _grid(_csvGrahamaitri7x7Maniprabha);

// Yoni scan re-read: the Ashva row / Simha column cell reads 1.
final _Grid _yoni14Scan = () {
  final t = {
    for (final e in _yoni14Transcribed.entries) e.key: {...e.value}
  };
  t['Ashva']!['Simha'] = PyFraction.fromInt(1);
  return t;
}();
final Map<(String, String), PyFraction> _yoniOwnerOverrides = {
  ('Mahisha', 'Gaja'): PyFraction.fromInt(2),
  ('Gaja', 'Mahisha'): PyFraction.fromInt(2),
};

_Grid _forceSymmetry(_Grid t, [String mode = 'USE_HIGHER']) {
  final out = {
    for (final e in t.entries) e.key: {...e.value}
  };
  for (final a in _y14) {
    for (final b in _y14) {
      final ov = _yoniOwnerOverrides[(a, b)];
      if (ov != null) {
        out[a]![b] = ov;
      } else {
        final x = t[a]![b]!;
        final y = t[b]![a]!;
        // Python max()/min() keep the first argument on a tie.
        out[a]![b] = mode == 'USE_HIGHER' ? (y > x ? y : x) : (y < x ? y : x);
      }
    }
  }
  return out;
}

const List<(String, String)> _yoniAsymCells = [
  ('Ashva', 'Simha'),
  ('Ashva', 'Mesha'),
  ('Ashva', 'Sarpa'),
  ('Mahisha', 'Gaja'),
];

typedef _Fr = Map<String, Map<String, List<String>>>;

const _Fr _frMc = {
  'Su': {
    'F': ['Ma', 'Ju', 'Mo'],
    'E': ['Ve', 'Sa']
  },
  'Mo': {
    'F': ['Me', 'Su'],
    'E': []
  },
  'Ma': {
    'F': ['Mo', 'Ju', 'Su'],
    'E': ['Me']
  },
  'Me': {
    'F': ['Ve', 'Su'],
    'E': ['Mo']
  },
  'Ju': {
    'F': ['Su', 'Ma', 'Mo'],
    'E': ['Me', 'Ve']
  },
  'Ve': {
    'F': ['Me', 'Sa'],
    'E': ['Mo', 'Su']
  },
  'Sa': {
    'F': ['Ve', 'Me'],
    'E': ['Mo', 'Su', 'Ma']
  },
};
const _Fr _frKp = {
  'Ma': {
    'F': ['Me', 'Ve'],
    'E': ['Su', 'Mo', 'Ju', 'Sa']
  },
  'Ve': {
    'F': ['Ma', 'Me', 'Ju', 'Sa'],
    'E': ['Su', 'Mo']
  },
  'Me': {
    'F': ['Mo', 'Ma', 'Ju', 'Ve', 'Sa'],
    'E': ['Su']
  },
  'Mo': {
    'F': ['Me', 'Ju'],
    'E': []
  },
  'Su': {
    'F': ['Ju'],
    'E': ['Mo', 'Ma', 'Me', 'Ve', 'Sa']
  },
  'Ju': {
    'F': ['Su', 'Mo', 'Me', 'Ve', 'Sa'],
    'E': ['Ma']
  },
  'Sa': {
    'F': [],
    'E': ['Ju']
  },
};
const Map<String, List<String>> _frPm19 = {
  'Su': ['Ju'],
  'Mo': ['Me', 'Ju'],
  'Ma': ['Me', 'Ve'],
  'Me': ['Mo', 'Ma', 'Ju', 'Ve', 'Sa'],
  'Ju': ['Su', 'Mo', 'Me', 'Sa'],
  'Ve': ['Ma', 'Me', 'Ju', 'Sa'],
  'Sa': ['Me', 'Ju', 'Ve'],
};

String _rel(_Fr table, String a, String b) {
  if (table[a]!['F']!.contains(b)) return 'F';
  if (table[a]!['E']!.contains(b)) return 'E';
  return 'N';
}

PyFraction _gmPoints(String scheme, String boyLord, String girlLord) {
  if (scheme == 'DAIVAJNA_MANOHARA') return _gm7Dm[girlLord]![boyLord]!;
  if (scheme == 'MANIPRABHA_TABLE') return _gm7Mp[girlLord]![boyLord]!;
  if (boyLord == girlLord) return PyFraction.fromInt(5);
  final ks = [_rel(_frMc, girlLord, boyLord), _rel(_frMc, boyLord, girlLord)]
    ..sort((a, b) => 'FNE'.indexOf(a).compareTo('FNE'.indexOf(b)));
  return PyFraction.fromInt(
    const {'FF': 5, 'FN': 4, 'NN': 3, 'FE': 2, 'NE': 0, 'EE': 0}[ks.join()]!,
  );
}

const Map<(String, String), int> _ganaPts = {
  ('Deva', 'Deva'): 6,
  ('Deva', 'Manushya'): 4,
  ('Deva', 'Rakshasa'): 2,
  ('Manushya', 'Deva'): 5,
  ('Manushya', 'Manushya'): 6,
  ('Manushya', 'Rakshasa'): 1,
  ('Rakshasa', 'Deva'): 0,
  ('Rakshasa', 'Manushya'): 0,
  ('Rakshasa', 'Rakshasa'): 6,
};

final PyFraction _half = PyFraction.fromInt(1, 2);

// Values are int, or Fraction(1, 2) for the Nara/Jalachara cells.
final Map<(String, String), Object> _vashyaPts = {
  ('Nara', 'Nara'): 2,
  ('Nara', 'Chatushpada'): 1,
  ('Nara', 'Jalachara'): _half,
  ('Nara', 'Keeta'): 1,
  ('Chatushpada', 'Nara'): 1,
  ('Chatushpada', 'Chatushpada'): 2,
  ('Chatushpada', 'Jalachara'): 1,
  ('Chatushpada', 'Keeta'): 0,
  ('Jalachara', 'Nara'): _half,
  ('Jalachara', 'Chatushpada'): 1,
  ('Jalachara', 'Jalachara'): 2,
  ('Jalachara', 'Keeta'): 1,
  ('Keeta', 'Nara'): 1,
  ('Keeta', 'Chatushpada'): 0,
  ('Keeta', 'Jalachara'): 1,
  ('Keeta', 'Keeta'): 2,
};
const List<String> _varnaOrder = [
  'Brahmana',
  'Kshatriya',
  'Vaishya',
  'Shudra',
];
const Map<String, String> _planetVarnaMp = {
  'Ju': 'Brahmana',
  'Ve': 'Brahmana',
  'Su': 'Kshatriya',
  'Ma': 'Kshatriya',
  'Mo': 'Vaishya',
  'Me': 'Shudra',
  'Sa': 'Chandala',
};

int _gpada(int n, int p) => (n - 1) * 4 + p;
int _rashiOf(int n, int p) => pyIntFloorDiv(_gpada(n, p) - 1, 9) + 1;
int _navamshaOf(int n, int p) => pyIntMod(_gpada(n, p) - 1, 12) + 1;
int _countIncl(int a, int b, int m) => pyIntMod(b - a, m) + 1;
int _padasInRashi(int n, int p) {
  final r = _rashiOf(n, p);
  var c = 0;
  for (var q = 1; q < 5; q++) {
    if (_rashiOf(n, q) == r) c++;
  }
  return c;
}

bool _isAbhijit(int n, int p) => (n == 21 && p == 4) || (n == 22 && p == 1);

int _zigzag(int k, int periodLen) {
  final pos = pyIntMod(k, 2 * periodLen);
  return pos < periodLen ? pos + 1 : 2 * periodLen - pos;
}

final List<String> _stars28FromKrittika = [
  ...mmN.sublist(2, 21),
  'Abhijit',
  ...mmN.sublist(21),
  ...mmN.sublist(0, 2),
];

int _nadi4(int n, int p) {
  final name = _isAbhijit(n, p) ? 'Abhijit' : mmN[n - 1];
  return _zigzag(_stars28FromKrittika.indexOf(name), 4);
}

int _nadi5(int n, int p, bool includeAbhijit) {
  final lst = includeAbhijit
      ? [
          ...mmN.sublist(4, 21),
          'Abhijit',
          ...mmN.sublist(21),
          ...mmN.sublist(0, 4),
        ]
      : [...mmN.sublist(4), ...mmN.sublist(0, 4)];
  final name = (includeAbhijit && _isAbhijit(n, p)) ? 'Abhijit' : mmN[n - 1];
  return _zigzag(lst.indexOf(name), 5);
}

const List<String> _padaNadiSeq = [
  'Vata',
  'Pitta',
  'Shleshma',
  'Shleshma',
  'Pitta',
  'Vata',
];

String _padaNadi(int n, int p) => _padaNadiSeq[pyIntMod(_gpada(n, p) - 1, 6)];

// Tables copied from engine.py (values generated from the module).
const _kpVasya = {
  'Mesha': ['Simha', 'Vrischika'],
  'Vrishabha': ['Karka', 'Simha'],
  'Mithuna': ['Kanya'],
  'Karka': ['Vrischika', 'Dhanu'],
  'Simha': ['Tula'],
  'Kanya': ['Mithuna', 'Mina'],
  'Tula': ['Makara'],
  'Vrischika': ['Kanya', 'Karka'],
  'Dhanu': ['Mina'],
  'Makara': ['Kumbha', 'Mesha'],
  'Kumbha': ['Mesha'],
  'Mina': ['Makara']
};
const _pmVasya = {
  'Mesha': ['Simha', 'Vrischika'],
  'Vrishabha': ['Karka', 'Tula'],
  'Mithuna': ['Kanya'],
  'Karka': ['Vrischika', 'Dhanu'],
  'Simha': ['Tula'],
  'Kanya': ['Mithuna', 'Mina'],
  'Tula': ['Kanya', 'Makara'],
  'Vrischika': ['Karka'],
  'Dhanu': ['Mina'],
  'Makara': ['Mesha', 'Kumbha'],
  'Kumbha': ['Makara'],
  'Mina': ['Makara']
};
const _kpYoniHostile = [
  ('Vanara', 'Mesha'),
  ('Mriga', 'Gaja'),
  ('Ashva', 'Mahisha'),
  ('Go', 'Vyaghra'),
  ('Mushaka', 'Marjara'),
  ('Sarpa', 'Mushaka'),
  ('Sarpa', 'Nakula'),
  ('Shvana', 'Mriga')
];
const _ramanYoniHostile = [
  ('Go', 'Vyaghra'),
  ('Gaja', 'Simha'),
  ('Ashva', 'Mahisha'),
  ('Shvana', 'Mriga'),
  ('Sarpa', 'Nakula'),
  ('Vanara', 'Marjara'),
  ('Marjara', 'Mushaka')
];
const _mcMahavaira = [
  ('Ashva', 'Mahisha'),
  ('Simha', 'Gaja'),
  ('Mesha', 'Vanara'),
  ('Nakula', 'Sarpa'),
  ('Mriga', 'Shvana'),
  ('Marjara', 'Mushaka'),
  ('Vyaghra', 'Go')
];
const _naradaYoniVaira = [
  ('Nakula', 'Sarpa'),
  ('Mesha', 'Vanara'),
  ('Simha', 'Gaja'),
  ('Go', 'Vyaghra'),
  ('Mushaka', 'Marjara'),
  ('Mahisha', 'Ashva')
];
const _vedhaPairs = [
  ('Ashvini', 'Jyeshtha'),
  ('Bharani', 'Anuradha'),
  ('Krittika', 'Vishakha'),
  ('Rohini', 'Swati'),
  ('Ardra', 'Shravana'),
  ('Punarvasu', 'UttaraAshadha'),
  ('Pushya', 'PurvaAshadha'),
  ('Ashlesha', 'Mula'),
  ('Magha', 'Revati'),
  ('PurvaPhalguni', 'UttaraBhadrapada'),
  ('UttaraPhalguni', 'PurvaBhadrapada'),
  ('Hasta', 'Shatabhisha')
];
const _vedhaTriple = ['Mrigashira', 'Chitra', 'Dhanishtha'];
const _mahendraCounts = [4, 7, 10, 13, 16, 19, 22, 25];
const _kpDinaGoodTaras = [2, 4, 6, 8];
const _kpDinaBadTaras = [3, 5, 7];
const _kpParyaya2BadPadas = {3: 1, 5: 4, 7: 3};
const _kpBadPairs = [
  ('Krittika', 'Ashlesha'),
  ('Ashlesha', 'Swati'),
  ('Chitra', 'PurvaAshadha'),
  ('Anuradha', 'Dhanishtha'),
  ('Dhanishtha', 'Bharani'),
  ('Shatabhisha', 'Krittika')
];
const _kpGoodPairs = [
  ('Ardra', 'UttaraPhalguni'),
  ('PurvaPhalguni', 'Anuradha'),
  ('Chitra', 'Pushya'),
  ('Punarvasu', 'Hasta')
];
const _kpSameStarExcellent = [
  'Rohini',
  'Ardra',
  'Magha',
  'Hasta',
  'Vishakha',
  'Shravana',
  'UttaraBhadrapada',
  'Revati'
];
const _kpSameStarAvoid = [
  'Bharani',
  'Ashlesha',
  'Swati',
  'Jyeshtha',
  'Mula',
  'Dhanishtha',
  'Shatabhisha',
  'PurvaBhadrapada'
];
const _jyotirnibandhaSameStarOk = [
  'Rohini',
  'Ardra',
  'Magha',
  'Vishakha',
  'Pushya',
  'Shravana',
  'Revati',
  'UttaraPhalguni',
  'UttaraAshadha',
  'UttaraBhadrapada'
];
const _pmSameStarForbidden = [
  'Jyeshtha',
  'Mula',
  'PurvaAshadha',
  'Pushya',
  'Ashlesha',
  'Magha',
  'Hasta',
  'Rohini',
  'Dhanishtha',
  'Shatabhisha',
  'Ardra',
  'Bharani'
];
const _bhakootInimical17 = [('Makara', 'Karka'), ('Simha', 'Kumbha')];
const _bhakootInimical410 = [
  ('Tula', 'Makara'),
  ('Simha', 'Vrishabha'),
  ('Karka', 'Mesha'),
  ('Mina', 'Mithuna'),
  ('Kanya', 'Dhanu'),
  ('Vrischika', 'Kumbha')
];
const _mitraShadashtaka = [
  ('Karka', 'Mesha'),
  ('Vrishabha', 'Tula'),
  ('Karka', 'Dhanu'),
  ('Mina', 'Simha'),
  ('Makara', 'Mithuna'),
  ('Kanya', 'Kumbha')
];
const _kpRasi6GoodPairs = [
  ('Mesha', 'Kanya'),
  ('Dhanu', 'Vrishabha'),
  ('Tula', 'Mina'),
  ('Kumbha', 'Karka'),
  ('Simha', 'Makara'),
  ('Mithuna', 'Vrischika')
];
const _pmSex31 = {
  'Ashvini': 'M',
  'Bharani': 'F',
  'Krittika': 'F',
  'Rohini': 'M',
  'Mrigashira': 'E',
  'Ardra': 'F',
  'Punarvasu': 'M',
  'Pushya': 'M',
  'Ashlesha': 'F',
  'Magha': 'F',
  'PurvaPhalguni': 'F',
  'UttaraPhalguni': 'F',
  'Hasta': 'M',
  'Chitra': 'F',
  'Swati': 'F',
  'Vishakha': 'F',
  'Anuradha': 'M',
  'Jyeshtha': 'F',
  'Mula': 'E',
  'PurvaAshadha': 'F',
  'UttaraAshadha': 'F',
  'Shravana': 'M',
  'Dhanishtha': 'F',
  'Shatabhisha': 'E',
  'PurvaBhadrapada': 'M',
  'UttaraBhadrapada': 'M',
  'Revati': 'F'
};
const _pmVarnaStar = {
  'Ashvini': 'Brahmana',
  'Bharani': 'Kshatriya',
  'Krittika': 'Vaishya',
  'Rohini': 'Shudra',
  'Mrigashira': 'Anuloma',
  'Ardra': 'Pratiloma',
  'Punarvasu': 'Brahmana',
  'Pushya': 'Kshatriya',
  'Ashlesha': 'Vaishya',
  'Magha': 'Shudra',
  'PurvaPhalguni': 'Anuloma',
  'UttaraPhalguni': 'Pratiloma',
  'Hasta': 'Brahmana',
  'Chitra': 'Kshatriya',
  'Swati': 'Vaishya',
  'Vishakha': 'Shudra',
  'Anuradha': 'Anuloma',
  'Jyeshtha': 'Pratiloma',
  'Mula': 'Brahmana',
  'PurvaAshadha': 'Kshatriya',
  'UttaraAshadha': 'Vaishya',
  'Shravana': 'Shudra',
  'Dhanishtha': 'Anuloma',
  'Shatabhisha': 'Pratiloma',
  'PurvaBhadrapada': 'Brahmana',
  'UttaraBhadrapada': 'Kshatriya',
  'Revati': 'Vaishya'
};
const _pmPakshi = {
  'Ashvini': 'Bharandha',
  'Bharani': 'Bharandha',
  'Krittika': 'Bharandha',
  'Rohini': 'Bharandha',
  'Mrigashira': 'Bharandha',
  'Ardra': 'Pingala',
  'Punarvasu': 'Pingala',
  'Pushya': 'Pingala',
  'Ashlesha': 'Pingala',
  'Magha': 'Pingala',
  'PurvaPhalguni': 'Pingala',
  'UttaraPhalguni': 'Kaka',
  'Hasta': 'Kaka',
  'Chitra': 'Kaka',
  'Swati': 'Kaka',
  'Vishakha': 'Kaka',
  'Anuradha': 'Kaka',
  'Jyeshtha': 'Kukkuta',
  'Mula': 'Kukkuta',
  'PurvaAshadha': 'Kukkuta',
  'UttaraAshadha': 'Kukkuta',
  'Shravana': 'Kukkuta',
  'Dhanishtha': 'Mayura',
  'Shatabhisha': 'Mayura',
  'PurvaBhadrapada': 'Mayura',
  'UttaraBhadrapada': 'Mayura',
  'Revati': 'Mayura'
};
const _pmBhuta = {
  'Ashvini': 'Prithvi',
  'Bharani': 'Prithvi',
  'Krittika': 'Prithvi',
  'Rohini': 'Prithvi',
  'Mrigashira': 'Prithvi',
  'Ardra': 'Jala',
  'Punarvasu': 'Jala',
  'Pushya': 'Jala',
  'Ashlesha': 'Jala',
  'Magha': 'Jala',
  'PurvaPhalguni': 'Jala',
  'UttaraPhalguni': 'Teja',
  'Hasta': 'Teja',
  'Chitra': 'Teja',
  'Swati': 'Teja',
  'Vishakha': 'Teja',
  'Anuradha': 'Vayu',
  'Jyeshtha': 'Vayu',
  'Mula': 'Vayu',
  'PurvaAshadha': 'Vayu',
  'UttaraAshadha': 'Vayu',
  'Shravana': 'Vayu',
  'Dhanishtha': 'Akasha',
  'Shatabhisha': 'Akasha',
  'PurvaBhadrapada': 'Akasha',
  'UttaraBhadrapada': 'Akasha',
  'Revati': 'Akasha'
};
const _kujaHouses = {
  'MC_PIYUSHADHARA_LAGNA_VERSE': [1, 12, 4, 7, 8],
  'KERALA_RAMAN_DHANA_VERSE': [2, 12, 4, 7, 8]
};
const _kujaSignExempt = {
  2: ['Mithuna', 'Kanya'],
  12: ['Vrishabha', 'Tula'],
  4: ['Mesha', 'Vrischika'],
  7: ['Makara', 'Karka'],
  8: ['Dhanu', 'Mina']
};
const _kujaAbsoluteExemptSigns = ['Kumbha', 'Simha'];
const _kujaReferenceStrength = {'LAGNA': 1, 'MOON': 2, 'VENUS': 3};
const _cancellationTiers = [
  ('NADI_CANCELLED_MC_6_36', 'T0', 'R-AK-22 MC 6.36'),
  (
    'NADI_CANCELLED_RAJAKOOTA',
    'T2',
    'R-AK-24 rajakoota verse via Maniprabha p184-185'
  ),
  (
    'BHAKOOT_CANCELLED_MC_6_32',
    'T0',
    'R-AK-25 MC 6.32 (nadi-clean via MC 6.36 = owner D-1, T1)'
  ),
  ('BHAKOOT_CANCELLED_GARGA', 'T0', 'R-AK-26 Garga'),
  ('BHAKOOT_CANCELLED_NARADA', 'T0', 'R-AK-26b Narada Samhita 29.131'),
  ('GANA_CANCELLED_MC_6_36', 'T0', 'R-AK-22 MC 6.36'),
  ('GANA_CANCELLED_GARGA', 'T0', 'R-AK-30 Garga'),
  ('GANA_CANCELLED_MC_6_33', 'T0 rule / T4 join', 'R-AK-29 MC 6.33'),
  ('GANA_CANCELLED_ATRI', 'T0', 'R-AK-31 Atri'),
  ('YONI_CANCELLED_P264', 'T0 rule / T1 op.', 'R-AK-32 Piyushadhara p264'),
  ('GM_CANCELLED_VASISHTHA', 'T0', 'R-AK-33 Vasishtha'),
  ('GM_CANCELLED_MC_6_33', 'T0', 'R-AK-28 MC 6.33'),
  ('TARA_CANCELLED_MC_6_36', 'T2', 'R-AK-23 Piyushadhara p277'),
  ('MITRA_SHADASHTAKA', 'T2', 'R-AK-15 Jaganmohana via p268'),
  ('VARNA_LORD_EXCEPTION_APPLIED', 'T0', 'R-AK-05 Maniprabha p175'),
  ('LOW_SCORE_PARIHARA_OVERRIDE', 'T2', 'R-AK-36 Maniprabha p190 mantavya'),
  ('KP_EXCEPTION', 'T0', 'R-DK-12 Kalaprakasika p76'),
  ('RAMAN_', 'T0 / T4 truncated', 'R-DK-13 Raman Muhurtha p93'),
  ('DK_GANA_14_EXCEPTION', 'T0', 'R-DK-03 Kalaprakasika p72'),
  ('KUJA_SIGN_EXCEPTION', 'T0', 'R-KJ-03 Raman Muhurtha p99-100'),
  ('KUJA_CANCELLED_CONJUNCTION', 'T0', 'R-KJ-04 Raman Muhurtha p100'),
  ('KUJA_CANCELLED_MUTUAL', 'T0', 'R-KJ-05 Raman Muhurtha p99'),
  ('KUJA_CANCELLED_BENEFIC_ASPECT', 'T2', 'R-KJ-06 SECONDARY web article'),
  ('PM_CHITTA_OVERRIDE', 'T0', 'R-PM-21 PM XXI.54-55'),
  ('PM_GANA_EXCEPTION_XXI_34', 'T0', 'R-PM-12 PM XXI.34')
];

/// Python DEFAULT_CONFIG.
const Map<String, Object?> mmDefaultConfig = {
  'MODE': 'ALL',
  'VARNA_SCHEME': 'MC_6_22',
  'VARNA_LORD_EXCEPTION': true,
  'VASHYA_SCHEME': 'MC_MANIPRABHA_4X4',
  'GRAHA_MAITRI_SCHEME': 'DAIVAJNA_MANOHARA',
  'YONI_CELL_POLICY': 'SCAN_REREAD',
  'YONI_FORCE_SYMMETRY': 'USE_HIGHER',
  'NADI_REGION': 'SARVADESHA_3',
  'NADI_COMBINATION': 'ADDITIONAL',
  'NADI5_INCLUDE_ABHIJIT': false,
  'NADI_GODAVARI_SOUTH': false,
  'NADI_PADA_FALLBACK': false,
  'NADI_DOSHA_IS_VETO': true,
  'NADI_CANCELLED_COUNTS_AS_CLEAN': true,
  'RAJAKOOTA_CANCELS_NADI': true,
  'BHAKOOT_SUBVARIANT': 'MC_6_31',
  'BHAKOOT_INIMICAL_PAIRS_BAD': false,
  'MITRA_SHADASHTAKA_GOOD': true,
  'BHAKOOT_PARIHARA_SCHEME': 'ARSHA_ANY',
  'BHAKOOT_LORD_FRIENDSHIP_TEST': 'MUTUAL_FRIENDS',
  'REQUIRE_BHAKOOT_OR_GRAHAMAITRI': true,
  'GANA_CANCELLATIONS': <Object?>['GARGA', 'MC_6_33', 'MC_6_36', 'ATRI'],
  'MC_6_33_GANA_JOIN': 'OR',
  'YONI_CANCELLATION': true,
  'GM_CANCELLATIONS': <Object?>['VASISHTHA_NAVAMSHA', 'MC_6_33_BHAKOOT'],
  'TARA_VOID_MC_6_36': true,
  'CANCELLATION_RESTORES_POINTS': false,
  'SAME_STAR_LIST': 'NONE',
  'THRESHOLD_SCHEME': 'MANIPRABHA_BANDS',
  'LOW_SCORE_PARIHARA_OVERRIDE': true,
  'DK_STREE_DEERGHA': 9,
  'DK_DINA_TARA_1_9_PASS': true,
  'DK_YONI_HOSTILE_LIST': 'NARADA',
  'DK_FRIENDSHIP': 'MC_6_27',
  'DK_LORD_FRIEND_TEST': 'MUTUAL_FRIENDS',
  'DK_GANA_14_EXCEPTION': true,
  'DK_KP_EXCEPTION': true,
  'DK_RAMAN_ANTIDOTES': true,
  'DK_RAJJU_DINA_MANDATORY': false,
  'DK_MIN_AGREEMENTS': 5,
  'KUJA_HOUSE_SCHEME': 'MC_PIYUSHADHARA_LAGNA_VERSE',
  'KUJA_REFERENCES': <Object?>['LAGNA'],
  'KUJA_SIGN_EXCEPTIONS': true,
  'KUJA_CONJUNCTION_CANCEL': true,
  'KUJA_MUTUAL_CANCEL': true,
  'KUJA_BENEFIC_ASPECT_CANCEL': true,
  'PM_STREE_DEERGHA': 9,
  'PM_DINA_COUNT_MODE': 'TARA_CYCLE',
  'PM_RASI_AUTHORITY': 'BRIHASPATI_XXI_7',
  'PM_FRIENDSHIP': 'MC_6_27',
  'PM_BHUTA_SCHEME': 'XXI_47',
  'PM_CHITTA_OVERRIDE': true,
  'PM_RINA_59_CHOLA_ONLY': true,
  'CANCELLATIONS_IMPLICIT': true
};
// Choices; the boolean options are the ones listed in _boolKeys.
const Map<String, List<Object?>> _configChoices = {
  'MODE': <Object?>['ALL', 'ASHTAKOOTA', 'DASHAKOOTA', 'KUJA', 'PRASNA_MARGA'],
  'VARNA_SCHEME': <Object?>['MC_6_22', 'RAMAN_KALAPRAKASIKA'],
  'VARNA_LORD_EXCEPTION': <Object?>[true, false],
  'VASHYA_SCHEME': <Object?>['MC_MANIPRABHA_4X4', 'MODERN_SPLIT'],
  'GRAHA_MAITRI_SCHEME': <Object?>[
    'DAIVAJNA_MANOHARA',
    'MANIPRABHA_TABLE',
    'MANIPRABHA_GLOSS'
  ],
  'YONI_CELL_POLICY': <Object?>[
    'AS_TRANSCRIBED',
    'SCAN_REREAD',
    'OWNER_DECISION_REQUIRED'
  ],
  'YONI_FORCE_SYMMETRY': <Object?>['USE_HIGHER', 'USE_LOWER', 'OFF'],
  'NADI_REGION': <Object?>['SARVADESHA_3', 'AHALYA_4', 'PANCHALA_5'],
  'NADI_COMBINATION': <Object?>['ADDITIONAL', 'REPLACE'],
  'NADI5_INCLUDE_ABHIJIT': <Object?>[true, false],
  'NADI_GODAVARI_SOUTH': <Object?>[true, false],
  'NADI_PADA_FALLBACK': <Object?>[true, false],
  'NADI_DOSHA_IS_VETO': <Object?>[true, false],
  'NADI_CANCELLED_COUNTS_AS_CLEAN': <Object?>[true, false],
  'RAJAKOOTA_CANCELS_NADI': <Object?>[true, false],
  'BHAKOOT_SUBVARIANT': <Object?>['MC_6_31', 'JYOTIHPRAKASHA'],
  'BHAKOOT_INIMICAL_PAIRS_BAD': <Object?>[true, false],
  'MITRA_SHADASHTAKA_GOOD': <Object?>[true, false],
  'BHAKOOT_PARIHARA_SCHEME': <Object?>[
    'ARSHA_ANY',
    'GARGA_COUNT',
    'NARADA_LORDS',
    'MC_6_32_ANY',
    'NONE'
  ],
  'BHAKOOT_LORD_FRIENDSHIP_TEST': <Object?>[
    'MUTUAL_FRIENDS',
    'ONE_FRIEND_NO_ENEMY'
  ],
  'REQUIRE_BHAKOOT_OR_GRAHAMAITRI': <Object?>[true, false],
  'MC_6_33_GANA_JOIN': <Object?>['AND', 'OR'],
  'YONI_CANCELLATION': <Object?>[true, false],
  'TARA_VOID_MC_6_36': <Object?>[true, false],
  'CANCELLATION_RESTORES_POINTS': <Object?>[true, false],
  'SAME_STAR_LIST': <Object?>['NONE', 'JYOTIRNIBANDHA', 'PRASNA_MARGA_XXI_15'],
  'THRESHOLD_SCHEME': <Object?>['MANIPRABHA_BANDS', 'MORE_THAN_HALF_18'],
  'LOW_SCORE_PARIHARA_OVERRIDE': <Object?>[true, false],
  'DK_STREE_DEERGHA': <Object?>[9, 13, 7, 15],
  'DK_DINA_TARA_1_9_PASS': <Object?>[true, false],
  'DK_YONI_HOSTILE_LIST': <Object?>[
    'NARADA',
    'KALAPRAKASIKA',
    'RAMAN',
    'MC_MAHAVAIRA'
  ],
  'DK_FRIENDSHIP': <Object?>['KALAPRAKASIKA', 'PM_XXI_19', 'MC_6_27'],
  'DK_LORD_FRIEND_TEST': <Object?>['MUTUAL_FRIENDS', 'EITHER_FRIEND'],
  'DK_GANA_14_EXCEPTION': <Object?>[true, false],
  'DK_KP_EXCEPTION': <Object?>[true, false],
  'DK_RAMAN_ANTIDOTES': <Object?>[true, false],
  'DK_RAJJU_DINA_MANDATORY': <Object?>[true, false],
  'DK_MIN_AGREEMENTS': <Object?>[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  'KUJA_HOUSE_SCHEME': <Object?>[
    'MC_PIYUSHADHARA_LAGNA_VERSE',
    'KERALA_RAMAN_DHANA_VERSE'
  ],
  'KUJA_SIGN_EXCEPTIONS': <Object?>[true, false],
  'KUJA_CONJUNCTION_CANCEL': <Object?>[true, false],
  'KUJA_MUTUAL_CANCEL': <Object?>[true, false],
  'KUJA_BENEFIC_ASPECT_CANCEL': <Object?>[true, false],
  'PM_STREE_DEERGHA': <Object?>[9, 15],
  'PM_DINA_COUNT_MODE': <Object?>['TARA_CYCLE', 'ABSOLUTE'],
  'PM_RASI_AUTHORITY': <Object?>[
    'BRIHASPATI_XXI_7',
    'SARVASIDDHI',
    'MUHURTA_SANGRAHA',
    'XXI_10'
  ],
  'PM_FRIENDSHIP': <Object?>['PM_XXI_19', 'MC_6_27'],
  'PM_BHUTA_SCHEME': <Object?>['XXI_47'],
  'PM_CHITTA_OVERRIDE': <Object?>[true, false],
  'PM_RINA_59_CHOLA_ONLY': <Object?>[true, false],
  'CANCELLATIONS_IMPLICIT': <Object?>[true, false]
};
const Set<String> _boolKeys = {
  'VARNA_LORD_EXCEPTION',
  'NADI5_INCLUDE_ABHIJIT',
  'NADI_GODAVARI_SOUTH',
  'NADI_PADA_FALLBACK',
  'NADI_DOSHA_IS_VETO',
  'NADI_CANCELLED_COUNTS_AS_CLEAN',
  'RAJAKOOTA_CANCELS_NADI',
  'BHAKOOT_INIMICAL_PAIRS_BAD',
  'MITRA_SHADASHTAKA_GOOD',
  'REQUIRE_BHAKOOT_OR_GRAHAMAITRI',
  'YONI_CANCELLATION',
  'TARA_VOID_MC_6_36',
  'CANCELLATION_RESTORES_POINTS',
  'LOW_SCORE_PARIHARA_OVERRIDE',
  'DK_DINA_TARA_1_9_PASS',
  'DK_GANA_14_EXCEPTION',
  'DK_KP_EXCEPTION',
  'DK_RAMAN_ANTIDOTES',
  'DK_RAJJU_DINA_MANDATORY',
  'KUJA_SIGN_EXCEPTIONS',
  'KUJA_CONJUNCTION_CANCEL',
  'KUJA_MUTUAL_CANCEL',
  'KUJA_BENEFIC_ASPECT_CANCEL',
  'PM_CHITTA_OVERRIDE',
  'PM_RINA_59_CHOLA_ONLY',
  'CANCELLATIONS_IMPLICIT'
};
const Map<String, List<String>> _configSubsets = {
  'GANA_CANCELLATIONS': ['GARGA', 'MC_6_33', 'MC_6_36', 'ATRI'],
  'GM_CANCELLATIONS': ['VASISHTHA_NAVAMSHA', 'MC_6_33_BHAKOOT'],
  'KUJA_REFERENCES': ['LAGNA', 'MOON', 'VENUS']
};
const Map<String, Object?> _cancellationKeysWith = {
  'CANCELLATIONS_IMPLICIT': true,
  'VARNA_LORD_EXCEPTION': true,
  'NADI_CANCELLED_COUNTS_AS_CLEAN': true,
  'RAJAKOOTA_CANCELS_NADI': true,
  'MITRA_SHADASHTAKA_GOOD': true,
  'GANA_CANCELLATIONS': <Object?>['MC_6_36', 'GARGA', 'MC_6_33', 'ATRI'],
  'YONI_CANCELLATION': true,
  'GM_CANCELLATIONS': <Object?>['VASISHTHA_NAVAMSHA', 'MC_6_33_BHAKOOT'],
  'TARA_VOID_MC_6_36': true,
  'LOW_SCORE_PARIHARA_OVERRIDE': true,
  'DK_GANA_14_EXCEPTION': true,
  'DK_KP_EXCEPTION': true,
  'DK_RAMAN_ANTIDOTES': true,
  'KUJA_SIGN_EXCEPTIONS': true,
  'KUJA_CONJUNCTION_CANCEL': true,
  'KUJA_MUTUAL_CANCEL': true,
  'KUJA_BENEFIC_ASPECT_CANCEL': true,
  'PM_CHITTA_OVERRIDE': true
};
const Map<String, Object?> _cancellationKeysWithout = {
  'CANCELLATIONS_IMPLICIT': false,
  'VARNA_LORD_EXCEPTION': false,
  'NADI_CANCELLED_COUNTS_AS_CLEAN': false,
  'RAJAKOOTA_CANCELS_NADI': false,
  'MITRA_SHADASHTAKA_GOOD': false,
  'GANA_CANCELLATIONS': <Object?>[],
  'YONI_CANCELLATION': false,
  'GM_CANCELLATIONS': <Object?>[],
  'TARA_VOID_MC_6_36': false,
  'LOW_SCORE_PARIHARA_OVERRIDE': false,
  'DK_GANA_14_EXCEPTION': false,
  'DK_KP_EXCEPTION': false,
  'DK_RAMAN_ANTIDOTES': false,
  'KUJA_SIGN_EXCEPTIONS': false,
  'KUJA_CONJUNCTION_CANCEL': false,
  'KUJA_MUTUAL_CANCEL': false,
  'KUJA_BENEFIC_ASPECT_CANCEL': false,
  'PM_CHITTA_OVERRIDE': false,
  'BHAKOOT_PARIHARA_SCHEME': 'NONE',
  'REQUIRE_BHAKOOT_OR_GRAHAMAITRI': true
};

// Python `==` for the scalar config and input values: numbers compare by
// value (so 9.0 == 9 and True == 1), everything else by identity of value.
bool _pyEq(Object? a, Object? b) {
  num? asNum(Object? v) => v is bool ? (v ? 1 : 0) : (v is num ? v : null);
  final x = asNum(a);
  final y = asNum(b);
  if (x != null && y != null) return x == y;
  return a == b;
}

bool _pyIn(Object? v, List<Object?> xs) => xs.any((x) => _pyEq(v, x));

String _tupleRepr(List<Object?> xs) =>
    xs.length == 1 ? '(${pyRepr(xs[0])},)' : '(${xs.map(pyRepr).join(', ')})';

/// Overlays [cfg] on the defaults and rejects unknown keys or values.
Map<String, Object?> resolveConfig([Map<String, Object?>? cfg]) {
  final out = <String, Object?>{...mmDefaultConfig, ...?cfg};
  for (final e in out.entries) {
    final key = e.key;
    final value = e.value;
    final subset = _configSubsets[key];
    if (subset != null) {
      if (value is! List || value.any((v) => !_pyIn(v, subset))) {
        throw PyValueError(
          '$key must be a subset of ${_tupleRepr(subset)}, '
          'got ${pyRepr(value)}',
        );
      }
    } else if (_configChoices.containsKey(key)) {
      final allowed = _configChoices[key]!;
      if ((value is bool) != _boolKeys.contains(key) ||
          !_pyIn(value, allowed)) {
        throw PyValueError(
          '$key must be one of ${_tupleRepr(allowed)}, got ${pyRepr(value)}',
        );
      }
    } else {
      throw PyValueError('unknown matchmaking option ${pyRepr(key)}');
    }
  }
  return out;
}

Map<String, Object?> _res(
  String status,
  bool valid,
  Object? value,
  String reason,
) =>
    {
      'status': status,
      'valid': valid,
      'computed_value': value,
      'reason': reason,
    };

/// Validates one person's nakshatra, pada and optional rashi.
Map<String, Object?> mmValidate(Map<String, Object?> person, String label) {
  final n = person['nakshatra'];
  final p = person['pada'];
  if (n == null || p == null) {
    return _res(
      '${label}_missing_star',
      false,
      null,
      '$label: nakshatra or pada absent',
    );
  }
  if (n is! int || n < 1 || n > 27) {
    return _res(
      '${label}_bad_nakshatra',
      false,
      n,
      '$label: nakshatra must be integer 1..27 (closed)',
    );
  }
  if (p is! int || p < 1 || p > 4) {
    return _res(
      '${label}_bad_pada',
      false,
      p,
      '$label: pada must be integer 1..4 (closed)',
    );
  }
  if (person.containsKey('rashi') &&
      person['rashi'] != null &&
      !_pyEq(person['rashi'], _rashiOf(n, p))) {
    return _res(
      '${label}_rashi_inconsistent',
      false,
      person['rashi'],
      '$label: supplied rashi disagrees with nakshatra+pada',
    );
  }
  return _res('ok', true, null, '$label valid');
}

bool _taraGood(int count) => !const [3, 5, 7].contains(pyIntMod(count, 9));

PyFraction _toFrac(Object v) =>
    v is PyFraction ? v : PyFraction.fromInt(v as int);

int _cmp0(Object v) => _toFrac(v).compareToInt(0);

bool _setIs(Set<int> s, List<int> xs) =>
    s.length == xs.toSet().length && s.containsAll(xs);

bool _pairIn(Set<int> pair, List<List<int>> options) =>
    options.any((o) => _setIs(pair, o));

typedef _Trace = List<(String, Object?, Object?, Object)>;

/// Ashtakoota; returns the result and the per-koota trace.
(Map<String, Object?>, _Trace) ashtakoota(
  Map<String, Object?> boy,
  Map<String, Object?> girl,
  Map<String, Object?> cfg,
) {
  final bn = boy['nakshatra']! as int;
  final bp = boy['pada']! as int;
  final gn = girl['nakshatra']! as int;
  final gp = girl['pada']! as int;
  final b = mmN[bn - 1];
  final g = mmN[gn - 1];
  final br = mmR[_rashiOf(bn, bp) - 1];
  final gr = mmR[_rashiOf(gn, gp) - 1];
  final bl = _lord[mmR.indexOf(br)];
  final gl = _lord[mmR.indexOf(gr)];
  final bnav = _lord[_navamshaOf(bn, bp) - 1];
  final gnav = _lord[_navamshaOf(gn, gp) - 1];
  final tr = <(String, Object?, Object?, Object)>[];
  final sameStar = bn == gn;
  final sameRashi = br == gr;
  final samePada = sameStar && bp == gp;
  final flags = <String>[];
  if (samePada) {
    return (
      _res(
        'ak_reject_same_star_same_pada',
        true,
        null,
        'Narada/Vasishtha via Piyushadhara p277: same star and same rashi '
            'and no pada difference',
      ),
      tr,
    );
  }
  if (sameStar && cfg['SAME_STAR_LIST'] != 'NONE') {
    if (cfg['SAME_STAR_LIST'] == 'JYOTIRNIBANDHA' &&
        !_jyotirnibandhaSameStarOk.contains(g)) {
      return (
        _res(
          'ak_reject_same_star_not_in_list',
          true,
          null,
          'Jyotirnibandha via p278: shared star not in permitted list',
        ),
        tr,
      );
    }
    if (cfg['SAME_STAR_LIST'] == 'PRASNA_MARGA_XXI_15' &&
        _pmSameStarForbidden.contains(g)) {
      return (
        _res(
          'ak_reject_same_star_pm_forbidden',
          true,
          null,
          'PM XXI.15 forbidden shared star',
        ),
        tr,
      );
    }
  }
  // varna
  final vt = cfg['VARNA_SCHEME'] == 'MC_6_22' ? _varnaMc : _varnaRaman;
  final varna =
      _varnaOrder.indexOf(vt[br]!) <= _varnaOrder.indexOf(vt[gr]!) ? 1 : 0;
  var varnaExc = false;
  if (varna == 0 &&
      (cfg['VARNA_LORD_EXCEPTION']! as bool) &&
      (cfg['CANCELLATIONS_IMPLICIT']! as bool)) {
    const order5 = [..._varnaOrder, 'Chandala'];
    if (order5.indexOf(_planetVarnaMp[bl]!) <
        order5.indexOf(_planetVarnaMp[gl]!)) {
      varnaExc = true;
      flags.add('VARNA_LORD_EXCEPTION_APPLIED');
    }
  }
  tr.add(('varna', vt[br], vt[gr], varna));
  // vashya
  if (cfg['VASHYA_SCHEME'] != 'MC_MANIPRABHA_4X4') {
    return (
      _res(
        'ak_config_unsupported_vashya',
        false,
        cfg['VASHYA_SCHEME'],
        'No source table for this Vashya scheme',
      ),
      tr,
    );
  }
  final vashya = _vashyaPts[(_vashyaClassMc[gr]!, _vashyaClassMc[br]!)]!;
  tr.add(('vashya', _vashyaClassMc[br], _vashyaClassMc[gr], vashya));
  // tara
  final cGb = _countIncl(gn, bn, 27);
  final cBg = _countIncl(bn, gn, 27);
  final ngood = (_taraGood(cGb) ? 1 : 0) + (_taraGood(cBg) ? 1 : 0);
  final tara = ngood == 2
      ? PyFraction.fromInt(3)
      : ngood == 1
          ? PyFraction.fromInt(3, 2)
          : PyFraction.fromInt(0);
  tr.add(('tara', cGb, cBg, tara));
  // yoni
  final yb = _yoni[b]!;
  final yg = _yoni[g]!;
  var ytab = cfg['YONI_CELL_POLICY'] == 'AS_TRANSCRIBED'
      ? _yoni14Transcribed
      : _yoni14Scan;
  final sym = cfg['YONI_FORCE_SYMMETRY'];
  final symOn = sym == 'USE_HIGHER' || sym == 'USE_LOWER';
  if (symOn && cfg['YONI_CELL_POLICY'] != 'OWNER_DECISION_REQUIRED') {
    ytab = _forceSymmetry(ytab, sym! as String);
  }
  final yoni = ytab[yg]![yb]!;
  final hitAsym =
      _yoniAsymCells.contains((yg, yb)) || _yoniAsymCells.contains((yb, yg));
  if (hitAsym && !symOn) {
    if (cfg['YONI_CELL_POLICY'] == 'OWNER_DECISION_REQUIRED') {
      return (
        _res(
          'ak_yoni_cell_unresolved',
          false,
          [yg, yb],
          'Pair hits an asymmetric Yoni cell; owner decision required',
        ),
        tr,
      );
    }
    flags.add('YONI_ASYMMETRIC_CELL_USED');
  }
  tr.add(('yoni', yb, yg, yoni));
  // graha maitri
  final gm = _gmPoints(cfg['GRAHA_MAITRI_SCHEME']! as String, bl, gl);
  tr.add(('grahamaitri', bl, gl, gm));
  // gana
  final gana = _ganaPts[(_gana[g]!, _gana[b]!)]!;
  tr.add(('gana', _gana[b], _gana[g], gana));
  // bhakoot
  final dGb = _countIncl(mmR.indexOf(gr), mmR.indexOf(br), 12);
  final dBg = _countIncl(mmR.indexOf(br), mmR.indexOf(gr), 12);
  final pair = {dGb, dBg};
  var bad = _pairIn(pair, const [
    [6, 8],
    [5, 9],
    [2, 12],
  ]);
  if (cfg['BHAKOOT_SUBVARIANT'] == 'JYOTIHPRAKASHA' &&
      bad &&
      !_setIs(pair, const [6, 8])) {
    bad = dBg == 5 || dBg == 2;
  }
  if (bad &&
      (cfg['MITRA_SHADASHTAKA_GOOD']! as bool) &&
      _setIs(pair, const [6, 8]) &&
      (_mitraShadashtaka.contains((gr, br)) ||
          _mitraShadashtaka.contains((br, gr)))) {
    bad = false;
    flags.add('MITRA_SHADASHTAKA');
  }
  const inimicalAll = [..._bhakootInimical17, ..._bhakootInimical410];
  final inimical =
      inimicalAll.contains((gr, br)) || inimicalAll.contains((br, gr));
  if (inimical) {
    flags.add('BHAKOOT_INIMICAL_1_7_OR_4_10_PAIR');
    if (cfg['BHAKOOT_INIMICAL_PAIRS_BAD']! as bool) bad = true;
  }
  final bhakoot = bad ? 0 : 7;
  tr.add(('bhakoot', dGb, dBg, bhakoot));
  // nadi
  var nadiSame = _nadi3[b] == _nadi3[g];
  var nadiBasis = 'NADI3';
  final padasG = _padasInRashi(gn, gp);
  final region = cfg['NADI_REGION'];
  final replace = cfg['NADI_COMBINATION'] == 'REPLACE';
  if (region == 'AHALYA_4' && padasG == 3) {
    final n4 = _nadi4(bn, bp) == _nadi4(gn, gp);
    nadiSame = replace ? n4 : (nadiSame || n4);
    nadiBasis = 'NADI4_${cfg['NADI_COMBINATION']}';
  }
  if (region == 'PANCHALA_5' && padasG == 2) {
    final inc = cfg['NADI5_INCLUDE_ABHIJIT']! as bool;
    final n5 = _nadi5(bn, bp, inc) == _nadi5(gn, gp, inc);
    nadiSame = replace ? n5 : (nadiSame || n5);
    nadiBasis = 'NADI5_${cfg['NADI_COMBINATION']}';
  }
  if ((region == 'AHALYA_4' || region == 'PANCHALA_5') && padasG == 1) {
    flags.add('NADI_GIRL_STAR_1_PADA_IN_RASHI_UNCOVERED_FALLBACK_3');
  }
  if (nadiSame &&
      (cfg['NADI_GODAVARI_SOUTH']! as bool) &&
      _nadi3[b] != 'Madhya' &&
      nadiBasis == 'NADI3') {
    nadiSame = false;
    flags.add('GODAVARI_SIDE_NADI_NOT_BLAMED');
  }
  if (nadiSame &&
      (cfg['NADI_PADA_FALLBACK']! as bool) &&
      _padaNadi(bn, bp) != _padaNadi(gn, gp)) {
    nadiSame = false;
    flags.add('RAMAN_PADA_NADI_FALLBACK');
  }
  final nadi = nadiSame ? 0 : 8;
  tr.add(('nadi', _nadi3[b], _nadi3[g], nadi));
  final raw = PyFraction.fromInt(varna) +
      _toFrac(vashya) +
      tara +
      yoni +
      gm +
      PyFraction.fromInt(gana + bhakoot + nadi);
  // named booleans
  final lordsSame = bl == gl;
  final rBg = _rel(_frMc, bl, gl);
  final rGb = _rel(_frMc, gl, bl);
  final lordsMutualFriends = rBg == 'F' && rGb == 'F';
  final lordsFriendlyLoose =
      rBg != 'E' && rGb != 'E' && (rBg == 'F' || rGb == 'F');
  final lordsFriendly = lordsSame ||
      (cfg['BHAKOOT_LORD_FRIENDSHIP_TEST'] == 'MUTUAL_FRIENDS'
          ? lordsMutualFriends
          : lordsFriendlyLoose);
  final navFriendly = bnav == gnav ||
      (_rel(_frMc, bnav, gnav) == 'F' && _rel(_frMc, gnav, bnav) == 'F');
  final navStrong = identical(boy['navamsha_lord_strong'], true) &&
      identical(girl['navamsha_lord_strong'], true);
  final taraClean = tara.compareToInt(3) == 0;
  final rashiVashya = (_vashyaClassMc[br] == 'Nara' && gr != 'Simha') ||
      (br == 'Simha' && gr != 'Vrischika');
  final gmPresent = gm.compareToInt(3) >= 0;
  var gmDosha = !gmPresent && !lordsSame;
  var ganaDosha = (_gana[b] == 'Rakshasa') != (_gana[g] == 'Rakshasa');
  var yoniDosha = yoni.compareToInt(0) == 0;
  final mc636 = (sameRashi && !sameStar) ||
      (sameStar && !sameRashi) ||
      (sameStar && sameRashi && bp != gp);
  final overrides = <String>[];
  final implicit = cfg['CANCELLATIONS_IMPLICIT']! as bool;
  var nadiDosha = nadi == 0;
  if (nadiDosha && mc636 && implicit) {
    nadiDosha = false;
    overrides.add('NADI_CANCELLED_MC_6_36');
  }
  final rajakoota = !bad &&
      _pairIn(pair, const [
        [1],
        [7],
        [4, 10],
        [3, 11],
      ]) &&
      !inimical;
  if (nadiDosha && (cfg['RAJAKOOTA_CANCELS_NADI']! as bool) && rajakoota) {
    nadiDosha = false;
    overrides.add('NADI_CANCELLED_RAJAKOOTA');
  }
  final nadiClean = nadi == 8 ||
      ((cfg['NADI_CANCELLED_COUNTS_AS_CLEAN']! as bool) && !nadiDosha);
  var bhakootDosha = bad;
  final is68 = _setIs(pair, const [6, 8]);
  if (bhakootDosha) {
    final scheme = cfg['BHAKOOT_PARIHARA_SCHEME'];
    if (scheme == 'MC_6_32_ANY') {
      final reasons = [
        for (final (k, v) in [
          ('same_lord', lordsSame),
          ('friendly_lords', lordsFriendly),
          ('navamsha_lords_friendly_and_strong', navFriendly && navStrong),
          ('tara_clean', taraClean),
          ('rashi_vashya', rashiVashya),
        ])
          if (v) k,
      ];
      if (reasons.isNotEmpty && nadiClean) {
        bhakootDosha = false;
        overrides.add('BHAKOOT_CANCELLED_MC_6_32:${reasons.join('+')}');
      }
    } else {
      if (scheme == 'GARGA_COUNT' || scheme == 'ARSHA_ANY') {
        final k =
            (gmPresent ? 1 : 0) + (taraClean ? 1 : 0) + (rashiVashya ? 1 : 0);
        final need = is68 ? 3 : 2;
        if (k >= need && nadiClean) {
          bhakootDosha = false;
          overrides.add('BHAKOOT_CANCELLED_GARGA_${k}_OF_3');
        }
      }
      if (bhakootDosha && (scheme == 'NARADA_LORDS' || scheme == 'ARSHA_ANY')) {
        if (!is68 && lordsFriendly && nadiClean) {
          bhakootDosha = false;
          overrides.add('BHAKOOT_CANCELLED_NARADA');
        }
      }
    }
  }
  final ganaC = cfg['GANA_CANCELLATIONS']! as List;
  if (ganaDosha) {
    final join = cfg['MC_6_33_GANA_JOIN'];
    if (ganaC.contains('MC_6_36') && mc636) {
      ganaDosha = false;
      overrides.add('GANA_CANCELLED_MC_6_36');
    } else if (ganaC.contains('GARGA') && gmPresent && !bad) {
      ganaDosha = false;
      overrides.add('GANA_CANCELLED_GARGA');
    } else if (ganaC.contains('MC_6_33') &&
        (join == 'AND'
            ? (lordsFriendly && navFriendly)
            : (lordsFriendly || navFriendly))) {
      ganaDosha = false;
      overrides.add('GANA_CANCELLED_MC_6_33_$join');
    } else if (ganaC.contains('ATRI') && (lordsFriendly || navFriendly)) {
      ganaDosha = false;
      overrides.add('GANA_CANCELLED_ATRI');
    }
  }
  if (yoniDosha &&
      (cfg['YONI_CANCELLATION']! as bool) &&
      !bad &&
      _cmp0(vashya) > 0) {
    yoniDosha = false;
    overrides.add('YONI_CANCELLED_P264');
  }
  final gmC = cfg['GM_CANCELLATIONS']! as List;
  if (gmDosha) {
    if (gmC.contains('VASISHTHA_NAVAMSHA') && navFriendly) {
      gmDosha = false;
      overrides.add('GM_CANCELLED_VASISHTHA');
    } else if (gmC.contains('MC_6_33_BHAKOOT') && !bad) {
      gmDosha = false;
      overrides.add('GM_CANCELLED_MC_6_33');
    }
  }
  var taraDosha = tara.compareToInt(0) == 0;
  if (taraDosha && (cfg['TARA_VOID_MC_6_36']! as bool) && mc636) {
    taraDosha = false;
    overrides.add('TARA_CANCELLED_MC_6_36');
  }
  var restored = raw;
  if (overrides.contains('NADI_CANCELLED_MC_6_36') ||
      overrides.contains('NADI_CANCELLED_RAJAKOOTA')) {
    restored = restored.addInt(8);
  }
  if (overrides.any((o) => o.startsWith('BHAKOOT_CANCELLED'))) {
    restored = restored.addInt(7);
  }
  final adjusted =
      (cfg['CANCELLATION_RESTORES_POINTS']! as bool) ? restored : raw;
  final pairSorted = pair.toList()..sort();
  final doshasRemaining = [
    for (final (k, v) in [
      ('nadi', nadiDosha),
      ('bhakoot', bhakootDosha),
      ('gana', ganaDosha),
      ('yoni', yoniDosha),
      ('grahamaitri', gmDosha),
      ('tara', taraDosha),
    ])
      if (v) k,
  ];
  final value = <String, Object?>{
    'raw_total': raw,
    'adjusted_total': adjusted,
    'restored_total': restored,
    'kootas': {for (final t in tr) t.$1: _toFrac(t.$4)},
    'overrides': overrides,
    'flags': flags,
    'boy_rashi': br,
    'girl_rashi': gr,
    'boy_lord': bl,
    'girl_lord': gl,
    'boy_nav_lord': bnav,
    'girl_nav_lord': gnav,
    'bhakoot_pair': pairSorted,
    'varna_exception': varnaExc,
    'doshas_remaining': doshasRemaining,
  };
  if (nadiDosha && (cfg['NADI_DOSHA_IS_VETO']! as bool)) {
    return (
      _res(
        'ak_reject_nadi_dosha',
        true,
        value,
        'MC 6.34 + Narada (p275): ekanadi rejected even with all gunas',
      ),
      tr,
    );
  }
  if ((cfg['REQUIRE_BHAKOOT_OR_GRAHAMAITRI']! as bool) &&
      bad &&
      gmDosha &&
      bhakootDosha) {
    return (
      _res(
        'ak_reject_bhakoot_and_grahamaitri_both_bad',
        true,
        value,
        'Maniprabha on MC 6.33: one of bhakoot-shuddhi / grahamaitri must hold',
      ),
      tr,
    );
  }
  final total = adjusted;
  (String, String) st;
  if (cfg['THRESHOLD_SCHEME'] == 'MORE_THAN_HALF_18') {
    st = total.compareToInt(18) > 0
        ? ('ak_pass_more_than_half', 'Maniprabha p174: >18 of 36')
        : ('ak_censured_not_more_than_half', 'Maniprabha p174: <=18');
  } else if (!bad) {
    if (total.compareToInt(16) < 0) {
      st = (
        'ak_censured_good_bhakoot',
        'Maniprabha p174: <16 censured (good bhakoot)',
      );
    } else if (total.compareToInt(20) < 0) {
      st = ('ak_madhyama_good_bhakoot', '16<=t<20 middling');
    } else if (total.compareToInt(30) < 0) {
      st = ('ak_uttama_good_bhakoot', '20<=t<30 good');
    } else {
      st = ('ak_uttamottama_good_bhakoot', '30<=t<=36 best');
    }
  } else {
    if (total.compareToInt(20) <= 0) {
      st = (
        'ak_censured_bad_bhakoot',
        'Maniprabha p174: <=20 censured (bad bhakoot)',
      );
    } else if (total.compareToInt(25) < 0) {
      st = ('ak_madhyama_bad_bhakoot', '20<t<25 middling');
    } else if (total.compareToInt(30) < 0) {
      st = ('ak_uttama_bad_bhakoot', '25<=t<30 good');
    } else {
      st = ('ak_uttamottama_bad_bhakoot', '30<=t<=36 best');
    }
  }
  if (st.$1.startsWith('ak_censured') &&
      (cfg['LOW_SCORE_PARIHARA_OVERRIDE']! as bool) &&
      overrides.isNotEmpty &&
      doshasRemaining.isEmpty) {
    st = (
      'ak_censured_overridden_by_parihara',
      'Maniprabha mantavya: low gunas but doshas cancelled',
    );
  }
  return (_res(st.$1, true, value, st.$2), tr);
}

_Fr _dkRelTable(Map<String, Object?> cfg) {
  if (cfg['DK_FRIENDSHIP'] == 'KALAPRAKASIKA') return _frKp;
  if (cfg['DK_FRIENDSHIP'] == 'PM_XXI_19') {
    return {
      for (final a in _p7) a: {'F': _frPm19[a]!, 'E': const <String>[]},
    };
  }
  return _frMc;
}

// Python `a > b` / `a >= b` for an int against a config number.
bool _gtNum(int a, Object? b) => a > (b! as num);
bool _geNum(int a, Object? b) => a >= (b! as num);

/// Dashakoota (Kalaprakasika).
Map<String, Object?> dashakoota(
  Map<String, Object?> boy,
  Map<String, Object?> girl,
  Map<String, Object?> cfg,
) {
  final bn = boy['nakshatra']! as int;
  final bp = boy['pada']! as int;
  final gn = girl['nakshatra']! as int;
  final gp = girl['pada']! as int;
  final b = mmN[bn - 1];
  final g = mmN[gn - 1];
  final br = mmR[_rashiOf(bn, bp) - 1];
  final gr = mmR[_rashiOf(gn, gp) - 1];
  final bl = _lord[mmR.indexOf(br)];
  final gl = _lord[mmR.indexOf(gr)];
  final c = _countIncl(gn, bn, 27);
  final cRev = _countIncl(bn, gn, 27);
  final tara = pyIntMod(c - 1, 9) + 1;
  final paryaya = pyIntFloorDiv(c - 1, 9) + 1;
  final out = <String, bool>{};
  final notes = <String>[];
  bool dina;
  if (c == 1) {
    if (_kpSameStarAvoid.contains(b)) {
      dina = false;
      notes.add('same star in avoid list');
    } else {
      dina = true;
      notes.add(
        'same star '
        '${_kpSameStarExcellent.contains(b) ? 'excellent' : 'neutral'}',
      );
    }
  } else if (c == 27) {
    dina = br == gr;
    notes.add(
      '27th: ${dina ? 'diminished (same sign)' : 'bad (different signs)'}',
    );
  } else if (c == 22 || cRev == 22) {
    dina = false;
    notes.add('22nd vainasika');
  } else if (paryaya == 3) {
    dina = true;
    notes.add('3rd paryaya: no evil');
  } else if (paryaya == 2 && _kpParyaya2BadPadas.containsKey(tara)) {
    dina = bp != _kpParyaya2BadPadas[tara];
    notes.add('2nd paryaya pada rule');
  } else if (_kpDinaGoodTaras.contains(tara)) {
    dina = true;
  } else if (_kpDinaBadTaras.contains(tara)) {
    dina = false;
  } else {
    dina = cfg['DK_DINA_TARA_1_9_PASS']! as bool;
    notes.add('tara $tara not listed good or bad (config)');
  }
  final prs = [(b, g), (g, b)];
  if (prs.any(_kpGoodPairs.contains)) {
    dina = true;
    notes.add('KP good pair overrides');
  }
  if (prs.any(_kpBadPairs.contains)) {
    dina = false;
    notes.add('KP bad pair');
  }
  out['dina'] = dina;
  final gb = _gana[b]!;
  final gg = _gana[g]!;
  bool gana;
  if (gb == gg ||
      (gb == 'Deva' && gg == 'Manushya') ||
      (gb == 'Manushya' && gg == 'Deva')) {
    gana = true;
  } else {
    gana = false;
    if ((cfg['DK_GANA_14_EXCEPTION']! as bool) &&
        (cfg['CANCELLATIONS_IMPLICIT']! as bool) &&
        (gb == 'Rakshasa' || gg == 'Rakshasa') &&
        _countIncl(bn, gn, 27) > 14) {
      gana = true;
      notes.add('gana: bride beyond 14th from groom');
    }
  }
  out['gana'] = gana;
  out['mahendra'] = _mahendraCounts.contains(c);
  out['stree_deergha'] = _gtNum(c, cfg['DK_STREE_DEERGHA']);
  final yb = _yoni[b]!;
  final yg = _yoni[g]!;
  final hostile = switch (cfg['DK_YONI_HOSTILE_LIST']) {
    'KALAPRAKASIKA' => _kpYoniHostile,
    'RAMAN' => _ramanYoniHostile,
    'MC_MAHAVAIRA' => _mcMahavaira,
    'NARADA' => _naradaYoniVaira,
    final k => throw PyKeyError(pyRepr(k)),
  };
  out['yoni'] = !(hostile.contains((yb, yg)) || hostile.contains((yg, yb)));
  final r = _countIncl(mmR.indexOf(gr), mmR.indexOf(br), 12);
  bool rasi;
  if (r == 1) {
    rasi = true;
  } else if (r == 2) {
    rasi = mmR.indexOf(br).isOdd;
  } else if (r == 6) {
    rasi = _kpRasi6GoodPairs.contains((gr, br));
  } else {
    rasi = !const [3, 4, 5].contains(r);
  }
  out['rasi'] = rasi;
  final t = _dkRelTable(cfg);
  bool lordOk;
  if (bl == gl) {
    lordOk = true;
  } else if (cfg['DK_LORD_FRIEND_TEST'] == 'MUTUAL_FRIENDS') {
    lordOk = _rel(t, bl, gl) == 'F' && _rel(t, gl, bl) == 'F';
  } else {
    lordOk = _rel(t, bl, gl) == 'F' || _rel(t, gl, bl) == 'F';
  }
  out['rasyadhipati'] = lordOk;
  out['vasya'] = _kpVasya[gr]!.contains(br) || _kpVasya[br]!.contains(gr);
  out['rajju'] = _rajju5[b] != _rajju5[g];
  final vedha = _vedhaPairs.contains((b, g)) ||
      _vedhaPairs.contains((g, b)) ||
      (b != g && _vedhaTriple.contains(b) && _vedhaTriple.contains(g));
  out['vedha'] = !vedha;
  final overrides = <String>[];
  if ((cfg['DK_KP_EXCEPTION']! as bool) && (bl == gl || lordOk || r == 7)) {
    for (final k in const ['rajju', 'vedha', 'gana', 'rasi']) {
      if (!out[k]!) {
        out[k] = true;
        overrides.add('KP_EXCEPTION_${k.toUpperCase()}');
      }
    }
  }
  if (cfg['DK_RAMAN_ANTIDOTES']! as bool) {
    if (!out['stree_deergha']! && out['rasi']! && out['rasyadhipati']!) {
      out['stree_deergha'] = true;
      overrides.add('RAMAN_SD');
    }
    if (!out['rasyadhipati']! && r == 7) {
      out['rasyadhipati'] = true;
      overrides.add('RAMAN_GM_1_7');
    }
    if (!out['rajju']! &&
        out['rasyadhipati']! &&
        out['rasi']! &&
        out['dina']! &&
        out['mahendra']!) {
      out['rajju'] = true;
      overrides.add('RAMAN_RAJJU');
    }
  }
  final nOk = out.values.where((v) => v).length;
  final val = <String, Object?>{
    'agreements': nOk,
    'checks': out,
    'count_bride_to_groom': c,
    'tara': tara,
    'paryaya': paryaya,
    'rasi_count': r,
    'overrides': overrides,
    'notes': notes,
  };
  if ((cfg['DK_RAJJU_DINA_MANDATORY']! as bool) &&
      !(out['rajju']! && out['dina']!)) {
    return _res(
      'dk_reject_rajju_or_dina_missing',
      true,
      val,
      'KP p76: Dina and Rajju first in importance (strict option)',
    );
  }
  if (_geNum(nOk, cfg['DK_MIN_AGREEMENTS'])) {
    return _res(
      'dk_pass_min_agreements',
      true,
      val,
      'KP p76: at least five of ten agree',
    );
  }
  return _res(
    'dk_refer_to_omen',
    true,
    val,
    'KP p76: fewer than five agree; be guided by omen (sakuna)',
  );
}

/// Kuja dosha for one person.
Map<String, Object?> kujaPerson(
  Map<String, Object?> person,
  Map<String, Object?> cfg,
) {
  final k = person['kuja'] as Map<String, Object?>?;
  if (k == null) {
    return _res('kuja_input_missing', false, null, 'kuja inputs absent');
  }
  final sign = k['mars_sign'];
  if (!mmR.contains(sign)) {
    return _res(
      'kuja_bad_mars_sign',
      false,
      sign,
      'mars_sign must be one of 12 rashis',
    );
  }
  final houses = _kujaHouses[cfg['KUJA_HOUSE_SCHEME']]!;
  final hits = <String>[];
  final exempted = <String>[];
  for (final ref in (cfg['KUJA_REFERENCES']! as List).cast<String>()) {
    final hv = k['house_from_${ref.toLowerCase()}'];
    if (hv == null) continue;
    // Python bool is an int subclass, so True/False pass as 1/0.
    final h = hv is bool ? (hv ? 1 : 0) : hv;
    if (h is! int || h < 1 || h > 12) {
      return _res('kuja_bad_house', false, hv, 'house must be 1..12');
    }
    if (!houses.contains(h)) continue;
    if (cfg['KUJA_SIGN_EXCEPTIONS']! as bool) {
      if (_kujaAbsoluteExemptSigns.contains(sign)) {
        exempted.add(ref);
        continue;
      }
      final ex = _kujaSignExempt[h];
      if (ex != null && ex.contains(sign)) {
        exempted.add(ref);
        continue;
      }
    }
    hits.add(ref);
  }
  if (hits.isEmpty) {
    return _res(
      'kuja_none',
      true,
      {'refs': <String>[], 'sign_exempted': exempted},
      'no reference point gives Mars in a dosha house after exceptions',
    );
  }
  if ((cfg['KUJA_CONJUNCTION_CANCEL']! as bool) &&
      (pyTruthy(k['conj_jupiter']) || pyTruthy(k['conj_moon']))) {
    return _res(
      'kuja_cancelled_conjunction',
      true,
      hits,
      'Raman Muhurtha p100: Mars with Jupiter or Moon',
    );
  }
  if ((cfg['KUJA_BENEFIC_ASPECT_CANCEL']! as bool) &&
      pyTruthy(k['benefic_aspect'])) {
    return _res(
      'kuja_cancelled_benefic_aspect',
      true,
      hits,
      'BPHS Stri-jataka (SECONDARY report only)',
    );
  }
  final strength = hits
      .map((h) => _kujaReferenceStrength[h]!)
      .reduce((a, b) => b > a ? b : a);
  return _res(
    'kuja_present',
    true,
    {'refs': hits, 'strength': strength},
    'Mars in dosha house',
  );
}

/// Kuja match of both charts with each chart's own result.
(Map<String, Object?>, Map<String, Object?>, Map<String, Object?>) kujaMatch(
  Map<String, Object?> boy,
  Map<String, Object?> girl,
  Map<String, Object?> cfg,
) {
  final kb = kujaPerson(boy, cfg);
  final kg = kujaPerson(girl, cfg);
  if (!(kb['valid']! as bool) || !(kg['valid']! as bool)) {
    return (
      _res(
        'kuja_not_evaluated',
        false,
        [kb['status'], kg['status']],
        'kuja input missing or malformed',
      ),
      kb,
      kg,
    );
  }
  final pb = kb['status'] == 'kuja_present';
  final pg = kg['status'] == 'kuja_present';
  if (pb && pg && (cfg['KUJA_MUTUAL_CANCEL']! as bool)) {
    return (
      _res(
        'kuja_cancelled_mutual',
        true,
        null,
        'Raman p99: dosha in both cancels',
      ),
      kb,
      kg,
    );
  }
  if (pb && pg) {
    return (
      _res(
        'kuja_present_both',
        true,
        {'boy': kb['computed_value'], 'girl': kg['computed_value']},
        'dosha in both charts; mutual cancellation not applied',
      ),
      kb,
      kg,
    );
  }
  if (pb || pg) {
    return (
      _res(
        'kuja_one_sided',
        true,
        {
          'boy': pb ? kb['computed_value'] : null,
          'girl': pg ? kg['computed_value'] : null,
        },
        'dosha in one chart only',
      ),
      kb,
      kg,
    );
  }
  return (
    _res('kuja_clear', true, null, 'neither chart has an effective dosha'),
    kb,
    kg,
  );
}

/// Prasna Marga XXI report.
Map<String, Object?> pmReport(
  Map<String, Object?> boy,
  Map<String, Object?> girl,
  Map<String, Object?> cfg,
) {
  final bn = boy['nakshatra']! as int;
  final bp = boy['pada']! as int;
  final gn = girl['nakshatra']! as int;
  final gp = girl['pada']! as int;
  final b = mmN[bn - 1];
  final g = mmN[gn - 1];
  final br = mmR[_rashiOf(bn, bp) - 1];
  final gr = mmR[_rashiOf(gn, gp) - 1];
  final bl = _lord[mmR.indexOf(br)];
  final gl = _lord[mmR.indexOf(gr)];
  if ((cfg['PM_CHITTA_OVERRIDE']! as bool) &&
      (cfg['CANCELLATIONS_IMPLICIT']! as bool) &&
      pyTruthy(boy['mutual_love']) &&
      pyTruthy(girl['mutual_love'])) {
    return _res(
      'pm_accept_chitta_override',
      true,
      null,
      'PM XXI.54-55: mutual love overrides other agreement',
    );
  }
  final r = _countIncl(mmR.indexOf(gr), mmR.indexOf(br), 12);
  final c = _countIncl(gn, bn, 27);
  final out = <String, String>{};
  final t = cfg['PM_FRIENDSHIP'] == 'PM_XXI_19'
      ? {
          for (final a2 in _p7) a2: {'F': _frPm19[a2]!, 'E': const <String>[]},
        }
      : _frMc;
  final a = cfg['PM_RASI_AUTHORITY'];
  if (r == 1) {
    out['rasi'] = bn != gn ? 'good' : 'bad';
  } else if (a == 'BRIHASPATI_XXI_7') {
    final lordsOk =
        bl == gl || (_rel(t, bl, gl) == 'F' && _rel(t, gl, bl) == 'F');
    out['rasi'] = (r == 6 || r == 8) && !lordsOk ? 'bad' : 'good';
  } else if (a == 'SARVASIDDHI') {
    out['rasi'] = const [2, 3, 4, 5, 6].contains(r) ? 'bad' : 'good';
  } else if (a == 'MUHURTA_SANGRAHA') {
    out['rasi'] = r >= 7
        ? 'good'
        : (r == 6 ? 'madhyama' : (r == 4 ? 'conditional' : 'bad'));
  } else if (a == 'XXI_10') {
    out['rasi'] = const [2, 5, 6, 8, 12].contains(r) ? 'bad' : 'good';
  } else {
    out['rasi'] = 'unknown_authority';
  }
  out['rasyadhipa'] =
      (bl == gl || _rel(t, bl, gl) == 'F' || _rel(t, gl, bl) == 'F')
          ? 'good'
          : 'bad';
  out['vasya'] = (_pmVasya[gr]!.contains(br) || _pmVasya[br]!.contains(gr))
      ? 'good'
      : 'absent';
  final tt =
      cfg['PM_DINA_COUNT_MODE'] == 'TARA_CYCLE' ? pyIntMod(c - 1, 9) + 1 : c;
  out['dina'] = const [3, 5, 6, 7].contains(tt) ? 'bad' : 'good';
  final nav = _countIncl(_gpada(gn, gp), _gpada(bn, bp), 108);
  out['navamsha_88_108'] = (nav == 88 || nav == 108) ? 'bad' : 'good';
  final cr = _countIncl(bn, gn, 27);
  out['mahendra'] =
      (const [4, 7, 10].contains(c) || cr == 4 || cr == 7) ? 'good' : 'absent';
  out['stree_deergha'] = _gtNum(c, cfg['PM_STREE_DEERGHA']) ? 'good' : 'absent';
  final vb = _pmVarnaStar[b]!;
  final vg = _pmVarnaStar[g]!;
  if ((vb == 'Pratiloma' || vg == 'Pratiloma') && vb != vg) {
    out['varna'] = 'bad';
  } else if ((vb == 'Anuloma' || vg == 'Anuloma') && vb != vg) {
    out['varna'] = 'passable';
  } else if (vb == vg) {
    out['varna'] = 'best';
  } else {
    out['varna'] = _varnaOrder.indexOf(vb) < _varnaOrder.indexOf(vg)
        ? 'admissible'
        : 'bad';
  }
  out['yoni_sex_31'] = const {
    ('M', 'M'): 'bad',
    ('M', 'F'): 'good',
    ('M', 'E'): 'good',
    ('F', 'M'): 'bad',
    ('F', 'F'): 'ordinary',
    ('F', 'E'): 'not_favoured',
    ('E', 'M'): 'bad',
    ('E', 'F'): 'passable',
    ('E', 'E'): 'not_favoured',
  }[(_pmSex31[b]!, _pmSex31[g]!)]!;
  final gb = _gana[b]!;
  final gg = _gana[g]!;
  const gm = {
    ('Deva', 'Manushya'): 'fairly_good',
    ('Rakshasa', 'Manushya'): 'ordinary',
    ('Manushya', 'Deva'): 'bad',
    ('Manushya', 'Rakshasa'): 'bad',
    ('Deva', 'Rakshasa'): 'bad',
    ('Rakshasa', 'Deva'): 'bad',
  };
  out['gana'] = gb == gg ? 'good' : gm[(gb, gg)]!;
  if ((cfg['CANCELLATIONS_IMPLICIT']! as bool) &&
      gb == 'Manushya' &&
      gg == 'Rakshasa' &&
      out['stree_deergha'] == 'good') {
    out['gana'] = 'exception_XXI_34';
  }
  out['pakshi'] = _pmPakshi[b] == _pmPakshi[g] ? 'good' : 'unspecified';
  final vedha = _vedhaPairs.contains((b, g)) ||
      _vedhaPairs.contains((g, b)) ||
      (b != g && _vedhaTriple.contains(b) && _vedhaTriple.contains(g));
  out['vedha'] = vedha ? 'bad' : 'good';
  out['vedha_division'] = _rajju5[b] == _rajju5[g] ? 'bad' : 'good';
  final xb = _pmBhuta[b]!;
  final xg = _pmBhuta[g]!;
  out['bhuta'] = xb == xg
      ? 'good'
      : (((xb == 'Jala' && xg == 'Teja') || (xb == 'Teja' && xg == 'Jala'))
          ? 'bad'
          : 'passable_or_good');
  out['rajju_3x9'] = _nadi3[b] == _nadi3[g] ? 'bad' : 'good';
  final vy = pyIntMod(c * 5, 7);
  final ay = pyIntMod(cr * 5, 7);
  out['aya_vyaya'] = ay > vy ? 'good' : (vy > ay ? 'bad' : 'equal_unspecified');
  var coreOk = 0;
  for (final k in const ['vasya', 'mahendra', 'rasi', 'rasyadhipa']) {
    if (out[k] == 'good') coreOk++;
  }
  final val = <String, Object?>{
    'items': out,
    'core_items_agreeing': coreOk,
    'rasi_count': r,
    'star_count': c,
    'navamsha_count': nav,
    'aya': ay,
    'vyaya': vy,
  };
  if (coreOk == 4) {
    return _res(
      'pm_core_agree',
      true,
      val,
      'PM XXI.69: core Vasya/Mahendra/Janma Rasi/Rasi lord agree '
          '(Yoni by animal is unmappable; see gaps)',
    );
  }
  return _res(
    'pm_core_incomplete',
    true,
    val,
    'PM XXI.69: at least one core item lacking',
  );
}

(String, String) _tierOf(String label) {
  for (final (pfx, t, src) in _cancellationTiers) {
    if (label.startsWith(pfx)) return (t, src);
  }
  return ('UNTAGGED', '-');
}

/// Evaluates one explicit configuration.
Map<String, Object?> evaluateSingle(
  Map<String, Object?> boy,
  Map<String, Object?> girl, [
  Map<String, Object?>? cfgIn,
]) {
  final cfg = resolveConfig(cfgIn);
  final vb = mmValidate(boy, 'boy');
  final vg = mmValidate(girl, 'girl');
  if (!(vb['valid']! as bool)) return {'overall': vb};
  if (!(vg['valid']! as bool)) return {'overall': vg};
  final out = <String, Object?>{};
  final mode = cfg['MODE'];
  if (mode == 'ALL' || mode == 'ASHTAKOOTA') {
    out['ashtakoota'] = ashtakoota(boy, girl, cfg).$1;
  }
  if (mode == 'ALL' || mode == 'DASHAKOOTA') {
    out['dashakoota'] = dashakoota(boy, girl, cfg);
  }
  if (mode == 'ALL' || mode == 'KUJA') {
    final (km, kb, kg) = kujaMatch(boy, girl, cfg);
    out['kuja'] = {...km, 'boy': kb, 'girl': kg};
  }
  if (mode == 'ALL' || mode == 'PRASNA_MARGA') {
    out['prasna_marga'] = pmReport(boy, girl, cfg);
  }
  out['overall'] = _res(
    'report_only',
    true,
    {
      for (final e in out.entries)
        e.key: (e.value! as Map<String, Object?>)['status'],
    },
    'systems are reported side by side; no merged verdict '
        '(regional schools not merged)',
  );
  return out;
}

/// Every cancellation that fired in a WITH-mode result, with tier and source.
List<Map<String, Object?>> firedCancellations(Map<String, Object?> r) {
  final f = <Map<String, Object?>>[];
  void add(String system, String label, [String? who]) {
    final (t, src) = _tierOf(label);
    f.add({
      'system': system,
      'id': label,
      'tier': t,
      'source': src,
      if (who != null && who.isNotEmpty) 'chart': who,
    });
  }

  final a = r['ashtakoota'] as Map<String, Object?>?;
  if (a != null && a.isNotEmpty && a['computed_value'] is Map) {
    final v = a['computed_value']! as Map<String, Object?>;
    for (final o in (v['overrides'] ?? const <String>[]) as List) {
      add('ashtakoota', o as String);
    }
    for (final fl in (v['flags'] ?? const <String>[]) as List) {
      if (fl == 'MITRA_SHADASHTAKA' || fl == 'VARNA_LORD_EXCEPTION_APPLIED') {
        add('ashtakoota', fl as String);
      }
    }
    if (a['status'] == 'ak_censured_overridden_by_parihara') {
      add('ashtakoota', 'LOW_SCORE_PARIHARA_OVERRIDE');
    }
  }
  final d = r['dashakoota'] as Map<String, Object?>?;
  if (d != null && d.isNotEmpty && d['computed_value'] is Map) {
    final cv = d['computed_value']! as Map<String, Object?>;
    for (final o in cv['overrides']! as List) {
      add('dashakoota', o as String);
    }
    if ((cv['notes']! as List)
        .any((n) => (n as String).startsWith('gana: bride beyond 14th'))) {
      add('dashakoota', 'DK_GANA_14_EXCEPTION');
    }
  }
  final k = r['kuja'] as Map<String, Object?>?;
  if (k != null && k.isNotEmpty) {
    for (final who in const ['boy', 'girl']) {
      final pv = k[who];
      final p = (pv is Map && pv.isNotEmpty)
          ? pv as Map<String, Object?>
          : const <String, Object?>{};
      final status = (p['status'] ?? '') as String;
      if (status.startsWith('kuja_cancelled')) {
        add('kuja', status.toUpperCase(), who);
      }
      final cv = p['computed_value'];
      if (cv is Map && pyTruthy(cv['sign_exempted'])) {
        add(
          'kuja',
          'KUJA_SIGN_EXCEPTION:${(cv['sign_exempted']! as List).join('+')}',
          who,
        );
      }
    }
    if (k['status'] == 'kuja_cancelled_mutual') {
      add('kuja', 'KUJA_CANCELLED_MUTUAL');
    }
  }
  final p = r['prasna_marga'] as Map<String, Object?>?;
  if (p != null && p.isNotEmpty) {
    if (p['status'] == 'pm_accept_chitta_override') {
      add('prasna_marga', 'PM_CHITTA_OVERRIDE');
    } else if (p['computed_value'] is Map &&
        ((p['computed_value']! as Map)['items']! as Map)['gana'] ==
            'exception_XXI_34') {
      add('prasna_marga', 'PM_GANA_EXCEPTION_XXI_34');
    }
  }
  return f;
}

/// Evaluates a match with and without the cancellations, side by side.
Map<String, Object?> evaluate(
  Map<String, Object?> boy,
  Map<String, Object?> girl, [
  Map<String, Object?>? cfg,
]) {
  final base = <String, Object?>{...?cfg};
  resolveConfig(base);
  final w = evaluateSingle(boy, girl, {...base, ..._cancellationKeysWith});
  final wo = evaluateSingle(boy, girl, {...base, ..._cancellationKeysWithout});
  final overall = w['overall']! as Map<String, Object?>;
  if (!(overall['valid']! as bool)) return {'overall': overall};
  final systems = [
    for (final k in const ['ashtakoota', 'dashakoota', 'kuja', 'prasna_marga'])
      if (w.containsKey(k)) k,
  ];
  String st(Map<String, Object?> m, String s) =>
      (m[s]! as Map<String, Object?>)['status']! as String;
  return {
    'systems': {
      for (final s in systems)
        s: {
          'with_cancellations': w[s],
          'without_cancellations': wo[s],
          'verdict_differs': st(w, s) != st(wo, s),
        },
    },
    'cancellations_fired': firedCancellations(w),
    'overall': _res(
      'report_both_modes',
      true,
      {
        'with_cancellations': {for (final s in systems) s: st(w, s)},
        'without_cancellations': {for (final s in systems) s: st(wo, s)},
      },
      'D-4: both modes reported side by side; end user chooses; '
          'no merged verdict',
    ),
  };
}
