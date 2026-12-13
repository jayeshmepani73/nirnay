// Port of astrology/lalkitab/debts.py: Lal Kitab karmic debts (Rin) from
// house placements.
import '../core/constants_data.dart' show lalKitabDebtRemedies;
import '../core/py_compat.dart';

class LalKitabDebtEngine {
  LalKitabDebtEngine();

  /// Debts for [planetsInHouses] (planet -> 1-based house), each with its
  /// description and remedy, in the fixed order Pitra ... Ajanma.
  List<Map<String, String>> getDebts(Map<String, Object?> planetsInHouses) {
    final debts = <Map<String, String>>[];

    Object? at(String p) => planetsInHouses[p];
    bool anyIn(List<String> ps, List<int> houses) =>
        ps.any((p) => houses.contains(at(p)));
    bool anyAt(List<String> ps, int house) => ps.any((p) => at(p) == house);

    void add(String debt, String description) => debts.add({
          'debt': debt,
          'description': description,
          'remedy': pyMapGet(lalKitabDebtRemedies, debt),
        });

    // Pitra Rin: an enemy of Jupiter in 2, 5, 9 or 12.
    if (anyIn(['Venus', 'Mercury', 'Rahu'], [2, 5, 9, 12])) {
      add('Pitra Rin', "Ancestral Debt / Father's Debt");
    }

    // Matru Rin: Ketu in the 4th.
    if (at('Ketu') == 4) {
      add('Matru Rin', "Mother's Debt");
    }

    // Bhratri Rin: Mercury or Venus in the 3rd.
    final hMer = at('Mercury');
    final hVen = at('Venus');
    if (hMer == 3 || hVen == 3) {
      add('Bhratri Rin', "Brother's Debt");
    }

    // Stri Rin: Sun, Moon or Rahu in the 2nd or 7th.
    if (anyIn(['Sun', 'Moon', 'Rahu'], [2, 7])) {
      add('Stri Rin', "Wife's Debt");
    }

    // Putra Rin: Sun, Moon or Mars in the 5th.
    if (anyAt(['Sun', 'Moon', 'Mars'], 5)) {
      add('Putra Rin', "Son's Debt");
    }

    // Swa Rin: Venus, Saturn, Rahu or Ketu in the 5th.
    if (anyAt(['Venus', 'Saturn', 'Rahu', 'Ketu'], 5)) {
      add('Swa Rin', 'Self Debt');
    }

    // Daiva Rin: Moon or Mars in the 6th.
    if (anyAt(['Moon', 'Mars'], 6)) {
      add('Daiva Rin', 'Divine Debt');
    }

    // Nirdayata Rin: Sun, Moon or Mars in the 10th or 11th.
    if (anyIn(['Sun', 'Moon', 'Mars'], [10, 11])) {
      add('Nirdayata Rin', 'Cruelty Debt');
    }

    // Ajanma Rin: Sun, Moon or Rahu in the 12th.
    if (anyAt(['Sun', 'Moon', 'Rahu'], 12)) {
      add('Ajanma Rin', 'Unborn Debt');
    }

    return debts;
  }
}
