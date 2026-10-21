/// Exact zodiac divisions of a longitude.
///
/// A boundary such as 30° (Mesha/Vrishabha) or 40° (Krittika/Rohini) must fall in the
/// following division. Floating-point quotients like `30 % (360 / 27)` land just below
/// a boundary, so the index is computed from the exact binary value of the longitude.
library;

import 'dart:typed_data';

import 'py_compat.dart';

final BigInt _circle = BigInt.from(360);

/// The exact value of [value] as `numerator / denominator` (denominator a power of two).
(BigInt, BigInt) _exactRational(double value) {
  if (!value.isFinite) {
    throw ArgumentError.value(value, 'value', 'must be finite');
  }
  final bits = ByteData(8)..setFloat64(0, value);
  final raw = bits.getUint64(0);
  final negative = (raw >> 63) != 0;
  final exponentBits = (raw >> 52) & 0x7ff;
  final fraction = raw & 0xfffffffffffff;
  var mantissa = BigInt.from(fraction);
  int exponent;
  if (exponentBits == 0) {
    exponent = -1074;
  } else {
    mantissa += BigInt.one << 52;
    exponent = exponentBits - 1075;
  }
  if (negative) {
    mantissa = -mantissa;
  }
  return exponent >= 0
      ? (mantissa << exponent, BigInt.one)
      : (mantissa, BigInt.one << -exponent);
}

/// The 0-based index of the equal arc (360° / [segments]) holding [longitude].
int zodiacSegment(double longitude, int segments) {
  final (numerator, denominator) = _exactRational(longitude);
  final circle = _circle * denominator;
  final normalized = numerator % circle;
  return ((normalized * BigInt.from(segments)) ~/ circle).toInt();
}

int rashiIndex(double longitude) => zodiacSegment(longitude, 12);

int nakshatraIndex(double longitude) => zodiacSegment(longitude, 27);

/// The 1-based pada (quarter) of the nakshatra holding [longitude].
int nakshatraPada(double longitude) => zodiacSegment(longitude, 108) % 4 + 1;

/// The 0-based navamsa sign; the 108 padas map cyclically from Mesha.
int navamsaSign(double longitude) => zodiacSegment(longitude, 108) % 12;

/// The 0-based part of the rashi when each sign is split into [parts].
int signPart(double longitude, int parts) =>
    pyIntMod(zodiacSegment(longitude, 12 * parts), parts);
