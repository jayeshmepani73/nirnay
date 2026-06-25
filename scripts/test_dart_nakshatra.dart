import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';

void main() async {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final service = PanchangService(jme);

  final date19 = DateTime(2026, 4, 19);
  final date20 = DateTime(2026, 4, 20);

  final snap19 = service.getDailyPanchang(
    date: date19,
    latitude: 23.2472446,
    longitude: 69.668339,
  );
  final snap20 = service.getDailyPanchang(
    date: date20,
    latitude: 23.2472446,
    longitude: 69.668339,
  );

  print("April 19 Nakshatra:");
  print("  Name: ${snap19['Nakshatra']}");
  print("  Nakshatra Windows: ${snap19['Nakshatra_Windows']}");

  print("\nApril 20 Nakshatra:");
  print("  Name: ${snap20['Nakshatra']}");
  print("  Nakshatra Windows: ${snap20['Nakshatra_Windows']}");

  final rule = {
    'nakshatra_only': true,
    'nakshatra': 'Krittika',
    'karmakala_type': 'sunrise',
  };

  final resolved = service.ruleEngine.resolveNakshatraBasedFestival(
    'Masik Karthigai',
    rule,
    date19,
    snap19,
    snap20,
  );
  print("\nResolution: $resolved");
}
