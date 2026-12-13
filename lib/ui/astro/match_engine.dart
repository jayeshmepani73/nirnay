import 'dart:convert';

import '../../astrology/astronomy/ephemeris.dart' show getAscendant, getPlanets;
import '../../astrology/astronomy/jme_compat.dart';
import '../../astrology/core/py_fraction.dart';
import '../../astrology/matchmaking/chart_input.dart' as ci;
import '../../astrology/matchmaking/engine.dart' as mm;
import '../../src/services/engine_worker.dart';

/// Runs the matchmaking engine for two births (engine birth maps) in a
/// worker isolate: Ashtakoota, Dashakoota, Kuja and Prasna Marga, each
/// with and without the cancellations.
Future<Map<String, Object?>> evaluateMatch({
  required String kernelPath,
  required Map<String, Object> groom,
  required Map<String, Object> bride,
}) =>
    EngineWorker.run(_evaluate, (kernelPath, groom, bride));

Map<String, Object?> _evaluate(
  (String, Map<String, Object>, Map<String, Object>) job,
) {
  final (kernelPath, groom, bride) = job;
  configureJmeCompat(kernelPath: kernelPath);
  return withEngineSession(() {
    Map<String, Object?> person(Map<String, Object> b) =>
        ci.personFromChart(getPlanets(b), getAscendant(b));
    // Exact fractions (points) become numbers for display.
    return (jsonDecode(jsonEncode(mm.evaluate(person(groom), person(bride)),
            toEncodable: (o) => o is PyFraction ? o.toDouble() : '$o')) as Map)
        .cast<String, Object?>();
  });
}
