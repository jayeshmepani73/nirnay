/// Vendored muhurta activity-rule spec data (read-only).
///
/// Port of `astrology/panchanga/muhurta/activity_rules/spec_data.py`. Every
/// rule, condition, definition, variant group, precedence edge and switch the
/// evaluator uses comes from the JSON files in
/// `assets/muhurta_activity_rules/`, byte-identical copies of the astrology
/// repo's vendored spec (sha256 pinned in `MANIFEST.json`, checked by
/// [verifyManifest]). Nothing here is retyped by hand.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/py_compat.dart' show pyStrCompare;

/// The vendored spec files the engine reads (MANIFEST.json order).
const List<String> specFileNames = [
  'evaluation_spec.json',
  'input_fields.json',
  'config.json',
  'definitions.json',
  'profiles.json',
  'precedence.json',
  'variants.json',
  'coverage.json',
  'normalized_corpus.json',
];

/// Asset directory of the vendored spec.
const String specAssetDir = 'assets/muhurta_activity_rules';

bool _loaded = false;

/// True once [loadSpecData] has run in this isolate.
bool get specLoaded => _loaded;

late Map<String, Object?> manifest;
late Map<String, Object?> corpus;

/// Records by id (`REC`).
late Map<String, Object?> rec;

/// Profiles by id (`PROFILES`).
late Map<String, Object?> profiles;
late List<Object?> edges;

/// Variant groups by id (`GROUPS`).
late Map<String, Object?> groups;
late Map<String, Object?> config;
late Map<String, Object?> fieldsDoc;
late Map<String, Object?> fields;
late Map<String, Object?> coverage;
late Map<String, Object?> spec;
late Map<String, Object?> definitions;
late String specVersion;

/// Activity ids, sorted (`ACTIVITIES`).
late List<String> activities;

/// Profile ids of each activity in profiles.json order (`PROFILES_OF`, a
/// Python `defaultdict(list)`: use [profilesOfActivity]).
late Map<String, List<String>> profilesOf;
late List<String> flagNames;

/// Spec section "switches": key order of the four evidence switches.
late List<String> switchFlags;
late String defaultKey;

/// `PROFILES_OF[a]` (a missing activity reads as an empty list).
List<String> profilesOfActivity(Object? a) =>
    profilesOf[a] ?? (a is String ? (profilesOf[a] = <String>[]) : <String>[]);

Map<String, Object?> _obj(Object? v) => v! as Map<String, Object?>;

/// Parses the vendored JSON texts (file name -> text) into this isolate.
void loadSpecData(Map<String, String> texts, String manifestText) {
  Object? load(String name) => jsonDecode(texts[name]!);
  manifest = _obj(jsonDecode(manifestText));
  corpus = _obj(load('normalized_corpus.json'));
  final records = corpus['records']! as List<Object?>;
  rec = {for (final r in records) _obj(r)['id']! as String: r};
  profiles = {
    for (final p in _obj(load('profiles.json'))['profiles']! as List<Object?>)
      _obj(p)['id']! as String: p,
  };
  edges = _obj(load('precedence.json'))['edges']! as List<Object?>;
  groups = {
    for (final g in _obj(load('variants.json'))['groups']! as List<Object?>)
      _obj(g)['id']! as String: g,
  };
  config = _obj(load('config.json'));
  fieldsDoc = _obj(load('input_fields.json'));
  fields = _obj(fieldsDoc['fields']);
  coverage = _obj(load('coverage.json'));
  spec = _obj(load('evaluation_spec.json'));
  definitions = _obj(load('definitions.json'));
  specVersion = spec['spec_version']! as String;
  activities = {for (final r in records) _obj(r)['activity_id']! as String}
      .toList()
    ..sort(pyStrCompare);
  profilesOf = {};
  for (final p in profiles.values) {
    (profilesOf[_obj(p)['activity_id']! as String] ??= []).add(
      _obj(p)['id']! as String,
    );
  }
  flagNames = _obj(config['optional_flags']).keys.toList()..sort(pyStrCompare);
  final switches = _obj(spec['switches']);
  switchFlags = [
    for (final f in switches['switch_key_order']! as List<Object?>)
      f! as String,
  ];
  final defaults = _obj(switches['defaults']);
  defaultKey = switchFlags.map((f) => defaults[f] == true ? '1' : '0').join();
  _loaded = true;
}

/// The vendored files whose sha256 differs from MANIFEST.json.
List<String> verifyManifest(
  Map<String, List<int>> bytes,
  Map<String, Object?> manifestJson,
) {
  final bad = <String>[];
  final files = _obj(manifestJson['files_sha256']);
  for (final e in files.entries) {
    if (e.key.startsWith('tests/')) {
      continue;
    }
    final b = bytes[e.key];
    if (b == null || sha256.convert(b).toString() != e.value) {
      bad.add(e.key);
    }
  }
  return bad;
}
