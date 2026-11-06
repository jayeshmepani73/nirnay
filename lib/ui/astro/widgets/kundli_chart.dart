import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'humanize.dart';

enum ChartStyle { north, south }

const List<String> signNames = [
  'Aries',
  'Taurus',
  'Gemini',
  'Cancer',
  'Leo',
  'Virgo',
  'Libra',
  'Scorpio',
  'Sagittarius',
  'Capricorn',
  'Aquarius',
  'Pisces',
];
const List<String> signShort = [
  'Ar',
  'Ta',
  'Ge',
  'Cn',
  'Le',
  'Vi',
  'Li',
  'Sc',
  'Sg',
  'Cp',
  'Aq',
  'Pi',
];

/// Two-letter body abbreviations, as in the astrology web UI.
const Map<String, String> bodyShort = {
  'Asc': 'As',
  'Ascendant': 'As',
  'Sun': 'Su',
  'Moon': 'Mo',
  'Mars': 'Ma',
  'Mercury': 'Me',
  'Jupiter': 'Ju',
  'Venus': 'Ve',
  'Saturn': 'Sa',
  'Rahu': 'Ra',
  'Ketu': 'Ke',
  'Uranus': 'Ur',
  'Neptune': 'Ne',
  'Pluto': 'Pl',
  'Bhava Lagna': 'BL',
  'Hora Lagna': 'HL',
  'Ghati Lagna': 'GL',
  'Sree Lagna': 'SL',
  'Varnada Lagna': 'VL',
  'Pranapada Lagna': 'PPL',
  'Pranapada': 'PP',
  'Indu Lagna': 'IL',
  'Vighati Lagna': 'VGL',
  'Gulika': 'Gk',
  'Mandi': 'Md',
  'Dhuma': 'Dh',
  'Vyatipata': 'Vy',
  'Parivesha': 'Pa',
  'Indrachapa': 'In',
  'Upaketu': 'Up',
  'Kaala': 'Ka',
  'Mrityu': 'Mr',
  'Artha Prahara': 'AP',
  'Yama Ghantaka': 'YG',
};

const _combustible = {'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'};
const _retrogradable = {
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
  'Rahu',
  'Ketu',
};

/// Glyphs shared by the chart and its legend (aligned with common
/// Hindu-astrology chart apps: * retro, ^ combust, ¤ vargottama).
const String retroGlyph = '*';
const String combustGlyph = '^';
const String vargottamaGlyph = '¤';
const String exaltedGlyph = '↑';
const String debilitatedGlyph = '↓';
const String ownSignGlyph = '□';
const String moolatrikonaGlyph = '△';

/// Older ℞ form still accepted when matching text in tests or legacy UI.
const String retroGlyphLegacy = '℞';

/// Chart palette (light theme variant of the web UI colours).
class ChartColors {
  static const gold = Color(0xFFB08A1E);
  static const line = Color(0xFFC9A227);
  static const ascendant = Color(0xFF2E7D32);
  static const retro = Color(0xFF0277BD);
  static const combust = Color(0xFFE65100);
  static const vargottama = Color(0xFF6A1B9A);
  static const exalted = Color(0xFF2E7D32);
  static const debilitated = Color(0xFFC62828);
  static const ownSign = Color(0xFF455A64);
  static const moolatrikona = Color(0xFFEF6C00);
}

const _symbolFallback = [
  'Noto Sans Symbols',
  'Noto Sans Symbols 2',
  'DejaVu Sans'
];

/// One body as drawn in a chart cell.
class ChartBody {
  const ChartBody(this.name,
      {this.retrograde = false,
      this.combust = false,
      this.vargottama = false,
      this.ownSign = false,
      this.moolatrikona = false,
      this.dignity = 0,
      this.degree,
      this.color,
      this.label});

  final String name;

  /// Text colour; the theme's when null.
  final Color? color;

  /// Text drawn instead of the usual abbreviation.
  final String? label;
  final bool retrograde;
  final bool combust;
  final bool vargottama;
  final bool ownSign;
  final bool moolatrikona;

  /// Degrees within the sign (0..30), when known.
  final double? degree;

  /// +1 exalted, -1 debilitated, 0 neither.
  final int dignity;

  String get abbr => label ?? bodyShort[name] ?? humanize(name);
  bool get isAscendant => name == 'Asc' || name == 'Ascendant';

