import 'package:nirnay_flutter/src/engine/festival_data.dart';

void main() {
  final total = FestivalData.festivals.length;
  final fasting =
      FestivalData.festivals.values.where((r) => r['fasting'] == true).length;
  final nonFasting =
      FestivalData.festivals.values.where((r) => r['fasting'] != true).length;

  print('Total Rules: $total');
  print('Fasting (Vrats): $fasting');
  print('Non-Fasting (Festivals): $nonFasting');

  final tithiVratas = FestivalData.tithiVratas.length;
  print('Tithi Vratas: $tithiVratas');
}
