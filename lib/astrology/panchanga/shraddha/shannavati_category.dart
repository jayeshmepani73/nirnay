/// Port of `astrology/panchanga/shraddha/shannavati_category.py`.
///
/// Python `StrEnum` members become a Dart enhanced enum carrying `value`;
/// `ShannavatiCategory(value)` becomes `ShannavatiCategory.of(value)`.
library;

import '../../core/py_compat.dart';

enum ShannavatiCategory {
  amavasya('amavasya', 'AMAVASYA'),
  yugadi('yugadi', 'YUGADI'),
  manvadi('manvadi', 'MANVADI'),
  sankranti('sankranti', 'SANKRANTI'),
  vaidhriti('vaidhriti', 'VAIDHRITI'),
  vyatipata('vyatipata', 'VYATIPATA'),
  mahalaya('mahalaya', 'MAHALAYA'),
  ashtaka('ashtaka', 'ASHTAKA'),
  anvashtaka('anvashtaka', 'ANVASHTAKA'),
  purvedyu('purvedyu', 'PURVEDYU');

  const ShannavatiCategory(this.value, this.name_);
  final String value;

  /// Python `.name` (the member name as written in Python).
  final String name_;

  static ShannavatiCategory of(String value) {
    for (final m in ShannavatiCategory.values) {
      if (m.value == value) {
        return m;
      }
    }
    throw PyValueError("'$value' is not a valid ShannavatiCategory");
  }

  /// `str(member)` of a `StrEnum` is its value.
  @override
  String toString() => value;
}
