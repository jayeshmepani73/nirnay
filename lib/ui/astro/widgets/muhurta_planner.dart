import 'package:flutter/material.dart';

import 'cards.dart';

/// Goal-first front page of the Muhurta tab: pick what you are planning and
/// see the best window and the checks at the chosen moment. Everything shown
/// comes from the computed sections; the activity only chooses which related
/// pointers are listed.
class MuhurtaPlanner extends StatefulWidget {
  const MuhurtaPlanner({required this.data, super.key});

  /// The electional sections keyed by report path.
  final Map<String, Object?> data;

  static const activities = <(String, IconData)>[
    ('Marriage', Icons.favorite_outline),
    ('Griha pravesh', Icons.home_outlined),
    ('Vehicle purchase', Icons.directions_car_outlined),
    ('Travel', Icons.flight_takeoff),
    ('Business start', Icons.storefront_outlined),
    ('Property', Icons.landscape_outlined),
    ('Education start', Icons.school_outlined),
    ('Naming', Icons.child_care_outlined),
    ('Medical / surgery', Icons.medical_services_outlined),
  ];

  /// Where else in the app the chosen activity has related information.
  static const pointers = <String, List<String>>{
    'Marriage': ['Match tab: compatibility of the two charts'],
    'Griha pravesh': ['Vastu tab: ayadi measures for the plot'],
    'Property': ['Vastu tab: ayadi measures for the plot'],
    'Travel': ['Today: Disha Shool, the direction to avoid'],
    'Medical / surgery': ['Svara tab: the active nadi and tattva'],
  };

  @override
  State<MuhurtaPlanner> createState() => _MuhurtaPlannerState();
}

class _MuhurtaPlannerState extends State<MuhurtaPlanner> {
  String _activity = MuhurtaPlanner.activities.first.$1;

  Map<String, Object?> _map(Object? v) =>
      v is Map ? Map<String, Object?>.from(v) : const {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final good = Colors.green.shade600;
    final m = _map(widget.data['Panchanga_Muhurta/Muhurta_Report']);
    final abhijit = _map(m['Abhijit_Muhurta']);
    final panchaka = _map(m['Panchaka_Rahita']);
    final doshas = (m['Mahadoshas'] as List?) ?? const [];
    final prashna = _map(widget.data['Dynamic_Anchors/Prashna_Horary_Report']);
    final mook = _map(prashna['system_4_mook_prashna']);
    final svara = _map(widget.data['Dynamic_Anchors/Svara_Shastra_Report']);
    final nadi = _map(svara['system_1_nadi_dominance']);
    final tattva = _map(svara['system_2_tattva_cycle']);
    final sakuna = _map(widget.data['Dynamic_Anchors/Sakuna_Omen_Report']);
    final panchakaGood = panchaka['is_auspicious'] == true;
    final doshaNames = [
      for (final d in doshas)
        if (d is Map) d['name']?.toString() ?? '',
    ].where((n) => n.isNotEmpty).toList();
    final start = abhijit['abhijit_start']?.toString();
    final end = abhijit['abhijit_end']?.toString();

    Widget heading(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Text(t,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
        );
    Widget row(String label, String? value) => value == null || value.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(value,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          );

    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      children: [
        heading('What are you planning?'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (name, icon) in MuhurtaPlanner.activities)
              ChoiceChip(
                avatar: Icon(icon, size: 16),
                label: Text(name),
                selected: _activity == name,
                onSelected: (_) => setState(() => _activity = name),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (start != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BEST WINDOW TODAY · ${_activity.toUpperCase()}',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: scheme.primary)),
                const SizedBox(height: 4),
                Text(end == null ? start : '$start – $end',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  'Abhijit muhurta · '
                  '${panchaka['panchaka_name'] ?? 'Panchaka not computed'} · '
                  '${doshaNames.isEmpty ? 'no mahadosha active' : '${doshaNames.length} mahadosha active'}',
                  style: theme.textTheme.bodyMedium,
                ),
                if (abhijit['suitable_for'] != null) ...[
                  const SizedBox(height: 6),
                  Text('Suitable for: ${abhijit['suitable_for']}',
                      style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
        heading('At the chosen moment'),
        StatGrid(tiles: [
          StatTile(
            label: 'Panchaka',
            value: panchaka['panchaka_name']?.toString() ?? '—',
            caption: panchaka['description']?.toString(),
            color: panchakaGood ? good : scheme.error,
          ),
          StatTile(
            label: 'Mahadoshas',
            value: doshaNames.isEmpty ? 'None' : doshaNames.join(', '),
            color: doshaNames.isEmpty ? good : scheme.error,
          ),
        ]),
        heading('Prashna · Svara · Sakuna'),
        row('Prashna tendency', mook['answer_tendency']?.toString()),
        row('Active nadi', nadi['current_dominance']?.toString()),
        row('Tattva', tattva['active_tattva']?.toString()),
        row('Sakuna', sakuna['final_interpretation']?.toString()),
        for (final p in MuhurtaPlanner.pointers[_activity] ?? const <String>[])
          Card(
            margin: const EdgeInsets.only(top: 12),
            child: ListTile(
              leading: const Icon(Icons.arrow_forward),
              title: Text('Also for ${_activity.toLowerCase()}'),
              subtitle: Text(p),
            ),
          ),
        const Card(
          margin: EdgeInsets.only(top: 12),
          child: ListTile(
            leading: Icon(Icons.today_outlined),
            title: Text('Hora, Choghadiya, Rahu Kaal'),
            subtitle: Text('On Today, under Right now and the day timeline'),
          ),
        ),
      ],
    );
  }
}
