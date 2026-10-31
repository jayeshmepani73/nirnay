import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../astrology/astronomy/jme_compat.dart';
import '../../astrology/core/config.dart' as config;
import '../../astrology/core/py_compat.dart' show PyDateTime;
import '../../astrology/core/py_json.dart' show pyJsonDumps;
import '../../astrology/core/runtime_clock.dart';
import '../../astrology/report/natal_report.dart';

/// A saved birth profile. [birth] uses the engine's birth-map keys.
class KundliProfile {
  const KundliProfile(
      {required this.id, required this.name, required this.birth});

  factory KundliProfile.fromJson(Map<String, Object?> j) => KundliProfile(
        id: j['id']! as String,
        name: j['name']! as String,
        birth: normalizeBirth(j['birth']! as Map<String, Object?>),
      );

  static const KundliProfile defaults =
      KundliProfile(id: 'default', name: config.name, birth: config.birth);

  final String id;
  final String name;
  final Map<String, Object> birth;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'birth': birth};

  String get dateText {
    String two(Object? v) => '$v'.padLeft(2, '0');
    return '${birth['year']}-${two(birth['month'])}-${two(birth['day'])} '
        '${two(birth['hour'])}:${two(birth['minute'])}:${two(birth['second'])}';
  }

  String get place => '${birth['place'] ?? ''}';
}

/// Coerces a decoded birth map to the engine's types (ints for the civil
/// fields, doubles for coordinates).
Map<String, Object> normalizeBirth(Map<String, Object?> b) {
  int i(String k) => (b[k]! as num).toInt();
  double d(String k) => (b[k] as num? ?? 0).toDouble();
  return {
    'year': i('year'),
    'month': i('month'),
    'day': i('day'),
    'hour': i('hour'),
    'minute': i('minute'),
    'second': i('second'),
    'timezone': b['timezone']! as String,
    'latitude': d('latitude'),
    'longitude': d('longitude'),
    'altitude': d('altitude'),
    'place': (b['place'] as String?) ?? '',
  };
}

/// Holds birth profiles and the generated report tree, which the Kundli
/// screens read. Generation runs the natal report in a background isolate.
class KundliController extends ChangeNotifier {
  KundliController({this.kernelPath});

  /// Reads an already generated tree (tests, previews).
  KundliController.fromDirectory(String dir, {KundliProfile? profile})
      : kernelPath = null {
    outDir = dir;
    if (profile != null) {
      active = profile;
      profiles = [profile];
    }
  }

  static const _prefsKey = 'kundli_profiles_v1';
  static const _activeKey = 'kundli_active_v1';

  final String? kernelPath;
  List<KundliProfile> profiles = [KundliProfile.defaults];
  KundliProfile active = KundliProfile.defaults;
  String? outDir;
  bool busy = false;
  String? error;
  DateTime? generatedAt;
  String? _root;
  final Map<String, Object?> _cache = {};

