import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../astrology/astronomy/jme_compat.dart';
import '../../astrology/core/runtime_clock.dart';
import '../../astrology/report/natal_report.dart'
    show electionalSections, referenceSections;
import '../../src/services/engine_worker.dart';
import 'kundli_controller.dart' show liveSections;

/// Moment-only (electional) sections for a place and a time, computed in a
/// worker isolate and memoized per place and minute.
class ElectionalController extends ChangeNotifier {
  ElectionalController({required this.kernelPath});

  final String? kernelPath;
  double latitude = 0;
  double longitude = 0;
  String timezone = 'UTC';

  /// The chosen moment; null means now.
  DateTime? time;
  bool busy = false;
  String? error;
  Map<String, Object?>? sections;
  DateTime? sectionsTime;

  /// Fixed-input sections (vastu, katapayadi, yantras...), computed once.
  Map<String, Object?>? reference;

  static const referenceKeys = {
    'Dynamic_Anchors/Prasna_Mathematics',
    'Panchanga_Muhurta/Vastu_Ayadi_Report',
    'Dynamic_Anchors/Katapayadi_Numerology_Report',
    'Dynamic_Anchors/Samudrika_Physiognomy_Report',
    'Classical_Texts/Kala_Nirnaya_Report',
    'Classical_Texts/Vastu_Ayadi_Shadvarga_Report',
    'Classical_Texts/Anka_Yantra_Report',
  };

  final LinkedHashMap<String, Map<String, Object?>> _memo = LinkedHashMap();
  Timer? _debounce;

  void setPlace(double lat, double lon, String tz) {
    if (lat == latitude && lon == longitude && tz == timezone) {
      return;
    }
    latitude = lat;
    longitude = lon;
    timezone = tz;
    unawaited(refresh());
  }

  void setTime(DateTime? t) {
    time = t;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), refresh);
    notifyListeners();
  }

  Future<void> refresh() async {
    final k = kernelPath;
    if (k == null) {
      return;
    }
    final at = time ?? DateTime.now();
    final minute = DateTime.fromMillisecondsSinceEpoch(
        at.millisecondsSinceEpoch ~/ 60000 * 60000);
    final iso = '${minute.toUtc().toIso8601String().split('.').first}Z';
    final key = '$latitude|$longitude|$timezone|$iso';
    final hit = _memo[key];
    if (hit != null) {
      sections = hit;
      sectionsTime = minute;
      notifyListeners();
      return;
    }
    if (busy) {
      return;
    }
    busy = true;
    error = null;
    notifyListeners();
    final place = <String, Object>{
      'latitude': latitude,
      'longitude': longitude,
      'altitude': 0.0,
      'timezone': timezone,
    };
    final withReference = reference == null;
    try {
      final json = await EngineWorker.run(
          _electionalJson, (k, place, iso, withReference));
      final v = (jsonDecode(json) as Map).cast<String, Object?>();
      if (withReference) {
        reference = {
          for (final e in v.entries)
            if (referenceKeys.contains(e.key)) e.key: e.value,
        };
        v.removeWhere((k, _) => referenceKeys.contains(k));
      }
      _memo[key] = v;
      while (_memo.length > 24) {
        _memo.remove(_memo.keys.first);
      }
      sections = v;
      sectionsTime = minute;
    } on Object catch (e) {
      error = '$e';
    } finally {
      busy = false;
      notifyListeners();
    }
    // The time moved while computing.
    final want = time ?? DateTime.now();
    if (error == null &&
        want.difference(minute).inMinutes.abs() >= 1 &&
        time != null) {
      unawaited(refresh());
    }
  }
}

/// The electional (and optionally reference) sections as JSON, computed on
/// the engine isolate.
String _electionalJson((String, Map<String, Object>, String, bool) job) {
  final (kernel, place, iso, withReference) = job;
  configureJmeCompat(kernelPath: kernel);
  return withEngineSession(() {
    final now = configureRun(['--now', iso], const {});
    return jsonEncode(liveSections({
      ...electionalSections(place: place, nowUtc: now),
      if (withReference) ...referenceSections(),
    }));
  });
}
