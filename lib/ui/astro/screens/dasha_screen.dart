import 'package:flutter/material.dart';

import '../auto_view.dart';
import '../kundli_controller.dart';
import '../widgets/cards.dart';
import '../widgets/json_view.dart';
import '../widgets/timeline.dart';

/// Every dasha system: chips to switch, current-period stats, a timeline
/// strip and nested accordions down to the deepest sub-period.
class DashaScreen extends StatefulWidget {
  const DashaScreen({required this.controller, super.key, this.initial});

  final KundliController controller;
  final String? initial;

  @override
  State<DashaScreen> createState() => _DashaScreenState();
}

class _DashaScreenState extends State<DashaScreen> {
  late final List<String> _systems = _order(widget.controller.files('Dashas'));
  late String? _system =
      widget.initial ?? (_systems.isEmpty ? null : _systems.first);

  static List<String> _order(List<String> names) {
    const first = [
      'Vimsottari_Dasha_Timeline',
      'Yogini_Dasha_Timeline',
      'Jaimini_Chara_Dasha'
    ];
    return [
      for (final f in first)
        if (names.contains(f)) f,
      for (final n in names)
        if (!first.contains(n)) n,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = _system;
    return Scaffold(
      appBar: AppBar(title: const Text('Dashas')),
      body: s == null
          ? const EmptyState(message: 'Generate the kundli first.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    children: [
                      for (final n in _systems)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(prettyKey(n
                                .replaceAll('_Dasha_Timeline', '')
                                .replaceAll('_Dasha', ''))),
                            selected: n == s,
                            onSelected: (_) => setState(() => _system = n),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                    child: _DashaBody(
                        key: ValueKey(s),
                        controller: widget.controller,
                        system: s)),
              ],
            ),
    );
  }
}

class _DashaBody extends StatelessWidget {
  const _DashaBody({required this.controller, required this.system, super.key});

  final KundliController controller;
  final String system;

  @override
  Widget build(BuildContext context) => FutureBuilder<Object?>(
        future: controller.load('Dashas/$system'),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data;
          final periods = periodsFromJson(data);
          if (periods == null) {
            return ListView(
              padding: const EdgeInsets.all(8),
              children: [
                InfoCard(
                    title: prettyKey(system),
                    icon: Icons.timeline,
                    child: AutoView(data: data)),
              ],
            );
          }
          final now = nowFor(periods);
          final current = <Period>[];
          if (now != null) {
            var level = periods;
            while (true) {
              final hit = level.where((p) => p.contains(now)).firstOrNull;
              if (hit == null) {
                break;
              }
              current.add(hit);
              level = hit.children;
            }
          }
          const levels = ['Maha', 'Antar', 'Pratyantar', 'Sookshma', 'Prana'];
          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
            children: [
              if (current.isNotEmpty)
                StatGrid(tiles: [
                  for (var i = 0; i < current.length; i++)
                    StatTile(
                      label: i < levels.length
                          ? '${levels[i]} dasha'
                          : 'Level ${i + 1}',
                      value: current[i].label,
                      caption:
                          '${current[i].startText} – ${current[i].endText}',
                      icon: Icons.schedule,
                    ),
                ]),
              InfoCard(
                title: prettyKey(system),
                subtitle:
                    '${periods.length} periods · ${periods.first.startText} – ${periods.last.endText}',
                icon: Icons.timeline,
                child: TimelineStrip(periods: periods, now: now),
              ),
              InfoCard(
                title: 'Periods',
                icon: Icons.account_tree_outlined,
                child: TimelineView(periods: periods, now: now),
              ),
            ],
          );
        },
      );
}
