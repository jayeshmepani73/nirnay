// Port of astrology/tajika/patyayini.py: Patyayini dasha for the Tajika
// annual chart.
import '../core/py_compat.dart';

/// Patyayini dasha by the proportional method: each point's degrees in
/// its sign (the Ascendant and the seven planets) over their total, times
/// 365.256 days, in the order Ascendant, Sun ... Saturn.
List<Map<String, Object>> calculatePatyayiniDasha(
  Map<String, double> planets,
  double ascendant,
) {
  const candidates = [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ];

  final points = <String, double>{};
  var totalDeg = 0.0;

  final ascDeg = pyMod(ascendant, 30);
  points['Ascendant'] = ascDeg;
  totalDeg += ascDeg;

  for (final p in candidates) {
    final d = pyMod(pyMapGet(planets, p), 30);
    points[p] = d;
    totalDeg += d;
  }

  if (totalDeg == 0) {
    return [];
  }

  final dashaSeq = <Map<String, Object>>[];

  const order = [
    'Ascendant',
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ];

  for (final p in order) {
    final deg = points[p]!;
    final durationDays = (deg / totalDeg) * 365.256;

    dashaSeq.add({
      'lord': p,
      'krishnamsha_deg': deg,
      'duration_days': durationDays,
    });
  }

  return dashaSeq;
}
