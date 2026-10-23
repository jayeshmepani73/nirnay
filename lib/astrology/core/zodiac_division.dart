/// Exact zodiac divisions, provided by `lib/src/core/zodiac_division.dart`.
library;

import '../../src/core/zodiac_division.dart';
import 'py_compat.dart';

export '../../src/core/zodiac_division.dart';

/// The 0-based part of the rashi when each sign is split into [parts].
int signPart(double longitude, int parts) =>
    pyIntMod(zodiacSegment(longitude, 12 * parts), parts);
