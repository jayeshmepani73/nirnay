import 'package:nirnay_flutter/src/engine/civil_calendar.dart';

class CivilWindowBuilder {
  List<Map<String, dynamic>> buildCivilCalendarWindows(DateTime start,
      DateTime endDay, dynamic Function(DateTime) valueResolver) {
    DateTime windowStart = start;
    dynamic activeValue = valueResolver(windowStart);

    while (true) {
      DateTime previousDate = windowStart.subtract(const Duration(days: 1));
      if (valueResolver(previousDate) != activeValue) {
        break;
      }
      windowStart = previousDate;
    }

    List<Map<String, dynamic>> windows = [];
    for (DateTime date = windowStart;;) {
      DateTime nextDate = date.add(const Duration(days: 1));
      dynamic nextValue = valueResolver(nextDate);

      if (nextValue != activeValue) {
        windows.add({
          'name': activeValue.toString(),
          'start_iso': windowStart.toIso8601String(),
          'end_iso': date
              .add(const Duration(hours: 23, minutes: 59, seconds: 59))
              .toIso8601String(),
        });
        windowStart = nextDate;
        activeValue = nextValue;
      }

      if (date.isAfter(endDay) || date.isAtSameMomentAs(endDay)) {
        if (windows.isEmpty || windows.last['name'] != activeValue.toString()) {
          windows.add({
            'name': activeValue.toString(),
            'start_iso': windowStart.toIso8601String(),
            'end_iso': date
                .add(const Duration(hours: 23, minutes: 59, seconds: 59))
                .toIso8601String(),
          });
        }
        break;
      }
      date = nextDate;
    }

    return windows;
  }

  Map<String, dynamic> getAllCivilWindows(DateTime start, DateTime end) {
    return {
      'vikram_samvat_windows': buildCivilCalendarWindows(
          start,
          end,
          (d) =>
              CivilCalendarService.getSamvat(d.year, d.month)['Vikram_Samvat']),
      'saka_samvat_windows': buildCivilCalendarWindows(
          start,
          end,
          (d) =>
              CivilCalendarService.getSamvat(d.year, d.month)['Saka_Samvat']),
      'kali_samvat_windows': buildCivilCalendarWindows(
          start,
          end,
          (d) => CivilCalendarService.getKaliSamvat(
              CivilCalendarService.getSamvat(
                  d.year, d.month)['Vikram_Samvat'])),
      'samvatsara_windows': buildCivilCalendarWindows(
          start,
          end,
          (d) => CivilCalendarService.getSamvatsaraSouth(
              CivilCalendarService.getSamvat(
                  d.year, d.month)['Vikram_Samvat'])),
      'samvatsara_south_windows': buildCivilCalendarWindows(
          start,
          end,
          (d) => CivilCalendarService.getSamvatsaraSouth(
              CivilCalendarService.getSamvat(
                  d.year, d.month)['Vikram_Samvat'])),
      'samvatsara_north_windows': buildCivilCalendarWindows(
          start,
          end,
          (d) => CivilCalendarService.getSamvatsaraNorth(
              CivilCalendarService.getSamvat(
                  d.year, d.month)['Vikram_Samvat'])),
      'samvatsara_brihaspati_windows': buildCivilCalendarWindows(
          start,
          end,
          (d) => CivilCalendarService.getSamvatsaraBrihaspati(d)),
      // Gujarati name tracks Kartika year; civil-day windows use approximate
      // April-based Vikram→Gujarati lag is not applied here (month windows
      // use true Gujarati Samvat from Amanta index in the full panchang API).
      'samvatsara_gujarati_windows': buildCivilCalendarWindows(
          start,
          end,
          (d) {
            final vikram = CivilCalendarService.getSamvat(
                d.year, d.month)['Vikram_Samvat'] as int;
            // Civil approximation: Gujarati year is typically VS−1 until Kartika.
            // Full day API uses Amanta_Index for exact Kartika boundary.
            final gujaratiApprox = vikram - 1;
            return CivilCalendarService.getSamvatsaraGujarati(gujaratiApprox);
          }),
    };
  }
}
