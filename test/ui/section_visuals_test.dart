// Every report file without a hand-built screen still gets tables, charts,
// timelines and bullet lists built from its shape, with no overflow,
// overlapping stat text or internal keys, on a phone and a wide screen.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/widgets/cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/section_visuals.dart';

const gapFiles = [
  'Classical_Texts/Anka_Yantra_Report',
  'Classical_Texts/Hemadri_Remedial_Report',
  'Classical_Texts/Kala_Nirnaya_Report',
  'Classical_Texts/Surya_Siddhanta_Ephemeris',
  'Classical_Texts/Vastu_Ayadi_Shadvarga_Report',
  'Core_Horoscope/BPHS_Deep_Features',
  'Core_Horoscope/Bhava_Chalit_Chart',
  'Core_Horoscope/Combustion_Details',
  'Core_Horoscope/Dispositors',
  'Core_Horoscope/Graha_Drishti_Aspects',
  'Core_Horoscope/House_Lords',
  'Core_Horoscope/Nakshatra_Attributes',
  'Core_Horoscope/Planetary_Analysis',
  'Core_Horoscope/Planetary_States',
  'Core_Horoscope/Rashi_Drishti_Aspects',
  'Core_Horoscope/Sign_Attributes',
  'Core_Horoscope/Special_Lagnas',
  'Core_Horoscope/Sphutas',
  'Core_Horoscope/Western_Aspects',
  'Dynamic_Anchors/Dual_Reference_Transits',
  'Dynamic_Anchors/Katapayadi_Numerology_Report',
  'Dynamic_Anchors/Prasna_Gochara_Transits',
  'Dynamic_Anchors/Prasna_Mathematics',
  'Dynamic_Anchors/Sakuna_Omen_Report',
  'Dynamic_Anchors/Samhita_Mundane_Report',
  'Dynamic_Anchors/Samudrika_Physiognomy_Report',
  'Dynamic_Anchors/Saptashalaka_Chakra',
  'Dynamic_Anchors/Transit_Vedha_Full_Report',
  'Esoteric_Mystic/Navagraha_Magic_Squares',
  'Esoteric_Mystic/Sarvatobhadra_Chakra',
  'Esoteric_Mystic/Sudarshana_Chakra',
  'Esoteric_Mystic/TriPataki_Chakra',
  'Jaimini/Arudha_Padas',
  'Jaimini/Chara_Karakas',
  'Jaimini/Jaimini_AL_Transits',
  'Jaimini/Jaimini_Advanced_Report',
  'Jaimini/Jaimini_Amsha_Lagna_Transits',
  'Jaimini/Jaimini_Argala',
  'Jaimini/Jaimini_Arudha_Padas',
  'Jaimini/Jaimini_Karakamsha_Transits',
  'Jaimini/Jaimini_Shoola_Dasha',
  'Jaimini/Jaimini_Sthira_Karakas',
  'Jaimini/Jaimini_Trinity_Transits',
  'Jaimini/Jaimini_Upapada_Transits',
  'Jaimini/Varga_Deities',
  'KP/KP_Horary_Seed_241',
  'Lal_Kitab/Lal_Kitab_35Y_Dasha',
  'Lal_Kitab/Lal_Kitab_Debts',
  'Lal_Kitab/Lal_Kitab_Report',
  'Medical_Gemology/Death_and_Longevity_Prediction',
  'Medical_Gemology/Gemology_Ratna_Report',
  'Medical_Gemology/Longevity_Report',
  'Medical_Gemology/Medical_Astrology_Report',
  'Medical_Gemology/Varahamihira_Longevity',
  'Nadi/Bhrigu_Annual_Progression',
  'Nadi/Bhrigu_Nandi_Nadi',
  'Nadi/Nadi_600_Amsha_Micro_Transits',
  'Nadi/Nadi_600_Amsha_Progression',
  'Nadi/Nadi_Amsa_Projections',
  'Nadi/Nadi_Connections',
  'Nadi/Nadi_Directional_Transits',
  'Nadi/Nadi_Navamsa_Tulya_Rasi',
  'Nadi/Nadi_Report',
  'Nadi/Nadi_Transit_Timing',
  'Panchanga_Muhurta/Vastu_Ayadi_Report',
  'Satyacharya_Bhrigu/Bhrigu_Bindu',
  'Satyacharya_Bhrigu/Bhrigu_Keys',
  'Satyacharya_Bhrigu/Satyacharya_Report',
  'Shadbala_Avasthas/Avasthas_Classic',
  'Shadbala_Avasthas/Planetary_Avasthas_Enhanced',
  'Shadbala_Avasthas/Vimshopaka_Bala',
  'Tajika_Varshphal/Tajika_Annual_Yogini_Dasha',
  'Tajika_Varshphal/Tajika_Aspect_Pairs',
  'Tajika_Varshphal/Tajika_Elements',
  'Tajika_Varshphal/Tajika_Natal_Yogas',
  'Tajika_Varshphal/Tajika_Patyayini_Dasha',
  'Tajika_Varshphal/Tajika_Sahams',
  'Tajika_Varshphal/Tajika_Yogas',
  'Tajika_Varshphal/Year_Lord',
];

final _raw = RegExp(
    r'[A-Za-z]_[A-Za-z0-9]|[A-Za-z0-9]_[A-Za-z]|\b[a-z]+[A-Z][a-z]+\w*\b|(^|\s)__\w');

void main() {
  final tree =
      Platform.environment['KUNDLI_TREE'] ?? 'test/fixtures/astro_report/tree';
  for (final size in const [Size(390, 3000), Size(1100, 3000)]) {
    for (final rel in gapFiles) {
      final f = File('$tree/$rel.json');
      testWidgets('$rel at ${size.width.toInt()} px', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final data = jsonDecode(f
            .readAsStringSync()
            .replaceAll(RegExp(r'\bNaN\b'), 'null')
            .replaceAll(RegExp(r'-?\bInfinity\b'), 'null'));
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Builder(
                    builder: (ctx) => ListView(
                        padding: const EdgeInsets.all(12),
                        children: sectionVisuals(ctx, data))))));
        await t.pump();
        expect(t.takeException(), isNull, reason: rel);
        final rects = [
          for (final e in find.byType(StatTile).evaluate())
            t.getRect(find.byWidget(e.widget)),
        ];
        for (var i = 0; i < rects.length; i++) {
          for (var j = i + 1; j < rects.length; j++) {
            final o = rects[i].intersect(rects[j]);
            expect(o.width > 0.5 && o.height > 0.5, isFalse, reason: rel);
          }
        }
        final bad = <String>[];
        for (final e in find.byType(RichText).evaluate()) {
          final s = (e.widget as RichText).text.toPlainText();
          if (_raw.hasMatch(s)) bad.add(s);
        }
        expect(bad, isEmpty, reason: rel);
      }, skip: !f.existsSync());
    }
  }
}
