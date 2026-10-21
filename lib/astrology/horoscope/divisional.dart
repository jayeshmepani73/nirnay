/// Port of `astrology/horoscope/divisional.py`.
///
/// Every function returns (sign index, degree in the divisional sign), as the
/// Python tuples do. Inputs are floats, as every Python caller passes.
library;

import '../core/py_compat.dart';
import '../core/zodiac_division.dart';

typedef Division = (int, double);

/// Generic harmonic division (used if no specific rule exists).
Division divisionHarmonic(double lon, int n) {
  if (n == 0) {
    throw PyZeroDivisionError('float division by zero');
  }
  final sign = rashiIndex(lon);
  final deg = pyMod(lon, 30);
  final part = signPart(lon, n);

  // Generic continuous counting (like D12? 1,2,3...)
  final dSign = pyIntMod(sign + part, 12);
  final dDeg = pyMod(deg, 30.0 / n) * n;
  return (dSign, dDeg);
}

Division d1Rasi(double lon) => (rashiIndex(lon), pyMod(lon, 30));

/// Parashara D2: Odd sign 1st hora Sun (Leo), 2nd Moon (Cancer); even sign
/// the reverse.
Division d2Hora(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final isOdd = pyIntMod(s, 2) == 0; // 0=Aries(Odd), 1=Tau(Even)
  final isFirstHora = d < 15;

  int ds;
  if (isOdd) {
    ds = isFirstHora ? 4 : 3;
  } else {
    ds = isFirstHora ? 3 : 4;
  }

  return (ds, pyMod(d * 2, 30)); // Deg * 2
}

/// 1, 5, 9 rule.
Division d3Drekkana(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / 10); // 0, 1, 2

  int ds;
  if (part == 0) {
    ds = s;
  } else if (part == 1) {
    ds = pyIntMod(s + 4, 12);
  } else {
    ds = pyIntMod(s + 8, 12);
  }

  return (ds, pyMod(d * 3, 30));
}

/// D4 Turyamsa: 1-4-7-10 mapping (BPHS Ch. 6, Shl. 6-7).
Division d4Chaturthamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / 7.5); // 0,1,2,3

  final ds = pyIntMod(s + (part * 3), 12);
  return (ds, pyMod(d * 4, 30));
}

/// Odd: count from sign. Even: count from 7th.
Division d7Saptamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / (30 / 7.0)); // 0..6

  final isOdd = pyIntMod(s, 2) == 0;
  final start = isOdd ? s : pyIntMod(s + 6, 12);

  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 7, 30));
}

/// Movable starts from the sign, fixed from the 9th, dual from the 5th.
Division d9Navamsa(double lon) {
  final s = rashiIndex(lon);
  final d = pyMod(lon, 30);
  final part = signPart(lon, 9); // 0..8

  final rem3 = pyIntMod(s, 3);
  int start;
  if (rem3 == 0) {
    start = s; // Movable (Start = Sign)
  } else if (rem3 == 1) {
    start = pyIntMod(s + 8, 12); // Fixed (9th from Sign)
  } else {
    start = pyIntMod(s + 4, 12); // Dual (5th from Sign)
  }

  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 9, 30));
}

/// Odd: sign. Even: 9th from sign.
Division d10Dasamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / 3.0); // 0..9

  final isOdd = pyIntMod(s, 2) == 0;
  final start = isOdd ? s : pyIntMod(s + 8, 12);

  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 10, 30));
}

/// Count from sign (continuous).
Division d12Dwadasamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / 2.5); // 0..11

  final ds = pyIntMod(s + part, 12);
  return (ds, pyMod(d * 12, 30));
}

/// D16 Kalamsa: movable from Aries, fixed from Leo, dual from Sagittarius.
Division d16Shodasamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / (30 / 16.0));

  final rem3 = pyIntMod(s, 3);
  int start;
  if (rem3 == 0) {
    start = 0; // Aries
  } else if (rem3 == 1) {
    start = 4; // Leo
  } else {
    start = 8; // Sag
  }

  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 16, 30));
}

/// D20 Vimsamsa: movable from Aries, fixed from Sagittarius, dual from Leo.
Division d20Vimsamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / 1.5); // 0..19

  final rem3 = pyIntMod(s, 3);
  int start;
  if (rem3 == 0) {
    start = 0; // Mov->Ar
  } else if (rem3 == 1) {
    start = 8; // Fix->Sag
  } else {
    start = 4; // Dual->Leo
  }

  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 20, 30));
}

