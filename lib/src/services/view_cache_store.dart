import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class ViewCacheStore {
  ViewCacheStore({Future<Directory> Function()? directoryResolver})
      : _directoryResolver = directoryResolver ?? _defaultDirectoryResolver;

  final Future<Directory> Function() _directoryResolver;

  Directory? _baseDirectory;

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
    await file.writeAsString(jsonEncode(data));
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
    return File('${base.path}/$safeNamespace/$safeKey.json');
  }
}

final viewCacheStore = ViewCacheStore();
