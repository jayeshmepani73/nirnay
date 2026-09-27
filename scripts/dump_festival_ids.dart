import 'package:nirnay_flutter/src/engine/festival_data.dart';

void main() {
  final identities = <String>{};
  FestivalData.festivals.forEach((key, definition) {
    if (definition['fasting'] == true) return;
    if (key == 'Amavasya') {
      identities.addAll(const [
        'Amavasya',
        'Somavati Amavasya',
        'Bhaumavati Amavasya',
        'Shani Amavasya',
      ]);
      return;
    }
    identities.add((definition['identity_key'] ?? key).toString());
  });
  print(identities.length);
  for (final id in (identities.toList()..sort())) {
    print(id);
  }
}
