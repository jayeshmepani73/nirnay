/// Concrete time windows for every activity from the unified classifier.
///
/// Port of `astrology/panchanga/muhurta/activity_rules/unified/windows.py`:
/// the range is cut at every transition an activity's clauses can see, the
/// activity's gate pipeline is evaluated once per segment and neighbouring
/// segments with the same outcome are merged into `[start, end)` windows
/// (Julian days, UT). Times are formatted only for display ([fmtLocal]).
library;

import '../../../../astronomy/sun_times.dart' show jdUtToDatetime;
import '../../../../core/py_compat.dart' show PyDateTime, pyStrCompare;
import 'classifier.dart';
import 'exact.dart';
import 'sky.dart';

const List<String> nakNames = [
  'Ashvini', 'Bharani', 'Krittika', 'Rohini', 'Mrigashira', 'Ardra',
  'Punarvasu', //
  'Pushya', 'Ashlesha', 'Magha', 'PurvaPhalguni', 'UttaraPhalguni', 'Hasta',
  'Chitra',
  'Swati', 'Vishakha', 'Anuradha', 'Jyeshtha', 'Mula', 'PurvaAshadha',
  'UttaraAshadha',
  'Shravana', 'Dhanishtha', 'Shatabhisha', 'PurvaBhadrapada',
  'UttaraBhadrapada', 'Revati',
];
const List<String> signNames = [
  'Aries', 'Taurus', 'Gemini', 'Cancer', 'Leo', 'Virgo', 'Libra', 'Scorpio', //
  'Sagittarius', 'Capricorn', 'Aquarius', 'Pisces',
];
const List<String> varaNames = [
  'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday',
  'Saturday', //
];
const List<String> masaNames = [
  'Chaitra', 'Vaishakha', 'Jyeshtha', 'Ashadha', 'Shravana', 'Bhadrapada',
  'Ashvina', //
  'Kartika', 'Margashirsha', 'Pausha', 'Magha', 'Phalguna',
];
const List<String> rituNames = [
  'Vasanta', 'Grishma', 'Varsha', 'Sharad', 'Hemanta', 'Shishira', //
];
const List<int> rituOfSign = [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 0];
const List<String> yogaNames = [
  'Vishkambha', 'Priti', 'Ayushman', 'Saubhagya', 'Shobhana', 'Atiganda',
  'Sukarma', //
  'Dhriti', 'Shula', 'Ganda', 'Vriddhi', 'Dhruva', 'Vyaghata', 'Harshana',
  'Vajra',
  'Siddhi', 'Vyatipata', 'Variyan', 'Parigha', 'Shiva', 'Siddha', 'Sadhya',
  'Shubha',
  'Shukla', 'Brahma', 'Indra', 'Vaidhriti',
];
const List<String> _chara = [
  'Bava',
  'Balava',
  'Kaulava',
  'Taitila',
  'Gara',
  'Vanija',
  'Vishti'
];
const Map<int, String> _sthira = {
  1: 'Kimstughna',
  58: 'Shakuni',
  59: 'Chatushpada',
  60: 'Naga'
};
const Map<String, int> statusRank = {'doable': 0, 'contested': 1, 'not_now': 2};
int gradeRank(Object? g) => const {'A': 0, 'B': 1, 'C': 2}[g] ?? 3;

const Map<String, Set<String>> kindsOfField = {
  'nak': {'pada'}, 'nq': {'pada'}, 'panchaka': {'pada'}, //
  'tord': {'tithi'}, 'tnum': {'tithi'}, 'ama': {'tithi'}, 'pur': {'tithi'},
  'paksha': {'tithi'}, 'sankranti': {'sun', 'sun_events'},
  'vara': {'sun_events'},
  'masa': {'month'}, 'adhika': {'month'}, 'hari': {'month', 'tithi'},
  'yoga': {'yoga'}, 'yghat': {'yoga', 'yoga_parts'},
  'yfrac': {'yoga', 'yoga_parts'},
  'karana': {'karana'}, 'lagna': {'lagna'}, 'nav': {'navamsha'},
  'ayana': {'sun'}, 'ritu': {'sun'}, 'sun': {'sun'}, 'jup': {'jup'},
  'day': {'sun_events'}, 'night': {'sun_events'}, 'forenoon': {'day_parts'},
  'afternoon': {'day_parts'}, 'abhijit': {'day_parts'},
  'bday': {'sun_events'}, 'bel': {'sun_events'}, 'tdep': {'sun_events'},
  'tret': {'sun_events'},
};

