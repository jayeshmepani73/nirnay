import 'package:flutter/widgets.dart';

import '../kundli_controller.dart';

/// Gives report builders the controller of the report being shown, so a
/// builder can read a companion file (for example the D1 chart).
class ReportScope extends InheritedWidget {
  const ReportScope(
      {required this.controller, required super.child, super.key});

  final KundliController controller;

  static KundliController? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReportScope>()?.controller;

  @override
  bool updateShouldNotify(ReportScope old) => old.controller != controller;
}

/// Loads [rel] from the scope's controller and builds with it; [builder]
/// gets null while loading or when there is no controller.
class CompanionFile extends StatelessWidget {
  const CompanionFile({required this.rel, required this.builder, super.key});

  final String rel;
  final Widget Function(BuildContext context, Object? data) builder;

  @override
  Widget build(BuildContext context) {
    final c = ReportScope.of(context);
    if (c == null) {
      return builder(context, null);
    }
    return FutureBuilder<Object?>(
      future: c.load(rel),
      builder: (context, snap) => builder(context, snap.data),
    );
  }
}
