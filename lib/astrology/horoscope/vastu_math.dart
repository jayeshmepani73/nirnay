/// Port of `astrology/horoscope/vastu_math.py`: the Ayadi Shadvarga formulas
/// (Manasara, Mayamata, Visvakarma Prakasha).
library;

import '../core/constants_data.dart'
    show aayaResults, amshaResults, nakshatraNames, varaResults, yoniResults;
import '../core/py_compat.dart';

/// Python `int(round(raw, 9)) % m`. Python ints are unbounded; a rounded value
/// beyond 64 bits is an exact integer double, and its remainder is exact.
int _remainder(double raw, int m) {
  final r = pyRoundDigits(raw, 9);
  if (r.isFinite && r.abs() >= 9223372036854775808.0) {
    return pyMod(r, m.toDouble()).toInt();
  }
  return pyIntMod(pyInt(r), m);
}

/// Python `x * k` for an `int` or `float` x and a float k.
double _times(num x, double k) => x.toDouble() * k;

/// Python `a + b` / `a * b`, keeping int results exact.
num _add(num a, num b) {
  if (a is int && b is int) {
    final s = a + b;
    if ((a >= 0) == (b >= 0) && (s >= 0) != (a >= 0)) {
      throw UnsupportedError('$a + $b exceeds 64 bits');
    }
    return s;
  }
  return a.toDouble() + b.toDouble();
}

num _mul(num a, num b) {
  if (a is int && b is int) {
    final p = BigInt.from(a) * BigInt.from(b);
    if (!p.isValidInt) {
      throw UnsupportedError('$a * $b exceeds 64 bits');
    }
    return p.toInt();
  }
  return a.toDouble() * b.toDouble();
}

Map<String, Object?> _lookup(Map<int, Object> table, int key) =>
    (table.containsKey(key) ? table[key]! : table[0]!) as Map<String, Object?>;

class AyadiShadvargaEngine {
  AyadiShadvargaEngine();

  Map<String, Object?> calculateAaya(num lengthHasta) {
    final raw = _times(lengthHasta, 8);
    final remainder = _remainder(raw, 12);
    final interpretation = _lookup(aayaResults, remainder);
    return {
      'formula': '(${pyStr(lengthHasta)} × 8) mod 12',
      'raw_product': raw,
      'remainder': remainder,
      'name': interpretation['name'],
      'effect': interpretation['effect'],
      'auspicious': interpretation['auspicious'],
    };
  }

  Map<String, Object?> calculateVyaya(num breadthHasta) {
    final raw = _times(breadthHasta, 9);
    final remainder = _remainder(raw, 10);
    return {
      'formula': '(${pyStr(breadthHasta)} × 9) mod 10',
      'raw_product': raw,
      'remainder': remainder,
      'prosperity_note': 'Must be < Aaya for financial harmony',
    };
  }

  Map<String, Object?> calculateYoni(num breadthHasta) {
    final raw = _times(breadthHasta, 3);
    final remainder = _remainder(raw, 8);
    final interpretation = _lookup(yoniResults, remainder);
    return {
      'formula': '(${pyStr(breadthHasta)} × 3) mod 8',
      'raw_product': raw,
      'remainder': remainder,
      'name': interpretation['name'],
      'direction': interpretation['direction'],
      'auspicious': interpretation['auspicious'],
    };
  }

  Map<String, Object?> calculateRksha(num perimeterHasta) {
    final raw = _times(perimeterHasta, 8);
    final remainder = _remainder(raw, 27);
    return {
      'formula': '(${pyStr(perimeterHasta)} × 8) mod 27',
      'raw_product': raw,
      'remainder': remainder,
      'nakshatra': pyListIndex(nakshatraNames, remainder),
      'compatibility_note': "Must match owner's birth star tara-bala",
    };
  }

  Map<String, Object?> calculateVara(num heightHasta) {
    final raw = _times(heightHasta, 9);
    final remainder = _remainder(raw, 7);
    final interpretation = _lookup(varaResults, remainder);
    return {
      'formula': '(${pyStr(heightHasta)} × 9) mod 7',
      'raw_product': raw,
      'remainder': remainder,
      'weekday': interpretation['weekday'],
      'auspicious': interpretation['auspicious'],
      'risk': interpretation['risk'],
    };
  }

  Map<String, Object?> calculateAmsha(num areaHastaSq) {
    final raw = _times(areaHastaSq, 6);
    final remainder = _remainder(raw, 9);
    final interpretation = _lookup(amshaResults, remainder);
    return {
      'formula': '(${pyStr(areaHastaSq)} × 6) mod 9',
      'raw_product': raw,
      'remainder': remainder,
      'name': interpretation['name'],
      'quality': interpretation['quality'],
      'auspicious': interpretation['auspicious'],
    };
  }

  Map<String, Object?> calculateFullShadvarga(
    num lengthHasta,
    num breadthHasta,
    num heightHasta,
  ) {
    final perimeter = 2.0 * _add(lengthHasta, breadthHasta).toDouble();
    final area = _mul(lengthHasta, breadthHasta);

    final aaya = calculateAaya(lengthHasta);
    final vyaya = calculateVyaya(breadthHasta);
    final yoni = calculateYoni(breadthHasta);
    final rksha = calculateRksha(perimeter);
    final vara = calculateVara(heightHasta);
    final amsha = calculateAmsha(area);

    final aayaGtVyaya =
        (aaya['remainder']! as int) > (vyaya['remainder']! as int);
    final allAuspicious = (aaya['auspicious']! as bool) &&
        aayaGtVyaya &&
        (yoni['auspicious']! as bool) &&
        (vara['auspicious']! as bool) &&
        (amsha['auspicious']! as bool);

    final gt = pyStr(aayaGtVyaya);
    final logicTrace = <Object?>[
      'Aaya(${aaya['remainder']}) > Vyaya(${vyaya['remainder']}) = $gt',
      'Aaya auspicious = ${pyStr(aaya['auspicious'])}',
      'Yoni auspicious = ${pyStr(yoni['auspicious'])}',
      'Vara auspicious = ${pyStr(vara['auspicious'])}',
      'Amsha auspicious = ${pyStr(amsha['auspicious'])}',
    ];

    final String verdict;
    if (allAuspicious) {
      verdict = 'FULLY_AUSPICIOUS';
      logicTrace
          .add('VERDICT: All 6 criteria pass -> Structure is Vastu-compliant');
    } else if (aayaGtVyaya && (aaya['auspicious']! as bool)) {
      verdict = 'PARTIALLY_AUSPICIOUS';
      logicTrace.add(
          'VERDICT: Financial criteria pass but other factors need adjustment');
    } else {
      verdict = 'INAUSPICIOUS';
      logicTrace
          .add('VERDICT: Dimensions must be recalculated for Vastu compliance');
    }

    return {
      'input_dimensions': {
        'length_hasta': lengthHasta,
        'breadth_hasta': breadthHasta,
        'height_hasta': heightHasta,
        'perimeter_hasta': perimeter,
        'area_sq_hasta': area,
      },
      'aaya': aaya,
      'vyaya': vyaya,
      'yoni': yoni,
      'rksha_nakshatra': rksha,
      'vara': vara,
      'amsha': amsha,
      'master_verdict': {
        'aaya_exceeds_vyaya': aayaGtVyaya,
        'all_auspicious': allAuspicious,
        'verdict': verdict,
        'logic_trace': logicTrace,
      },
    };
  }
}
