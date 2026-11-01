import 'package:nirnay_flutter/astrology/report/natal_report.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../auto_view.dart';
import '../widgets/humanize.dart';
import '../widgets/cards.dart';
import '../widgets/house_details.dart';
import '../widgets/kundli_chart.dart';
import '../widgets/timeline.dart';
import 'area_screen.dart';
import 'birth_form_screen.dart';
import 'chart_screen.dart';
import 'dasha_screen.dart';
import 'dosha_screen.dart';
import 'explorer_screen.dart';
import 'strength_screen.dart';
import 'yogas_screen.dart';

/// One hub tile: its icon, the report folders it reads, and its screen.
class KundliArea {
  const KundliArea(this.title, this.icon, this.folders, this.open,
      {this.caption = '', this.timeBased = false, this.prefetch = const []});

  final String title;
  final IconData icon;
  final List<String> folders;
  final String caption;

  /// Follows the snapshot time (see [AreaScreen.timeBased]).
  final bool timeBased;

  /// Report files decoded in the background when the hub shows, so the
  /// most opened areas open at once.
  final List<String> prefetch;
  final Widget Function(KundliController c) open;
}

Widget _area(KundliController c, String t, List<String> f) =>
    AreaScreen(controller: c, title: t, folders: f);

/// Natal areas: everything here is computed from the birth details. Areas
/// marked time-based also follow a snapshot moment (transits). Moment-only
/// sections live on the Muhurta tab, matchmaking on the Match tab.
final List<KundliArea> kundliAreas = [
  KundliArea(
      'Birth summary',
      Icons.badge_outlined,
      ['Core_Horoscope', 'Panchanga_Muhurta'],
      (c) => AreaScreen(controller: c, title: 'Birth summary', sections: const [
            'Core_Horoscope/Natal_Horoscope_Analysis',
            'Panchanga_Muhurta/Panchanga_Predictions',
            'Panchanga_Muhurta/Kunda_Lagna_Rectification',
          ]),
      caption: 'Birth panchanga, avakahada, lucky points',
      prefetch: const [
        'Core_Horoscope/Natal_Horoscope_Analysis',
        'Panchanga_Muhurta/Panchanga_Predictions',
      ]),
  KundliArea('Chart', Icons.grid_view_rounded, ['Divisional_Charts'],
      (c) => ChartScreen(controller: c),
      caption: 'Rasi & vargas'),
  KundliArea('Planets & Houses', Icons.public, ['Core_Horoscope'],
      (c) => _area(c, 'Planets & Houses', ['Core_Horoscope']),
      caption: 'States, lords, aspects'),
  KundliArea(
      'Strength',
      Icons.fitness_center,
      ['Shadbala_Avasthas', 'Ashtakavarga'],
      (c) => StrengthScreen(controller: c),
      caption: 'Shadbala, SAV/BAV'),
  KundliArea(
      'Dashas', Icons.timeline, ['Dashas'], (c) => DashaScreen(controller: c),
      caption: 'All systems'),
  KundliArea(
      'Transits',
      Icons.explore_outlined,
      ['Dynamic_Anchors'],
      (c) => AreaScreen(
              controller: c,
              title: 'Transits',
              timeBased: true,
              sections: const [
                'Dynamic_Anchors/Individual_Transit_Report',
                'Dynamic_Anchors/Dual_Reference_Transits',
                'Dynamic_Anchors/Transit_Vedha_Full_Report',
                'Dynamic_Anchors/Prasna_Gochara_Transits',
                'Dynamic_Anchors/Saptashalaka_Chakra',
              ]),
      caption: 'Gochara, vedha, tarabala at any time',
      timeBased: true),
  KundliArea(
      'Rhythms',
      Icons.air,
      ['Dynamic_Anchors'],
      (c) => AreaScreen(
          controller: c,
          title: 'Rhythms',
          timeBased: true,
          sections: const ['Dynamic_Anchors/Biological_Rhythm_Report']),
      caption: 'Ayurvedic profile, panchapakshi',
      timeBased: true),
  KundliArea('Yogas', Icons.auto_awesome, ['Divisional_Charts'],
      (c) => YogasScreen(controller: c),
      caption: 'Per chart'),
  KundliArea('Doshas', Icons.shield_moon_outlined, ['Doshas'],
      (c) => DoshaScreen(controller: c),
      caption: 'Mangal, Pitra, Kaalsarp'),
  KundliArea('Jaimini', Icons.account_tree_outlined, ['Jaimini'],
      (c) => _area(c, 'Jaimini', ['Jaimini']),
      caption: 'Karakas, padas, argala'),
  KundliArea('KP', Icons.tune, ['KP'], (c) => _area(c, 'KP System', ['KP']),
      caption: 'Cusps, significators'),
  KundliArea('Nadi & Bhrigu', Icons.waves, ['Nadi', 'Satyacharya_Bhrigu'],
      (c) => _area(c, 'Nadi & Bhrigu', ['Nadi', 'Satyacharya_Bhrigu'])),
  KundliArea('Tajika / Varshaphal', Icons.cake_outlined, ['Tajika_Varshphal'],
      (c) => _area(c, 'Tajika / Varshaphal', ['Tajika_Varshphal'])),
  KundliArea('Lal Kitab', Icons.menu_book_outlined, ['Lal_Kitab'],
      (c) => _area(c, 'Lal Kitab', ['Lal_Kitab'])),
  KundliArea(
      'Health & Longevity',
      Icons.health_and_safety_outlined,
      ['Medical_Gemology'],
      (c) => _area(c, 'Health, Longevity & Gemology', ['Medical_Gemology'])),
  KundliArea('Relationship', Icons.favorite_outline, ['Relationship'],
      (c) => _area(c, 'Relationship', ['Relationship'])),
  KundliArea(
      'Remedies',
      Icons.spa_outlined,
      ['Classical_Texts'],
      (c) => AreaScreen(controller: c, title: 'Remedies', sections: const [
            'Classical_Texts/Hemadri_Remedial_Report',
          ]),
      caption: 'Hemadri remedial measures'),
  KundliArea('Chakras', Icons.blur_circular, ['Esoteric_Mystic'],
      (c) => _area(c, 'Chakras', ['Esoteric_Mystic']),
      caption: 'Sarvatobhadra, Sudarshana, tripataki'),
  KundliArea('All data', Icons.data_object, const [],
      (c) => ExplorerScreen(controller: c),
      caption: 'Every output file'),
];

