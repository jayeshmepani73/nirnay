// Port of astrology/jaimini/yogas.py: Jaimini Yogada planets.
import '../core/constants_data.dart' show signLords;
import '../core/py_compat.dart';
import '../utils.dart' show getRashiAspects;

export '../utils.dart' show getRashiAspects;

/// True when [aspectingSign] casts Jaimini rashi drishti on [aspectedSign].
bool checkRashiAspect(int aspectingSign, int aspectedSign) =>
    getRashiAspects(aspectingSign).contains(aspectedSign);

const List<String> _yogadaGrahas = [
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
  'Rahu',
  'Ketu',
];

/// Yogada planets (Jaimini rashi drishti; conjunction counts as
/// association). Every satisfied type is reported:
///  * "Lagna + HL" / "Lagna + GL" / "Lagna + HL + GL (Maha Yogada)": Jaimini
///    Sutra 1.3 tradition (sutra numbering unverified).
///  * "Lagna + Moon (D1)": `moon_sign_lord` is true for the lord of the Moon
///    sign (Rangacharya reading); any other planet is the alternate form.
///  * "Lagna(D1) + Lagna (D9)", "Lagna(D1) + Lagna (D3)" (JS 1.3).
List<Map<String, Object?>> calculateYogada(
  Map<String, double> planets,
  double ascLon, {
  Map<String, Map<String, double?>>? charts,
  Map<String, double>? specialLagnas,
}) {
  bool sees(int a, int b) => a == b || checkRashiAspect(a, b);

  final sAsc = pyInt(ascLon / 30);
  final sMoon = pyInt(pyMapGet(planets, 'Moon') / 30);
  final moonLord = pyMapGet(signLords, sMoon);
  final sl = specialLagnas ?? const <String, double>{};
  final sHl =
      sl.containsKey('Hora Lagna') ? pyInt(sl['Hora Lagna']! / 30) : null;
  final sGl =
      sl.containsKey('Ghatika Lagna') ? pyInt(sl['Ghatika Lagna']! / 30) : null;

  final yogadas = <Map<String, Object?>>[];
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    if (!_yogadaGrahas.contains(p)) {
      continue;
    }
    final sP = pyInt(lon / 30);
    final lag = sees(sP, sAsc);
    if (lag && sHl != null && sGl != null && sees(sP, sHl) && sees(sP, sGl)) {
      yogadas.add({'planet': p, 'type': 'Lagna + HL + GL (Maha Yogada)'});
    } else {
      if (lag && sHl != null && sees(sP, sHl)) {
        yogadas.add({'planet': p, 'type': 'Lagna + HL'});
      }
      if (lag && sGl != null && sees(sP, sGl)) {
        yogadas.add({'planet': p, 'type': 'Lagna + GL'});
      }
    }
    if (lag && sees(sP, sMoon)) {
      yogadas.add({
        'planet': p,
        'type': 'Lagna + Moon (D1)',
        'moon_sign_lord': p == moonLord,
      });
    }
    for (final dn in const ['D9', 'D3']) {
      final c = charts?[dn];
      if (c != null && c.containsKey('Ascendant') && c[p] != null) {
        if (lag && sees(pyInt(c[p]! / 30), pyInt(c['Ascendant']! / 30))) {
          yogadas.add({'planet': p, 'type': 'Lagna(D1) + Lagna ($dn)'});
        }
      }
    }
  }
  return yogadas;
}