  /// Compact in-sign degree, e.g. `18°47′`, empty when unknown.
  String get degreeText {
    final d = degree;
    if (d == null || d.isNaN) {
      return '';
    }
    final deg = d.floor().clamp(0, 29);
    final min = ((d - deg) * 60).floor().clamp(0, 59);
    return '$deg°${min.toString().padLeft(2, '0')}′';
  }

  /// Plain text of the token (abbreviation, degree and markers).
  String get token {
    final deg = degreeText;
    return '$abbr${deg.isEmpty ? '' : ' $deg'}'
        '${dignity > 0 ? exaltedGlyph : dignity < 0 ? debilitatedGlyph : ''}'
        '${ownSign ? ownSignGlyph : ''}'
        '${moolatrikona ? moolatrikonaGlyph : ''}'
        '${vargottama ? vargottamaGlyph : ''}'
        '${retrograde ? retroGlyph : ''}${combust ? combustGlyph : ''}';
  }

  TextSpan span(double size, Color text) {
    final base = TextStyle(
        fontSize: size,
        fontWeight: isAscendant ? FontWeight.w800 : FontWeight.w600,
        color: isAscendant ? ChartColors.ascendant : (color ?? text),
        height: 1.05,
        fontFamily: _family,
        fontFamilyFallback: _symbolFallback);
    // Degrees need room; drop them from the glyph under ~9px so large
    // text scale still fits collision-free labels (DMS table keeps precision).
    final deg = size >= 9 ? degreeText : '';
    final mark = size * 0.78;
    return TextSpan(style: base, text: abbr, children: [
      if (deg.isNotEmpty)
        TextSpan(
            text: ' $deg',
            style: TextStyle(
                fontSize: size * 0.72,
                fontWeight: FontWeight.w500,
                color: (color ?? text).withValues(alpha: 0.92))),
      if (dignity != 0)
        TextSpan(
            text: dignity > 0 ? exaltedGlyph : debilitatedGlyph,
            style: TextStyle(
                fontSize: mark,
                fontWeight: FontWeight.w900,
                color: dignity > 0
                    ? ChartColors.exalted
                    : ChartColors.debilitated)),
      if (ownSign)
        TextSpan(
            text: ownSignGlyph,
            style: TextStyle(
                fontSize: mark,
                fontWeight: FontWeight.w900,
                color: ChartColors.ownSign)),
      if (moolatrikona)
        TextSpan(
            text: moolatrikonaGlyph,
            style: TextStyle(
                fontSize: mark,
                fontWeight: FontWeight.w900,
                color: ChartColors.moolatrikona)),
      if (vargottama)
        TextSpan(
            text: vargottamaGlyph,
            style: TextStyle(
                fontSize: mark,
                fontWeight: FontWeight.w900,
                color: ChartColors.vargottama)),
      if (retrograde)
        TextSpan(
            text: retroGlyph,
            style: TextStyle(
                fontSize: mark,
                fontWeight: FontWeight.w900,
                color: ChartColors.retro)),
      if (combust)
        TextSpan(
            text: combustGlyph,
            style: TextStyle(
                fontSize: mark,
                fontWeight: FontWeight.w900,
                color: ChartColors.combust)),
    ]);
  }
}

/// Sign-indexed placements: [ascSign] 0..11 and bodies per sign.
class KundliChartData {
  const KundliChartData({required this.ascSign, required this.bodies});

  /// From an exported chart (`Divisional_Charts/*.json`). Only names in
  /// [include] are drawn (all when null).
  factory KundliChartData.fromExport(Map<String, Object?> chart,
      {Set<String>? include}) {
    final houses = (chart['houses']! as List).cast<Map<String, Object?>>();
    final asc = signNames.indexOf(houses.first['rashi']! as String);
    final bodies = <int, List<ChartBody>>{};
    for (final h in houses) {
      final s = signNames.indexOf(h['rashi']! as String);
      for (final p
          in (h['planetary_positions']! as List).cast<Map<String, Object?>>()) {
        final name = p['planet']! as String;
        if (include != null && !include.contains(name)) {
          continue;
        }
        final retro = p['is_retrograde'] == true || p['retrograde'] == true;
        (bodies[s] ??= []).add(ChartBody(
          name,
          retrograde: retro && _retrogradable.contains(name),
          combust: p['is_combust'] == true && _combustible.contains(name),
          vargottama: p['is_vargottama'] == true,
          ownSign: p['is_own_sign'] == true,
          moolatrikona: p['is_moolatrikona'] == true,
          dignity: p['is_exalted'] == true
              ? 1
              : p['is_debilitated'] == true
                  ? -1
                  : 0,
          degree: degreeInSignOf(p),
        ));
      }
    }
    return KundliChartData(ascSign: asc, bodies: bodies);
  }

