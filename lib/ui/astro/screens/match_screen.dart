import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../match_engine.dart';
import '../widgets/cards.dart';
import '../widgets/humanize.dart';
import '../widgets/plots.dart';
import '../widgets/match_visuals.dart';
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
  bool _withCancellations = true;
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

  /// Ashtakoota score as the hero. Both modes are shown side by side; the
  /// engine gives no merged verdict, so neither does this card.
  Widget _scoreHero(
      BuildContext context, Map<dynamic, dynamic> ak, Object? ashtakoota) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = (ak['adjusted_total'] as num?)?.toDouble() ?? 0;
    final a = (ashtakoota as Map?) ?? const {};
    String mode(String k) => _status((a[k] as Map?)?['status']);
    final onHero = scheme.onPrimaryContainer;
    final heroBg = scheme.primaryContainer;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: heroBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ASHTAKOOTA',
              style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text.rich(TextSpan(children: [
            TextSpan(
                text: _num(total),
                style: theme.textTheme.displaySmall
                    ?.copyWith(fontWeight: FontWeight.w800, color: onHero)),
            TextSpan(
                text: ' / 36',
                style: theme.textTheme.titleLarge?.copyWith(color: onHero)),
          ])),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
                value: (total / 36).clamp(0.0, 1.0), minHeight: 8),
          ),
          const SizedBox(height: 8),
          if (ak['restored_total'] != null)
            Text('After cancellations: ${ak['restored_total']}',
                style: theme.textTheme.bodyMedium?.copyWith(color: onHero)),
          Text('With cancellations: ${mode('with_cancellations')}',
              style: theme.textTheme.bodyMedium?.copyWith(color: onHero)),
          Text('Without cancellations: ${mode('without_cancellations')}',
              style: theme.textTheme.bodyMedium?.copyWith(color: onHero)),
        ],
      ),
    );
  }

  Map<dynamic, dynamic> _modeOf(Object? system) =>
      ((system as Map?)?[_withCancellations
          ? 'with_cancellations'
          : 'without_cancellations'] as Map?) ??
      const {};

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final systems = (r?['systems'] as Map?)?.cast<String, Object?>() ?? {};
    final ak = ((systems['ashtakoota'] as Map?)?[_withCancellations
            ? 'with_cancellations'
            : 'without_cancellations'] as Map?)?['computed_value'] as Map? ??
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
          if (ak.isNotEmpty) _scoreHero(context, ak, systems['ashtakoota']),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('With cancellations')),
                ButtonSegment(value: false, label: Text('Without')),
              ],
              selected: {_withCancellations},
              onSelectionChanged: (v) =>
                  setState(() => _withCancellations = v.first),
            ),
          ),
          InfoCard(
            title: 'Verdict by system',
            icon: Icons.fact_check_outlined,
            child: VerdictTable(
              header: ('System', 'Verdict', 'Rule'),
              rows: [
                for (final e in systems.entries)
                  (
                    humanize(e.key),
                    matchStatus(_modeOf(e.value)['status']),
                    '${_modeOf(e.value)['reason'] ?? ''}',
                  ),
              ],
            ),
          ),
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
          ...dashakootaVisuals(
              context, systems['dashakoota'], _withCancellations),
          ...kujaVisuals(context, systems['kuja'], _withCancellations),
          ...prasnaMargaVisuals(
              context, systems['prasna_marga'], _withCancellations),
          ...cancellationVisuals(context, r['cancellations_fired']),
        ],
      ],
    );
  }
}
