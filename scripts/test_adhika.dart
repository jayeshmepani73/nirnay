import 'package:nirnay_flutter/src/engine/festival_data.dart';

void main() {
  final adhikaF = FestivalData.festivals.values
      .where((r) => r['fasting'] != true && r['adhika_only'] == true)
      .length;
  final adhikaV = FestivalData.festivals.values
      .where((r) => r['fasting'] == true && r['adhika_only'] == true)
      .length;

  print('Adhika Festivals: $adhikaF');
  print('Adhika Vrats: $adhikaV');
}