/// D24 Chaturvimsamsa: odd signs from Leo, even signs from Cancer.
Division d24Siddhamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / 1.25); // 0..23

  final isOdd = pyIntMod(s, 2) == 0;
  final start = isOdd ? 4 : 3; // Leo(4) vs Cn(3)

  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 24, 30));
}

/// D27 Saptavimsamsa: fiery from Aries, earthy from Cancer, airy from Libra,
/// watery from Capricorn.
Division d27Nakshatramsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / (30 / 27.0)); // 0..26

  final element = pyIntMod(s, 4); // 0=Fi, 1=Ea, 2=Ai, 3=Wa
  int start;
  if (element == 0) {
    start = 0;
  } else if (element == 1) {
    start = 3;
  } else if (element == 2) {
    start = 6;
  } else {
    start = 9;
  }

  final ds = pyIntMod(start + part, 12);
  return (ds, degFromDec(d * 27));
}

double degFromDec(double val) => pyMod(val, 30);

/// D30 Trimsamsa: BPHS degree ranges mapped to the lords' odd/even signs.
Division d30Trimsamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final isOdd = pyIntMod(s, 2) == 0;

  int ds;
  if (isOdd) {
    if (d < 5) {
      ds = 0; // Ar
    } else if (d < 10) {
      ds = 10; // Aq
    } else if (d < 18) {
      ds = 8; // Sg
    } else if (d < 25) {
      ds = 2; // Ge
    } else {
      ds = 6; // Li
    }
  } else {
    if (d < 5) {
      ds = 1; // Ta
    } else if (d < 12) {
      ds = 5; // Vi
    } else if (d < 20) {
      ds = 11; // Pi
    } else if (d < 25) {
      ds = 9; // Cp
    } else {
      ds = 7; // Sc
    }
  }

  return (ds, 0.0); // Degree usually not significant
}

/// Odd: Aries. Even: Libra.
Division d40Khavedamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / (30 / 40.0));
  final isOdd = pyIntMod(s, 2) == 0;
  final start = isOdd ? 0 : 6;
  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 40, 30));
}

/// Movable: Aries. Fixed: Leo. Dual: Sagittarius.
Division d45Akshavedamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / (30 / 45.0));
  final rem3 = pyIntMod(s, 3);
  int start;
  if (rem3 == 0) {
    start = 0;
  } else if (rem3 == 1) {
    start = 4;
  } else {
    start = 8;
  }
  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 45, 30));
}

/// D60: each half-degree of the zodiac maps to a sign in a 12-cycle.
Division d60Shashtyamsa(double lon) {
  // Python computes these first and then replaces ds; they are kept so the
  // same inputs raise in the same places.
  final totalDeg = (pyInt(lon / 30) * 30) + pyMod(lon, 30);
  final part = pyInt(pyMod(lon, 30) * 2); // 0..59
  pyIntMod(pyInt(totalDeg * 2) + part, 12);
  final totalHalfDegs = pyInt(lon * 2);
  final ds = pyIntMod(totalHalfDegs, 12);
  return (ds, pyMod(lon * 60, 30));
}

/// D5 Panchamsa, 6° segments.
/// Odd target: Ari(0), Aqu(10), Sag(8), Lib(6), Gem(2).
/// Even target: Tau(1), Vir(5), Pis(11), Cap(9), Sco(7).
Division d5Panchamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / 6.0); // 0..4

  final isOdd = pyIntMod(s, 2) == 0; // 0=Ar(Odd), 1=Ta(Even)

  final List<int> mapping;
  if (isOdd) {
    mapping = [0, 10, 8, 6, 2];
  } else {
    mapping = [1, 5, 11, 9, 7];
  }

  final ds = pyListIndex(mapping, part);
  return (ds, pyMod(d * 5, 30));
}

/// Odd: Aries(0), Even: Libra(6).
Division d6Shasthamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / 5.0); // 0..5

  final isOdd = pyIntMod(s, 2) == 0;
  final start = isOdd ? 0 : 6;
  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 6, 30));
}

/// Movable: Aries(0), Fixed: Sag(8), Dual: Leo(4).
Division d8Ashtamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / 3.75); // 0..7

  final rem3 = pyIntMod(s, 3);
  int start;
  if (rem3 == 0) {
    start = 0; // Mov
  } else if (rem3 == 1) {
    start = 8; // Fix
  } else {
    start = 4; // Dual
  }

  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 8, 30));
}