  final int ascSign;
  final Map<int, List<ChartBody>> bodies;
}

/// Degrees within the sign from an exported planet map (`degree` DMS list
/// or absolute `longitude`).
double? degreeInSignOf(Map<String, Object?> p) {
  final deg = p['degree'];
  if (deg is List && deg.isNotEmpty && deg.first is num) {
    final d = (deg[0] as num).toDouble();
    final m = deg.length > 1 && deg[1] is num ? (deg[1] as num).toDouble() : 0;
    final sec =
        deg.length > 2 && deg[2] is num ? (deg[2] as num).toDouble() : 0;
    return d + m / 60 + sec / 3600;
  }
  final lon = p['longitude'];
  if (lon is num) {
    return lon.toDouble() % 30;
  }
  if (lon is List && lon.isNotEmpty && lon.first is num) {
    final abs = (lon[0] as num).toDouble() +
        (lon.length > 1 && lon[1] is num
            ? (lon[1] as num).toDouble() / 60
            : 0) +
        (lon.length > 2 && lon[2] is num
            ? (lon[2] as num).toDouble() / 3600
            : 0);
    return abs % 30;
  }
  return null;
}

/// Full DMS string for an exported planet (`29° 00′ 12.8″`).
String formatPlanetDms(Map<String, Object?> p) {
  final deg = p['degree'] ?? p['longitude'];
  if (deg is List && deg.isNotEmpty && deg.first is num) {
    final d = (deg[0] as num).toInt();
    final m = deg.length > 1 && deg[1] is num ? (deg[1] as num).toInt() : 0;
    final sec =
        deg.length > 2 && deg[2] is num ? (deg[2] as num).toDouble() : 0.0;
    final secText =
        sec == sec.roundToDouble() ? '${sec.toInt()}' : sec.toStringAsFixed(1);
    return "$d° ${m.toString().padLeft(2, '0')}′ $secText″";
  }
  final d = degreeInSignOf(p);
  if (d == null) {
    return '—';
  }
  final degI = d.floor();
  final min = ((d - degI) * 60).floor();
  final sec = ((d - degI) * 60 - min) * 60;
  return "$degI° ${min.toString().padLeft(2, '0')}′ ${sec.toStringAsFixed(1)}″";
}

/// Chart oriented from the Lagna or from the Moon (Chandra Lagna).
enum ChartOrigin { lagna, moon }

/// Rebuild [data] so house 1 is the Moon's sign when [origin] is moon.
KundliChartData reorientChart(KundliChartData data, ChartOrigin origin,
    {int? moonSign}) {
  if (origin == ChartOrigin.lagna || moonSign == null) {
    return data;
  }
  return KundliChartData(ascSign: moonSign, bodies: data.bodies);
}

int? moonSignOf(Map<String, Object?> chart) {
  for (final h in (chart['houses'] as List?) ?? const []) {
    for (final p in ((h as Map)['planetary_positions'] as List?) ?? const []) {
      if ((p as Map)['planet'] == 'Moon') {
        final i = signNames.indexOf('${h['rashi']}');
        return i >= 0 ? i : null;
      }
    }
  }
  return null;
}

enum ChartLabelKind { rashiNumber, houseLabel, body, overflow, title }

/// One laid-out piece of text: what it is, its box, and a ready painter.
class ChartLabel {
  ChartLabel(this.kind, this.text, this.rect, this.painter, {this.house});
  final ChartLabelKind kind;
  final String text;
  final Rect rect;
  final TextPainter painter;
  final int? house;
}

/// Geometry and label placement of a chart of a given side (pixels).
class ChartLayout {
  ChartLayout(this.regions, this.labels);

  /// House 1..12 -> polygon (pixels).
  final Map<int, List<Offset>> regions;
  final List<ChartLabel> labels;
}

