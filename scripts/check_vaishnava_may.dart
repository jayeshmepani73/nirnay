import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final svc = PanchangService(jme);
  for (final ds in [
    '2026-07-10',
    '2026-07-11',
    '2026-07-12',
    '2026-11-20',
    '2026-11-21',
    '2026-11-22',
    '2026-05-26',
    '2026-05-27',
  ]) {
    final d = DateTime.parse(ds);
    final snap = svc.getDailyPanchang(
      date: d,
      latitude: 23.2472446,
      longitude: 69.668339,
    );
    final details = (snap['details'] as Map?) ?? snap;
    final v = ((details['Ekadashi_Observance'] as Map?)?['ekadashi_vaishnava']
            as Map?) ??
        {};
    print(
        '$ds fasting=${v['fasting_day']} status=${v['status']} case=${v['case_key']}');
  }
}
