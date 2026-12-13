import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../widgets/cards.dart';
import '../widgets/json_view.dart';
import 'area_screen.dart';

String _fileCount(int n) => n == 1 ? '1 file' : '$n files';

/// Every generated file, folder by folder, so no output field is hidden.
class ExplorerScreen extends StatelessWidget {
  const ExplorerScreen({required this.controller, super.key});

  final KundliController controller;

  @override
  Widget build(BuildContext context) {
    final folders = controller.folders();
    return Scaffold(
      appBar: AppBar(title: const Text('All data')),
      body: folders.isEmpty
          ? const EmptyState(message: 'Generate the kundli first.')
          : ListView(
              padding: const EdgeInsets.all(8),
              children: [
                for (final f in folders)
                  SectionAccordion(
                    title: prettyKey(f),
                    subtitle: _fileCount(controller.files(f).length),
                    icon: Icons.folder_outlined,
                    children: [
                      for (final n in controller.files(f))
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.description_outlined),
                          title: Text(prettyKey(n)),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => AreaScreen(
                                controller: controller,
                                title: prettyKey(n),
                                sections: ['$f/$n'],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}