// North Indian geometry, from the web UI's 480-unit diamond chart, in unit
// coordinates: polygon, planet centroid, rashi number, house label.
const _northMeta = <(List<Offset>, Offset, Offset, Offset)>[
  (
    [Offset(.5, 0), Offset(.25, .25), Offset(.5, .5), Offset(.75, .25)],
    Offset(.5, .24),
    Offset(.5, .454),
    Offset(.5, .031)
  ),
  (
    [Offset.zero, Offset(.25, .25), Offset(.5, 0)],
    Offset(.25, .104),
    Offset(.25, .208),
    Offset(.25, .031)
  ),
  (
    [Offset.zero, Offset(.25, .25), Offset(0, .5)],
    Offset(.104, .25),
    Offset(.208, .25),
    Offset(.031, .25)
  ),
  (
    [Offset(0, .5), Offset(.25, .25), Offset(.5, .5), Offset(.25, .75)],
    Offset(.24, .5),
    Offset(.454, .5),
    Offset(.031, .5)
  ),
  (
    [Offset(0, 1), Offset(.25, .75), Offset(0, .5)],
    Offset(.104, .75),
    Offset(.208, .75),
    Offset(.031, .75)
  ),
  (
    [Offset(0, 1), Offset(.25, .75), Offset(.5, 1)],
    Offset(.25, .896),
    Offset(.25, .792),
    Offset(.25, .969)
  ),
  (
    [Offset(.5, 1), Offset(.25, .75), Offset(.5, .5), Offset(.75, .75)],
    Offset(.5, .76),
    Offset(.5, .546),
    Offset(.5, .969)
  ),
  (
    [Offset(1, 1), Offset(.75, .75), Offset(.5, 1)],
    Offset(.75, .896),
    Offset(.75, .792),
    Offset(.75, .969)
  ),
  (
    [Offset(1, 1), Offset(.75, .75), Offset(1, .5)],
    Offset(.896, .75),
    Offset(.792, .75),
    Offset(.969, .75)
  ),
  (
    [Offset(1, .5), Offset(.75, .25), Offset(.5, .5), Offset(.75, .75)],
    Offset(.76, .5),
    Offset(.546, .5),
    Offset(.969, .5)
  ),
  (
    [Offset(1, 0), Offset(.75, .25), Offset(1, .5)],
    Offset(.896, .25),
    Offset(.792, .25),
    Offset(.969, .25)
  ),
  (
    [Offset(1, 0), Offset(.75, .25), Offset(.5, 0)],
    Offset(.75, .104),
    Offset(.75, .208),
    Offset(.75, .031)
  ),
];

/// Inner corner each North Indian rashi number points at.
const _northCorner = <Offset>[
  Offset(.5, .5),
  Offset(.25, .25),
  Offset(.25, .25),
  Offset(.5, .5),
  Offset(.25, .75),
  Offset(.25, .75),
  Offset(.5, .5),
  Offset(.75, .75),
  Offset(.75, .75),
  Offset(.5, .5),
  Offset(.75, .25),
  Offset(.75, .25),
];

/// South Indian (row, col) for sign index 0..11.
const _southCells = <(int, int)>[
  (0, 1),
  (0, 2),
  (0, 3),
  (1, 3),
  (2, 3),
  (3, 3),
  (3, 2),
  (3, 1),
  (3, 0),
  (2, 0),
  (1, 0),
  (0, 0),
];

/// Family for chart text; set per layout so painter text matches the app
/// theme (a CustomPainter does not inherit DefaultTextStyle).
String? _family;

TextPainter _tp(InlineSpan span) => TextPainter(
    text: _family == null
        ? span
        : TextSpan(style: TextStyle(fontFamily: _family), children: [span]),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center)
  ..layout();

bool _inPoly(Offset p, List<Offset> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i];
    final b = poly[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) &&
        p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
      inside = !inside;
    }
  }
  return inside;
}

double _edgeDist(Offset p, List<Offset> poly) {
  var d = double.infinity;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[j];
    final b = poly[i];
    final ab = b - a;
    final t = ((p - a).dx * ab.dx + (p - a).dy * ab.dy) /
        (ab.dx * ab.dx + ab.dy * ab.dy);
    final q = a + ab * t.clamp(0.0, 1.0);
    d = math.min(d, (p - q).distance);
  }
  return d;
}

