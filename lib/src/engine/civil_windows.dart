import 'package:nirnay_flutter/src/engine/civil_calendar.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart'
    show PanchangService;

class CivilWindowBuilder {
  List<Map<String, dynamic>> buildCivilCalendarWindows(DateTime start,
      DateTime endDay, dynamic Function(DateTime) valueResolver) {
    var windowStart = start;
    dynamic activeValue = valueResolver(windowStart);

    while (true) {
      final previousDate = windowStart.subtract(const Duration(days: 1));
      if (valueResolver(previousDate) != activeValue) {
        break;
      }
      windowStart = previousDate;
    }

    final windows = <Map<String, dynamic>>[];
    for (var date = windowStart;;) {
      final nextDate = date.add(const Duration(days: 1));
      final dynamic nextValue = valueResolver(nextDate);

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

  /// Civil Gregorian day-walk approximation (month ≥ April for Vikram/Śaka).
  ///
  /// Prefer [PanchangService.getCalendarPeriodWindowsRange], which builds
  /// era/Saṃvatsara windows from Amānta month starts (panchang-core 11.0.0).
  /// This helper remains for lightweight civil-only consumers and Brihaspati
  /// continuous (~21 Apr) name windows.
  Map<String, dynamic> getAllCivilWindows(DateTime start, DateTime end) => {
        'vikram_samvat_windows': buildCivilCalendarWindows(
            start,
            end,
            (d) => CivilCalendarService.getSamvat(
                d.year, d.month)['Vikram_Samvat']),
        'saka_samvat_windows': buildCivilCalendarWindows(
            start,
            end,
            (d) =>
                CivilCalendarService.getSamvat(d.year, d.month)['Saka_Samvat']),
        'kali_samvat_windows': buildCivilCalendarWindows(
            start,
            end,
            (d) => CivilCalendarService.getKaliSamvat(
                CivilCalendarService.getSamvat(d.year, d.month)['Vikram_Samvat']
                    as int)),
        'samvatsara_windows': buildCivilCalendarWindows(
            start,
            end,
            (d) => CivilCalendarService.getSamvatsaraSouth(
                CivilCalendarService.getSamvat(d.year, d.month)['Vikram_Samvat']
                    as int)),
        'samvatsara_south_windows': buildCivilCalendarWindows(
            start,
            end,
            (d) => CivilCalendarService.getSamvatsaraSouth(
                CivilCalendarService.getSamvat(d.year, d.month)['Vikram_Samvat']
                    as int)),
        'samvatsara_north_windows': buildCivilCalendarWindows(
            start,
            end,
            (d) => CivilCalendarService.getSamvatsaraNorth(
                CivilCalendarService.getSamvat(d.year, d.month)['Vikram_Samvat']
                    as int)),
        'samvatsara_brihaspati_windows': buildCivilCalendarWindows(
            start, end, CivilCalendarService.getSamvatsaraBrihaspati),
        // Gujarati name tracks Kartika year; civil-day windows use approximate
        // April-based Vikram→Gujarati (VS−1). Full calendar-period API uses
        // Amanta_Index for the exact Kartika boundary.
        'samvatsara_gujarati_windows':
            buildCivilCalendarWindows(start, end, (d) {
          final vikram =
              CivilCalendarService.getSamvat(d.year, d.month)['Vikram_Samvat']
                  as int;
          final gujaratiApprox = vikram - 1;
          return CivilCalendarService.getSamvatsaraGujarati(gujaratiApprox);
        }),
      };
}
