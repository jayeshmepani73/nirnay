import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';

void main() {
  test('DE440s resolves the Sun and the Moon on JPL', () {
    final kernel = File('assets/kernels/de440s.bsp');
    if (!kernel.existsSync()) {
      return;
    }

    final jme = JmeEph()..configureEngine('JPL', jplFile: kernel.absolute.path);

    using((arena) {
      final engineId = arena<Int>();
      final substituted = arena<Int>();
      final error = arena<Char>(256);
      for (final body in [JME_BODY_SUN, JME_BODY_MOON]) {
        final rc = jme.bindings.jme_calc_resolve_engine(
          2451545,
          body,
          engineId,
          substituted,
          error,
        );
        expect(rc, 0, reason: error.cast<Utf8>().toDartString());
        expect(engineId.value, JME_ENGINE_ID_JPL);
        expect(substituted.value, 0);
      }
    });
  });
}
