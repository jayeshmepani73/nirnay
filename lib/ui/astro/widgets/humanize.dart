/// Central conversion of engine keys and enum-like values into readable
/// labels. Presentation only: engine data is never modified.
library;

/// Exact overrides, matched case-insensitively against the raw key.
const Map<String, String> humanizeOverrides = {
  'is_present': 'Present',
  'has_dosha': 'Dosha Present',
  'present': 'Present',
  'sade_sati': 'Sade Sati',
  'kp': 'KP',
  'kp_system': 'KP System',
  'lat': 'Latitude',
  'lon': 'Longitude',
  'lng': 'Longitude',
  'tz': 'Time Zone',
  'dob': 'Date of Birth',
  'tob': 'Time of Birth',
  'jd': 'JD',
  'jd_ut': 'JD (UT)',
  'ut': 'UT',
  'dms': 'DMS',
  'asc': 'Ascendant',
  'mc': 'Midheaven (MC)',
  'av': 'AV',
  'sav': 'SAV',
  'bav': 'BAV',
  'pct': 'Percent',
  'num': 'Number',
  'desc': 'Description',
  'info': 'Information',
  'id': 'ID',
  'mangal_dosha': 'Mangal Dosha',
  'kaal_sarp_dosha': 'Kaal Sarp Dosha',
  'pitra_dosha': 'Pitra Dosha',
  'shadbala': 'Shadbala',
  'bphs': 'BPHS',
};

const Set<String> _acronyms = {
  'KP',
  'UT',
  'UTC',
  'JD',
  'AM',
  'PM',
  'BPHS',
  'AV',
  'SAV',
  'BAV',
  'ID',
  'IST',
  'GMT',
  'DMS',
  'RA',
  'MC',
  'IC',
  'DST',
  'BC',
  'AD',
  'CE',
  'BCE',
  'JSON',
  'NE',
  'NW',
  'SE',
  'SW',
  'II',
  'III',
  'IV',
  'VI',
  'VII',
  'VIII',
  'IX',
  'XI',
  'XII',
  'KN',
  'SN',
  'AK',
  'AMK',
  'BK',
  'MK',
  'PK',
  'GK',
  'DK',
  'PIK',
  'UL',
  'AL',
  'HL',
  'GL',
  'BL',
  'VS',
  'AY',
};

const Set<String> _minor = {
  'of',
  'in',
  'the',
  'and',
  'or',
  'to',
  'for',
  'by',
  'with',
  'at',
  'on',
  'from',
  'a',
  'an',
  'vs',
  'per',
  'as',
};

final RegExp _vargaRe = RegExp(r'^[dD](\d{1,2})$');
final RegExp _camelSplit =
    RegExp('(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])');

String _word(String w, bool first) {
  if (w.isEmpty) return w;
  final up = w.toUpperCase();
  final m = _vargaRe.firstMatch(w);
  if (m != null) return 'D${m.group(1)}';
  if (_acronyms.contains(up) && (w == up || w.length <= 3)) {
    // Short all-lower tokens like "am"/"in" stay words unless all caps.
    if (w == up || !_minor.contains(w.toLowerCase())) {
      if (up == 'AM' || up == 'PM' || w == up || up.length >= 2) {
        if (!(w != up &&
            const {'as', 'at', 'ad', 'vs', 'se', 'ne'}.contains(w))) {
          return up;
        }
      }
    }
  }
  if (!first && _minor.contains(w.toLowerCase())) return w.toLowerCase();
  if (w == up && w.length > 3 && RegExp('[A-Z]').hasMatch(w)) {
    return w[0] + w.substring(1).toLowerCase();
  }
  return w[0].toUpperCase() + w.substring(1);
}

/// `sade_sati` -> `Sade Sati`, `D1_chart` -> `D1 Chart`,
/// `is_present` -> `Present`, `houseLords` -> `House Lords`.
String humanize(Object? key) {
  var s = '$key'.trim();
  if (s.isEmpty) return s;
  final o = humanizeOverrides[s.toLowerCase()];
  if (o != null) return o;
  s = s.replaceFirst(RegExp('^_+'), '').replaceFirst(RegExp(r'_+$'), '');
  final parts = s
      .split(RegExp(r'[_\-\s]+'))
      .expand((p) => p.split(_camelSplit))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.length > 1 &&
      const {'is', 'has'}.contains(parts.first.toLowerCase())) {
    parts.removeAt(0);
  }
  final out = <String>[];
  for (var i = 0; i < parts.length; i++) {
    out.add(_word(parts[i], i == 0));
  }
  final r = out.join(' ');
  return humanizeOverrides[r.toLowerCase().replaceAll(' ', '_')] ?? r;
}

