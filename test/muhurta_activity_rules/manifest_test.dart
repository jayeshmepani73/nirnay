// The vendored spec assets are exactly the Python repo's pinned files.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/activity_rules.dart';

import 'support.dart';

const _pythonManifest = '/workspace/astro_muhurta/astrology/panchanga/muhurta/'
    'activity_rules/data/MANIFEST.json';

void main() {
  ensureSpec();
  final manifestJson = jsonDecode(
    File('$specAssetDir/MANIFEST.json').readAsStringSync(),
  ) as Map<String, Object?>;

  test('every asset matches its MANIFEST sha256', () {
    final bytes = <String, List<int>>{
      for (final n in specFileNames)
        n: File('$specAssetDir/$n').readAsBytesSync(),
    };
    expect(verifyManifest(bytes, manifestJson), isEmpty);
    expect(manifestJson['spec_version'], specVersion);
    expect(specVersion, 'RULESPEC-1.0.2');
  });

  test('a changed byte is detected', () {
    final bytes = <String, List<int>>{
      for (final n in specFileNames)
        n: File('$specAssetDir/$n').readAsBytesSync(),
    };
    final b = List<int>.of(bytes['config.json']!);
    b[b.length - 2] ^= 1;
    bytes['config.json'] = b;
    expect(verifyManifest(bytes, manifestJson), ['config.json']);
  });

  test('the asset directory holds only the spec JSON and MANIFEST', () {
    final names = Directory(specAssetDir)
        .listSync()
        .map((e) => e.uri.pathSegments.last)
        .toSet();
    expect(names, {...specFileNames, 'MANIFEST.json'});
  });

  test('MANIFEST is the Python repo vendored MANIFEST', () {
    expect(
      File('$specAssetDir/MANIFEST.json').readAsBytesSync(),
      File(_pythonManifest).readAsBytesSync(),
    );
  }, skip: File(_pythonManifest).existsSync() ? false : 'no Python checkout');
}