/// True when [r] lies inside [poly] at least [pad] from its edges.
bool rectInPolygon(Rect r, List<Offset> poly, double pad) {
  for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
    if (!_inPoly(c, poly) || _edgeDist(c, poly) < pad) {
      return false;
    }
  }
  // Edge midpoints catch concave cases near the diamond tips.
  for (final c in [r.centerLeft, r.centerRight, r.topCenter, r.bottomCenter]) {
    if (!_inPoly(c, poly) || _edgeDist(c, poly) < pad) {
      return false;
    }
  }
  return true;
}

/// Places [bodies] around the candidate centres inside [poly], avoiding [blocked].
/// Deterministic: largest font first, then 2, 3, 1, 4 columns, then
/// alternative centres, finally fewer tokens plus a "+n" marker.
List<ChartLabel> _fitBodies(List<ChartBody> bodies, List<Offset> poly,
    List<Offset> centers, List<Rect> blocked, double s, Color text,
    {required int house, bool strict = false}) {
  if (bodies.isEmpty) {
    return const [];
  }
  final pad = s * 0.006;
  final maxF = math.max(s * 0.040, 8).toDouble();
  final minF = math.max(s * 0.019, 6).toDouble();
  List<ChartLabel>? attempt(
      List<ChartBody> items, int extra, double f, int cols, Offset center) {
    final tps = [for (final b in items) _tp(b.span(f, text))];
    final tokens = [for (final b in items) b.token];
    if (extra > 0) {
      tps.add(_tp(TextSpan(
          text: '+$extra',
          style: TextStyle(
              fontSize: f, fontWeight: FontWeight.w700, color: text))));
      tokens.add('+$extra');
    }
    final gap = f * 0.45;
    final rows = <List<int>>[];
    for (var i = 0; i < tps.length; i += cols) {
      rows.add([for (var j = i; j < math.min(i + cols, tps.length); j++) j]);
    }
    final lineH = tps.map((t) => t.height).reduce(math.max);
    final totalH = lineH * rows.length;
    var y = center.dy - totalH / 2;
    final out = <ChartLabel>[];
    for (final row in rows) {
      final w = row.map((i) => tps[i].width).reduce((a, b) => a + b) +
          gap * (row.length - 1);
      var x = center.dx - w / 2;
      for (final i in row) {
        final r = Rect.fromLTWH(
            x, y + (lineH - tps[i].height) / 2, tps[i].width, tps[i].height);
        if (!rectInPolygon(r, poly, pad) ||
            blocked.any((b) => b.inflate(pad).overlaps(r))) {
          return null;
        }
        out.add(ChartLabel(
            i < items.length ? ChartLabelKind.body : ChartLabelKind.overflow,
            tokens[i],
            r,
            tps[i],
            house: house));
        x += tps[i].width + gap;
      }
      y += lineH;
    }
    return out;
  }

  for (var k = bodies.length; k >= (strict ? bodies.length : 0); k--) {
    final items = bodies.sublist(0, k);
    final extra = bodies.length - k;
    final n = items.length + (extra > 0 ? 1 : 0);
    for (var f = maxF; f >= minF - 0.01; f *= 0.92) {
      for (final cols in const [2, 3, 1, 4]) {
        if (cols > n && cols != 1) {
          continue;
        }
        for (final c in centers) {
          final r = attempt(items, extra, f, cols, c);
          if (r != null) {
            return r;
          }
        }
      }
    }
  }
  if (strict) {
    return const [];
  }
  // Last resort for very small charts: shrink below the readable minimum
  // rather than drop bodies.
  for (var f = minF * 0.92; f >= 4; f *= 0.92) {
    for (final cols in const [2, 3, 4, 1]) {
      for (final c in centers) {
        final r = attempt(bodies, 0, f, cols, c);
        if (r != null) {
          return r;
        }
      }
    }
  }
  for (var f = minF; f >= 4; f *= 0.92) {
    for (final c in centers) {
      final r = attempt(const [], bodies.length, f, 1, c);
      if (r != null) {
        return r;
      }
    }
  }
  return const [];
}

ChartLabel _fixed(ChartLabelKind kind, String text, Offset center,
    TextStyle style, int house) {
  final tp = _tp(TextSpan(text: text, style: style));
  return ChartLabel(kind, text,
      Rect.fromCenter(center: center, width: tp.width, height: tp.height), tp,
      house: house);
}

