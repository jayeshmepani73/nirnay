import '../../astrology/astronomy/ephemeris.dart' show getFullOrbitalData;
import '../../astrology/astronomy/jme_compat.dart';
import '../../src/services/engine_worker.dart';

/// One transiting body at an instant.
class TransitBody {
  const TransitBody(this.name, this.longitude, this.speed, this.prevSign);

  final String name;

  /// Sidereal longitude, degrees 0..360.
  final double longitude;

  /// Degrees per day; negative when retrograde.
  final double speed;

  /// Sign (0..11) a day earlier.
  final int prevSign;

  int get sign => longitude ~/ 30 % 12;

  /// Navamsha (D9) sign, 0..11.
  int get navamshaSign => (longitude * 9 / 30).floor() % 12;
  double get degreeInSign => longitude % 30;
  bool get retrograde => speed < 0;

  /// Entered its sign within the last day.
  bool get ingress => prevSign != sign;
}

const transitOrder = [
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
  'Rahu',
  'Ketu',
];

Map<String, Object> _utcBirth(DateTime t) => {
      'year': t.year,
      'month': t.month,
      'day': t.day,
      'hour': t.hour,
      'minute': t.minute,
      'second': t.second,
      'timezone': 'UTC',
      'latitude': 0.0,
      'longitude': 0.0,
      'altitude': 0.0,
    };

/// Sidereal positions of the nine grahas at [time] (worker isolate).
Future<List<TransitBody>> transitPositions(String kernelPath, DateTime time) =>
    EngineWorker.run(_positions, (kernelPath, time.toUtc()));

List<TransitBody> _positions((String, DateTime) job) {
  final (kernel, t) = job;
  configureJmeCompat(kernelPath: kernel);
  return withEngineSession(() {
    final (now, _, speed) = getFullOrbitalData(_utcBirth(t));
    final (prev, _, _) =
        getFullOrbitalData(_utcBirth(t.subtract(const Duration(days: 1))));
    return [
      for (final p in transitOrder)
        if (now[p] != null)
          TransitBody(p, now[p]!, speed[p] ?? 0, prev[p]! ~/ 30 % 12),
    ];
  });
}