/// Anti-zodiacal start from Aries to the sign, then forward:
/// start = (-s) % 12.
Division d11Rudramsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / (30 / 11.0)); // 0..10

  final start = pyIntMod(-s, 12);
  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 11, 30));
}

/// Mov: Ar(0), Fix: Ta(1), Dual: Ge(2). Cycle 12.
Division d72AshtaNavamsa(double lon) {
  final s = pyInt(lon / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(d / (30 / 72.0)); // 0..71

  final rem3 = pyIntMod(s, 3);
  int start;
  if (rem3 == 0) {
    start = 0;
  } else if (rem3 == 1) {
    start = 1;
  } else {
    start = 2;
  }

  final ds = pyIntMod(start + part, 12);
  return (ds, pyMod(d * 72, 30));
}

/// D9 of D9.
Division d81NavNavamsa(double lon) {
  final (d9S, d9Deg) = d9Navamsa(lon);
  final effLon = d9S * 30 + d9Deg;
  return d9Navamsa(effLon);
}

/// D9 of D12.
Division d108Ashtottaramsa(double lon) {
  final (d12S, d12Deg) = d12Dwadasamsa(lon);
  final effLon = d12S * 30 + d12Deg;
  return d9Navamsa(effLon);
}

/// D12 of D12.
Division d144DwadashaDwadashamsa(double lon) {
  final (d12S, d12Deg) = d12Dwadasamsa(lon);
  final effLon = d12S * 30 + d12Deg;
  return d12Dwadasamsa(effLon);
}

/// Mov: 1..150, Fix: 150..1, Dual: 76..150 then 1..75.
Division d150NadiAmsha(double lon) {
  final s = pyInt(pyRoundDigits(lon, 9) / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(pyRoundDigits(d / 0.2, 9)); // 0..149

  final rem3 = pyIntMod(s, 3);
  int ds;
  if (rem3 == 0) {
    ds = pyIntMod(part, 12);
  } else if (rem3 == 1) {
    ds = pyIntMod(149 - part, 12);
  } else {
    var val = 75 + part;
    if (val >= 150) {
      val -= 150;
    }
    ds = pyIntMod(val, 12);
  }

  return (ds, pyMod(d * 150, 30));
}

/// Mov: 0..299, Fix: 299..0, Dual: start 150.
Division d300ArdhaNadiAmsha(double lon) {
  final s = pyInt(pyRoundDigits(lon, 9) / 30);
  final d = pyMod(lon, 30);
  final part = pyInt(pyRoundDigits(d / 0.1, 9)); // 0..299

  final rem3 = pyIntMod(s, 3);
  int ds;
  if (rem3 == 0) {
    ds = pyIntMod(part, 12);
  } else if (rem3 == 1) {
    ds = pyIntMod(299 - part, 12);
  } else {
    var val = 150 + part;
    if (val >= 300) {
      val -= 300;
    }
    ds = pyIntMod(val, 12);
  }

  return (ds, pyMod(d * 300, 30));
}

// Map dispatch
// ignore: constant_identifier_names
const Map<int, Division Function(double)> DISPATCH = {
  1: d1Rasi,
  2: d2Hora,
  3: d3Drekkana,
  4: d4Chaturthamsa,
  5: d5Panchamsa,
  6: d6Shasthamsa,
  7: d7Saptamsa,
  8: d8Ashtamsa,
  9: d9Navamsa,
  10: d10Dasamsa,
  11: d11Rudramsa,
  12: d12Dwadasamsa,
  16: d16Shodasamsa,
  20: d20Vimsamsa,
  24: d24Siddhamsa,
  27: d27Nakshatramsa,
  30: d30Trimsamsa,
  40: d40Khavedamsa,
  45: d45Akshavedamsa,
  60: d60Shashtyamsa,
  72: d72AshtaNavamsa,
  81: d81NavNavamsa,
  108: d108Ashtottaramsa,
  144: d144DwadashaDwadashamsa,
  150: d150NadiAmsha,
  300: d300ArdhaNadiAmsha,
};

Division divisional(double longitude, int n) {
  final fn = DISPATCH[n];
  if (fn != null) {
    return fn(longitude);
  }
  // Fallback harmonic
  return divisionHarmonic(longitude, n);
}
