/// Popular almanac intervals over a sunrise-day, in Julian days.
///
/// Port of `almanac.py`. Reuses the existing choghadiya sequences, Rahu
/// Kaal / Gulika / Yamaganda parts, dur-muhurta weekday indexes, Abhijit
/// 8th-of-15 rule, and the varjyam ghati table. Bhadra is the Vishti
/// karana; panchak is the last five nakshatras (pada >= 90), as in
/// ruleFacts. Default is on; one switch.
library;

import '../../../../core/enums.dart' show Choghadiya, Muhurta, Vara;
import '../../../../../src/engine/classical_periods.dart'
    show ClassicalPeriodsEngine;
import 'sky.dart';
import 'windows.dart' show karanaName;

/// Same weekday parts as [ClassicalPeriodsEngine] / the Python calculator.
const Map<int, int> _rahu = {1: 2, 2: 7, 3: 5, 4: 6, 5: 4, 6: 3, 0: 8};
const Map<int, int> _gulika = {1: 6, 2: 5, 3: 4, 4: 3, 5: 2, 6: 1, 0: 7};
const Map<int, int> _yama = {1: 4, 2: 3, 3: 2, 4: 1, 5: 7, 6: 6, 0: 5};

const Set<String> _badKinds = {
  'rahu_kaal',
  'yamaganda',
  'gulika',
  'dur_muhurta',
  'varjyam',
  'bhadra',
};
const Set<String> _preferredKinds = {'abhijit', 'choghadiya'};
const int _periodGhatis = 4;

typedef AlmanacInterval = Map<String, Object?>;
typedef AlmanacDay = Map<String, Object?>;
typedef AlmanacSub = Map<String, Object?>;

int _varaIdx(Ymd civil) =>
    DateTime.utc(civil.$1, civil.$2, civil.$3).weekday % 7;

(double, double) _part(double a, double b, int n, int i) {
  final step = (b - a) / n;
  final start = a + i * step;
  return (start, start + step);
}

bool _karanaIsVishti(int n) => karanaName(n) == 'Vishti';

List<(double, double, int)> _spans(
  List<(double, int)> tl,
  bool Function(int) pred,
  double a,
  double b,
) {
  final out = <(double, double, int)>[];
  if (b <= a) return out;
  var lo = 0;
  var hi = tl.length;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    if (tl[mid].$1 <= a) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  var i = lo - 1;
  if (i < 0) i = 0;
  while (i < tl.length && tl[i].$1 < b) {
    final start = tl[i].$1 > a ? tl[i].$1 : a;
    final rawEnd = i + 1 < tl.length ? tl[i + 1].$1 : b;
    final end = rawEnd < b ? rawEnd : b;
    if (start < end && pred(tl[i].$2)) {
      out.add((start, end, tl[i].$2));
    }
    i += 1;
  }
  return out;
}

List<(double, double, int)> _nakWindows(Sky sky, double a, double b) {
  final out = <(double, double, int)>[];
  for (final (start, end, nak) in sky.nakBounds()) {
    if (end <= a || start >= b) continue;
    out.add((start, end, nak));
  }
  return out;
}

/// All popular almanac intervals on the sunrise-day holding [s].
AlmanacDay almanacForDay(Sky sky, double s) {
  final day = sky.dayOf(s);
  return sky.almanacCache.putIfAbsent(day, () => _almanacForDay(sky, s));
}

AlmanacDay _almanacForDay(Sky sky, double s) {
  final (rise, sset, nxt, civil) = sky.dayOf(s);
  if (sset == null || nxt == null) {
    return {'civil': civil, 'intervals': <AlmanacInterval>[]};
  }
  final vara = _varaIdx(civil);
  final intervals = <AlmanacInterval>[];

  void add(String kind, String name, double start, double end, bool? good) {
    if (end <= start) return;
    intervals.add({
      'kind': kind,
      'name': name,
      'start': start,
      'end': end,
      'good': good,
    });
  }

  void addParts(String kind, String name, Map<int, int> parts) {
    final p = parts[vara]!;
    final (start, end) = _part(rise, sset, 8, p - 1);
    add(kind, name, start, end, false);
  }

  addParts('rahu_kaal', 'Rahu Kaal', _rahu);
  addParts('gulika', 'Gulika', _gulika);
  addParts('yamaganda', 'Yamaganda', _yama);

  final (a0, a1) = _part(rise, sset, 15, 7);
  add('abhijit', 'Abhijit', a0, a1, true);

  final bad = Muhurta.getWeekdayDurMuhurtaIndexes(vara).toSet();
  for (var i = 0; i < 15; i++) {
    if (bad.contains(i)) {
      final (st, en) = _part(rise, sset, 15, i);
      add('dur_muhurta', 'Dur Muhurta (${Muhurta.of(i).getName()})', st, en,
          false);
    }
  }
  for (var i = 0; i < 15; i++) {
    final idx = 15 + i;
    if (bad.contains(idx)) {
      final (st, en) = _part(sset, nxt, 15, i);
      add('dur_muhurta', 'Dur Muhurta (${Muhurta.of(idx).getName()})', st, en,
          false);
    }
  }

  final v = Vara.of(vara);
  final daySeq = Choghadiya.getDaySequence(v);
  final nightSeq = Choghadiya.getNightSequence(v);
  for (var i = 0; i < daySeq.length; i++) {
    final (st, en) = _part(rise, sset, 8, i);
    add('choghadiya', daySeq[i].name_, st, en, daySeq[i].isAuspicious());
  }
  for (var i = 0; i < nightSeq.length; i++) {
    final (st, en) = _part(sset, nxt, 8, i);
    add('choghadiya', nightSeq[i].name_, st, en, nightSeq[i].isAuspicious());
  }

  const table = ClassicalPeriodsEngine.nakshatraAmritaVarjyam;
  for (final (ns, ne, nak) in _nakWindows(sky, rise, nxt)) {
    final dur = ne - ns;
    final offsets = (table[nak % 27]['varjyam'] as List).cast<num>();
    for (final off in offsets) {
      final st = ns + dur * off.toDouble() / 60.0;
      final en = (off + _periodGhatis) == 60
          ? ne
          : ns + dur * (off.toDouble() + _periodGhatis) / 60.0;
      final visS = st > rise ? st : rise;
      final visE = en < nxt ? en : nxt;
      if (visS < visE) add('varjyam', 'Varjyam', visS, visE, false);
    }
  }

  for (final (st, en, _) in _spans(sky.karana, _karanaIsVishti, rise, nxt)) {
    add('bhadra', 'Bhadra', st, en, false);
  }
  for (final (st, en, _) in _spans(sky.pada, (p) => p >= 90, rise, nxt)) {
    add('panchak', 'Panchak', st, en, false);
  }

  intervals.sort((a, b) {
    final ds = (a['start']! as double).compareTo(b['start']! as double);
    if (ds != 0) return ds;
    final de = (a['end']! as double).compareTo(b['end']! as double);
    if (de != 0) return de;
    return (a['kind']! as String).compareTo(b['kind']! as String);
  });
  return {
    'civil': civil,
    'vara': Vara.of(vara).name_,
    'vara_idx': vara,
    'rise': rise,
    'sunset': sset,
    'next_rise': nxt,
    'intervals': intervals,
  };
}