void _fields(List<Object?> ast, Set<String> out) {
  final t = ast[0];
  if (t == 'and' || t == 'or') {
    for (final a in ast[1]! as List<Object?>) {
      _fields(a! as List<Object?>, out);
    }
  } else if (t == 'not') {
    _fields(ast[1]! as List<Object?>, out);
  } else if (t == 'in' || t == 'flag') {
    out.add(ast[1]! as String);
  } else if (t == 'yghat' || t == 'yfrac') {
    out.add(t! as String);
  }
}

final Map<Plan, Set<String>> _kindsCache = Map.identity();

Set<String> planKinds(Plan p) => _kindsCache.putIfAbsent(p, () {
      final fs = <String>{};
      for (final c in p.clauses.values) {
        _fields(c.ast, fs);
      }
      final kinds = <String>{};
      for (final f in fs) {
        kinds.addAll(kindsOfField[f] ?? const {});
      }
      return kinds..addAll(const {'karana', 'yoga', 'yoga_parts'});
    });

String karanaName(int n) => _sthira[n] ?? _chara[(n - 2) % 7];

int _weekdayPy(Ymd d) => PyDateTime(d.$1, d.$2, d.$3).weekday();

Json factsAt(Sky sky, double s, String masaSystem) {
  final k = Sky.at(sky.karana, s);
  final tnum = (k + 1) ~/ 2;
  final pada = Sky.at(sky.pada, s);
  final yi = Sky.index(sky.yoga, s);
  final yogaStart = sky.yoga[yi].$1;
  final yogaEnd = yi + 1 < sky.yoga.length ? sky.yoga[yi + 1].$1 : sky.pad.$2;
  final (am, pmIdx, adhika) = Sky.at(sky.months, s);
  final sunSign = Sky.at(sky.sunSign, s);
  final (rise, sset, nxt, civil) = sky.dayOf(s);
  final sunAtRise = Sky.at(sky.sunSign, rise);
  final sunAtNext = nxt != null ? Sky.at(sky.sunSign, nxt) : sunAtRise;
  final isDay = s < sset!;
  // exact: s < rise + (sset - rise) * n/d (see exact.dart)
  final firstHalf = ltPart(s, rise, sset, 1, 2);
  final bool hari;
  if (adhika) {
    hari = const {4, 5, 6, 7}.contains(am);
  } else {
    hari = (am == 3 && tnum >= 11) ||
        const {4, 5, 6}.contains(am) ||
        (am == 7 && tnum <= 10);
  }
  final f = <String, Object?>{
    's': s,
    'tnum': tnum,
    'tord': (tnum - 1) % 15 + 1,
    'paksha': tnum <= 15 ? 'Shukla' : 'Krishna',
    'ama': tnum == 30,
    'pur': tnum == 15,
    'karana': karanaName(k),
    'nak': nakNames[pada ~/ 4],
    'nq': '${nakNames[pada ~/ 4]}:${pada % 4 + 1}',
    'panchaka': pada >= 90,
    'yoga': yogaNames[sky.yoga[yi].$2],
    'yoga_start': yogaStart,
    'yoga_end': yogaEnd,
    'masa': masaNames[masaSystem == 'amanta' ? am : pmIdx],
    'adhika': adhika,
    'hari': hari,
    'sun': signNames[sunSign],
    'ayana': (3 <= sunSign && sunSign <= 8) ? 'Dakshinayana' : 'Uttarayana',
    'ritu': rituNames[rituOfSign[sunSign]],
    'jup': signNames[Sky.at(sky.jupSign, s)],
    'vara': varaNames[(_weekdayPy(civil) + 1) % 7],
    'sankranti': sunAtRise != sunAtNext,
    'day': isDay,
    'night': !isDay,
    'forenoon': isDay && firstHalf,
    'afternoon': isDay && !firstHalf,
    'abhijit': !ltPart(s, rise, sset, 7, 15) && ltPart(s, rise, sset, 8, 15),
    'civil': civil,
  };
  final asc = sky.asc;
  if (asc != null) {
    final nav = Sky.at(asc, s);
    f['lagna'] = signNames[nav ~/ 9];
    f['nav'] = signNames[nav % 12];
  }
  return f;
}

