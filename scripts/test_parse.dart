import 'package:intl/intl.dart';

void main() {
  const rawValue = '2026-06-10T18:55:30Z';
  DateTime? parsed;
  try {
    parsed = DateTime.parse(rawValue).toLocal();
  } catch (_) {}

  if (parsed != null) {
    print(DateFormat('hh:mm:ss a').format(parsed) +
        '\n' +
        DateFormat('d MMM').format(parsed));
  } else {
    print('FAILED');
  }
}
