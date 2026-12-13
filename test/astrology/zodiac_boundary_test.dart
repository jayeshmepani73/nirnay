import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/core.dart' as core;
import 'package:nirnay_flutter/astrology/core/enums.dart';
import 'package:nirnay_flutter/astrology/core/zodiac_division.dart';
import 'package:nirnay_flutter/astrology/horoscope/divisional.dart';
import 'package:nirnay_flutter/astrology/utils.dart' as utils;

void main() {
  test('exact boundaries open the following division', () {
    expect(Nakshatra.getPada(30), 2);
    expect(Nakshatra.fromLongitude(40).value, 3);
    expect(Nakshatra.getPada(40), 1);
    expect(core.getNavamsaSign(30), 9);
    expect(d1Rasi(30).$1, 1);
    expect(d9Navamsa(30).$1, 9);
    expect(utils.getNakshatra(40), 3);
  });

  test('every pada start agrees across helpers', () {
    for (var k = 0; k < 108; k++) {
      final longitude = k * 10 / 3;
      final pada = zodiacSegment(longitude, 108);
      expect(Nakshatra.getPada(longitude), pada % 4 + 1, reason: '$longitude');
      expect(core.getNavamsaSign(longitude), pada % 12, reason: '$longitude');
      expect(d9Navamsa(longitude).$1, pada % 12, reason: '$longitude');
      expect(
        Nakshatra.fromLongitude(longitude).value,
        zodiacSegment(longitude, 27),
      );
    }
  });

  test('segments use the exact binary value', () {
    expect(zodiacSegment(30, 108), 9);
    expect(zodiacSegment(29.999999999999996, 108), 8);
    expect(zodiacSegment(-0, 12), 0);
    expect(zodiacSegment(360, 12), 0);
    expect(zodiacSegment(-30, 12), 11);
  });
}
