/// C `localtime` for seconds since the Unix epoch, as CPython's
/// `datetime.timestamp()` uses it for naive values. Dart's own local
/// [DateTime] maps years outside 1901..2038 onto an equivalent year, so the
/// platform C library is called directly.
library;

export 'py_localtime_stub.dart' if (dart.library.ffi) 'py_localtime_ffi.dart';
