import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'dart:io';

void main() async {
  final jme = JmeEph();
  jme.configureEngine('JPL', jplFile: 'assets/kernels/de440s.bsp');
  final service = PanchangService(jme);

  // Bhuj
  const lat = 23.2472446;
  const lon = 69.668339;

  final festivals = service.getYearlyFestivals(2026, lat, lon);
  final vrats = service.getYearlyVrats(2026, lat, lon);

  print('Festivals:');
  print(r"  Entry Count: ${festivals['metadata']['entry_count']}");
  print(r"  Unique Count: ${festivals['metadata']['total_festivals']}");

  print('Vrats:');
  print(r"  Entry Count: ${vrats['metadata']['entry_count']}");
  print(r"  Unique Count: ${vrats['metadata']['total_vrats']}");
}
