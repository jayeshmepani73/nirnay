// Port of astrology/divination/anka_yantra.py: magic squares (odd,
// doubly-even and singly-even orders), the planetary yantras and the
// Katapayadi letter-number encoding.
import '../core/constants_data.dart' show katapayadiMap, planetOrders;
import '../core/py_compat.dart';

class AnkaYantraEngine {
  AnkaYantraEngine();

  int _magicConstant(int n) => pyIntFloorDiv(n * (n * n + 1), 2);

  List<List<int>> _grid(int n) => [
        for (var i = 0; i < n; i++) List<int>.filled(n, 0),
      ];

  /// Odd order (Siamese / staircase method).
  Map<String, Object?> generateOddMagicSquare(int n) {
    if (pyIntMod(n, 2) == 0 || n < 3) {
      return {
        'error': 'Odd-order magic squares require n >= 3 and n must be odd',
      };
    }
    final square = _grid(n);
    final magicConst = _magicConstant(n);
    var row = 0;
    var col = pyIntFloorDiv(n, 2);
    for (var num = 1; num <= n * n; num++) {
      square[row][col] = num;
      var newRow = pyIntMod(row - 1, n);
      var newCol = pyIntMod(col + 1, n);
      if (square[newRow][newCol] != 0) {
        newRow = pyIntMod(row + 1, n);
        newCol = col;
      }
      row = newRow;
      col = newCol;
    }
    return {
      'order': n,
      'type': 'Vishama (Odd)',
      'method': 'Siamese/Staircase (Ganita Kaumudi)',
      'magic_constant': magicConst,
      'square': square,
      'valid': _validateMagicSquare(square, n, magicConst),
    };
  }

  /// Doubly-even order (4k): diagonal cells of each 4x4 block complemented.
  Map<String, Object?> generateDoublyEvenMagicSquare(int n) {
    if (pyIntMod(n, 4) != 0 || n < 4) {
      return {
        'error': 'Doubly-even magic squares require n divisible by 4, n >= 4',
      };
    }
    final magicConst = _magicConstant(n);
    final square = _grid(n);
    var num = 1;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        square[i][j] = num;
        num += 1;
      }
    }
    final complement = n * n + 1;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final subI = i % 4;
        final subJ = j % 4;
        if (subI == subJ || subI + subJ == 3) {
          square[i][j] = complement - square[i][j];
        }
      }
    }
    return {
      'order': n,
      'type': 'Samagarbha (Doubly-Even, 4k)',
      'method': 'Narayana Exchange (Ganita Kaumudi)',
      'magic_constant': magicConst,
      'square': square,
      'valid': _validateMagicSquare(square, n, magicConst),
    };
  }

  /// Singly-even order (4k+2): four odd quadrants with column exchanges.
  Map<String, Object?> generateSinglyEvenMagicSquare(int n) {
    if (pyIntMod(n, 2) != 0 || pyIntMod(n, 4) == 0 || n < 6) {
      return {
        'error': 'Singly-even requires n = 4k+2, n >= 6 (e.g., 6, 10, 14...)',
      };
    }
    final magicConst = _magicConstant(n);
    final m = pyIntFloorDiv(n, 2);
    final k = pyIntFloorDiv(n - 2, 4);
    final base = generateOddMagicSquare(m);
    if (base.containsKey('error')) {
      return base;
    }
    final a = [
      for (final row in base['square']! as List<List<int>>) [...row],
    ];
    final square = _grid(n);
    final mSq = m * m;
    for (var i = 0; i < m; i++) {
      for (var j = 0; j < m; j++) {
        square[i][j] = a[i][j];
        square[i][j + m] = a[i][j] + 2 * mSq;
        square[i + m][j] = a[i][j] + 3 * mSq;
        square[i + m][j + m] = a[i][j] + mSq;
      }
    }
    void swap(int i, int col) {
      final t = square[i][col];
      square[i][col] = square[i + m][col];
      square[i + m][col] = t;
    }

    for (var i = 0; i < m; i++) {
      for (var j = 0; j < k; j++) {
        swap(i, i == m ~/ 2 ? j + 1 : j);
      }
    }
    for (var i = 0; i < m; i++) {
      for (var j = 1; j < k; j++) {
        swap(i, n - j);
      }
    }
    return {
      'order': n,
      'type': 'Vishamagarbha (Singly-Even, 4k+2)',
      'method': 'Composite/Strachey (Ganita Kaumudi classification)',
      'magic_constant': magicConst,
      'square': square,
      'valid': _validateMagicSquare(square, n, magicConst),
    };
  }

  /// The magic square of order [n] by the method for its class.
  Map<String, Object?> generateMagicSquare(int n) {
    if (n < 3) {
      return {'error': 'Magic square order must be >= 3'};
    }
    if (pyIntMod(n, 2) == 1) {
      return generateOddMagicSquare(n);
    } else if (pyIntMod(n, 4) == 0) {
      return generateDoublyEvenMagicSquare(n);
    }
    return generateSinglyEvenMagicSquare(n);
  }

  bool _validateMagicSquare(List<List<int>> square, int n, int magicConst) {
    for (var i = 0; i < n; i++) {
      if (square[i].fold<int>(0, (s, v) => s + v) != magicConst) {
        return false;
      }
    }
    for (var j = 0; j < n; j++) {
      var colSum = 0;
      for (var i = 0; i < n; i++) {
        colSum += square[i][j];
      }
      if (colSum != magicConst) {
        return false;
      }
    }
    var diag1 = 0;
    var diag2 = 0;
    for (var i = 0; i < n; i++) {
      diag1 += square[i][i];
      diag2 += square[i][n - 1 - i];
    }
    return diag1 == magicConst && diag2 == magicConst;
  }

  /// The planet's classical yantra square (Sun 6, Moon 9, Mars 5, ...).
  Map<String, Object?> generatePlanetaryYantra(String planet) {
    final order = planetOrders[planet];
    if (order == null) {
      return {'error': 'Unknown planet: $planet'};
    }
    final result = generateMagicSquare(order);
    result['planet'] = planet;
    result['yantra_name'] = '$planet Yantra ($order×$order)';
    return result;
  }

  /// Katapayadi value of [text]: the mapped consonant digits as a number
  /// (last mapped letter in the units place). Values beyond 64-bit
  /// integers are returned as [BigInt].
  Map<String, Object?> katapayadiEncode(String text) {
    final digits = <int>[];
    final charMapping = <Map<String, Object?>>[];
    for (final rune in text.runes) {
      final char = String.fromCharCode(rune);
      final digit = katapayadiMap[char];
      if (digit != null) {
        digits.add(digit);
        charMapping.add({'char': char, 'digit': digit});
      }
    }
    var number = BigInt.zero;
    final reversedDigits = digits.reversed.toList();
    for (var i = 0; i < reversedDigits.length; i++) {
      number += BigInt.from(reversedDigits[i]) * BigInt.from(10).pow(i);
    }
    return {
      'input_text': text,
      'character_values': charMapping,
      'digits_lsb_first': digits,
      'digits_msb_first': reversedDigits,
      'katapayadi_value': number.isValidInt ? number.toInt() : number,
    };
  }

  /// A generic square of order [n] and the yantra of [planet].
  Map<String, Object?> generateFullReport(
          [int n = 3, String planet = 'Saturn']) =>
      {
        'generic_magic_square': generateMagicSquare(n),
        'planetary_yantra': generatePlanetaryYantra(planet),
      };
}
