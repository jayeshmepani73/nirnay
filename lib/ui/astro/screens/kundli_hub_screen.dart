import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../widgets/humanize.dart';
import '../widgets/cards.dart';
import '../widgets/kundli_chart.dart';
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
      {this.caption = ''});

  final String title;
  final IconData icon;
  final List<String> folders;
  final String caption;
  final Widget Function(KundliController c) open;
}

Widget _area(KundliController c, String t, List<String> f) =>
    AreaScreen(controller: c, title: t, folders: f);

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
      caption: 'Panchanga, avakahada, lucky points'),
  KundliArea(
      'Muhurta now',
      Icons.schedule,
      ['Panchanga_Muhurta'],
      (c) => AreaScreen(controller: c, title: 'Muhurta now', sections: const [
            'Panchanga_Muhurta/Muhurta_Report',
            'Panchanga_Muhurta/Sankranti_Phala_Report',
          ]),
      caption: 'Hora, choghadiya, Rahu kaal, Sankranti'),
  KundliArea(
      'Rhythms & Prashna',
      Icons.air,
      ['Dynamic_Anchors'],
      (c) => AreaScreen(
              controller: c,
              title: 'Rhythms & Prashna',
              sections: const [
                'Dynamic_Anchors/Biological_Rhythm_Report',
                'Dynamic_Anchors/Svara_Shastra_Report',
                'Dynamic_Anchors/Individual_Transit_Report',
                'Dynamic_Anchors/Prashna_Horary_Report',
              ]),
      caption: 'Svara, panchapakshi, tarabala, horary'),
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
  KundliArea('Transits & Prashna', Icons.explore_outlined, ['Dynamic_Anchors'],
      (c) => _area(c, 'Transits, Prashna & more', ['Dynamic_Anchors']),
      caption: 'Numerology, samudrika, sakuna'),
  KundliArea(
      'Numerology & Divination',
      Icons.casino_outlined,
      ['Dynamic_Anchors'],
      (c) => AreaScreen(
              controller: c,
              title: 'Numerology & Divination',
              sections: const [
                'Dynamic_Anchors/Katapayadi_Numerology_Report',
                'Dynamic_Anchors/Prasna_Mathematics',
                'Dynamic_Anchors/Sakuna_Omen_Report',
                'Dynamic_Anchors/Samudrika_Physiognomy_Report',
                'Classical_Texts/Anka_Yantra_Report',
              ]),
      caption: 'Katapayadi, sakuna, samudrika'),
  KundliArea(
      'Vastu',
      Icons.home_work_outlined,
      ['Panchanga_Muhurta', 'Classical_Texts'],
      (c) => AreaScreen(controller: c, title: 'Vastu', sections: const [
            'Panchanga_Muhurta/Vastu_Ayadi_Report',
            'Classical_Texts/Vastu_Ayadi_Shadvarga_Report',
          ]),
      caption: 'Ayadi, Vastu Purusha'),
  KundliArea('Classical texts', Icons.history_edu, ['Classical_Texts'],
      (c) => _area(c, 'Classical texts', ['Classical_Texts']),
      caption: 'Vastu, kala nirnaya'),
  KundliArea(
      'Panchanga & Muhurta',
      Icons.event_available,
      ['Panchanga_Muhurta'],
      (c) => _area(c, 'Panchanga & Muhurta', ['Panchanga_Muhurta'])),
  KundliArea('Chakras', Icons.blur_circular, ['Esoteric_Mystic'],
      (c) => _area(c, 'Chakras', ['Esoteric_Mystic']),
      caption: 'Sudarshana, tripataki'),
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
      trailing: PopupMenuButton<String>(
        tooltip: 'Profiles',
        onSelected: (v) async {
          if (v == '+new') {
            await Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => BirthFormScreen(controller: controller)));
          } else if (v == '+edit') {
            await Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) =>
                        BirthFormScreen(controller: controller, profile: p)));
          } else {
            await controller
                .select(controller.profiles.firstWhere((x) => x.id == v));
          }
        },
        itemBuilder: (_) => [
          for (final x in controller.profiles)
            CheckedPopupMenuItem(
                value: x.id, checked: x.id == p.id, child: Text(x.name)),
          const PopupMenuDivider(),
          const PopupMenuItem(value: '+edit', child: Text('Edit this profile')),
          const PopupMenuItem(value: '+new', child: Text('New profile')),
        ],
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
      InfoCard(
        title: 'Rasi chart (D1)',
        icon: Icons.grid_view_rounded,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: KundliChart(data: KundliChartData.fromExport(d1)),
          ),
        ),
      ),
    ];
  }

  Widget _grid(BuildContext context) {
    final present = controller.folders().toSet();
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200, mainAxisExtent: 132),
      padding: const EdgeInsets.all(4),
      children: [
        for (final a in kundliAreas)
          _tile(
              context, a, a.folders.isEmpty || a.folders.any(present.contains)),
      ],
    );
  }

  Widget _tile(BuildContext context, KundliArea a, bool enabled) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled
            ? () => Navigator.push(context,
                MaterialPageRoute<void>(builder: (_) => a.open(controller)))
            : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(a.icon, color: scheme.primary),
                const Spacer(),
                Text(a.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall),
                Text(enabled ? a.caption : 'Not generated yet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
