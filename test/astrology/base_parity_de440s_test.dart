// The base parity checks against the DE440s kernel and the goldens Python
// wrote with JME_KERNEL_PATH=data/de440s.bsp. The kernel ships in
// assets/kernels, so this always runs.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'base_parity_test.dart' as base;
import 'parity_support.dart';

void main() {
  const kernel = 'assets/kernels/de440s.bsp';
  if (!File(kernel).existsSync()) {
    test('de440s kernel present', () => fail('$kernel is missing'));
    return;
  }
  kernelPath = kernel;
  goldensPath = 'test/fixtures/astrology/base_goldens_de440s.json.gz';
  base.main();
}
