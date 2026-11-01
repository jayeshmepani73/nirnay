import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/widgets/humanize.dart';

void main() {
  test('dasha levels have classical names, then a numbered fallback', () {
    expect(dashaLevelName(0), 'Mahadasha');
    expect(dashaLevelName(1), 'Antardasha');
    expect(dashaLevelName(2), 'Pratyantardasha');
    expect(dashaLevelName(3), 'Sookshma dasha');
    expect(dashaLevelName(4), 'Prana dasha');
    expect(dashaLevelName(5), 'Deha dasha');
    expect(dashaLevelName(6), 'Sub-period 7');
  });
}