List<(double, double)> _subtract(
  List<(double, double)> segs,
  List<(double, double)> bad,
) {
  var out = List<(double, double)>.from(segs);
  for (final (bs, be) in bad) {
    final nxt = <(double, double)>[];
    for (final (s, e) in out) {
      if (be <= s || bs >= e) {
        nxt.add((s, e));
        continue;
      }
      if (s < bs) nxt.add((s, bs));
      if (be < e) nxt.add((be, e));
    }
    out = nxt;
  }
  return out;
}

/// Split a text-good window into sub-windows; mark those that are also
/// almanac-good. When [on] is false the whole window is returned as
/// text-good only. Panchak is tagged, not subtracted. Preferred tags are
/// Abhijit and an auspicious choghadiya overlap.
List<AlmanacSub> clipTextWindow(
  double start,
  double end,
  AlmanacDay day, {
  bool on = true,
  double minWidth = 1.0 / 1440.0,
  Set<String>? cancelledKinds,
}) {
  if (end <= start) return [];
  if (!on) {
    return [
      {
        'start': start,
        'end': end,
        'almanac_good': null,
        'avoided': <String>[],
        'preferred': <String>[],
        'panchak': false,
      }
    ];
  }
  final intervals = (day['intervals'] as List?)?.cast<AlmanacInterval>() ?? [];
  final activeBad = _badKinds.difference(cancelledKinds ?? const <String>{});
  final bad = [
    for (final r in intervals)
      if (activeBad.contains(r['kind']) &&
          (r['end']! as double) > start &&
          (r['start']! as double) < end)
        (r['start']! as double, r['end']! as double, r),
  ];
  final kept = _subtract(
    [(start, end)],
    [for (final b in bad) (b.$1, b.$2)],
  );
  final preferred = [
    for (final r in intervals)
      if (_preferredKinds.contains(r['kind']) &&
          r['good'] == true &&
          (r['end']! as double) > start &&
          (r['start']! as double) < end)
        r,
  ];
  final panchak = intervals.any((r) =>
      r['kind'] == 'panchak' &&
      (r['end']! as double) > start &&
      (r['start']! as double) < end);
  final out = <AlmanacSub>[];
  for (final (s, e) in kept) {
    if (e - s < minWidth) continue;
    final pref = [
      for (final r in preferred)
        if ((r['end']! as double) > s && (r['start']! as double) < e)
          r['name']! as String,
    ];
    out.add({
      'start': s,
      'end': e,
      'almanac_good': true,
      'avoided': <String>[],
      'preferred': pref,
      'panchak': panchak,
    });
  }
  final holes = <(double, double)>[];
  var cur = start;
  for (final (s, e) in kept) {
    if (s > cur + minWidth) holes.add((cur, s));
    if (e > cur) cur = e;
  }
  if (end - cur > minWidth) holes.add((cur, end));
  for (final (s, e) in holes) {
    final names = [
      ...{
        for (final b in bad)
          if ((b.$3['end']! as double) > s && (b.$3['start']! as double) < e)
            b.$3['name']! as String,
      }
    ]..sort();
    out.add({
      'start': s,
      'end': e,
      'almanac_good': false,
      'avoided': names,
      'preferred': <String>[],
      'panchak': panchak,
    });
  }
  out.sort((a, b) => (a['start']! as double).compareTo(b['start']! as double));
  return out;
}

/// Attach almanac sub-windows to each text-good window (`start`/`end` JD).
List<Map<String, Object?>> overlayWindows(
  List<Map<String, Object?>> textWindows,
  Sky sky, {
  bool on = true,
}) {
  final cache = <Ymd, AlmanacDay>{};
  final out = <Map<String, Object?>>[];
  for (final w in textWindows) {
    final s = w['start']! as double;
    final e = w['end']! as double;
    final mid = (s + e) / 2;
    final civil = sky.dayOf(mid).$4;
    final day = cache.putIfAbsent(civil, () => almanacForDay(sky, mid));
    final subs = clipTextWindow(s, e, day, on: on);
    out.add({
      ...w,
      'almanac_on': on,
      'subwindows': subs,
      'almanac_good': on && subs.any((x) => x['almanac_good'] == true),
    });
  }
  return out;
}