/// Computes every label box of a chart of side [s]; painters draw exactly
/// these, and tests check them for overlaps.
ChartLayout layoutKundliChart(KundliChartData data, ChartStyle style, double s,
    {Color text = const Color(0xFF1F1B16),
    Color faint = const Color(0xFF7D7468),
    String? title,
    String? fontFamily}) {
  _family = fontFamily;
  final labels = <ChartLabel>[];
  final regions = <int, List<Offset>>{};
  final rashiStyle = TextStyle(
      fontSize: math.max(s * 0.034, math.min(8, s * 0.045)),
      fontWeight: FontWeight.w800,
      color: ChartColors.gold,
      height: 1);
  final houseStyle = TextStyle(
      fontSize: math.max(s * 0.022, math.min(6.5, s * 0.035)),
      fontWeight: FontWeight.w500,
      color: faint,
      height: 1);
  if (style == ChartStyle.north) {
    for (var h = 0; h < 12; h++) {
      final (poly, c, r, hl) = _northMeta[h];
      final px = [for (final p in poly) p * s];
      regions[h + 1] = px;
      final sign = (data.ascSign + h) % 12;
      // Rashi number sits at the inner corner, as in the web UI, but never
      // closer to the corner than its own size so neighbours cannot touch.
      final v = _northCorner[h];
      final dir = (r - v) / (r - v).distance;
      final rTp = _tp(TextSpan(text: '${sign + 1}', style: rashiStyle));
      final d = math.max(
          (r - v).distance * s, (rTp.width + rTp.height) / 2 + s * 0.008 + 1);
      final rn = _fixed(ChartLabelKind.rashiNumber, '${sign + 1}',
          v * s + dir * d, rashiStyle, h + 1);
      final hTp = _tp(TextSpan(text: 'H${h + 1}', style: houseStyle));
      final hc = Offset(
          (hl.dx * s).clamp(hTp.width / 2 + 2, s - hTp.width / 2 - 2),
          (hl.dy * s).clamp(hTp.height / 2 + 2, s - hTp.height / 2 - 2));
      final hn =
          _fixed(ChartLabelKind.houseLabel, 'H${h + 1}', hc, houseStyle, h + 1);
      // At very small sizes the house label yields to the rashi number.
      final away = c - r;
      final perp = Offset(-away.dy, away.dx);
      final centers = [
        for (final k in const [0.0, 0.25, -0.25])
          for (final q in const [0.0, 0.35, -0.35, 0.7, -0.7, 1.0, -1.0])
            (c + away * k + perp * q) * s,
      ];
      final bodies = data.bodies[sign] ?? const <ChartBody>[];
      // Prefer the web layout (H# kept, readable font); a crowded or tiny
      // house drops the H# label before shrinking or summarising bodies.
      var keepH = !hn.rect.inflate(1).overlaps(rn.rect);
      bool full(List<ChartLabel> l) =>
          bodies.isEmpty ||
          l.where((x) => x.kind == ChartLabelKind.body).length == bodies.length;
      List<ChartLabel> fit(bool withH, {bool strict = false}) => _fitBodies(
          bodies, px, centers, [rn.rect, if (withH) hn.rect], s, text,
          house: h + 1, strict: strict);
      var placed = keepH ? fit(true, strict: true) : const <ChartLabel>[];
      if (!full(placed)) {
        placed = fit(false, strict: true);
        if (full(placed)) {
          keepH = false;
        } else {
          placed = keepH ? fit(true) : const <ChartLabel>[];
          if (!full(placed)) {
            placed = fit(false);
            keepH = false;
          }
        }
      }
      labels.addAll([rn, if (keepH) hn, ...placed]);
    }
  } else {
    final cell = s / 4;
    for (var sign = 0; sign < 12; sign++) {
      final (row, col) = _southCells[sign];
      final rect = Rect.fromLTWH(col * cell, row * cell, cell, cell);
      final house = (sign - data.ascSign + 12) % 12 + 1;
      regions[house] = [
        rect.topLeft,
        rect.topRight,
        rect.bottomRight,
        rect.bottomLeft
      ];
      final inset = cell * 0.07;
      final rnTp = _tp(TextSpan(text: '${sign + 1}', style: rashiStyle));
      final rn = ChartLabel(
          ChartLabelKind.rashiNumber,
          '${sign + 1}',
          Offset(rect.left + inset, rect.top + inset) &
              Size(rnTp.width, rnTp.height),
          rnTp,
          house: house);
      final hnTp = _tp(TextSpan(text: 'H$house', style: houseStyle));
      final hn = ChartLabel(
          ChartLabelKind.houseLabel,
          'H$house',
          Offset(rect.right - inset - hnTp.width, rect.top + inset) &
              Size(hnTp.width, hnTp.height),
          hnTp,
          house: house);
      final keepH = !hn.rect.inflate(1).overlaps(rn.rect);
      labels.addAll([rn, if (keepH) hn]);
      final top = math.max(rn.rect.bottom, keepH ? hn.rect.bottom : 0.0);
      final body = Rect.fromLTRB(rect.left, top, rect.right, rect.bottom);
      labels.addAll(_fitBodies(
          data.bodies[sign] ?? const [],
          [body.topLeft, body.topRight, body.bottomRight, body.bottomLeft],
          [body.center],
          [rn.rect, if (keepH) hn.rect],
          s,
          text,
          house: house));
    }
    if (title != null) {
      labels.add(_fixed(
          ChartLabelKind.title,
          displayText(title),
          Offset(s / 2, s / 2),
          TextStyle(
              fontSize: math.max(s * 0.05, 10),
              fontWeight: FontWeight.w700,
              color: ChartColors.gold),
          0));
    }
  }
  return ChartLayout(regions, labels);
}

