/// Yallop (1997) q-criterion: lib/src/engine/chandra_yallop.dart bound to the
/// astrology JME instance.
library;

import '../../src/engine/chandra_yallop.dart' as src;
import 'jme_compat.dart' as jme;

export '../../src/engine/chandra_yallop.dart'
    hide
        chandraYallopDirectedWaxing,
        chandraYallopEcliptic,
        chandraYallopEquatorial,
        chandraYallopEvaluateEvening,
        chandraYallopLstDeg,
        chandraYallopPhenoMoon;

Map<String, dynamic> chandraYallopEquatorial(double jd, int body) =>
    src.chandraYallopEquatorial(jme.jmeInstance, jd, body);

Map<String, dynamic> chandraYallopEcliptic(double jd, int body) =>
    src.chandraYallopEcliptic(jme.jmeInstance, jd, body);

double chandraYallopLstDeg(double jd, double lonEastDeg) =>
    src.chandraYallopLstDeg(jme.jmeInstance, jd, lonEastDeg);

Map<String, dynamic>? chandraYallopPhenoMoon(double jd) =>
    src.chandraYallopPhenoMoon(jme.jmeInstance, jd);

Map<String, dynamic> chandraYallopDirectedWaxing(double jd) =>
    src.chandraYallopDirectedWaxing(jme.jmeInstance, jd);

Map<String, dynamic> chandraYallopEvaluateEvening(
  double sunsetJd,
  double moonsetJd,
  double lat,
  double lon, [
  double elevationM = 0.0,
]) =>
    src.chandraYallopEvaluateEvening(
        jme.jmeInstance, sunsetJd, moonsetJd, lat, lon, elevationM);
