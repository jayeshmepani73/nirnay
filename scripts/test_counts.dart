import 'package:nirnay_flutter/src/engine/festival_data.dart';

void main() {
  final int total = FestivalData.festivals.length;
  final int fasting =
      FestivalData.festivals.values.where((r) => r['fasting'] == true).length;
  final int nonFasting =
      FestivalData.festivals.values.where((r) => r['fasting'] != true).length;

  print('Total Rules: $total');
  print('Fasting (Vrats): $fasting');
  print('Non-Fasting (Festivals): $nonFasting');

  final int tithiVratas = FestivalData.tithiVratas.length;
  print('Tithi Vratas: $tithiVratas');
}
