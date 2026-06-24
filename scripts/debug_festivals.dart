import 'dart:io';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() async {
  print('Testing JPL Engine Festival Loading...');

  // Use the local bsp file
  final kernelPath = 'assets/kernels/de440s.bsp';
  if (!File(kernelPath).existsSync()) {
    print('Kernel file not found at $kernelPath');
    return;
  }

  final jme = JmeEph();
  jme.configureEngine('JPL', jplFile: kernelPath);

  final service = PanchangService(jme);
  final year = 2026;
  final lat = 23.2472446;
  final lon = 69.668339;

  print('Calculating festivals for $year...');
  final stopwatch = Stopwatch()..start();
  final festivals = service.getYearlyFestivals(year, lat, lon);
  stopwatch.stop();

  print('Found ${festivals.length} festivals.');
  print('Calculation took ${stopwatch.elapsedMilliseconds}ms');

  if (festivals.isEmpty) {
    print('WARNING: Festivals list is empty!');
  } else {
    final firstDate = festivals['data'].keys.first;
    final firstFest = festivals['data'][firstDate].first;
    print('First festival: ${firstFest['name']} on $firstDate');
  }

  exit(festivals.isEmpty ? 1 : 0);
}
