import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/services/view_cache_store.dart';

void main() {
  test('ViewCacheStore round-trips maps and lists', () async {
    final tempRoot = await Directory.systemTemp.createTemp('nirnay_cache_test');
    addTearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    final store = ViewCacheStore(directoryResolver: () async => tempRoot);

    await store.writeJson('months', '2026-06', <String, dynamic>{
      '2026-06-01': <String, dynamic>{'value': 1},
    });
    await store.writeJson('festivals', '2026', <Map<String, dynamic>>[
      <String, dynamic>{'name': 'Kamala Ekadashi'},
    ]);

    final month = await store.readMap('months', '2026-06');
    final festivals = await store.readList('festivals', '2026');

    expect(month, isNotNull);
    expect(month!['2026-06-01'], isA<Map<String, dynamic>>());
    expect((month['2026-06-01'] as Map<String, dynamic>)['value'], 1);

    expect(festivals, isNotNull);
    expect(festivals, hasLength(1));
    expect(festivals!.first['name'], 'Kamala Ekadashi');
  });
}
