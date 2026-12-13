import 'package:flutter/material.dart';

import '../electional_controller.dart';
import '../muhurta_activities/activities_tab.dart';
import '../muhurta_activities/muhurta_activities_controller.dart';
import '../widgets/cards.dart';
import '../widgets/humanize.dart';
import '../widgets/report_visuals.dart';
import '../widgets/section_visuals.dart';
import '../widgets/time_stepper.dart';
import '../widgets/vastu_visuals.dart';

/// Electional astrology: what a moment and place hold, with no birth data
/// (muhurta windows, svara, prashna, sankranti, mundane samhita, Surya
/// Siddhanta and sakuna).
///
/// The first tab, Activities, gives each activity's verdict from the texts
/// at the chosen moment. It replaced the former Plan tab, whose generic
/// "best window" (Abhijit for every activity) and moment summary repeated
/// the Muhurta, Prashna, Svara and Sakuna tabs.
class ElectionalScreen extends StatelessWidget {
  const ElectionalScreen({
    required this.controller,
    this.activities,
    super.key,
  });

  final ElectionalController controller;

  /// The Activities tab's state; without it the tab is not shown.
  final MuhurtaActivitiesController? activities;

  void _setTime(DateTime? t) {
    controller.setTime(t);
    activities?.setMoment(t);
  }

  /// A day picked in the Activities tab: that date at the shown time.
  void _pickDay(DateTime d) {
    final b = activities?.day?['birth'];
    final base = controller.time ?? DateTime.now();
    final h = b is Map ? b['hour'] as int? ?? base.hour : base.hour;
    final m = b is Map ? b['minute'] as int? ?? base.minute : base.minute;
    _setTime(DateTime(d.year, d.month, d.day, h, m));
  }

  static const sections = [
    ('Panchanga_Muhurta/Muhurta_Report', 'Muhurta'),
    ('Dynamic_Anchors/Prashna_Horary_Report', 'Prashna'),
    ('Dynamic_Anchors/Svara_Shastra_Report', 'Svara'),
    ('Panchanga_Muhurta/Sankranti_Phala_Report', 'Sankranti'),
    ('Dynamic_Anchors/Samhita_Mundane_Report', 'Mundane'),
    ('Classical_Texts/Surya_Siddhanta_Ephemeris', 'Surya Siddhanta'),
    ('Dynamic_Anchors/Sakuna_Omen_Report', 'Sakuna'),
    ('Panchanga_Muhurta/Vastu_Ayadi_Report', 'Vastu'),
    ('Dynamic_Anchors/Katapayadi_Numerology_Report', 'Katapayadi'),
    ('Dynamic_Anchors/Prasna_Mathematics', 'Prasna numbers'),
    ('Dynamic_Anchors/Samudrika_Physiognomy_Report', 'Samudrika'),
    ('Classical_Texts/Anka_Yantra_Report', 'Yantras'),
  ];

  /// Sections removed from this tab because another screen shows them:
  /// Kala Nirnaya (Ekadashi and Makara punya kaal: Month day sheet and the
  /// almanac) and the Vastu shadvarga, which is now part of the Vastu tab.
  static const removed = [
    'Classical_Texts/Kala_Nirnaya_Report',
    'Classical_Texts/Vastu_Ayadi_Shadvarga_Report',
  ];

  @override
  Widget build(BuildContext context) {
    final a = activities;
    a?.setMoment(controller.time);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.sections;
        final data = s == null ? null : {...s, ...?controller.reference};
        Widget section(String rel) => controller.error != null && data == null
            ? EmptyState(message: controller.error!, icon: Icons.error_outline)
            : data == null
                ? const Center(child: CircularProgressIndicator())
                : _SectionList(
                    rel: rel,
                    data: data[rel],
                    extra: rel == 'Panchanga_Muhurta/Vastu_Ayadi_Report'
                        ? data['Classical_Texts/Vastu_Ayadi_Shadvarga_Report']
                        : null,
                  );
        return DefaultTabController(
          length: sections.length + (a == null ? 0 : 1),
          child: Column(
            children: [
              TimeStepper(
                time: controller.time,
                busy: controller.busy,
                caption: 'Lat ${controller.latitude.toStringAsFixed(4)} · '
                    'Lon ${controller.longitude.toStringAsFixed(4)} · '
                    '${displayText(controller.timezone)}',
                onChanged: _setTime,
              ),
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  if (a != null) const Tab(text: 'Activities'),
                  for (final (_, t) in sections) Tab(text: t),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    if (a != null)
                      ActivitiesTab(controller: a, onPickDay: _pickDay),
                    for (final (rel, _) in sections) section(rel),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionList extends StatelessWidget {
  const _SectionList({required this.rel, required this.data, this.extra});

  final String rel;
  final Object? data;

  /// A second section shown under this one (the Vastu shadvarga).
  final Object? extra;

  @override
  Widget build(BuildContext context) {
    if (data == null) {
      return const EmptyState(message: 'Not available for this moment.');
    }
    final builder = rel == 'Panchanga_Muhurta/Muhurta_Report'
        ? electionalMuhurtaVisuals
        : reportVisuals[rel] ?? sectionVisuals;
    final children = rel == 'Panchanga_Muhurta/Vastu_Ayadi_Report'
        ? vastuVisuals(context, data, extra)
        : builder(context, data);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      itemCount: children.length,
      itemBuilder: (_, i) => RepaintBoundary(child: children[i]),
    );
  }
}