/// Raw-key detection: underscore between letters/digits, camelCase
/// identifier, or a leading dunder.
final RegExp rawKeyPattern = RegExp(
    r'[A-Za-z0-9]_[A-Za-z0-9]|\b[a-z]+[A-Z][a-z]+[A-Za-z]*\b|(^|\s)__\w');

final RegExp _snakeToken = RegExp(r'_*\b[A-Za-z0-9]+(?:_+[A-Za-z0-9]+)+\b_*');
final RegExp _camelToken = RegExp(r'\b[a-z]+(?:[A-Z][a-z0-9]+)+\b');
final RegExp _dunder = RegExp(r'(^|\s)__+(\w+?)_*(?=\s|$)');
final RegExp _isoDate = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2}))?(?:\.\d+)?([+-]\d{2}:?\d{2}|Z)?)?$');

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Readable ISO date/time (`2026-10-31T14:05:00` -> `31 Oct 2026, 14:05`).
String? readableDate(String s) {
  final m = _isoDate.firstMatch(s.trim());
  if (m == null) return null;
  final mo = int.parse(m.group(2)!);
  if (mo < 1 || mo > 12) return null;
  final d = '${int.parse(m.group(3)!)} ${_months[mo - 1]} ${m.group(1)}';
  if (m.group(4) == null) return d;
  final sec = m.group(6);
  final t =
      '${m.group(4)}:${m.group(5)}${sec != null && sec != '00' ? ':$sec' : ''}';
  final z = m.group(7);
  return '$d, $t${z == null ? '' : z == 'Z' ? ' UTC' : ' (UTC$z)'}';
}

/// Any visible text: humanizes a bare key, or every raw-key token inside
/// free text. Already readable text passes through unchanged.
String displayText(String s) {
  final date = readableDate(s);
  if (date != null) return date;
  if (!rawKeyPattern.hasMatch(s)) return s;
  final t = s.trim();
  if (!t.contains(' ') && !t.contains('/') && !t.contains('.')) {
    return humanize(t);
  }
  var r = s.replaceAllMapped(_dunder, (m) => '${m[1]}${humanize(m[2])}');
  r = r.replaceAllMapped(_snakeToken, (m) => humanize(m[0]));
  r = r.replaceAllMapped(_camelToken, (m) => humanize(m[0]));
  return r;
}

/// Classical names of the nested dasha levels, from the top. Parashari
/// nakshatra dashas (Vimshottari, Ashtottari, Yogini and the rest) and the
/// Jaimini sign dashas (Chara, Narayana …) use the same sequence.
const dashaLevelNames = [
  'Mahadasha',
  'Antardasha',
  'Pratyantardasha',
  'Sookshma dasha',
  'Prana dasha',
  'Deha dasha',
];

/// Name of dasha level [depth] (0 = Mahadasha); deeper levels fall back to
/// "Sub-period N".
String dashaLevelName(int depth) => depth >= 0 && depth < dashaLevelNames.length
    ? dashaLevelNames[depth]
    : 'Sub-period ${depth + 1}';

const _zodiac = [
  'Aries', 'Taurus', 'Gemini', 'Cancer', 'Leo', 'Virgo', //
  'Libra', 'Scorpio', 'Sagittarius', 'Capricorn', 'Aquarius', 'Pisces',
];

/// True when [keys] hold every index `0`..`11`: the zodiac from Aries, as in
/// Ashtakavarga bindu maps.
bool signKeyed(Iterable<Object?> keys) {
  final s = {for (final k in keys) '$k'};
  return List.generate(12, (i) => '$i').every(s.contains);
}

/// True when [keys] hold every house number `1`..`12`.
bool houseKeyed(Iterable<Object?> keys) {
  final s = {for (final k in keys) '$k'};
  return List.generate(12, (i) => '${i + 1}').every(s.contains);
}

/// Label for [key]: a sign name, an "Nth house" label, or the humanized key.
String keyLabel(Object? key, {bool signs = false, bool houses = false}) {
  final i = int.tryParse('$key');
  if (signs && i != null && i >= 0 && i < 12) {
    return _zodiac[i];
  }
  if (houses && i != null && i >= 1 && i <= 12) {
    final suffix = (i % 100 >= 11 && i % 100 <= 13)
        ? 'th'
        : switch (i % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' };
    return '$i$suffix house';
  }
  return humanize(key);
}
