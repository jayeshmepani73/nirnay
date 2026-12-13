import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class ViewCacheStore {
  ViewCacheStore({Future<Directory> Function()? directoryResolver})
      : _directoryResolver = directoryResolver ?? _defaultDirectoryResolver;

  final Future<Directory> Function() _directoryResolver;

  Directory? _baseDirectory;

  /// Everything cached results depend on besides their key (place, time
  /// zone, calendar settings). Entries are stored per scope, so a result is
  /// computed once per scope and key and a settings change never shows
  /// another place's data.
  String scope = '';

  /// [scope] for these settings values.
  static String scopeFor(List<Object?> parts) => parts
      .map((p) => '$p')
      .join('_')
      .replaceAll('.', 'd')
      .replaceAll(RegExp('[^a-zA-Z0-9_-]'), 'x');

  static Future<Directory> _defaultDirectoryResolver() async {
    final root = await getApplicationSupportDirectory();
    return Directory('${root.path}/nirnay_cache');
  }

  Future<Directory> _directory() async {
    final current = _baseDirectory;
    if (current != null) {
      return current;
    }

    final resolved = await _directoryResolver();
    await resolved.create(recursive: true);
    _baseDirectory = resolved;
    return resolved;
  }

  Future<Map<String, dynamic>?> readMap(String namespace, String key) async {
    final decoded = await _readJson(namespace, key);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>?> readList(
    String namespace,
    String key,
  ) async {
    final decoded = await _readJson(namespace, key);
    if (decoded is List) {
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Map<String, dynamic>.from)
          .toList(growable: false);
    }
    return null;
  }

  Future<void> delete(String namespace, String key) async {
    try {
      final file = await _fileFor(namespace, key);
      if (file.existsSync()) {
        await file.delete();
      }
    } on FileSystemException {
      return;
    }
  }

  Future<void> writeJson(String namespace, String key, Object data) async {
    final file = await _fileFor(namespace, key);
    await file.parent.create(recursive: true);
    // Payloads carry DateTime values (karmakala windows), stored as ISO-8601
    // strings, which every reader also accepts.
    await file.writeAsString(jsonEncode(data,
        toEncodable: (v) => switch (v) {
              DateTime() => v.toIso8601String(),
              // A function value (electional_engine puts the nakshatraIndex
              // function itself under nakshatra_index) has no data to keep.
              Function() => null,
              _ => v,
            }));
  }

  Future<Object?> _readJson(String namespace, String key) async {
    try {
      final file = await _fileFor(namespace, key);
      if (!file.existsSync()) {
        return null;
      }

      final raw = await file.readAsString();
      return jsonDecode(raw);
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<File> _fileFor(String namespace, String key) async {
    final base = await _directory();
    final safeNamespace = namespace.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_');
    final safeKey = key.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_');
    final dir = scope.isEmpty ? base.path : '${base.path}/s_$scope';
    return File('$dir/$safeNamespace/$safeKey.json');
  }
}

final viewCacheStore = ViewCacheStore();
