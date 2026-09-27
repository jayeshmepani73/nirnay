import 'jme_jpl_bootstrap.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = createJplEngine();
  final svc = PanchangService(jme);
  final d = DateTime(2026, 5, 27);
  final snap = svc.getDailyPanchang(
    date: d,
    latitude: 23.2472446,
    longitude: 69.668339,
  );
  final details = (snap['details'] as Map?) ?? snap;
  final v = ((details['Ekadashi_Observance'] as Map?)?['ekadashi_vaishnava']
          as Map?) ??
      {};
  print('smoke ok fasting=${v['fasting_day']} status=${v['status']}');
}
