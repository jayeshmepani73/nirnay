import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/festival_data.dart';
import 'package:nirnay_flutter/src/engine/festival_rule_engine.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final service = PanchangService(jme);
  final ruleEngine = FestivalRuleEngine(jme: jme);
  const lat = 23.2472446;
  const lon = 69.668339;

  for (final date in [
    DateTime(2026, 1, 19),
    DateTime(2026, 1, 20),
    DateTime(2026, 2, 18),
  ]) {
    final p =
        service.getDailyPanchang(date: date, latitude: lat, longitude: lon);
    final ctx = p['Resolution_Context'] as Map<String, dynamic>;
    print('${date.toIso8601String().split('T').first}');
    print('  tithi=${p['Tithi']}');
    print(
        '  sunset_jd=${ctx['sunset_jd']} next_sunrise_jd=${ctx['next_sunrise_jd']} moonset_jd=${p['Moonset_JD']}');
    print(
        '  elong=${ctx['moon_sun_elongation_at_sunset_degrees']} illum=${ctx['moon_illumination_at_sunset_percent']}');
  }

  final jan20 = service.getDailyPanchang(
      date: DateTime(2026, 1, 20), latitude: lat, longitude: lon);
  final jan21 = service.getDailyPanchang(
      date: DateTime(2026, 1, 21), latitude: lat, longitude: lon);
  Map<String, dynamic> fetchSnapshot(DateTime d) => service.getDailyPanchang(
      date: d, latitude: lat, longitude: lon);
  final resolved = ruleEngine.resolveMajorFestival(
    'Chandra Darshana',
    FestivalData.festivals['Chandra Darshana']!,
    DateTime(2026, 1, 20),
    jan20,
    jan21,
    fetchSnapshot,
  );
  print('Direct Jan20 resolve: $resolved');

  final vrats = service.getYearlyVrats(2026, lat, lon);
  final chandra = ((vrats['items'] as List?) ?? const [])
      .cast<Map<String, dynamic>>()
      .where((row) => row['name'] == 'Chandra Darshana')
      .map((row) => row['date'])
      .toList();
  final janRows = ((vrats['items'] as List?) ?? const [])
      .cast<Map<String, dynamic>>()
      .where((row) =>
          row['date'] == '2026-01-19' ||
          row['date'] == '2026-01-20' ||
          row['date'] == '2026-01-21')
      .map((row) => '${row['date']}::${row['name']} (${row['original_name']})')
      .toList();
  print('Chandra yearly dates: $chandra');
  print('Jan rows: $janRows');

  final month = service.getMonthCalendar(
      year: 2026, month: 1, latitude: lat, longitude: lon);
  for (final date in ['2026-01-19', '2026-01-20', '2026-01-21']) {
    final day = month[date] as Map<String, dynamic>? ?? const {};
    print('Month $date vrats=${day['vrats']}');
  }

  for (final entry in {
    'Ganga Dussehra': DateTime(2026, 5, 25),
    'Jyeshtha Amavasya': DateTime(2026, 5, 16),
    'Adhika Masik Shivaratri': DateTime(2026, 6, 14),
    'Yogini Ekadashi': DateTime(2026, 7, 11),
  }.entries) {
    final date = entry.value;
    final today =
        service.getDailyPanchang(date: date, latitude: lat, longitude: lon);
    final tomorrow = service.getDailyPanchang(
        date: date.add(const Duration(days: 1)), latitude: lat, longitude: lon);
    final resolved = ruleEngine.resolveMajorFestival(
      entry.key,
      FestivalData.festivals[entry.key]!,
      date,
      today,
      tomorrow,
    );
    print('Direct ${entry.key} ${date.toIso8601String().split('T').first}:');
    print('  month=${today['Hindu_Calendar']}');
    print('  tithi=${today['Tithi']}');
    print('  resolved=$resolved');
  }
}
