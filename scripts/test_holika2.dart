import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import '../lib/src/services/panchang_service.dart';
import '../lib/src/engine/festival_data.dart';
import '../lib/src/engine/festival_rule_engine.dart';

void main() async {
  final jme = JmeLibrary();
  await jme.init();
  final service = PanchangService(jme);
  final year = 2026;
  final lat = 28.6139;
  final lon = 77.2090;
  
  final snapshots = <String, Map<String, dynamic>>{};
  var date = DateTime(2026, 3, 2).toUtc();
  var tomorrow = date.add(const Duration(days: 1));
  snapshots[date.toIso8601String().split('T')[0]] = service.getDailyPanchang(date: date, latitude: lat, longitude: lon);
  snapshots[tomorrow.toIso8601String().split('T')[0]] = service.getDailyPanchang(date: tomorrow, latitude: lat, longitude: lon);
  
  final ruleEngine = FestivalRuleEngine(jme);
  final rules = FestivalData.festivals['Holika Dahan']!;
  final resolved = ruleEngine.resolveMajorFestival('Holika Dahan', rules, date, snapshots[date.toIso8601String().split('T')[0]]!, snapshots[tomorrow.toIso8601String().split('T')[0]]!);
  print('Resolved: \$resolved');
}
