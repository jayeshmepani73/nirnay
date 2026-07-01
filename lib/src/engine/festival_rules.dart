import 'festival_data.dart';

class FestivalRule {
  final String name;
  final int tithi;
  final String paksha;
  final String masa;
  final String karmakalaType;
  final String? description;

  const FestivalRule({
    required this.name,
    required this.tithi,
    required this.paksha,
    required this.masa,
    this.karmakalaType = 'sunrise',
    this.description,
  });
}

class FestivalRules {
  static List<FestivalRule> get rules {
    final rows = <FestivalRule>[];

    FestivalData.festivals.forEach((name, rawRule) {
      final rule = Map<String, dynamic>.from(rawRule);
      final traditions = rule.remove('traditions');

      if (traditions is Map) {
        final base = Map<String, dynamic>.from(rule);
        traditions.forEach((_, variantRaw) {
          if (variantRaw is! Map) {
            return;
          }

          final variant = Map<String, dynamic>.from(base)
            ..addAll(Map<String, dynamic>.from(variantRaw));
          variant.remove('variant_name');
          variant.remove('aliases');

          final variantName = variantRaw['variant_name']?.toString();
          final festivalRule = _buildFestivalRule(variantName ?? name, variant);
          if (festivalRule != null) {
            rows.add(festivalRule);
          }
        });
        return;
      }

      final festivalRule = _buildFestivalRule(name, rule);
      if (festivalRule != null) {
        rows.add(festivalRule);
      }
    });

    rows.sort((left, right) => left.name.compareTo(right.name));
    return List<FestivalRule>.unmodifiable(rows);
  }

  static FestivalRule? _buildFestivalRule(
    String name,
    Map<String, dynamic> rule,
  ) {
    final tithi = rule['tithi'];
    final paksha = rule['paksha'];
    final masa = rule['month_amanta'] ?? rule['month_purnimanta'];

    if (tithi is! int || paksha is! String || masa is! String) {
      return null;
    }

    return FestivalRule(
      name: name,
      tithi: tithi,
      paksha: paksha,
      masa: masa,
      karmakalaType: (rule['karmakala_type'] ?? 'sunrise').toString(),
      description: rule['description']?.toString(),
    );
  }
}
