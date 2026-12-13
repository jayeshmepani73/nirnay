/// Port of `astrology/horoscope/varga_deities.py`: the presiding deities of
/// the Shodashavarga divisions (BPHS Ch. 6).
library;

import '../core/constants_data.dart'
    show fixedSigns, movableSigns, oddSigns, vargaDeities;
import '../core/py_compat.dart';

/// Python `int(a / b)` for an `int` or `float` numerator. Both operands are
/// exact doubles here, so IEEE division matches Python's true division.
int _intDiv(num a, double b) => pyInt(a.toDouble() / b);

String getVargaDeity(int vargaNum, num lon) {
  final deg = lon is int ? pyIntMod(lon, 30) : pyMod(lon as double, 30);
  final signIdx = _intDiv(lon, 30);
  final isOdd = oddSigns.contains(signIdx);

  final deities = vargaDeities['D$vargaNum'];
  if (deities == null || deities.isEmpty) {
    return 'Unknown';
  }

  String at(int i) => pyListIndex(deities, i);

  if (vargaNum == 2) {
    var part = deg < 15 ? 0 : 1;
    if (!isOdd) {
      part = 1 - part;
    }
    return at(part);
  } else if (vargaNum == 3) {
    return at(_intDiv(deg, 10));
  } else if (vargaNum == 4) {
    final partInSign = _intDiv(deg, 7.5);
    final absPart = (signIdx * 4) + partInSign;
    return at(pyIntMod(absPart, 12));
  } else if (vargaNum == 7) {
    var part = _intDiv(deg, 30 / 7);
    if (!isOdd) {
      part = 6 - part;
    }
    return at(part);
  } else if (vargaNum == 9) {
    final part = _intDiv(deg, 30 / 9);
    return at(pyIntMod(part, 3));
  } else if (vargaNum == 10) {
    var part = _intDiv(deg, 3);
    if (!isOdd) {
      part = 9 - part;
    }
    return at(part);
  } else if (vargaNum == 12) {
    final part = _intDiv(deg, 2.5);
    return at(pyIntMod(part, 4));
  } else if (vargaNum == 16) {
    final part = _intDiv(deg, 30 / 16);
    var idx = pyIntMod(part, 4);
    if (!isOdd) {
      idx = 3 - idx;
    }
    return at(idx);
  } else if (vargaNum == 20) {
    final part = _intDiv(deg, 1.5);
    return at(pyIntMod(part, deities.length));
  } else if (vargaNum == 24) {
    final part = _intDiv(deg, 1.25);
    var idx = pyIntMod(part, 12);
    if (!isOdd) {
      idx = 11 - idx;
    }
    return at(idx);
  } else if (vargaNum == 27) {
    var part = _intDiv(deg, 30 / 27);
    if (!isOdd) {
      part = 26 - part;
    }
    return at(part);
  } else if (vargaNum == 30) {
    if (isOdd) {
      if (deg < 5) {
        return at(0);
      } else if (deg < 10) {
        return at(1);
      } else if (deg < 18) {
        return at(2);
      } else if (deg < 25) {
        return at(3);
      } else {
        return at(4);
      }
    } else {
      if (deg < 5) {
        return at(4);
      } else if (deg < 12) {
        return at(3);
      } else if (deg < 20) {
        return at(2);
      } else if (deg < 25) {
        return at(1);
      } else {
        return at(0);
      }
    }
  } else if (vargaNum == 40) {
    final part = _intDiv(deg, 30 / 40);
    var idx = pyIntMod(part, 2);
    if (!isOdd) {
      idx = 1 - idx;
    }
    return at(idx);
  } else if (vargaNum == 45) {
    final part = _intDiv(deg, 30 / 45);
    final int offset;
    if (movableSigns.contains(signIdx)) {
      offset = 0;
    } else if (fixedSigns.contains(signIdx)) {
      offset = 1;
    } else {
      offset = 2;
    }
    return at(pyIntMod(part + offset, 3));
  } else if (vargaNum == 60) {
    var part = deg is int ? deg * 2 : pyInt((deg as double) * 2);
    if (!isOdd) {
      part = 59 - part;
    }
    return at(part);
  }

  return 'Unknown';
}

Map<String, Map<String, String>> calculateAllVargaDeities(
  Map<String, num> planets,
  num ascLon,
) {
  final vargas = [
    for (final v in const [
      1,
      2,
      3,
      4,
      7,
      9,
      10,
      12,
      16,
      20,
      24,
      27,
      30,
      40,
      45,
      60
    ])
      if (v != 1) v,
  ];

  final report = <String, Map<String, String>>{};
  final bodies = [...planets.entries, MapEntry('Ascendant', ascLon)];

  for (final MapEntry(key: p, value: lon) in bodies) {
    final pDeities = <String, String>{};
    for (final v in vargas) {
      pDeities['D$v'] = getVargaDeity(v, lon);
    }
    report[p] = pDeities;
  }

  return report;
}
