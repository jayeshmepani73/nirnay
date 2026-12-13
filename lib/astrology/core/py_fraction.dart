// Exact rational arithmetic matching Python `fractions.Fraction` for the
// operations used by the strength modules: construction from a double
// (exact, like `float.as_integer_ratio`), +, -, *, /, floor modulo,
// comparisons and correctly rounded conversion back to double (CPython
// `Fraction.__float__`, i.e. `numerator / denominator`).
import 'dart:typed_data';

import 'py_compat.dart' show PyOverflowError, PyValueError;

/// Python `fractions.Fraction`, always normalised (gcd 1, positive
/// denominator).
class PyFraction implements Comparable<PyFraction> {
  factory PyFraction(BigInt numerator, [BigInt? denominator]) {
    var n = numerator;
    var d = denominator ?? BigInt.one;
    if (d == BigInt.zero) {
      throw ArgumentError('Fraction($n, 0)');
    }
    if (d.isNegative) {
      n = -n;
      d = -d;
    }
    final g = n.gcd(d);
    if (g > BigInt.one) {
      n = n ~/ g;
      d = d ~/ g;
    }
    return PyFraction._(n, d);
  }

  const PyFraction._(this.numerator, this.denominator);

  /// `Fraction(int)`.
  factory PyFraction.fromInt(int n, [int d = 1]) =>
      PyFraction(BigInt.from(n), BigInt.from(d));

  /// `Fraction(float)`: the exact binary value of [x].
  factory PyFraction.fromDouble(double x) {
    if (x.isNaN) {
      throw PyValueError('cannot convert NaN to integer ratio');
    }
    if (x.isInfinite) {
      throw PyOverflowError('cannot convert Infinity to integer ratio');
    }
    if (x == 0) {
      return zero;
    }
    final bits = ByteData(8)..setFloat64(0, x);
    final hi = bits.getUint32(0);
    final lo = bits.getUint32(4);
    final negative = (hi >> 31) == 1;
    final exp = (hi >> 20) & 0x7ff;
    var mant = (BigInt.from(hi & 0xfffff) << 32) | BigInt.from(lo);
    int e;
    if (exp == 0) {
      e = -1074;
    } else {
      mant |= BigInt.one << 52;
      e = exp - 1075;
    }
    if (negative) {
      mant = -mant;
    }
    return e >= 0 ? PyFraction(mant << e) : PyFraction(mant, BigInt.one << -e);
  }

  static final PyFraction zero = PyFraction._(BigInt.zero, BigInt.one);

  final BigInt numerator;
  final BigInt denominator;

  PyFraction operator +(PyFraction o) => PyFraction(
        numerator * o.denominator + o.numerator * denominator,
        denominator * o.denominator,
      );

  PyFraction operator -(PyFraction o) => PyFraction(
        numerator * o.denominator - o.numerator * denominator,
        denominator * o.denominator,
      );

  PyFraction operator *(PyFraction o) =>
      PyFraction(numerator * o.numerator, denominator * o.denominator);

  PyFraction operator /(PyFraction o) =>
      PyFraction(numerator * o.denominator, denominator * o.numerator);

  PyFraction operator -() => PyFraction._(-numerator, denominator);

  /// Python floor division `//`.
  BigInt floorDiv(PyFraction o) =>
      _floorDivBig(numerator * o.denominator, denominator * o.numerator);

  /// Python `%` (result has the sign of [o]).
  PyFraction operator %(PyFraction o) => this - o * PyFraction(floorDiv(o));

  PyFraction addInt(int v) => this + PyFraction.fromInt(v);
  PyFraction subInt(int v) => this - PyFraction.fromInt(v);
  PyFraction mulInt(int v) => this * PyFraction.fromInt(v);
  PyFraction divInt(int v) => this / PyFraction.fromInt(v);
  PyFraction modInt(int v) => this % PyFraction.fromInt(v);

  @override
  int compareTo(PyFraction o) =>
      (numerator * o.denominator).compareTo(o.numerator * denominator);

  int compareToInt(int v) => numerator.compareTo(BigInt.from(v) * denominator);

  bool operator <(PyFraction o) => compareTo(o) < 0;
  bool operator <=(PyFraction o) => compareTo(o) <= 0;
  bool operator >(PyFraction o) => compareTo(o) > 0;
  bool operator >=(PyFraction o) => compareTo(o) >= 0;

  /// Python `==` between fractions (both are normalised).
  bool equals(PyFraction o) =>
      o.numerator == numerator && o.denominator == denominator;

  /// CPython `float(Fraction)`: correctly rounded (half to even).
  double toDouble() {
    if (numerator == BigInt.zero) {
      return 0;
    }
    final negative = numerator.isNegative;
    final n = numerator.abs();
    final d = denominator;
    // Quotient with at least 55 significant bits plus a sticky remainder.
    final shift = n.bitLength - d.bitLength - 55;
    BigInt q;
    BigInt r;
    if (shift >= 0) {
      final dd = d << shift;
      q = n ~/ dd;
      r = n - q * dd;
    } else {
      final nn = n << -shift;
      q = nn ~/ d;
      r = nn - q * d;
    }
    var sticky = r != BigInt.zero;
    // Value = (q + sticky) * 2^shift. Round q to 53 bits, or fewer when the
    // result is subnormal.
    var extra = q.bitLength - 53;
    final topExp = q.bitLength - 1 + shift;
    if (topExp < -1022) {
      extra += -1022 - topExp;
    }
    var scale = shift;
    if (extra > 0) {
      final mask = (BigInt.one << extra) - BigInt.one;
      final dropped = q & mask;
      final half = BigInt.one << (extra - 1);
      q = q >> extra;
      scale += extra;
      final roundUp =
          dropped > half || (dropped == half && (sticky || q.isOdd));
      if (roundUp) {
        q += BigInt.one;
      }
      sticky = false;
    }
    var m = q.toDouble();
    var k = scale;
    while (k > 1000) {
      m *= _two1000;
      k -= 1000;
    }
    while (k < -1000) {
      m *= _twoNeg1000;
      k += 1000;
    }
    m *= _pow2(k);
    return negative ? -m : m;
  }

  @override
  String toString() =>
      denominator == BigInt.one ? '$numerator' : '$numerator/$denominator';
}

final double _two1000 = _pow2(1000);
final double _twoNeg1000 = _pow2(-1000);

double _pow2(int k) {
  final bits = ByteData(8);
  if (k >= -1022) {
    bits.setUint32(0, (k + 1023) << 20);
    bits.setUint32(4, 0);
    return bits.getFloat64(0);
  }
  // Subnormal power of two.
  final pos = k + 1074;
  if (pos >= 32) {
    bits.setUint32(0, 1 << (pos - 32));
    bits.setUint32(4, 0);
  } else {
    bits.setUint32(0, 0);
    bits.setUint32(4, 1 << pos);
  }
  return bits.getFloat64(0);
}

BigInt _floorDivBig(BigInt a, BigInt b) {
  var q = a ~/ b;
  if ((a.remainder(b) != BigInt.zero) && (a.isNegative != b.isNegative)) {
    q -= BigInt.one;
  }
  return q;
}