int _days(Ymd a, Ymd b) => DateTime.utc(a.$1, a.$2, a.$3)
    .difference(DateTime.utc(b.$1, b.$2, b.$3))
    .inDays;

/// Facts the user supplied about the person or the occasion.
class Personal {
  const Personal({
    this.pregnancyMonth,
    this.pregnancyFirst,
    this.direction,
    this.birthDate,
    this.departureDate,
    this.returnDate,
  });

  final int? pregnancyMonth;
  final bool? pregnancyFirst;
  final String? direction;
  final Ymd? birthDate;
  final Ymd? departureDate;
  final Ymd? returnDate;

  bool get hasDates =>
      birthDate != null || departureDate != null || returnDate != null;
}

Json personalCtx(Personal p, Ymd civil, String? reading) {
  final ctx = <String, Object?>{};
  if (p.pregnancyMonth != null) {
    ctx['pm'] = p.pregnancyMonth;
  }
  if (p.pregnancyFirst != null) {
    ctx['first'] = p.pregnancyFirst;
  }
  if (p.direction != null && p.direction!.isNotEmpty) {
    ctx['dir'] = p.direction;
  }
  final add = const {'A': 1, 'B': 0}[reading];
  if (p.birthDate != null) {
    final diff = _days(civil, p.birthDate!);
    ctx['bel'] = diff;
    if (add != null) {
      ctx['bday'] = diff + add;
    }
  }
  if (add != null && p.departureDate != null) {
    ctx['tdep'] = _days(civil, p.departureDate!) + add;
  }
  if (add != null && p.returnDate != null) {
    ctx['tret'] = _days(civil, p.returnDate!) + add;
  }
  return ctx;
}

List<String?> readingsFor(Plan p, Personal personal) =>
    p.dayCount && personal.hasDates ? const ['A', 'B'] : const [null];

bool _ratioLt((int, int) a, (int, int) b) =>
    a.$1 * (b.$1 + b.$2) < b.$1 * (a.$1 + a.$2);