/// North or South Indian chart drawn with CustomPainter, laid out like the
/// astrology web UI: rashi number at the inner corner, H# at the outer edge,
/// two-letter bodies with dignity, retrograde and combust markers centred.
class KundliChart extends StatelessWidget {
  const KundliChart(
      {required this.data,
      super.key,
      this.style = ChartStyle.north,
      this.title,
      this.onHouseTap});

  final KundliChartData data;
  final ChartStyle style;
  final String? title;

  /// Called with the house (1..12) under a tap; null makes the chart inert.
  final ValueChanged<int>? onHouseTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chart = AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, box) {
        final s = box.biggest.shortestSide;
        final layout = layoutKundliChart(data, style, s,
            text: theme.colorScheme.onSurface,
            faint: theme.colorScheme.outline,
            title: style == ChartStyle.south ? title : null,
            fontFamily: DefaultTextStyle.of(context).style.fontFamily ??
                theme.textTheme.bodyMedium?.fontFamily);
        final paint = CustomPaint(
          size: Size(s, s),
          painter: _ChartPainter(layout, style, theme, s, data.ascSign),
        );
        final tap = onHouseTap;
        if (tap == null) return paint;
        return Semantics(
          hint: 'Tap a house for its details',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final h = houseAt(layout, d.localPosition);
              if (h != null) tap(h);
            },
            child: paint,
          ),
        );
      }),
    );
    if (style == ChartStyle.north && title != null) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text(displayText(title!),
            style: theme.textTheme.labelLarge?.copyWith(
                color: ChartColors.gold, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        chart,
      ]);
    }
    return chart;
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.layout, this.style, this.theme, this.s, this.ascSign);
  final ChartLayout layout;
  final ChartStyle style;
  final ThemeData theme;
  final double s;
  final int ascSign;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = ChartColors.line.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final frame = Offset.zero & Size(s, s);
    canvas.drawRect(frame, Paint()..color = theme.colorScheme.surface);
    if (style == ChartStyle.north) {
      canvas.drawPath(Path()..addPolygon(layout.regions[1]!, true),
          Paint()..color = ChartColors.ascendant.withValues(alpha: 0.06));
      canvas
        ..drawLine(Offset.zero, Offset(s, s), line)
        ..drawLine(Offset(s, 0), Offset(0, s), line)
        ..drawPath(
            Path()
              ..moveTo(s / 2, 0)
              ..lineTo(s, s / 2)
              ..lineTo(s / 2, s)
              ..lineTo(0, s / 2)
              ..close(),
            line);
    } else {
      final cell = s / 4;
      for (final e in layout.regions.entries) {
        final r = Rect.fromPoints(e.value[0], e.value[2]);
        if (e.key == 1) {
          canvas.drawRect(r,
              Paint()..color = ChartColors.ascendant.withValues(alpha: 0.08));
        }
        canvas.drawRect(r, line);
      }
      canvas.drawRect(Rect.fromLTWH(cell, cell, cell * 2, cell * 2), line);
    }
    canvas.drawRect(frame, line..strokeWidth = 2);
    for (final l in layout.labels) {
      l.painter.paint(canvas, l.rect.topLeft);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) =>
      old.layout != layout || old.s != s;
}

