import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../match_engine.dart';
import '../widgets/cards.dart';
import '../widgets/humanize.dart';
import '../widgets/plots.dart';
import '../widgets/section_visuals.dart';
import 'birth_form_screen.dart';

/// Matchmaking between two people, chosen from the saved profiles or
/// entered just for this match.
class MatchScreen extends StatefulWidget {
  const MatchScreen({
    required this.controller,
    super.key,
    this.initialResult,
  });

  final KundliController controller;

  /// A result to show at once (tests, or a result kept by the caller).
  final Map<String, Object?>? initialResult;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  KundliProfile? _groom;
  KundliProfile? _bride;
  bool _busy = false;
  String? _error;
  Map<String, Object?>? _result;
  final Map<String, Map<String, Object?>> _memo = {};

  static const _max = {
    'varna': 1,
    'vashya': 2,
    'tara': 3,
    'yoni': 4,
    'grahamaitri': 5,
    'gana': 6,
    'bhakoot': 7,
    'nadi': 8,
  };

  KundliController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _result = widget.initialResult;
    final ps = c.profiles;
    _groom = ps.where((p) => p.gender == 'Male').firstOrNull;
    _bride = ps.where((p) => p.gender == 'Female').firstOrNull;
  }

  Future<void> _run() async {
    final g = _groom;
    final b = _bride;
    final k = c.kernelPath;
    if (g == null || b == null || k == null) {
      return;
    }
    final key = '${g.engineBirth}|${b.engineBirth}';
    if (_memo[key] case final hit?) {
      setState(() => _result = hit);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await evaluateMatch(
          kernelPath: k, groom: g.engineBirth, bride: b.engineBirth);
      _memo[key] = r;
      setState(() => _result = r);
    } on Object catch (e) {
      setState(() => _error = '$e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _choose(bool groom) async {
    const enter = KundliProfile(id: '+enter', name: '', birth: {});
    final picked = await showModalBottomSheet<KundliProfile>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final p in c.profiles)
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(p.name),
                subtitle: Text(
                    '${p.dateText}${p.gender.isEmpty ? '' : ' · ${p.gender}'}'),
                onTap: () => Navigator.pop(ctx, p),
              ),
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: const Text('Enter details for this match'),
              onTap: () => Navigator.pop(ctx, enter),
            ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) {
      return;
    }
    var p = picked;
    if (identical(p, enter)) {
      final entered = await Navigator.push<KundliProfile>(
          context,
          MaterialPageRoute(
              builder: (_) => BirthFormScreen(controller: c, save: false)));
      if (entered == null) {
        return;
      }
      p = entered;
    }
    setState(() {
      if (groom) {
        _groom = p;
      } else {
        _bride = p;
      }
      _result = null;
    });
    await _run();
  }

  String _status(Object? s) =>
      humanize('$s'.replaceFirst(RegExp('^[a-z]{2}_'), ''));

  Widget _person(String role, KundliProfile? p, bool groom) => Card(
        child: ListTile(
          leading: Icon(groom ? Icons.man : Icons.woman),
          title: Text(p?.name ?? 'Choose $role'),
          subtitle: Text(p == null ? role : '$role · ${p.dateText}'),
          trailing: const Icon(Icons.swap_horiz),
          onTap: () => _choose(groom),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final systems = (r?['systems'] as Map?)?.cast<String, Object?>() ?? {};
    final ak = ((systems['ashtakoota'] as Map?)?['with_cancellations']
            as Map?)?['computed_value'] as Map? ??
        const {};
    final kootas = (ak['kootas'] as Map?)?.cast<String, Object?>() ?? {};
    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      children: [
        _person('Groom', _groom, true),
        _person('Bride', _bride, false),
        if (_groom != null && _bride != null && r == null && !_busy)
          FilledButton.icon(
              onPressed: _run,
              icon: const Icon(Icons.favorite),
              label: const Text('Match')),
        if (_busy) const LinearProgressIndicator(),
        if (_error != null)
          InfoCard(
              title: 'Matching failed',
              icon: Icons.error_outline,
              child: SelectableText(_error!)),
        if (r == null && !_busy && (_groom == null || _bride == null))
          const EmptyState(
              message: 'Choose both people to see Ashtakoota, Dashakoota, '
                  'Kuja dosha and Prasna Marga matching.',
              icon: Icons.favorite_border),
        if (r != null) ...[
          StatGrid(tiles: [
            if (ak.isNotEmpty)
              StatTile(
                  label: 'Ashtakoota',
                  value: '${ak['adjusted_total']} / 36',
                  caption: 'After cancellations ${ak['restored_total']}',
                  icon: Icons.favorite),
            for (final e in systems.entries)
              StatTile(
                  label: humanize(e.key),
                  value: _status(((e.value as Map?)?['with_cancellations']
                      as Map?)?['status']),
                  caption:
                      'Without cancellations: ${_status(((e.value as Map?)?['without_cancellations'] as Map?)?['status'])}',
                  icon: Icons.fact_check_outlined),
          ]),
          if (kootas.isNotEmpty)
            InfoCard(
              title: 'Koota points',
              icon: Icons.bar_chart,
              child: Column(children: [
                BarChartView(data: [
                  for (final e in kootas.entries)
                    Datum(humanize(e.key), (e.value as num? ?? 0).toDouble()),
                ]),
                DataTableCard(columns: const [
                  'Koota',
                  'Points',
                  'Out of'
                ], rows: [
                  for (final e in kootas.entries)
                    [humanize(e.key), '${e.value}', '${_max[e.key] ?? ''}'],
                ]),
              ]),
            ),
          ...sectionVisuals(context, r),
        ],
      ],
    );
  }
}
