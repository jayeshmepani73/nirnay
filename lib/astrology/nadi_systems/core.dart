// Port of astrology/nadi_systems/core.py: the Nadi amsa of a longitude.
import '../core/constants_data.dart' show nadiAmsaNames;
import '../core/py_compat.dart';

class NadiSystem {
  NadiSystem();

  /// Nadi amsa (a 0.2 degree, 150th part of a sign): counted forward in
  /// movable signs, backward in fixed signs and from the middle (76) in
  /// dual signs.
  Map<String, Object> calculateNadiAmsa(num longitude, String signType) {
    final signIdx = pyInt(longitude / 30);
    final degInSign = longitude is int
        ? pyIntMod(longitude, 30)
        : pyMod(longitude.toDouble(), 30);

    const amsaSpan = 0.2;
    final amsaIdxRaw = pyInt(degInSign / amsaSpan) + 1;

    var finalIdx = amsaIdxRaw;

    if (signType == 'Movable') {
      finalIdx = amsaIdxRaw;
    } else if (signType == 'Fixed') {
      finalIdx = 151 - amsaIdxRaw;
    } else if (signType == 'Dual') {
      final partIdx = amsaIdxRaw - 1;

      var val = 75 + partIdx;
      if (val >= 150) {
        val -= 150;
      }

      finalIdx = val + 1;
    }

    var nadiName = 'Unknown';
    if (1 <= finalIdx && finalIdx <= nadiAmsaNames.length) {
      nadiName = nadiAmsaNames[finalIdx - 1];
    }

    return {
      'nadi_index': finalIdx,
      'd1_physical_sign_index': signIdx,
      'd1_physical_degree_in_sign': degInSign,
      'd1_sign_type': signType,
      'nadi_name': nadiName,
    };
  }
}