/// Symbol legend matching the chart markers.
class KundliChartLegend extends StatelessWidget {
  const KundliChartLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final st = Theme.of(context).textTheme.bodySmall;
    Widget item(String glyph, Color c, String label) => ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.10),
                  border: Border.all(color: c.withValues(alpha: 0.36)),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(glyph,
                    style: TextStyle(
                        color: c,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                        fontFamilyFallback: _symbolFallback)),
              ),
              const SizedBox(width: 4),
              Expanded(child: Text(label, style: st, softWrap: true)),
            ],
          ),
        );
    return Wrap(spacing: 14, runSpacing: 8, children: [
      item('As', ChartColors.ascendant, 'Ascendant'),
      item(retroGlyph, ChartColors.retro, 'Retrograde'),
      item(combustGlyph, ChartColors.combust, 'Combust'),
      item(vargottamaGlyph, ChartColors.vargottama, 'Vargottama'),
      item(exaltedGlyph, ChartColors.exalted, 'Exalted'),
      item(debilitatedGlyph, ChartColors.debilitated, 'Debilitated'),
      item(ownSignGlyph, ChartColors.ownSign, 'Own sign'),
      item(moolatrikonaGlyph, ChartColors.moolatrikona, 'Moolatrikona'),
      item('1', ChartColors.gold, 'Sign number'),
      item('H1', Theme.of(context).colorScheme.outline, 'House'),
    ]);
  }
}

/// The house whose region contains [p], if any.
int? houseAt(ChartLayout layout, Offset p) {
  for (final e in layout.regions.entries) {
    if (_inside(e.value, p)) return e.key;
  }
  return null;
}

bool _inside(List<Offset> poly, Offset p) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i];
    final b = poly[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) &&
        p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
      inside = !inside;
    }
  }
  return inside;
}

/// Precise longitude list under a chart (name, sign, DMS, flags).
class ChartDmsList extends StatelessWidget {
  const ChartDmsList({required this.chart, super.key, this.include});

  final Map<String, Object?> chart;
  final Set<String>? include;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <TableRow>[
      TableRow(children: [
        for (final h in ['Body', 'Sign', 'Degree (DMS)', 'Flags'])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Text(h,
                style: theme.textTheme.labelMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ),
      ]),
    ];
    for (final h in (chart['houses'] as List?)?.cast<Map<String, Object?>>() ??
        const <Map<String, Object?>>[]) {
      for (final p in (h['planetary_positions'] as List?)
              ?.cast<Map<String, Object?>>() ??
          const <Map<String, Object?>>[]) {
        final name = '${p['planet']}';
        if (include != null && !include!.contains(name)) {
          continue;
        }
        final flags = [
          if (p['is_retrograde'] == true) retroGlyph,
          if (p['is_combust'] == true) combustGlyph,
          if (p['is_vargottama'] == true) vargottamaGlyph,
          if (p['is_exalted'] == true) exaltedGlyph,
          if (p['is_debilitated'] == true) debilitatedGlyph,
          if (p['is_own_sign'] == true) ownSignGlyph,
          if (p['is_moolatrikona'] == true) moolatrikonaGlyph,
        ].join('');
        final flagText = flags.isEmpty ? '—' : flags;
        rows.add(TableRow(children: [
          for (final cell in [
            bodyShort[name] ?? humanize(name),
            '${h['rashi']}',
            formatPlanetDms(p),
            flagText,
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
              child: Text(cell, style: theme.textTheme.bodyMedium),
            ),
        ]));
      }
    }
    if (rows.length <= 1) {
      return const SizedBox.shrink();
    }
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(0.9),
        1: FlexColumnWidth(1.2),
        2: FlexColumnWidth(1.6),
        3: FlexColumnWidth(0.8),
      },
      children: rows,
    );
  }
}

class ChartOriginToggle extends StatelessWidget {
  const ChartOriginToggle(
      {required this.value,
      required this.onChanged,
      super.key,
      this.moonOk = true});

  final ChartOrigin value;
  final ValueChanged<ChartOrigin> onChanged;
  final bool moonOk;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<ChartOrigin>(
          segments: [
            const ButtonSegment(value: ChartOrigin.lagna, label: Text('Lagna')),
            ButtonSegment(
                value: ChartOrigin.moon,
                label: const Text('Moon'),
                enabled: moonOk),
          ],
          selected: {value},
          onSelectionChanged: (s) => onChanged(s.first),
        ),
      );
}
