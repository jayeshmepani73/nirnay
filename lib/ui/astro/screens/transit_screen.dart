import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../widgets/cards.dart';
import '../widgets/humanize.dart';
import '../widgets/report_scope.dart';
import '../widgets/time_stepper.dart';
import '../widgets/transit_chart.dart';
import 'area_screen.dart';

/// Transits / Gochara: chart first (North/South + D1/D9), then report tabs.
///
/// Opened from the Kundli hub so the gochara chart is findable without
/// hunting through Individual Transit report content.
class TransitScreen extends StatelessWidget {
  const TransitScreen({required this.controller, super.key});

  final KundliController controller;

  static const _sections = [
    'Dynamic_Anchors/Individual_Transit_Report',
    'Dynamic_Anchors/Dual_Reference_Transits',
    'Dynamic_Anchors/Transit_Vedha_Full_Report',
    'Dynamic_Anchors/Prasna_Gochara_Transits',
    'Dynamic_Anchors/Saptashalaka_Chakra',
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => DefaultTabController(
          length: 1 + _sections.length,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Transits · Gochara'),
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  const Tab(text: 'Gochara chart'),
                  for (final s in _sections) Tab(text: _tabName(s)),
                ],
              ),
            ),
            body: Column(
              children: [
                TimeStepper(
                  time: controller.snapshot,
                  busy: controller.snapshotBusy,
                  caption: controller.snapshotError ??
                      (controller.snapshot == null
                          ? 'Chart & reports at the birth-report time'
                          : controller.snapshotReady
                              ? 'Chart & reports at the chosen time'
                              : 'Recomputing transits for the chosen time…'),
                  onChanged: controller.setSnapshot,
                ),
                Expanded(
                  child:
                      !controller.snapshotReady && controller.snapshot != null
                          ? const SkeletonList(
                              message: 'Recomputing for the chosen time…')
                          : TabBarView(
                              children: [
                                _chartTab(context),
                                for (final s in _sections)
                                  ReportFileView(
                                    controller: controller,
                                    rel: s,
                                  ),
                              ],
                            ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _chartTab(BuildContext context) => ReportScope(
        controller: controller,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
          children: [
            InfoCard(
              title: 'Transit (Gochara) chart',
              icon: Icons.explore,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'North or South Indian chart with D1 / D9. '
                    'Natal planets stay fixed; transiting planets move with '
                    'the time stepper above.',
                    style: Theme.of(context).textTheme.bodySmall,
                    softWrap: true,
                  ),
                  const SizedBox(height: 8),
                  const LiveTransitOverlay(),
                ],
              ),
            ),
          ],
        ),
      );

  static String _tabName(String rel) {
    final n = rel.split('/').last;
    return humanize(
        n.replaceAll('_Report', '').replaceAll('Dynamic_Anchors/', ''));
  }
}
