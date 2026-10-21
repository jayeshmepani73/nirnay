/// Platforms without `dart:ffi` have no C `localtime`.
library;

/// Broken-down local time (year, month 1-12, day, hour, minute, second).
(int, int, int, int, int, int) pyLocaltime(int unixSeconds) =>
    throw UnsupportedError('C localtime is not available on this platform');
