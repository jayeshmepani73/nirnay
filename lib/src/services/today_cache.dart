import 'package:intl/intl.dart';

import '../settings/app_settings.dart';
import 'panchang_service.dart';
import 'view_cache_store.dart';

/// Disk-cache keys for today's panchang. A payload is computed once per
/// key (panchang day, place, time zone, calendar settings); opening the app
/// again the same day reads it without any engine call.
class TodayCache {
  TodayCache(this.store, this.kernelPath);

  static const boundaryNamespace = 'day_boundary_v1';

  final ViewCacheStore store;
  final String? kernelPath;

  /// The panchang day of [time] as `PanchangService.panchangAnchorDate`
  /// resolves it (the day starts at sunrise), from a per-date sunrise
  /// boundary computed once per date and place and then read from disk.
  Future<DateTime> panchangDay(AppSettings settings, DateTime time) async {
    final civil = DateTime(time.year, time.month, time.day);
    if (time == civil) return civil;
    final date = DateFormat('yyyy-MM-dd').format(civil);
    final key = [date, settings.latitude, settings.longitude, settings.timezone]
        .join('_');
    var cached = await store.readMap(boundaryNamespace, key);
    if (cached == null) {
      final us = await PanchangService.computeTask<int?>(
        'anchorBoundary',
        {
          'date': date,
          'latitude': settings.latitude,
          'longitude': settings.longitude,
        },
        kernelPath,
      );
      cached = {'us': us};
      await store.writeJson(boundaryNamespace, key, cached);
    }
    final us = (cached['us'] as num?)?.toInt();
    if (us != null && time.microsecondsSinceEpoch < us) {
      return civil.subtract(const Duration(days: 1));
    }
    return civil;
  }

  /// Cache key of today's payload for [settings] at [time].
  Future<String> key(AppSettings settings, DateTime time) async {
    var anchor = DateTime(time.year, time.month, time.day);
    try {
      anchor = await panchangDay(settings, time);
    } on Object catch (e) {
      // ignore: avoid_print
      print('Panchang day lookup failed, using the civil date: $e');
    }
    return [
      DateFormat('yyyy-MM-dd').format(anchor),
      settings.latitude,
      settings.longitude,
      settings.timezone,
      settings.monthType.name,
      settings.yearType.name,
    ].join('_');
  }
}