/// The Kundli tab: active profile, quick stats, a D1 preview and area tiles.
class KundliHubScreen extends StatelessWidget {
  const KundliHubScreen({required this.controller, super.key});

  final KundliController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
          children: [
            _profileCard(context),
            if (controller.busy) const LinearProgressIndicator(),
            if (controller.error != null)
              InfoCard(
                title: 'Generation failed',
                icon: Icons.error_outline,
                child: SelectableText(controller.error!),
              ),
            if (controller.hasReport) ..._summary(context),
            if (controller.hasReport)
              _grid(context)
            else if (!controller.busy)
              const EmptyState(
                  message:
                      'Generate the kundli to see charts, strengths, dashas and every other section.',
                  icon: Icons.auto_graph),
          ],
        ),
      );

  Widget _profileCard(BuildContext context) {
    final p = controller.active;
    return InfoCard(
      title: p.name,
      subtitle: '${p.dateText} · ${p.place}',
      icon: Icons.person,
      trailing: IconButton(
        tooltip: 'Profiles',
        icon: const Icon(Icons.people_alt_outlined),
        onPressed: () => showProfilesSheet(context, controller),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Chip(
              avatar: const Icon(Icons.my_location, size: 16),
              label: Text('${p.birth['latitude']}, ${p.birth['longitude']}')),
          Chip(
              avatar: const Icon(Icons.public, size: 16),
              label: Text(displayText('${p.birth['timezone']}'))),
          FilledButton.icon(
            onPressed: controller.busy || controller.kernelPath == null
                ? null
                : controller.generate,
            icon: const Icon(Icons.auto_graph),
            label:
                Text(controller.hasReport ? 'Regenerate' : 'Generate kundli'),
          ),
        ],
      ),
    );
  }

  List<Widget> _summary(BuildContext context) {
    final d1 = controller.read('Divisional_Charts/D1') as Map<String, Object?>?;
    if (d1 == null) {
      return const [];
    }
    final houses = (d1['houses']! as List).cast<Map<String, Object?>>();
    Map<String, Object?>? body(String n) {
      for (final h in houses) {
        for (final p in (h['planetary_positions']! as List)
            .cast<Map<String, Object?>>()) {
          if (p['planet'] == n) {
            return {...p, '_sign': h['rashi']};
          }
        }
      }
      return null;
    }

    final moon = body('Moon');
    return [
      StatGrid(tiles: [
        StatTile(
            label: 'Lagna',
            value: '${houses.first['rashi']}',
            icon: Icons.north_east),
        StatTile(
            label: 'Rasi',
            value: '${moon?['_sign'] ?? '—'}',
            icon: Icons.nightlight_round),
        StatTile(
            label: 'Nakshatra',
            value: '${moon?['nakshatra'] ?? '—'}',
            caption: 'Pada ${moon?['pada'] ?? ''}',
            icon: Icons.star_border),
        StatTile(
            label: 'Yogas (D1)',
            value: '${(d1['yogas'] as List?)?.length ?? 0}',
            icon: Icons.auto_awesome),
      ]),
      FutureBuilder<Object?>(
        future: controller.load('Dashas/Vimsottari_Dasha_Timeline'),
        builder: (context, snap) {
          final periods = periodsFromJson(snap.data);
          final chain =
              periods == null ? const <Period>[] : runningChain(periods);
          return chain.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: DashaNowHero(
                      chain: chain.take(2).toList(),
                      title: 'RUNNING DASHA (VIMSOTTARI)'),
                );
        },
      ),
      _questions(context, d1),
      InfoCard(
        title: 'Rasi chart (D1)',
        icon: Icons.grid_view_rounded,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: KundliChart(
                data: KundliChartData.fromExport(d1),
                onHouseTap: (h) => showHouseDetails(context, d1, h)),
          ),
        ),
      ),
    ];
  }

  /// Life questions and the house that answers each; a chip opens that
  /// house's details from the rasi chart.
  static const questions = <(String, IconData, int)>[
    ('Career', Icons.work_outline, 10),
    ('Marriage', Icons.favorite_outline, 7),
    ('Health', Icons.healing_outlined, 6),
    ('Wealth', Icons.savings_outlined, 2),
    ('Children', Icons.child_friendly_outlined, 5),
    ('Education', Icons.school_outlined, 4),
    ('Travel', Icons.flight_outlined, 9),
    ('Spirituality', Icons.self_improvement, 12),
  ];

  Widget _questions(BuildContext context, Map<String, Object?> d1) => InfoCard(
        title: 'What do you want to know?',
        subtitle: 'Each opens the house that answers it',
        icon: Icons.help_outline,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (q, icon, house) in questions)
              ActionChip(
                avatar: Icon(icon, size: 16),
                label: Text('$q · H$house'),
                onPressed: () => showHouseDetails(context, d1, house),
              ),
          ],
        ),
      );

  Widget _grid(BuildContext context) {
    final present = controller.folders().toSet();
    // Warm the likely next areas while the user looks at the hub.
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        controller.prefetch([for (final a in kundliAreas) ...a.prefetch]));
    return Padding(
      padding: const EdgeInsets.all(4),
      child: CardRows(
        minWidth: 120,
        spacing: 4,
        children: [
          for (final a in kundliAreas)
            _tile(context, a,
                a.folders.isEmpty || a.folders.any(present.contains),
                generating: _generating(a)),
        ],
      ),
    );
  }

  /// Whether a section of [a] is still being computed in the background
  /// (the marriage and dosha analyses follow the rest of the report).
  bool _generating(KundliArea a) => NatalReport.deferredSections.any((rel) =>
      a.folders.contains(rel.split('/').first) &&
      controller.pendingSection(rel));

  Widget _tile(BuildContext context, KundliArea a, bool present,
      {bool generating = false}) {
    final enabled = present || generating;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled
            ? () {
                controller.prefetch(a.prefetch);
                Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => a.open(controller)));
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(a.icon, color: scheme.primary),
                const SizedBox(height: 16),
                Text(a.title, style: Theme.of(context).textTheme.titleSmall),
                Text(
                    generating && !present
                        ? 'Generating…'
                        : enabled
                            ? a.caption
                            : 'Not available for this profile',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lists the saved profiles: tap to switch, edit or delete each, or add one.
Future<void> showProfilesSheet(
        BuildContext context, KundliController controller) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => ListenableBuilder(
        listenable: controller,
        builder: (sheet, _) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text('Profiles',
                    style: Theme.of(sheet).textTheme.titleMedium),
                trailing: FilledButton.tonalIcon(
                  icon: const Icon(Icons.person_add_alt),
                  label: const Text('Add'),
                  onPressed: () {
                    Navigator.pop(sheet);
                    Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) =>
                                BirthFormScreen(controller: controller)));
                  },
                ),
              ),
              for (final p in controller.profiles)
                ListTile(
                  leading: Icon(p.id == controller.active.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off),
                  title: Text(p.name),
                  subtitle: Text([
                    p.dateText,
                    if (p.gender.isNotEmpty) p.gender,
                    p.place,
                  ].join(' · ')),
                  onTap: () {
                    Navigator.pop(sheet);
                    unawaited(controller.select(p));
                  },
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () {
                          Navigator.pop(sheet);
                          Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) => BirthFormScreen(
                                      controller: controller, profile: p)));
                        },
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: controller.profiles.length < 2
                            ? null
                            : () async {
                                final ok = await showDialog<bool>(
                                  context: sheet,
                                  builder: (d) => AlertDialog(
                                    title: Text('Delete ${p.name}?'),
                                    content: const Text(
                                        'The profile and its generated kundli '
                                        'are removed from this device.'),
                                    actions: [
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(d, false),
                                          child: const Text('Cancel')),
                                      FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(d, true),
                                          child: const Text('Delete')),
                                    ],
                                  ),
                                );
                                if (ok ?? false) {
                                  await controller.deleteProfile(p);
                                }
                              },
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
