/// Exact zodiac divisions (astrology/zodiac_division.py), computed by
/// `lib/src/core/zodiac_division.dart`. `Fraction(longitude)` in Python
/// raises for NaN and infinities; these wrappers raise the same errors.
library;

import '../../src/core/zodiac_division.dart' as src;
import 'py_compat.dart';

/// Python `zodiac_segment`: 0-based index of the equal arc holding
/// [longitude].
int zodiacSegment(double longitude, int segments) {
  if (longitude.isNaN) {
    throw PyValueError('cannot convert NaN to integer ratio');
  }
  if (longitude.isInfinite) {
    throw PyOverflowError('cannot convert Infinity to integer ratio');
  }
  return src.zodiacSegment(longitude, segments);
}

/// Python `rashi_index`.
int rashiIndex(double longitude) => zodiacSegment(longitude, 12);

/// Python `nakshatra_index`.
int nakshatraIndex(double longitude) => zodiacSegment(longitude, 27);

/// The 1-based pada (quarter) of the nakshatra holding [longitude].
int nakshatraPada(double longitude) => zodiacSegment(longitude, 108) % 4 + 1;

/// The 0-based navamsa sign; the 108 padas map cyclically from Mesha.
int navamsaSign(double longitude) => zodiacSegment(longitude, 108) % 12;

/// The 0-based part of the rashi when each sign is split into [parts].
int signPart(double longitude, int parts) =>
    pyIntMod(zodiacSegment(longitude, 12 * parts), parts);
