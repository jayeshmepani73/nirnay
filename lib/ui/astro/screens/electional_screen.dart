import 'package:flutter/material.dart';

import '../electional_controller.dart';
import '../widgets/cards.dart';
import '../widgets/humanize.dart';
import '../widgets/report_visuals.dart';
import '../widgets/section_visuals.dart';
import '../widgets/time_stepper.dart';

/// Electional astrology: what a moment and place hold, with no birth data
/// (muhurta windows, svara, prashna, sankranti, mundane samhita, Surya
/// Siddhanta and sakuna).
class ElectionalScreen extends StatelessWidget {
  const ElectionalScreen({required this.controller, super.key});

  final ElectionalController controller;

  static const sections = [
    ('Panchanga_Muhurta/Muhurta_Report', 'Muhurta'),
    ('Dynamic_Anchors/Prashna_Horary_Report', 'Prashna'),
    ('Dynamic_Anchors/Svara_Shastra_Report', 'Svara'),
    ('Panchanga_Muhurta/Sankranti_Phala_Report', 'Sankranti'),
    ('Dynamic_Anchors/Samhita_Mundane_Report', 'Mundane'),
    ('Classical_Texts/Surya_Siddhanta_Ephemeris', 'Surya Siddhanta'),
    ('Dynamic_Anchors/Sakuna_Omen_Report', 'Sakuna'),
    ('Panchanga_Muhurta/Vastu_Ayadi_Report', 'Vastu'),
    ('Classical_Texts/Vastu_Ayadi_Shadvarga_Report', 'Vastu Shadvarga'),
    ('Dynamic_Anchors/Katapayadi_Numerology_Report', 'Katapayadi'),
    ('Dynamic_Anchors/Prasna_Mathematics', 'Prasna numbers'),
    ('Dynamic_Anchors/Samudrika_Physiognomy_Report', 'Samudrika'),
    ('Classical_Texts/Kala_Nirnaya_Report', 'Kala Nirnaya'),
    ('Classical_Texts/Anka_Yantra_Report', 'Yantras'),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = controller.sections;
          final data = s == null ? null : {...s, ...?controller.reference};
          return DefaultTabController(
            length: sections.length,
            child: Column(
              children: [
                TimeStepper(
                  time: controller.time,
                  busy: controller.busy,
                  caption: 'Lat ${controller.latitude.toStringAsFixed(4)} · '
                      'Lon ${controller.longitude.toStringAsFixed(4)} · '
                      '${displayText(controller.timezone)}',
                  onChanged: controller.setTime,
                ),
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [for (final (_, t) in sections) Tab(text: t)],
                ),
                Expanded(
                  child: controller.error != null && data == null
                      ? EmptyState(
                          message: controller.error!, icon: Icons.error_outline)
                      : data == null
                          ? const Center(child: CircularProgressIndicator())
                          : TabBarView(
                              children: [
                                for (final (rel, _) in sections)
                                  _SectionList(rel: rel, data: data[rel]),
                              ],
                            ),
                ),
              ],
            ),
          );
        },
      );
}

class _SectionList extends StatelessWidget {
  const _SectionList({required this.rel, required this.data});

  final String rel;
  final Object? data;

  @override
  Widget build(BuildContext context) {
    if (data == null) {
      return const EmptyState(message: 'Not available for this moment.');
    }
    final children = (reportVisuals[rel] ?? sectionVisuals)(context, data);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      itemCount: children.length,
      itemBuilder: (_, i) => RepaintBoundary(child: children[i]),
    );
  }
}
