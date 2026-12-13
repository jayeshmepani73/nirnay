import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../widgets/designed_reports.dart';
import 'area_screen.dart';

const doshaFile = 'Doshas/Dosha_Analysis';

/// The Doshas area.
class DoshaScreen extends StatelessWidget {
  const DoshaScreen({required this.controller, super.key});

  final KundliController controller;

  @override
  Widget build(BuildContext context) => AreaScreen(
        controller: controller,
        title: 'Doshas',
        folders: const ['Doshas'],
        builders: const {doshaFile: doshaAnalysisVisuals},
      );
}