  bool get hasReport =>
      outDir != null && File('$outDir/Divisional_Charts/D1.json').existsSync();

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null) {
      try {
        profiles = [
          for (final p in jsonDecode(raw) as List<Object?>)
            KundliProfile.fromJson(p! as Map<String, Object?>),
        ];
      } on Object {
        profiles = [KundliProfile.defaults];
      }
    }
    if (profiles.isEmpty) {
      profiles = [KundliProfile.defaults];
    }
    final id = prefs.getString(_activeKey);
    active =
        profiles.firstWhere((p) => p.id == id, orElse: () => profiles.first);
    _root = '${(await getApplicationDocumentsDirectory()).path}/kundli';
    _useActiveDir();
    notifyListeners();
  }

  void _useActiveDir() {
    if (_root == null) {
      return;
    }
    outDir = '$_root/${active.id}';
    _cache.clear();
    final d1 = File('$outDir/Divisional_Charts/D1.json');
    generatedAt = d1.existsSync() ? d1.lastModifiedSync() : null;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode([for (final p in profiles) p.toJson()]),
    );
    await prefs.setString(_activeKey, active.id);
  }

  Future<void> saveProfile(KundliProfile p, {bool activate = true}) async {
    final i = profiles.indexWhere((x) => x.id == p.id);
    if (i >= 0) {
      profiles[i] = p;
      // A changed birth invalidates the cached report.
      final dir = Directory('${_root ?? ''}/${p.id}');
      if (_root != null && dir.existsSync()) {
        dir.deleteSync(recursive: true);
      }
    } else {
      profiles.add(p);
    }
    if (activate) {
      active = p;
    }
    _useActiveDir();
    await _save();
    notifyListeners();
  }

  Future<void> select(KundliProfile p) async {
    active = p;
    _useActiveDir();
    await _save();
    notifyListeners();
  }

  /// Generates the report for the active profile.
  Future<void> generate() async {
    final k = kernelPath;
    final out = outDir;
    if (k == null || out == null || busy) {
      return;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      final yogaPath = '$_root/yogas_merged_comprehensive.json';
      final yf = File(yogaPath);
      if (!yf.existsSync()) {
        final data = await rootBundle
            .loadString('assets/astrology/yogas_merged_comprehensive.json');
        yf
          ..createSync(recursive: true)
          ..writeAsStringSync(data);
      }
      final birth = active.birth;
      final name = active.name;
      final live = await Isolate.run(() {
        configureJmeCompat(kernelPath: k);
        final now = configureRun(const [], const {});
        Directory(out).createSync(recursive: true);
        final report = NatalReport(
          birth: birth,
          current: {
            'latitude': birth['latitude']!,
            'longitude': birth['longitude']!,
            'altitude': birth['altitude']!,
            'timezone': birth['timezone']!,
          },
          nowUtc: now,
          outDir: out,
          yogaDbPath: yogaPath,
          name: name,
        );
        report.runWithAppExtras();
        return liveSections(report.exported);
      });
      _cache
        ..clear()
        ..addAll(live);
      generatedAt = DateTime.now();
    } on Object catch (e) {
      error = '$e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Report files under [folder], sorted, without the `.json` suffix.
  List<String> files(String folder) {
    final d = Directory('$outDir/$folder');
    if (outDir == null || !d.existsSync()) {
      return const [];
    }
    final names = [
      for (final f in d.listSync().whereType<File>())
        if (f.path.endsWith('.json'))
          f.uri.pathSegments.last.replaceAll('.json', ''),
    ]..sort(compareNatural);
    return names;
  }

  /// Folders present in the report.
  List<String> folders() {
    final d = Directory(outDir ?? '');
    if (outDir == null || !d.existsSync()) {
      return const [];
    }
    return [
      for (final e in d.listSync().whereType<Directory>())
        e.uri.pathSegments.where((s) => s.isNotEmpty).last,
    ]..sort();
  }

  /// Decoded JSON for `folder/name` (without `.json`), or null when absent.
  Object? read(String rel) {
    if (_cache.containsKey(rel)) {
      return _cache[rel];
    }
    final f = File('$outDir/$rel.json');
    final v = f.existsSync() ? jsonDecode(f.readAsStringSync()) : null;
    _cache[rel] = v;
    return v;
  }

  /// Like [read] but decodes off the UI isolate (large dasha files).
  Future<Object?> load(String rel) async {
    if (_cache.containsKey(rel)) {
      return _cache[rel];
    }
    final path = '$outDir/$rel.json';
    final v = await Isolate.run(() {
      final f = File(path);
      return f.existsSync() ? jsonDecode(f.readAsStringSync()) : null;
    });
    _cache[rel] = v;
    return v;
  }
}

/// The sections computed by the engines in this run, as the screens read
/// them (JSON values), keyed like the report files. Dasha timelines are
/// left to the files, which reshape them on export.
Map<String, Object?> liveSections(Map<String, Object?> exported) {
  final out = <String, Object?>{};
  for (final e in exported.entries) {
    if (e.key.startsWith('Dashas/') || !e.key.contains('/')) {
      continue;
    }
    try {
      out[e.key] = jsonDecode(pyJsonDumps(e.value,
          defaultFn: (o) => o is PyDateTime ? o.isoformat() : '$o'));
    } on Object {
      // Values Python itself cannot encode stay file-backed.
    }
  }
  return out;
}

/// Orders `D2` before `D10` and plain text alphabetically.
int compareNatural(String a, String b) {
  final ra = RegExp(r'^D(\d+)$').firstMatch(a);
  final rb = RegExp(r'^D(\d+)$').firstMatch(b);
  if (ra != null && rb != null) {
    return int.parse(ra[1]!).compareTo(int.parse(rb[1]!));
  }
  if (ra != null) {
    return -1;
  }
  if (rb != null) {
    return 1;
  }
  return a.compareTo(b);
}
