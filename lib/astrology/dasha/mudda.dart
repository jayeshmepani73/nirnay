// Port of astrology/dasha/mudda.py: Mudda Dasha for the Tajika annual chart
// (Vimshottari compressed to the solar year, 365.242199 days per year).
import '../core/constants_data.dart'
    show dashaYears, nakshatraNames, vimshottariOrder;
import '../core/py_compat.dart';
import '../core/zodiac_division.dart' show nakshatraIndex, nakshatraPada;

/// Python `panchanga.get_nakshatra_info`: (name, pada, Vimshottari lord).
(String, int, String) getNakshatraInfo(double longitude) {
  final nakIdx = nakshatraIndex(longitude);
  return (
    pyListIndex(nakshatraNames, nakIdx),
    nakshatraPada(longitude),
    pyListIndex(vimshottariOrder, pyIntMod(nakIdx, 9)),
  );
}

/// Python `calculate_mudda_dasha`: nine periods from [startDate], the first
/// being the balance of the Moon's nakshatra lord.
List<Map<String, Object?>> calculateMuddaDasha(
  double moonLon,
  PyDateTime startDate, [
  num yearsDuration = 1.0,
]) {
  final (_, _, nakLord) = getNakshatraInfo(moonLon);
  // Nakshatra span (13deg 20min).
  const span = 13.333333333333334;
  // Evaluated and discarded in Python; it still raises for nan/inf.
  pyInt(moonLon / span);
  final traversed = pyMod(moonLon, span);
  final remaining = span - traversed;
  final fractionLeft = remaining / span;
  final totalDaysInYear = 365.242199 * yearsDuration;
  final daysPerVimYear = totalDaysInYear / 120.0;
  final startLordIdx = vimshottariOrder.indexOf(nakLord);

  final sequence = <Map<String, Object?>>[];
  var currentDate = startDate;
  final firstLord = nakLord;
  final fullDurationDays = pyMapGet(dashaYears, firstLord) * daysPerVimYear;
  final balanceDays = fullDurationDays * fractionLeft;
  sequence.add({
    'dasha_lord': firstLord,
    'start': currentDate,
    'end': currentDate.addMicros(pyTimedeltaMicros(days: balanceDays)),
    'duration_days': balanceDays,
    'is_balance': true,
  });
  currentDate = currentDate.addMicros(pyTimedeltaMicros(days: balanceDays));
  for (var i = 1; i < 9; i++) {
    final lord = vimshottariOrder[pyIntMod(startLordIdx + i, 9)];
    final dur = pyMapGet(dashaYears, lord) * daysPerVimYear;
    sequence.add({
      'dasha_lord': lord,
      'start': currentDate,
      'end': currentDate.addMicros(pyTimedeltaMicros(days: dur)),
      'duration_days': dur,
    });
    currentDate = currentDate.addMicros(pyTimedeltaMicros(days: dur));
  }
  return sequence;
}
