import 'dart:async';
import 'dart:collection';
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
      {required this.id,
      required this.name,
      required this.birth,
      this.gender = ''});

  factory KundliProfile.fromJson(Map<String, Object?> j) => KundliProfile(
        id: j['id']! as String,
        name: j['name']! as String,
        birth: normalizeBirth(j['birth']! as Map<String, Object?>),
        gender: (j['gender'] as String?) ?? '',
      );

  /// Choices for [gender]; empty means not given.
  static const genders = ['Male', 'Female', 'Other'];

  static const KundliProfile defaults =
      KundliProfile(id: 'default', name: config.name, birth: config.birth);

  final String id;
  final String name;
  final Map<String, Object> birth;

  /// 'Male', 'Female', 'Other' or '' (not given).
  final String gender;

  /// The birth map handed to the engines: Male and Female reach the
  /// gender-dependent rules; Other and unset keep the engines' defaults.
  Map<String, Object> get engineBirth => {
        ...birth,
        if (gender == 'Male' || gender == 'Female') 'gender': gender,
      };

  Map<String, Object?> toJson() =>
      {'id': id, 'name': name, 'birth': birth, 'gender': gender};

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

  /// Decoded sections, keyed `profile|rel`; kept across profile switches
  /// and dropped when a profile's birth data or report changes.
  final Map<String, Object?> _memo = {};
  List<String>? _folders;

  /// The instant the time-based sections are shown for; null means the
  /// report's own generation time.
  DateTime? snapshot;

  /// True while sections for [snapshot] are being computed.
  bool snapshotBusy = false;
  String? snapshotError;
  Timer? _snapDebounce;

  /// Live sections of recent snapshot runs, keyed `profile|utc iso`, newest
  /// last (at most [_snapKeep]).
  final LinkedHashMap<String, Map<String, Object?>> _snapRuns = LinkedHashMap();
  static const _snapKeep = 6;

  String _key(String rel) => '${active.id}|$rel';

  String? get _snapKey => snapshot == null
      ? null
      : '${active.id}|${snapshot!.toUtc().toIso8601String()}';

  Map<String, Object?>? get _snapSections =>
      _snapKey == null ? null : _snapRuns[_snapKey];

  /// Whether the time-based sections on screen match [snapshot].
  bool get snapshotReady => snapshot == null || _snapSections != null;

  void _forget(String profileId) {
    _memo.removeWhere((k, _) => k.startsWith('$profileId|'));
    _snapRuns.removeWhere((k, _) => k.startsWith('$profileId|'));
  }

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
    _folders = null;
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
      _forget(p.id);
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

  /// Removes [p] and its generated report; the last profile stays.
  Future<void> deleteProfile(KundliProfile p) async {
    if (profiles.length <= 1) {
      return;
    }
    profiles.removeWhere((x) => x.id == p.id);
    final dir = Directory('${_root ?? ''}/${p.id}');
    if (_root != null && dir.existsSync()) {
      await dir.delete(recursive: true);
    }
    _forget(p.id);
    if (active.id == p.id) {
      active = profiles.first;
      _useActiveDir();
    }
    await _save();
    notifyListeners();
  }

  Future<void> select(KundliProfile p) async {
    active = p;
    snapshot = null;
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
      await _ensureYogaDb(yogaPath);
      final birth = active.engineBirth;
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
      _forget(active.id);
      for (final e in live.entries) {
        _memo[_key(e.key)] = e.value;
      }
      _folders = null;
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

  /// Folders present in the report (listed once per report).
  List<String> folders() {
    final d = Directory(outDir ?? '');
    if (outDir == null || !d.existsSync()) {
      return const [];
    }
    return _folders ??= [
      for (final e in d.listSync().whereType<Directory>())
        e.uri.pathSegments.where((s) => s.isNotEmpty).last,
    ]..sort();
  }

  /// A value already in memory for [rel], if any.
  (bool, Object?) _cached(String rel) {
    final snap = _snapSections;
    if (snap != null && snap.containsKey(rel)) {
      return (true, snap[rel]);
    }
    final k = _key(rel);
    return _memo.containsKey(k) ? (true, _memo[k]) : (false, null);
  }

  /// Decoded JSON for `folder/name` (without `.json`), or null when absent.
  Object? read(String rel) {
    final (hit, v) = _cached(rel);
    if (hit) {
      return v;
    }
    final f = File('$outDir/$rel.json');
    final d = f.existsSync() ? jsonDecode(f.readAsStringSync()) : null;
    _memo[_key(rel)] = d;
    return d;
  }

  final Map<String, Future<Object?>> _loading = {};

  /// Like [read] but decodes off the UI isolate; concurrent calls share
  /// one decode.
  Future<Object?> load(String rel) async {
    final (hit, v) = _cached(rel);
    if (hit) {
      return v;
    }
    final k = _key(rel);
    final path = '$outDir/$rel.json';
    return _loading[k] ??= _decodeInIsolate(path).then((d) {
      _memo[k] = d;
      return d;
    }).whenComplete(() {
      // A block body: returning the removed future would await itself.
      unawaited(_loading.remove(k));
    });
  }

  /// Decodes [rels] in the background so the next screen opens at once.
  void prefetch(Iterable<String> rels) {
    for (final r in rels) {
      unawaited(load(r).catchError((Object _) => null));
    }
  }

  // ---- Snapshot time for transit and other time-based sections ----

  /// Moves [snapshot] by [d] (from now when unset) and recomputes the
  /// time-based sections after a short pause, so quick taps run once.
  void stepSnapshot(Duration d) =>
      setSnapshot((snapshot ?? DateTime.now()).add(d));

  /// Sets [snapshot]; null goes back to the report's own time.
  void setSnapshot(DateTime? t) {
    snapshot = t == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            t.millisecondsSinceEpoch ~/ 1000 * 1000);
    snapshotError = null;
    _snapDebounce?.cancel();
    if (t != null && !snapshotReady) {
      _snapDebounce = Timer(const Duration(milliseconds: 700), _runSnapshot);
    }
    notifyListeners();
  }

  /// Report sections computed for [snapshot] (in memory only; the saved
  /// natal report is untouched).
  Future<void> _runSnapshot() async {
    final k = kernelPath;
    final key = _snapKey;
    if (k == null || key == null || _root == null || snapshotBusy) {
      return;
    }
    snapshotBusy = true;
    notifyListeners();
    final birth = active.engineBirth;
    final name = active.name;
    final iso = '${snapshot!.toUtc().toIso8601String().split('.').first}Z';
    final yogaPath = '$_root/yogas_merged_comprehensive.json';
    try {
      await _ensureYogaDb(yogaPath);
      final live = await Isolate.run(() {
        configureJmeCompat(kernelPath: k);
        final now = configureRun(['--now', iso], const {});
        final out = Directory.systemTemp.createTempSync('kundli_snap_');
        try {
          final report = NatalReport(
            birth: birth,
            current: {
              'latitude': birth['latitude']!,
              'longitude': birth['longitude']!,
              'altitude': birth['altitude']!,
              'timezone': birth['timezone']!,
            },
            nowUtc: now,
            outDir: out.path,
            yogaDbPath: yogaPath,
            name: name,
          );
          report.runWithAppExtras();
          return liveSections(report.exported);
        } finally {
          out.deleteSync(recursive: true);
        }
      });
      _snapRuns[key] = live;
      while (_snapRuns.length > _snapKeep) {
        _snapRuns.remove(_snapRuns.keys.first);
      }
    } on Object catch (e) {
      snapshotError = '$e';
    } finally {
      snapshotBusy = false;
      notifyListeners();
    }
    // The snapshot moved while computing: catch up.
    if (snapshotError == null && !snapshotReady) {
      unawaited(_runSnapshot());
    }
  }

  Future<void> _ensureYogaDb(String yogaPath) async {
    final yf = File(yogaPath);
    if (!yf.existsSync()) {
      final data = await rootBundle
          .loadString('assets/astrology/yogas_merged_comprehensive.json');
      yf
        ..createSync(recursive: true)
        ..writeAsStringSync(data);
    }
  }
}

/// Top level so the isolate closure captures only the path (a closure in
/// an instance method would also carry the controller).
Future<Object?> _decodeInIsolate(String path) =>
    Isolate.run(() => _decodeFile(path));

Object? _decodeFile(String path) {
  final f = File(path);
  return f.existsSync() ? jsonDecode(f.readAsStringSync()) : null;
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
