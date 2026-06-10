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
  static const List<FestivalRule> rules = [
    FestivalRule(
      name: 'Rama Navami',
      tithi: 9,
      paksha: 'Shukla',
      masa: 'Chaitra',
      karmakalaType: 'madhyahna',
    ),
    FestivalRule(
      name: 'Krishna Janmashtami',
      tithi: 8,
      paksha: 'Krishna',
      masa: 'Shravana',
      karmakalaType: 'nishitha',
    ),
    FestivalRule(
      name: 'Maha Shivaratri',
      tithi: 14,
      paksha: 'Krishna',
      masa: 'Magha',
      karmakalaType: 'nishitha',
    ),
    FestivalRule(
      name: 'Ganesh Chaturthi',
      tithi: 4,
      paksha: 'Shukla',
      masa: 'Bhadrapada',
      karmakalaType: 'madhyahna',
    ),
    FestivalRule(
      name: 'Diwali',
      tithi: 15,
      paksha: 'Krishna',
      masa: 'Ashvina',
      karmakalaType: 'pradosha',
    ),
    // ... many more could be added
  ];
}
