/// C `localtime` through `dart:ffi`: `localtime_r` on POSIX systems and
/// `_localtime64_s` on Windows, the calls CPython makes.
library;

import 'dart:ffi';
import 'dart:io' show Platform;

import 'package:ffi/ffi.dart';

import 'py_compat.dart' show PyOSError;

// localtime_r(const time_t*, struct tm*) -> struct tm*
final Pointer<Void> Function(Pointer<Int64>, Pointer<Int32>) _localtimeR =
    DynamicLibrary.process().lookupFunction<
        Pointer<Void> Function(Pointer<Int64>, Pointer<Int32>),
        Pointer<Void> Function(Pointer<Int64>, Pointer<Int32>)>('localtime_r');

// _localtime64_s(struct tm*, const __time64_t*) -> errno_t
final int Function(Pointer<Int32>, Pointer<Int64>) _localtime64S =
    DynamicLibrary.open('ucrtbase.dll').lookupFunction<
        Int32 Function(Pointer<Int32>, Pointer<Int64>),
        int Function(Pointer<Int32>, Pointer<Int64>)>('_localtime64_s');

/// Broken-down local time (year, month 1-12, day, hour, minute, second).
/// A C library failure raises OSError as CPython does.
(int, int, int, int, int, int) pyLocaltime(int unixSeconds) {
  final t = calloc<Int64>();
  // struct tm: nine ints, then (glibc, BSD) tm_gmtoff and tm_zone.
  final tm = calloc<Int32>(16);
  try {
    t.value = unixSeconds;
    if (Platform.isWindows) {
      final err = _localtime64S(tm, t);
      if (err != 0) {
        throw PyOSError(err, err == 22 ? 'Invalid argument' : 'Error $err');
      }
    } else if (_localtimeR(t, tm) == nullptr) {
      throw PyOSError(75, 'Value too large for defined data type');
    }
    return (
      tm[5] + 1900,
      tm[4] + 1,
      tm[3],
      tm[2],
      tm[1],
      tm[0],
    );
  } finally {
    calloc
      ..free(t)
      ..free(tm);
  }
}
