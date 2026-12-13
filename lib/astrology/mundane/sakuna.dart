// Port of astrology/mundane/sakuna.py.

import '../astronomy/ephemeris.dart' show getPlanets;
import '../astronomy/sun_times.dart' show getSunriseSunset;
import '../core/constants_data.dart'
    show directionalOmens, maleficTithis, naturalMalefics;
import '../core/core.dart' show normalize;
import '../core/py_compat.dart';
import '../dasha/mudda.dart' show getNakshatraInfo;

// Python str.capitalize(): first character upper case, the rest lower case.
String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

/// Evaluates an omen against the astrological weather at the snapshot time.
Map<String, Object?> evaluateOmen(
  String omenKeyword,
  String direction,
  Map<String, Object?> currentSnapshot,
) {
  final omen = omenKeyword.toLowerCase().trim();
  // Python quirk: capitalize() runs before strip(), so leading whitespace
  // leaves the first letter lower case.
  final dir = _capitalize(direction).trim();

  var baseNature = 'Neutral';
  num score = 0;

  if (directionalOmens.containsKey(dir)) {
    final (goodList, badList) = directionalOmens[dir]!;
    if (goodList.contains(omen)) {
      baseNature = 'Auspicious';
      score += 1;
    } else if (badList.contains(omen)) {
      baseNature = 'Inauspicious';
      score -= 1;
    }
  }

  if (baseNature == 'Neutral') {
    for (final e in directionalOmens.entries) {
      final (good, bad) = e.value;
      if (good.contains(omen)) {
        baseNature = 'Generally Auspicious (Best in ${e.key})';
        score += 0.5;
        break;
      } else if (bad.contains(omen)) {
        baseNature = 'Generally Inauspicious (Worst in ${e.key})';
        score -= 0.5;
        break;
      }
    }
  }

  final tDict = <String, Object>{
    for (final k in const [
      'year',
      'month',
      'day',
      'hour',
      'minute',
      'second',
      'timezone',
      'latitude',
      'longitude',
    ])
      k: pyMapGet(currentSnapshot, k)!,
  };
  final currentPlanets = getPlanets(tDict);

  // Python calls get_panchanga() and reads only Tithi.index and
  // Nakshatra.name; those two values are computed directly here.
  final diff = normalize(currentPlanets['Moon']! - currentPlanets['Sun']!);
  final tithiNum = pyInt(diff / 12) + 1;
  final (nak, _, _) = getNakshatraInfo(currentPlanets['Moon']!);

  final (sunrise, sunset) = getSunriseSunset(tDict);

  // Python quirk: the snapshot's wall-clock time is treated as UTC whatever
  // its timezone.
  final currTime = PyDateTime(
    tDict['year']! as int,
    tDict['month']! as int,
    tDict['day']! as int,
    tDict['hour']! as int,
    tDict['minute']! as int,
    tDict['second']! as int,
    0,
    0,
    'UTC',
  );

  var maleficFactors = 0;
  final diptaNotes = <String>[];

  if (maleficTithis.contains(tithiNum)) {
    maleficFactors += 1;
    diptaNotes.add('Tithi ($tithiNum) is harsh/rikta.');
  }

  const maleficNaks = [
    'Krittika',
    'Ashlesha',
    'Magha',
    'Jyeshtha',
    'Mula',
    'Ardra',
    'Bharani',
  ];
  if (maleficNaks.contains(nak)) {
    maleficFactors += 1;
    diptaNotes.add('Nakshatra ($nak) is of fierce/dreadful nature.');
  }

  final dayOfWeek = currTime.weekday();
  const varaSequence = [
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
    'Sun',
  ];
  var dayLordIdx = dayOfWeek;

  double horaDuration;
  num elapsed;
  if (sunrise.compareTo(currTime) <= 0 && currTime.compareTo(sunset) <= 0) {
    horaDuration = pyTotalSeconds(sunset.differenceMicros(sunrise)) / 12.0;
    elapsed = pyTotalSeconds(currTime.differenceMicros(sunrise));
  } else {
    horaDuration =
        (24 * 3600 - pyTotalSeconds(sunset.differenceMicros(sunrise))) / 12.0;
    if (currTime.compareTo(sunset) >= 0) {
      elapsed = pyTotalSeconds(currTime.differenceMicros(sunset));
      dayLordIdx = (dayLordIdx + 5) % 7;
    } else {
      // Python quirk: before sunrise the elapsed time is taken as 0 and the
      // day lord is not shifted.
      elapsed = 0;
    }
  }

  if (horaDuration == 0) {
    throw PyZeroDivisionError('float division by zero');
  }
  final horaIdx = pyInt(elapsed / horaDuration);
  const horaLords = [
    'Sun',
    'Venus',
    'Mercury',
    'Moon',
    'Saturn',
    'Jupiter',
    'Mars',
  ];
  final startIdx = horaLords.indexOf(varaSequence[dayLordIdx]);
  final currentHoraLord = horaLords[pyIntMod(startIdx + horaIdx, 7)];

  if (naturalMalefics.contains(currentHoraLord)) {
    maleficFactors += 1;
    diptaNotes.add('Hora Lord ($currentHoraLord) is a natural malefic.');
  }

  var finalStatus = baseNature;
  if (score < 0 && maleficFactors >= 2) {
    finalStatus = 'Deva-Dipta (Intensely Evil)';
    diptaNotes.add(
      'The omen is amplified negatively by severe astrological weather.',
    );
  } else if (score > 0 && maleficFactors == 0) {
    finalStatus = 'Highly Auspicious (Unobstructed)';
    diptaNotes.add(
      "Astrological conditions are pure, securing the omen's blessing.",
    );
  }

  return {
    'paradigm': 'Spontaneous Synchronistic Anchor (Paradigm 10)',
    'omen_observed': omen,
    'direction': dir,
    'base_interpretation': baseNature,
    'final_interpretation': finalStatus,
    'astrological_weather': {
      'tithi': tithiNum,
      'nakshatra': nak,
      'hora_lord': currentHoraLord,
      'malefic_count': maleficFactors,
    },
    'details': diptaNotes,
  };
}
