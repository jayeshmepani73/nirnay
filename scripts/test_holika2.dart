import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/engine/festival_data.dart';
import 'package:nirnay_flutter/src/engine/festival_rule_engine.dart';

void main() async {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final service = PanchangService(jme);
  const year = 2026;
  const lat = 28.6139;
  const lon = 77.2090;

  final snapshots = <String, Map<String, dynamic>>{};
  final date = DateTime(2026, 3, 2).toUtc();
  final tomorrow = date.add(const Duration(days: 1));
  snapshots[date.toIso8601String().split('T')[0]] =
      service.getDailyPanchang(date: date, latitude: lat, longitude: lon);
  snapshots[tomorrow.toIso8601String().split('T')[0]] =
      service.getDailyPanchang(date: tomorrow, latitude: lat, longitude: lon);

  final ruleEngine = FestivalRuleEngine(jme: jme);
  final rules = FestivalData.festivals['Holika Dahan']!;
  final resolved = ruleEngine.resolveMajorFestival(
      'Holika Dahan',
      rules,
      date,
      snapshots[date.toIso8601String().split('T')[0]]!,
      snapshots[tomorrow.toIso8601String().split('T')[0]]!);
  print(r'Resolved: $resolved');
}
