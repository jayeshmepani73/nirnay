import 'package:flutter/material.dart';

import '../auto_view.dart';
import '../kundli_controller.dart';
import '../widgets/cards.dart';
import '../widgets/designed_reports.dart';
import '../widgets/json_view.dart';
import '../widgets/report_scope.dart';
import '../widgets/report_visuals.dart';
import '../widgets/section_visuals.dart';
import '../widgets/time_stepper.dart';

/// One report file rendered with [AutoView]; decodes off the UI isolate.
class ReportFileView extends StatelessWidget {
  const ReportFileView({
    required this.controller,
    required this.rel,
    super.key,
    this.builder,
  });

  final KundliController controller;
  final String rel;

  /// Custom visuals shown above the generic view.
  final List<Widget> Function(BuildContext context, Object? data)? builder;

  @override
  Widget build(BuildContext context) => FutureBuilder<Object?>(
        future: controller.load(rel),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SkeletonList();
          }
          if (snap.hasError) {
            return EmptyState(
                message: '${snap.error}', icon: Icons.error_outline);
          }
          final data = snap.data;
          if (data == null) {
            return const EmptyState(message: 'Not generated for this profile.');
          }
          final children = [
            ...(builder ??
                reportVisuals[rel] ??
                designedReports[rel] ??
                sectionVisuals)(context, data),
            if (!completeVisuals.contains(rel) &&
                !(builder == null && designedReports.containsKey(rel)))
              InfoCard(
                title: prettyKey(rel.split('/').last),
                icon: Icons.dataset_outlined,
                child: AutoView(data: data),
              ),
          ];
          // Built lazily, each card painted on its own layer.
          return ReportScope(
            controller: controller,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
              itemCount: children.length,
              itemBuilder: (_, i) => RepaintBoundary(child: children[i]),
            ),
          );
        },
      );
}

/// A tab per report file. [sections] lists `folder/file` paths; when null,
/// every file in [folders] gets a tab.
class AreaScreen extends StatelessWidget {
  const AreaScreen({
    required this.controller,
    required this.title,
    super.key,
    this.folders = const [],
    this.sections,
    this.builders = const {},
    this.timeBased = false,
  });

  /// Shows the snapshot time stepper; the sections follow
  /// [KundliController.snapshot].
  final bool timeBased;

  final KundliController controller;
  final String title;
  final List<String> folders;
  final List<String>? sections;
  final Map<String, List<Widget> Function(BuildContext, Object?)> builders;

  List<String> get paths =>
      sections ??
      [
        for (final f in folders)
          for (final n in controller.files(f)) '$f/$n',
      ];

  @override
  Widget build(BuildContext context) => timeBased
      ? ListenableBuilder(
          listenable: controller, builder: (context, _) => _build(context))
      : _build(context);

  Widget _stepper() => TimeStepper(
        time: controller.snapshot,
        busy: controller.snapshotBusy,
        caption: controller.snapshotError ??
            (controller.snapshot == null
                ? 'Transits at the report time'
                : controller.snapshotReady
                    ? 'Transits at the chosen time'
                    : 'Recomputing transits for the chosen time…'),
        onChanged: controller.setSnapshot,
      );

  Widget _build(BuildContext context) {
    final p = paths;
    if (p.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(displayText(title))),
        body: const EmptyState(message: 'Nothing generated for this area yet.'),
      );
    }
    return DefaultTabController(
      length: p.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(displayText(title)),
          bottom: p.length == 1
              ? null
              : TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [for (final s in p) Tab(text: _tabName(s))],
                ),
        ),
        body: Column(
          children: [
            if (timeBased) _stepper(),
            Expanded(
              child: timeBased && !controller.snapshotReady
                  ? const SkeletonList(
                      message: 'Recomputing for the chosen time…')
                  : p.length == 1
                      ? ReportFileView(
                          controller: controller,
                          rel: p.first,
                          builder: builders[p.first])
                      : TabBarView(
                          children: [
                            for (final s in p)
                              ReportFileView(
                                  controller: controller,
                                  rel: s,
                                  builder: builders[s]),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

String _tabName(String rel) {
  final n = rel.split('/').last;
  return prettyKey(n
      .replaceAll('_Report', '')
      .replaceAll('Jaimini_', '')
      .replaceAll('Tajika_', '')
      .replaceAll('Lal_Kitab_', '')
      .replaceAll('Nadi_', ''));
}
