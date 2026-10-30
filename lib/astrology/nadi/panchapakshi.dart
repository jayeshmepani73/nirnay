// Port of astrology/nadi/panchapakshi.py: the Pancha Pakshi bird and its
// activity at a moment.
import '../core/constants_data.dart'
    show activityNames, krishnaPakshiRanges, pakshiNames, shuklaPakshiRanges;
import '../core/py_compat.dart';

/// The Janma Pakshi (birth bird) for a 1-based nakshatra index.
String getJanmaPakshi(int nakIdx, bool isShukla) {
  final ranges = isShukla ? shuklaPakshiRanges : krishnaPakshiRanges;
  for (final (start, end, birdIdx) in ranges) {
    if (start <= nakIdx && nakIdx <= end) {
      return pakshiNames[birdIdx];
    }
  }
  return pakshiNames[0];
}

// Yama 1 activity by (weekday, bird) in the Shukla and Krishna day tables.
const List<List<int>> _shuklaDayY1 = [
  [0, 3, 4, 1, 2],
  [1, 0, 2, 3, 4],
  [2, 4, 0, 1, 3],
  [4, 2, 1, 0, 3],
  [3, 1, 2, 4, 0],
  [2, 3, 4, 0, 1],
  [3, 4, 0, 1, 2],
];
const List<List<int>> _krishnaDayY1 = [
  [4, 2, 0, 3, 1],
  [3, 1, 4, 2, 0],
  [0, 3, 1, 4, 2],
  [2, 0, 3, 1, 4],
  [4, 2, 0, 3, 1],
  [1, 4, 2, 0, 3],
  [4, 2, 0, 3, 1],
];

int? _actIdx(int b, int w, int y, bool paksha, bool isDayMode) {
  if (paksha && isDayMode) {
    final y1 = pyListIndex(pyListIndex(_shuklaDayY1, w), b);
    return pyIntMod(y1 + y, 5);
  } else if (!paksha && isDayMode) {
    final y1 = pyListIndex(pyListIndex(_krishnaDayY1, w), b);
    return pyIntMod(y1 - y, 5);
  }
  return null;
}

/// Pancha Pakshi state at [dt]: day yamas run sunrise to sunset, night
/// yamas sunset to the next sunrise; day activities come from the
/// weekday tables (forward in Shukla, backward in Krishna paksha).
Map<String, Object?> calculatePanchapakshi(
  PyDateTime dt,
  PyDateTime sunrise,
  PyDateTime sunset,
  PyDateTime nextSunrise,
  int nakIdx,
  bool birthIsShukla,
  int weekdayIdx, [
  bool? currentIsShukla,
]) {
  final isDay = sunrise.compareTo(dt) <= 0 && dt.compareTo(sunset) < 0;

  double duration;
  double elapsed;
  String mode;
  if (isDay) {
    duration = pyTotalSeconds(sunset.differenceMicros(sunrise));
    elapsed = pyTotalSeconds(dt.differenceMicros(sunrise));
    mode = 'Day';
  } else {
    duration = pyTotalSeconds(nextSunrise.differenceMicros(sunset));
    elapsed = pyTotalSeconds(dt.differenceMicros(sunset));
    if (elapsed < 0) {
      elapsed += 24 * 3600;
    }
    mode = 'Night';
  }

  final yamaDuration = duration / 5.0;
  if (yamaDuration == 0) {
    throw PyZeroDivisionError('float division by zero');
  }
  var yamaIdx = pyInt(elapsed / yamaDuration);
  if (yamaIdx >= 5) {
    yamaIdx = 4;
  }

  final current = currentIsShukla ?? birthIsShukla;
  final janmaPakshiName = getJanmaPakshi(nakIdx, birthIsShukla);
  final birdIdx = pakshiNames.indexOf(janmaPakshiName);

  final activityIdx = _actIdx(birdIdx, weekdayIdx, yamaIdx, current, isDay);
  final activity = activityIdx == null
      ? 'not available'
      : pyListIndex(activityNames, activityIdx);

  return {
    'birth_details': {
      'janma_pakshi': janmaPakshiName,
      'paksha': birthIsShukla ? 'Shukla' : 'Krishna',
    },
    'current_state': {
      'mode': mode,
      'paksha': current ? 'Shukla' : 'Krishna',
      'yama_number': yamaIdx + 1,
      'activity': activity,
      'minutes_into_yama': pyMod(elapsed, yamaDuration) / 60.0,
      'yama_duration_min': yamaDuration / 60.0,
      'night_activity': !isDay ? 'not available' : null,
    },
  };
}
