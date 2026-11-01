import 'package:flutter/material.dart';

/// A horizontal band from sunrise to sunset showing the day's named windows
/// (from the payload's `classical_karmakala` list) as coloured blocks, with a
/// marker at the current minute and a wrapping legend underneath.
class DayTimelineBand extends StatelessWidget {
  const DayTimelineBand({
    required this.windows,
    required this.sunrise,
    required this.sunset,
    this.now,
    super.key,
  });

  /// Raw `classical_karmakala` entries (name, start, end).
  final List<Map<String, dynamic>> windows;
  final DateTime sunrise;
  final DateTime sunset;
  final DateTime? now;

  static const _good = {
    'Abhijit Muhurta',
    'Vijaya Muhurta',
    'Brahma Muhurta',
    'Amrita Kaal',
    'Godhuli Muhurta',
  };
  static const _bad = {
    'Rahu Kaal',
    'Gulika Kaal',
    'Yamaganda',
    'Dur Muhurta (Ahi)',
    'Dur Muhurta (Isha)',
    'Varjyam (Nakshatra Tyajya)',
  };

  static bool isGood(String name) => _good.contains(name);
  static bool isBad(String name) => _bad.contains(name);

  /// The windows that overlap daylight, with their parsed times.
  List<(String, DateTime, DateTime)> daylightWindows() {
    final out = <(String, DateTime, DateTime)>[];
    for (final w in windows) {
      final name = w['name']?.toString() ?? '';
      final s = DateTime.tryParse(w['start']?.toString() ?? '');
      final e = DateTime.tryParse(w['end']?.toString() ?? '');
      if (name.isEmpty || s == null || e == null) continue;
      if (!e.isAfter(sunrise) || !s.isBefore(sunset)) continue;
      out.add((name, s, e));
    }
    return out;
  }

  static String _hm(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final span = sunset.difference(sunrise).inSeconds;
    if (span <= 0) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final good = Colors.green.shade400;
    final bad = scheme.error;
    final list = daylightWindows();
    double frac(DateTime t) =>
        (t.difference(sunrise).inSeconds / span).clamp(0.0, 1.0);
    Color colour(String n) => isGood(n)
        ? good
        : isBad(n)
            ? bad
            : scheme.primary;
    final n = now;
    final showNow = n != null && !n.isBefore(sunrise) && n.isBefore(sunset);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth;
          return SizedBox(
            height: 28,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  top: 6,
                  bottom: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                for (final (name, s, e) in list)
                  Positioned(
                    left: w * frac(s),
                    width: (w * (frac(e) - frac(s))).clamp(2.0, w),
                    top: 6,
                    bottom: 6,
                    child: Tooltip(
                      message: '$name ${_hm(s)} – ${_hm(e)}',
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colour(name).withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                if (showNow)
                  Positioned(
                    left: (w * frac(n)) - 1,
                    width: 2,
                    top: 0,
                    bottom: 0,
                    child: ColoredBox(color: scheme.onSurface),
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
                child: Text('Sunrise ${_hm(sunrise)}',
                    style: Theme.of(context).textTheme.bodySmall)),
            Text('Sunset ${_hm(sunset)}',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final (name, s, e) in list)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: colour(name),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('$name ${_hm(s)}–${_hm(e)}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
