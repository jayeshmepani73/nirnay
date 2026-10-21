/// Port of `astrology/panchanga/shraddha/shannavati_tradition_profile.py`.
library;

import '../../core/py_compat.dart';

/// Source-profile selector for Ṣaṇṇavati presentation.
enum ShannavatiTraditionProfile {
  dharmaSindhu('dharma_sindhu', 'DHARMA_SINDHU'),
  modernNamed('modern_named', 'MODERN_NAMED');

  const ShannavatiTraditionProfile(this.value, this.name_);
  final String value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static ShannavatiTraditionProfile of(String value) {
    for (final m in ShannavatiTraditionProfile.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError("'$value' is not a valid ShannavatiTraditionProfile");
  }

  /// `str(member)` of a `StrEnum` is its value.
  @override
  String toString() => value;
}
