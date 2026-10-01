import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

import 'jme_jpl_bootstrap.dart';

const _ist = Duration(hours: 5, minutes: 30);

String _clock(double jd, JmeEph jme) {
  final utc = jme.jdToUtcDateTime(jd);
  final local = utc.add(_ist);
  final h = local.hour;
  final m = local.minute.toString().padLeft(2, '0');
  final ap = h >= 12 ? 'PM' : 'AM';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  final day = '${local.month}/${local.day}';
  return '$h12:$m $ap $day';
}

String _nowName(num raw) {
  final r = raw.toInt();
  return switch (r) {
    1 => 'Mrityu',
    2 => 'Agni',
    4 => 'Raja',
    6 => 'Chora',
    8 => 'Roga',
    _ => 'Shubha',
  };
}

String _oldName(num raw) {
  final r = raw.toInt();
  return switch (r) {
    1 => 'Mrityu',
    2 => 'Agni',
    4 => 'Raja',
    6 => 'Chora',
    7 => 'Roga',
    0 || 8 => 'Nish',
    _ => 'Shubha',
  };
}

void _day(PanchangService service, JmeEph jme, DateTime date) {
  final data = service.getDailyPanchang(
    date: date,
    latitude: 23.2472446,
    longitude: 69.668339,
  );
  final ctx = data['Resolution_Context'] as Map<String, dynamic>;
  final sunrise = (ctx['sunrise_jd'] as num).toDouble();
  final next = (ctx['next_sunrise_jd'] as num).toDouble();
  final sunriseUtc = jme.jdToUtcDateTime(sunrise).add(_ist);
  final vara = sunriseUtc.weekday % 7; // 0 = Sunday
  print(
      '\n==== ${date.toIso8601String().split('T').first} vara=$vara sunrise=${_clock(sunrise, jme)} next=${_clock(next, jme)} ====');

  final cuts = <double>{sunrise, next};
  void addWindow(Map<String, dynamic> row) {
    final a = (row['start_jd'] as num?)?.toDouble();
    final b = (row['end_jd'] as num?)?.toDouble();
    if (a == null || b == null) return;
    if (a > sunrise && a < next) cuts.add(a);
    if (b > sunrise && b < next) cuts.add(b);
  }

  final tithis = (data['Tithi_Windows'] as List).cast<Map<String, dynamic>>();
  final naks = (data['Nakshatra_Windows'] as List).cast<Map<String, dynamic>>();
  final lagnas = (data['lagna_table'] as List).cast<Map<String, dynamic>>();
  for (final row in tithis) {
    addWindow(row);
  }
  for (final row in naks) {
    addWindow(row);
  }
  for (final row in lagnas) {
    final a = (row['visible_start_jd'] as num?)?.toDouble() ??
        (row['start_jd'] as num?)?.toDouble();
    final b = (row['visible_end_jd'] as num?)?.toDouble() ??
        (row['end_jd'] as num?)?.toDouble();
    if (a != null && a > sunrise && a < next) cuts.add(a);
    if (b != null && b > sunrise && b < next) cuts.add(b);
  }
  final points = cuts.toList()..sort();

  int active(List<Map<String, dynamic>> rows, double jd, String indexKey) {
    for (final row in rows) {
      final a = (row['start_jd'] as num).toDouble();
      final b = (row['end_jd'] as num).toDouble();
      if (jd >= a && jd < b) return (row[indexKey] as num).toInt();
    }
    return -1;
  }

  int lagnaAt(double jd) {
    for (final row in lagnas) {
      final a = (row['visible_start_jd'] as num?)?.toDouble() ??
          (row['start_jd'] as num).toDouble();
      final b = (row['visible_end_jd'] as num?)?.toDouble() ??
          (row['end_jd'] as num).toDouble();
      if (jd >= a && jd < b) return (row['lagna_number'] as num).toInt();
    }
    return -1;
  }

  print('tithi windows:');
  for (final row in tithis) {
    print(
        '  ${row['index']} ${row['name']} ${_clock((row['start_jd'] as num).toDouble(), jme)} -> ${_clock((row['end_jd'] as num).toDouble(), jme)}');
  }
  print('nak windows:');
  for (final row in naks) {
    print(
        '  ${row['index']} ${row['name']} ${_clock((row['start_jd'] as num).toDouble(), jme)} -> ${_clock((row['end_jd'] as num).toDouble(), jme)}');
  }
  print('lagna:');
  for (final row in lagnas) {
    final a = (row['visible_start_jd'] as num).toDouble();
    final b = (row['visible_end_jd'] as num).toDouble();
    print(
        '  ${row['lagna_number']} ${row['sign_name']} ${_clock(a, jme)} -> ${_clock(b, jme)}');
  }

  String? prevNow;
  String? prevOld;
  for (var i = 0; i < points.length - 1; i++) {
    final a = points[i];
    final b = points[i + 1];
    if (b - a < 0.5 / 86400) continue;
    final mid = (a + b) / 2;
    final t = active(tithis, mid, 'index');
    final n = active(naks, mid, 'index');
    final l = lagnaAt(mid);
    final sum = t + (vara + 1) + n + l;
    final r = sum % 9;
    final now = _nowName(r);
    final old = _oldName(r);
    final mark = (now == prevNow && old == prevOld) ? ' SAME' : '';
    print(
        '${_clock(a, jme)} – ${_clock(b, jme)}  T$t N$n L$l sum=$sum rem=$r  now=$now old=$old$mark');
    prevNow = now;
    prevOld = old;
  }
}

void main() {
  final jme = createJplEngine(
    kernelPathOverride:
        '/home/shreesoftech/projects/test1/astro_packages/user-ffi-wrappers/panchang-core/data/de440.bsp',
  );
  final service = PanchangService(jme);
  _day(service, jme, DateTime(2026, 9, 30));
  _day(service, jme, DateTime(2026, 10, 1));
}
