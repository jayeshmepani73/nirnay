import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';

extension JmeEphExtensions on JmeEph {
  DateTime jdToUtcDateTime(double jd) => using((arena) {
        final y = arena<Int>();
        final m = arena<Int>();
        final d = arena<Int>();
        final h = arena<Int>();
        final min = arena<Int>();
        final s = arena<Double>();

        bindings.jme_jd_to_utc(jd, JME_CALENDAR_GREGORIAN, y, m, d, h, min, s);

        final int sec = s.value.floor();
        final int ms = ((s.value - sec) * 1000).round();
        final int micro = ((s.value - sec) * 1000000).round() % 1000;

        return DateTime.utc(
            y.value, m.value, d.value, h.value, min.value, sec, ms, micro);
      });
}