bool _listEq(List<Object?> a, List<Object?> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

/// One window: [start, end) Julian days (UT) with its outcome.
class Window {
  Window(this.start, this.end, this.v, this.rite, this.reading)
      : status = v['status']! as String,
        grade = v['grade'] as String?,
        conditions = [
          for (final c in v['conditions']! as List<Object?>) c! as String
        ],
        trueIds = [for (final c in v['true']! as List<Object?>) c! as String],
        vetoes = [for (final c in v['vetoes']! as List<Object?>) c! as String],
        contested = [
          for (final c in v['contested']! as List<Object?>) c! as String
        ],
        failFactors = [
          for (final c in v['fail_factors']! as List<Object?>) c! as String
        ],
        dissentIds = [
          for (final c in v['dissent_ids']! as List<Object?>) c! as String
        ],
        score = (v['agree']! as int, v['dissent']! as int);

  final double start;
  double end;
  final Json v;
  final String rite;
  final String? reading;
  final String status;
  final String? grade;
  final List<String> conditions;
  List<String> trueIds;
  final List<String> vetoes;
  final List<String> contested;
  final List<String> failFactors;
  final List<String> dissentIds;
  (int, int) score;

  Json toJson() => {
        'start': start,
        'end': end,
        'status': status,
        'grade': grade,
        'conditions': conditions,
        'true': trueIds,
        'vetoes': vetoes,
        'contested': contested,
        'fail_factors': failFactors,
        'dissent_ids': dissentIds,
        'rite': rite,
        'reading': reading,
        'support': [score.$1, score.$2],
      };
}

List<(double, double)> segments(Sky sky, Set<String> kinds) {
  final cuts = [sky.startJd, ...sky.boundaries(kinds), sky.endJd];
  return [for (var i = 0; i < cuts.length - 1; i++) (cuts[i], cuts[i + 1])];
}

class Scanner {
  Scanner(this.data, this.sky,
      {this.masaSystem = 'amanta', this.personal = const Personal()});

  final UnifiedData data;
  final Sky sky;
  final String masaSystem;
  final Personal personal;
  final Map<double, Json> _facts = {};

  Json facts(double s) =>
      _facts.putIfAbsent(s, () => factsAt(sky, s, masaSystem));

  List<Window> windows(String act, String rite, String? reading) {
    final p = data.plan(act, rite);
    final out = <Window>[];
    for (final (a, b) in segments(sky, planKinds(p))) {
      final f = facts(a);
      final v =
          verdict(p, f, personalCtx(personal, f['civil']! as Ymd, reading));
      final sc = (v['agree']! as int, v['dissent']! as int);
      if (out.isNotEmpty) {
        final w = out.last;
        if (w.status == v['status'] &&
            w.grade == v['grade'] &&
            _listEq(w.conditions, v['conditions']! as List<Object?>) &&
            w.end == a) {
          w.end = b;
          w.trueIds = ({
            ...w.trueIds,
            ...[for (final x in v['true']! as List<Object?>) x! as String]
          }.toList()
            ..sort(pyStrCompare));
          if (_ratioLt(sc, w.score)) {
            w.score = sc;
          }
          for (final x in v['vetoes']! as List<Object?>) {
            if (!w.vetoes.contains(x)) {
              w.vetoes.add(x! as String);
            }
          }
          for (final x in v['contested']! as List<Object?>) {
            if (!w.contested.contains(x)) {
              w.contested.add(x! as String);
            }
          }
          continue;
        }
      }
      out.add(Window(a, b, v, rite, reading));
    }
    return out;
  }

  /// All windows of every rite / reading of an activity, sorted by start.
  List<Window> activity(String act) {
    final res = <Window>[];
    for (final rite in data.rites(act)) {
      final p = data.plan(act, rite);
      for (final reading in readingsFor(p, personal)) {
        res.addAll(windows(act, rite, reading));
      }
    }
    int cmp(Window x, Window y) {
      var c = x.start.compareTo(y.start);
      if (c != 0) return c;
      c = statusRank[x.status]!.compareTo(statusRank[y.status]!);
      if (c != 0) return c;
      c = gradeRank(x.grade).compareTo(gradeRank(y.grade));
      if (c != 0) return c;
      c = pyStrCompare(x.rite, y.rite);
      if (c != 0) return c;
      return pyStrCompare(x.reading ?? '', y.reading ?? '');
    }

    return _stableSort(res, cmp);
  }

  /// Best verdict over rites / readings for the instant [jd].
  Json at(String act, double jd) {
    Json? best;
    for (final rite in data.rites(act)) {
      final p = data.plan(act, rite);
      final cuts = [sky.startJd, ...sky.boundaries(planKinds(p))];
      final s = cuts[bisectFloats(cuts, jd)];
      final f = facts(s);
      for (final reading in readingsFor(p, personal)) {
        var v =
            verdict(p, f, personalCtx(personal, f['civil']! as Ymd, reading));
        v = {...v, 'rite': rite, 'reading': reading};
        if (best == null || _rankLt(v, best)) {
          best = v;
        }
      }
    }
    return best!;
  }
}

List<int> _rank(Json v) => [
      statusRank[v['status']]!,
      gradeRank(v['grade']),
      (v['conditions']! as List).length,
      -(v['true']! as List).length,
    ];

bool _rankLt(Json a, Json b) {
  final x = _rank(a);
  final y = _rank(b);
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) {
      return x[i] < y[i];
    }
  }
  return false;
}

List<T> _stableSort<T>(List<T> xs, int Function(T, T) cmp) {
  final idx = List<int>.generate(xs.length, (i) => i);
  idx.sort((a, b) {
    final c = cmp(xs[a], xs[b]);
    return c != 0 ? c : a.compareTo(b);
  });
  return [for (final i in idx) xs[i]];
}

/// The best doable windows: unconditional first, then grade, support share,
/// length and start.
List<Window> bestUpcoming(List<Window> windows, [int limit = 5]) {
  final ok = [
    for (final w in windows)
      if (w.status == 'doable') w
  ];
  int cmp(Window a, Window b) {
    final ca = a.conditions.isNotEmpty ? 1 : 0;
    final cb = b.conditions.isNotEmpty ? 1 : 0;
    if (ca != cb) return ca.compareTo(cb);
    final g = gradeRank(a.grade).compareTo(gradeRank(b.grade));
    if (g != 0) return g;
    // exact share t/(t+f) (0 when nothing was said), larger first
    final s = shareCompare(b.score, a.score);
    if (s != 0) return s;
    final l = (-(a.end - a.start)).compareTo(-(b.end - b.start));
    if (l != 0) return l;
    return a.start.compareTo(b.start);
  }

  final sorted = _stableSort(ok, cmp);
  return sorted.take(limit).toList();
}

String fmtLocal(Sky sky, double jd) => jdUtToDatetime(jd, sky.tz).isoformat();
