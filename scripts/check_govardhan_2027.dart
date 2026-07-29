import 'dart:io';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final kernelCandidates = [
    'assets/kernels/de440s.bsp',
    'assets/kernels/de440.bsp',
    '../panchang-core/data/de440.bsp',
  ];
  String? kernel;
  for (final p in kernelCandidates) {
    if (File(p).existsSync()) {
      kernel = p;
      break;
    }
  }
  if (kernel == null) {
    stderr.writeln('NO_KERNEL');
    exit(2);
  }
  stdout.writeln('kernel=$kernel');
  final jme = JmeEph();
  jme.configureEngine('JPL', jplFile: kernel);
  final service = PanchangService(jme);
  const lat = 23.2472446;
  const lon = 69.668339;
  final festivals = service.getYearlyFestivals(2027, lat, lon);
  stdout.writeln('top keys=${festivals.keys.toList()}');
  final hits = <String, List<String>>{};

  void consider(String name, String date) {
    if (name == 'Govardhan Puja' || name == 'Bali Pratipada') {
      hits.putIfAbsent(name, () => []).add(date);
    }
  }

  final data = festivals['data'];
  if (data is Map) {
    data.forEach((date, list) {
      if (list is! List) return;
      for (final f in list) {
        if (f is! Map) continue;
        consider(
          f['name']?.toString() ?? f['name_key']?.toString() ?? '',
          date.toString(),
        );
      }
    });
  }
  final items = festivals['festivals'] ?? festivals['items'];
  if (items is List) {
    for (final f in items) {
      if (f is! Map) continue;
      final name = f['name']?.toString() ?? '';
      final dates = f['dates'];
      if (dates is List) {
        for (final d in dates) {
          consider(name, d.toString());
        }
      } else if (f['date'] != null) {
        consider(name, f['date'].toString());
      }
    }
  }

  // by-date nested under amanta-style
  for (final key in festivals.keys) {
    final v = festivals[key];
    if (v is Map && v['data'] is Map) {
      (v['data'] as Map).forEach((date, list) {
        if (list is! List) return;
        for (final f in list) {
          if (f is! Map) continue;
          consider(f['name']?.toString() ?? '', date.toString());
        }
      });
    }
  }

  stdout.writeln('hits=$hits');
  var failed = false;
  for (final name in ['Govardhan Puja', 'Bali Pratipada']) {
    final d = (hits[name] ?? []).toSet().toList()..sort();
    final ok = d.length == 1 && d.first.startsWith('2027-10-30');
    stdout.writeln('$name -> $d ${ok ? "OK" : "FAIL"}');
    if (!ok) failed = true;
  }
  exit(failed ? 1 : 0);
}
