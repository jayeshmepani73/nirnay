/// Port of `astrology/panchanga/muhurta/muhurta_service.py`.
///
/// The Python constructor takes the JME module for the lagna table; the
/// port's [LagnaTableCalculator] calls `jme_compat` directly, so the
/// constructor takes no arguments.
library;

import '../../core/py_compat.dart';
import 'chogadiya_calculator.dart';
import 'daily_periods_calculator.dart';
import 'gowri_panchangam_calculator.dart';
import 'hora_calculator.dart';
import 'inauspicious_periods_calculator.dart';
import 'lagna_table_calculator.dart';
import 'panchaka_rahita_table_calculator.dart';

/// Muhurta Service - Orchestrator for various time-based astrological systems.
/// Ported 1:1 from PHP panchang-core.
class MuhurtaService {
  final HoraCalculator hora = HoraCalculator();
  final ChogadiyaCalculator chogadiya = ChogadiyaCalculator();
  final DailyPeriodsCalculator daily = DailyPeriodsCalculator();
  final InauspiciousPeriodsCalculator inauspicious =
      InauspiciousPeriodsCalculator();
  final GowriPanchangamCalculator gowri = GowriPanchangamCalculator();
  final LagnaTableCalculator lagnaTable = LagnaTableCalculator();
  final PanchakaRahitaTableCalculator panchakaTable =
      PanchakaRahitaTableCalculator();

  Map<String, Object?> calculateHora(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    PyDateTime current,
    int varaIdx,
  ) =>
      hora.calculateHora(sunrise, sunset, nextSunrise, current, varaIdx);

  Map<String, Object?> calculateChogadiya(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    PyDateTime current,
    int varaIdx,
  ) =>
      chogadiya.calculateChogadiya(
        sunrise,
        sunset,
        nextSunrise,
        current,
        varaIdx,
      );

  Map<String, Object?> calculateBadTimes(
    PyDateTime sunrise,
    PyDateTime sunset,
    int varaIdx,
  ) =>
      inauspicious.calculateBadTimes(sunrise, sunset, varaIdx);

  Map<String, Object?> calculateAbhijitMuhurta(
    PyDateTime sunrise,
    PyDateTime sunset,
  ) =>
      daily.calculateAbhijitMuhurta(sunrise, sunset);

  List<Map<String, Object?>> calculateHoraTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) =>
      hora.calculateHoraTable(sunrise, sunset, nextSunrise, varaIdx);

  List<Map<String, Object?>> calculateChogadiyaTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) =>
      chogadiya.calculateChogadiyaTable(sunrise, sunset, nextSunrise, varaIdx);

  List<Map<String, Object?>> calculateMuhurtaTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) =>
      daily.calculateMuhurtaTable(sunrise, sunset, nextSunrise);

  List<Map<String, Object?>> calculateDaylightFivefoldDivision(
    PyDateTime sunrise,
    PyDateTime sunset,
  ) =>
      daily.calculateDaylightFivefoldDivision(sunrise, sunset);

  List<Map<String, Object?>> calculateNighttimeFivefoldDivision(
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) =>
      daily.calculateNighttimeFivefoldDivision(sunset, nextSunrise);

  List<Map<String, Object?>> calculateTenKalaDivision(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) =>
      daily.calculateTenKalaDivision(sunrise, sunset, nextSunrise);

  Map<String, Object?> calculateNishitaMuhurta(
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) =>
      daily.calculateNishitaMuhurta(sunset, nextSunrise);

  Map<String, Object?> calculateVijayaMuhurta(
    PyDateTime sunrise,
    PyDateTime sunset,
  ) =>
      daily.calculateVijayaMuhurta(sunrise, sunset);

  Map<String, Object?> calculateGodhuliMuhurta(
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) =>
      daily.calculateGodhuliMuhurta(sunset, nextSunrise);

  Map<String, Object?> calculateSandhya(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    PyDateTime solarNoon,
  ) =>
      daily.calculateSandhya(sunrise, sunset, nextSunrise, solarNoon);

  Map<String, Object?> calculateGowriPanchangam(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) =>
      gowri.calculateGowriPanchangam(sunrise, sunset, nextSunrise, varaIdx);

  Map<String, Object?> calculateKalaVela(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) =>
      gowri.calculateKalaVela(sunrise, sunset, nextSunrise, varaIdx);

  List<Map<String, Object?>> calculatePrahara(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) =>
      daily.calculatePrahara(sunrise, sunset, nextSunrise);

  Map<String, Object?> calculateBrahmaMuhurta(
    PyDateTime prevSunset,
    PyDateTime sunrise,
  ) =>
      daily.calculateBrahmaMuhurta(prevSunset, sunrise);

  List<Map<String, Object?>> calculateDurMuhurta(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) =>
      daily.calculateDurMuhurta(sunrise, sunset, nextSunrise, varaIdx);

  Map<String, Object?> calculateVarjyam(
    int nakIdx,
    double startJd,
    double endJd,
    String tz,
  ) =>
      inauspicious.calculateVarjyam(nakIdx, startJd, endJd, tz);

  List<Map<String, Object?>> calculateNakshatraPeriodWindows(
    String typeStr,
    int nakIdx,
    double startJd,
    double endJd,
    String tz,
    double sJd,
    double eJd,
  ) =>
      inauspicious.calculateNakshatraPeriodWindows(
        typeStr,
        nakIdx,
        startJd,
        endJd,
        tz,
        sJd,
        eJd,
      );

  Map<String, Object?> calculatePradoshaKaal(
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int tithiNum,
  ) =>
      inauspicious.calculatePradoshaKaal(sunset, nextSunrise, tithiNum);

  Map<String, Object?> calculateLagna(
    PyDateTime current,
    double ayan,
    double lat,
    double lon,
  ) =>
      lagnaTable.calculateLagna(current, ayan, lat, lon);

  List<Map<String, Object?>> calculateLagnaTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    double ayan,
    double lat,
    double lon,
  ) =>
      lagnaTable.calculateLagnaTable(
        sunrise,
        sunset,
        nextSunrise,
        ayan,
        lat,
        lon,
      );

  List<Map<String, Object?>> calculatePanchakaRahitaTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
    List<Map<String, Object?>> lagnaTable,
    List<Map<String, Object?>> tithiIntervals,
    List<Map<String, Object?>> nakshatraIntervals,
    Object? tz,
  ) =>
      panchakaTable.calculatePanchakaRahitaTable(
        sunrise,
        sunset,
        nextSunrise,
        varaIdx,
        lagnaTable,
        tithiIntervals,
        nakshatraIntervals,
        tz,
      );
}
