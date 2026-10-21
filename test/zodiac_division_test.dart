import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/core/zodiac_division.dart';

void main() {
  test('Exact sign, nakshatra and pada boundaries belong to the next division',
      () {
    expect(rashiIndex(30), 1);
    expect(rashiIndex(359.99999999999994), 11);
    expect(rashiIndex(360), 0);
    expect(nakshatraIndex(40), 3);
    expect(nakshatraIndex(360.0 / 27.0), 1);
    expect(nakshatraPada(40), 1);
    expect(nakshatraPada(10), 4);
    expect(nakshatraPada(10.000000000000002), 4);
    // 30 % (360 / 27) lands just below the Krittika pada boundary.
    expect(nakshatraPada(30), 2);
  });
}
