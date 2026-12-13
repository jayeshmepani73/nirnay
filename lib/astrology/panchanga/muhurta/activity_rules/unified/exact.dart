/// Exact comparisons and cut points for rational instants.
///
/// Port of `astrology/panchanga/muhurta/activity_rules/unified/exact.py`.
/// Every boundary the classifier reads inside a sky element (the first `g`
/// ghatikas of a yoga or tithi, the half of a yoga, the forenoon, Abhijit)
/// is a rational combination of ephemeris doubles: `base + g/60` or
/// `a + (b - a) * n / d`. Comparisons are exact ([PyFraction]); a fast double
/// test decides when the instant is farther than [margin] days from the
/// boundary (far above the rounding error of the double estimate), so the
/// answer is always the exact one. A cut point is the smallest double at or
/// after the exact boundary (half-open `[start, end)`).
library;

import 'dart:typed_data';

import '../../../../core/py_fraction.dart';

const double margin = 1e-6;

/// Exact `s < base + num/den`.
bool ltSum(double s, double base, int num, int den) {
  final t = base + num / den;
  if (s < t - margin) {
    return true;
  }
  if (s > t + margin) {
    return false;
  }
  return PyFraction.fromDouble(s) <
      PyFraction.fromDouble(base) + PyFraction.fromInt(num, den);
}

/// Exact `s < a + (b - a) * num/den`.
bool ltPart(double s, double a, double b, int num, int den) {
  final t = a + (b - a) * num / den;
  if (s < t - margin) {
    return true;
  }
  if (s > t + margin) {
    return false;
  }
  final fa = PyFraction.fromDouble(a);
  return PyFraction.fromDouble(s) <
      fa + _part(PyFraction.fromDouble(b) - fa, num, den);
}

PyFraction _part(PyFraction x, int num, int den) => x.mulInt(num).divInt(den);

/// The next double towards +inf (`math.nextafter(x, inf)`) or -inf.
double nextAfter(double x, bool up) {
  if (x.isNaN || x.isInfinite) {
    return x;
  }
  if (x == 0) {
    return up ? 4.9406564584124654e-324 : -4.9406564584124654e-324;
  }
  final b = ByteData(8)..setFloat64(0, x);
  var bits = b.getInt64(0);
  if ((x > 0) == up) {
    bits += 1;
  } else {
    bits -= 1;
  }
  b.setInt64(0, bits);
  return b.getFloat64(0);
}

/// Smallest double `>= x`, searched from the double estimate [guess].
double ceilDouble(PyFraction x, double guess) {
  var d = guess;
  while (PyFraction.fromDouble(d) < x) {
    d = nextAfter(d, true);
  }
  while (true) {
    final p = nextAfter(d, false);
    if (PyFraction.fromDouble(p) >= x) {
      d = p;
    } else {
      return d;
    }
  }
}

/// Cut point of `base + num/den`.
double cutSum(double base, int num, int den) => ceilDouble(
    PyFraction.fromDouble(base) + PyFraction.fromInt(num, den),
    base + num / den);

/// Cut point of `a + (b - a) * num/den`.
double cutPart(double a, double b, int num, int den) {
  final fa = PyFraction.fromDouble(a);
  return ceilDouble(fa + _part(PyFraction.fromDouble(b) - fa, num, den),
      a + (b - a) * num / den);
}

/// Support share t/(t+f) of [a] compared with that of [b] (0 when t+f = 0),
/// exact: negative when a < b.
int shareCompare((int, int) a, (int, int) b) {
  final (ta, fa) = a;
  final (tb, fb) = b;
  final (na, da) = ta + fa != 0 ? (ta, ta + fa) : (0, 1);
  final (nb, db) = tb + fb != 0 ? (tb, tb + fb) : (0, 1);
  return (na * db).compareTo(nb * da);
}
