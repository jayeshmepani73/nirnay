import 'package:nirnay_flutter/src/engine/festival_data.dart';

void main() {
  int total = FestivalData.festivals.length;
  int fasting =
      FestivalData.festivals.values.where((r) => r['fasting'] == true).length;
  int nonFasting =
      FestivalData.festivals.values.where((r) => r['fasting'] != true).length;

  print("Total Rules: $total");
  print("Fasting (Vrats): $fasting");
  print("Non-Fasting (Festivals): $nonFasting");

  int tithiVratas = FestivalData.tithiVratas.length;
  print("Tithi Vratas: $tithiVratas");
}
