/// Port of `astrology/panchanga/shraddha/shannavati_catalog.py`.
library;

import 'shannavati_catalog_data.dart' as data;
import 'shannavati_tradition_profile.dart';

/// Canonical Ṣaṇṇavati taxonomy and source-profile rule tables.
///
/// IMPORTANT: the traditional 96 is a nominal taxonomy. Runtime
/// manifestations are not forced to exactly 96 physical dates: adhika-masa
/// and repeated yoga manifestations can legitimately change the occurrence
/// count.
abstract final class ShannavatiCatalog {
  static const Map<String, int> nominalCounts = data.nominalCounts;

  static const List<String> amavasyaMonths = data.amavasyaMonths;

  static const Map<String, int> nityaYogaWindowIndices =
      data.nityaYogaWindowIndices;

  static const Map<int, Map<String, String>> sankrantis = data.sankrantis;

  static const List<Map<String, Object>> yugadiDharmaSindhu =
      data.yugadiDharmaSindhu;

  static const List<Map<String, Object>> manvadiDharmaSindhu =
      data.manvadiDharmaSindhu;

  static const List<Map<String, Object>> manvadiModernNamed =
      data.manvadiModernNamed;

  static const List<Map<String, String>> ashtakaMonths = data.ashtakaMonths;

  static int nominalCount() => nominalCounts.values.fold(0, (a, b) => a + b);

  static List<String> nominalCanonicalIds() {
    String two(int i) => i.toString().padLeft(2, '0');
    final ids = <String>[];
    for (final month in amavasyaMonths) {
      ids.add('shannavati.amavasya.${month.toLowerCase()}');
    }
    for (final rule in yugadiDharmaSindhu) {
      ids.add('${rule['id']}');
    }
    for (final rule in manvadiDharmaSindhu) {
      ids.add('${rule['id']}');
    }
    for (final rule in sankrantis.values) {
      ids.add('shannavati.sankranti.${rule['key']}');
    }
    for (var i = 1; i < 13; i++) {
      ids
        ..add('shannavati.vaidhriti.nominal.${two(i)}')
        ..add('shannavati.vyatipata.nominal.${two(i)}');
    }
    for (var i = 1; i < 16; i++) {
      ids.add('shannavati.mahalaya.${two(i)}');
    }
    for (final month in ashtakaMonths) {
      ids
        ..add('shannavati.ashtaka.${month['key']}')
        ..add('shannavati.anvashtaka.${month['key']}')
        ..add('shannavati.purvedyu.${month['key']}');
    }
    return ids;
  }

  /// [profile] is a [ShannavatiTraditionProfile] or its string value (a
  /// `StrEnum` member equals its value).
  static List<Map<String, Object?>> manvadiRules(Object? profile) {
    if (profile == ShannavatiTraditionProfile.dharmaSindhu ||
        profile == ShannavatiTraditionProfile.dharmaSindhu.value) {
      return List.of(manvadiDharmaSindhu);
    }
    final out = <Map<String, Object?>>[];
    for (var index = 0; index < manvadiModernNamed.length; index++) {
      final rule = manvadiModernNamed[index];
      out.add({
        'id': 'shannavati.manvadi.${(index + 1).toString().padLeft(2, '0')}',
        'label': rule['name'],
        'aliases': [rule['name']],
        ...rule,
      });
    }
    return out;
  }
}
