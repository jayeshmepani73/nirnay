/// pytz `timezone(name).localize(dt)` and `astimezone` reproduced on pytz's
/// own exported tables ([pytzZones]), including its whole-minute rounding of
/// historical offsets.
library;

import 'py_compat.dart';
import 'pytz_data.dart';

const int _us = 1000000;
// Seconds from 0001-01-01 to 1970-01-01.
const int _epochOrdinalSeconds = 62135596800;

/// One pytz time zone.
class PyTzZone {
  /// `pytz.timezone(name)`; throws [PyValueError] for an unknown zone
  /// (pytz raises `UnknownTimeZoneError`, a `KeyError`).
  factory PyTzZone(String name) {
    final z = pytzZones[name];
    if (z == null) {
      throw PyValueError("UnknownTimeZoneError: '$name'");
    }
    return PyTzZone._(name, z.$1, z.$2, z.$3);
  }

  PyTzZone._(this.zone, this._times, this._idx, this._infos);

  final String zone;
  final List<int> _times;
  final List<int> _idx;
  final List<(int, int, String)> _infos;

  bool get isStatic => _times.isEmpty;

  /// bisect_right over transition seconds with a naive wall value in micros
  /// since 0001-01-01 (pytz compares naive local datetimes to UTC times).
  int _bisectRight(int micros0001) {
    final secs = micros0001 ~/ _us - _epochOrdinalSeconds;
    final frac = micros0001 % _us;
    var lo = 0;
    var hi = _times.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      final t = _times[mid];
      // x < t  <=>  secs < t, or secs == t with no fraction is not less.
      final less = secs < t || (secs == t && frac < 0);
      if (less) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    return lo;
  }

  (int, int, String) _infoAt(int micros0001) {
    var i = _bisectRight(micros0001) - 1;
    if (i < 0) {
      i = 0;
    }
    return _infos[_idx[i]];
  }

  /// `tz.fromutc(utc_naive)` as used by normalize/astimezone.
  PyDateTime fromUtcMicros(int utcMicros0001) {
    if (isStatic) {
      final inf = _infos[0];
      return _shifted(utcMicros0001, inf.$1 * _us, inf.$3, zone);
    }
    final inf = _infoAt(utcMicros0001);
    return _shifted(utcMicros0001, inf.$1 * _us, inf.$3, zone);
  }

  // `utc_dt + offset` with the zone attached; leaving years 1..9999 raises
  // OverflowError as datetime arithmetic does.
  static PyDateTime _shifted(
    int utcMicros0001,
    int offset,
    String name,
    String zone,
  ) =>
      PyDateTime.fromOrdinalMicros(utcMicros0001, offset, name, zone)
          .addMicros(offset);

  /// `tz.localize(dt, is_dst=False)` (pytz's default).
  PyDateTime localize(PyDateTime dt, {bool isDst = false}) {
    if (dt.isAware) {
      throw PyValueError('Not naive datetime (tzinfo is already set)');
    }
    if (isStatic) {
      final inf = _infos[0];
      return dt.withWallOffset(inf.$1 * _us, inf.$3, zone);
    }
    final wall = dt.wallMicros;
    final possible = <int, (PyDateTime, (int, int, String))>{};
    for (final delta in const [-86400 * _us, 86400 * _us]) {
      final inf = _infoAt(wall + delta);
      final utc = wall - inf.$1 * _us;
      final loc = fromUtcMicros(utc);
      if (loc.wallMicros == wall) {
        possible.putIfAbsent(utc, () => (loc, inf));
      }
    }
    if (possible.length == 1) {
      return possible.values.first.$1;
    }
    if (possible.isEmpty) {
      const six = 6 * 3600 * _us;
      if (isDst) {
        final r = localize(dt.addMicros(six), isDst: true);
        return r.addMicros(-six);
      }
      final r = localize(dt.addMicros(-six));
      return r.addMicros(six);
    }
    var filtered = [
      for (final p in possible.values)
        if ((p.$2.$2 != 0) == isDst) p,
    ];
    if (filtered.length == 1) {
      return filtered.first.$1;
    }
    if (filtered.isEmpty) {
      filtered = possible.values.toList();
    }
    final byUtc = <int, PyDateTime>{
      for (final p in filtered) p.$1.wallMicros - p.$1.utcOffsetMicros!: p.$1,
    };
    final keys = byUtc.keys.toList()..sort();
    return byUtc[isDst ? keys.first : keys.last]!;
  }
}
