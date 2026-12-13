/// Panditji inputs on an activity: Whose event?, a few plain life-fact
/// questions, the popular almanac switch, and a closed Advanced sheet.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../astrology/panchanga/muhurta/activity_rules/unified/panditji.dart';
import '../kundli_controller.dart' show KundliProfile;
import 'muhurta_activities_controller.dart';

/// Everyday labels for the extra questions. Defaults match the design doc.
const deathChoices = ['Yes', 'No', 'Not sure'];
const deathDefault = 'Not sure';
const directionChoices = ['East', 'South', 'West', 'North'];

const _forbiddenAsk = [
  'Ganga',
  'Godavari',
  'Bhagirathi',
  'Form of marriage',
  'puberty',
  'pre-puberty',
  'marriage preparations',
  'Jupiter is set',
  'Venus is set',
  'planet.',
  'Your family follows',
  'Rigveda',
  'Yajurveda',
  'Samaveda',
  'fertile days',
  'ritukala',
  'Kind of journey',
  'Is this for a boy or a girl?',
  'thread ceremony',
];

/// The main input card: Whose event? plus 0–2 life-fact questions.
class PanditjiCard extends StatelessWidget {
  const PanditjiCard({
    required this.controller,
    required this.activity,
    required this.buckets,
    super.key,
  });

  final MuhurtaActivitiesController controller;
  final String activity;
  final PanditjiBuckets buckets;

  @override
  Widget build(BuildContext context) {
    final people = buckets.peopleFor(activity);
    final extras = buckets.questionsFor(activity);
    final theme = Theme.of(context);
    final chosen = controller.peopleOf(activity);
    final hasPerson = chosen.values.any((v) => v.isNotEmpty);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (people.isNotEmpty) ...[
                Text('Whose event?',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  'Pick one of your saved kundlis, or add a new one once. '
                  'Janma rashi, nakshatra and the rest are worked out for you.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                for (final slot in people)
                  _PersonSlot(
                    controller: controller,
                    activity: activity,
                    slot: slot['id']! as String,
                    label: slot['label']! as String,
                    chosen: chosen[slot['id']],
                  ),
                if (!hasPerson)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Add birth details for a personal answer.',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
              if (extras.isNotEmpty) ...[
                const SizedBox(height: 14),
                for (final q in extras)
                  _ExtraQuestion(
                    controller: controller,
                    activity: activity,
                    id: q,
                  ),
              ],
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Popular almanac checks'),
                subtitle: const Text(
                  'Choghadiya, rahu kaal, yamaganda, gulika, dur muhurta, '
                  'varjyam, abhijit, panchak and bhadra',
                ),
                value: controller.almanacChecks,
                onChanged: controller.setAlmanacChecks,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonSlot extends StatelessWidget {
  const _PersonSlot({
    required this.controller,
    required this.activity,
    required this.slot,
    required this.label,
    required this.chosen,
  });

  final MuhurtaActivitiesController controller;
  final String activity;
  final String slot;
  final String label;
  final Map<String, Object?>? chosen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profiles = controller.profilesFor(slot);
    final chosenId = chosen?['id'];
    // A person typed in earlier without being saved (older versions).
    final unsaved = chosen != null &&
        (chosenId == null || !profiles.any((p) => p.id == chosenId));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final p in profiles)
                ChoiceChip(
                  key: ValueKey('person-${p.id}'),
                  avatar: const Icon(Icons.person_outline, size: 18),
                  label: Text(p.name),
                  selected: chosenId == p.id,
                  onSelected: (on) => controller.setPerson(
                    activity,
                    slot,
                    on
                        ? MuhurtaActivitiesController.personFromProfile(p)
                        : null,
                  ),
                ),
              if (unsaved)
                InputChip(
                  label: Text(_unsavedName(chosen!)),
                  selected: true,
                  onDeleted: () => controller.setPerson(activity, slot, null),
                ),
              ActionChip(
                key: ValueKey('person-add-$slot'),
                avatar: const Icon(Icons.add, size: 18),
                label: const Text('Add new'),
                onPressed: () => _addNew(context),
              ),
            ],
          ),
          if (profiles.isEmpty && !unsaved)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'No saved kundli yet. Add one once and pick it here next time.',
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  String _unsavedName(Map<String, Object?> c) {
    final n = c['name'];
    if (n is String && n.isNotEmpty) return n;
    return '${c['year']}-${'${c['month']}'.padLeft(2, '0')}-'
        '${'${c['day']}'.padLeft(2, '0')}';
  }

  Future<void> _addNew(BuildContext context) async {
    final open = controller.addProfile;
    if (open != null) {
      final p = await open(context);
      if (p != null) {
        await controller.syncProfiles([
          ...controller.savedProfiles.where((x) => x.id != p.id),
          p,
        ]);
        await controller.setPerson(
            activity, slot, MuhurtaActivitiesController.personFromProfile(p));
      }
      return;
    }
    final entered = await _enterBirth(context, controller);
    if (entered != null) {
      await controller.setPerson(activity, slot, entered);
    }
  }
}

Future<Map<String, Object?>?> _enterBirth(
    BuildContext context, MuhurtaActivitiesController c) async {
  var date = DateTime(1990, 1, 1, 10);
  final ok = await showDatePicker(
    context: context,
    initialDate: date,
    firstDate: DateTime(1900),
    lastDate: DateTime(DateTime.now().year),
  );
  if (ok == null || !context.mounted) return null;
  date = DateTime(ok.year, ok.month, ok.day, date.hour, date.minute);
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: date.hour, minute: date.minute),
  );
  if (time == null || !context.mounted) return null;
  date = DateTime(ok.year, ok.month, ok.day, time.hour, time.minute);
  return {
    'year': date.year,
    'month': date.month,
    'day': date.day,
    'hour': date.hour,
    'minute': date.minute,
    'second': 0,
    'timezone': c.timezone,
    'latitude': c.latitude,
    'longitude': c.longitude,
    'place': 'Event place',
  };
}

class _ExtraQuestion extends StatelessWidget {
  const _ExtraQuestion({
    required this.controller,
    required this.activity,
    required this.id,
  });

  final MuhurtaActivitiesController controller;
  final String activity;
  final String id;

  @override
  Widget build(BuildContext context) {
    switch (id) {
      case 'death':
        return _chips(
          context,
          title: 'Any death in the close family in the last year?',
          choices: deathChoices,
          value: controller.lifeFact(activity, 'death') ?? deathDefault,
          onPick: (v) => controller.setLifeFact(activity, 'death', v),
        );
      case 'direction':
        return _directionFact(context);
      case 'pregnancy':
        return _pregnancyFact(context);
      case 'depart_return':
      case 'marriage_date':
        return _dateFact(context, id);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _directionFact(BuildContext context) {
    final theme = Theme.of(context);
    final city = controller.lifeFact(activity, 'destination_city');
    final cityText = city == null ? '' : '$city';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Which way are you going, or to which city?',
              style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final c in directionChoices)
                ChoiceChip(
                  label: Text(c),
                  selected: controller.lifeFact(activity, 'direction') == c,
                  onSelected: (_) =>
                      controller.setLifeFact(activity, 'direction', c),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _DestinationCityField(
            initial: cityText,
            onCommit: (v) =>
                controller.setLifeFact(activity, 'destination_city', v.trim()),
          ),
        ],
      ),
    );
  }

  Widget _pregnancyFact(BuildContext context) {
    final theme = Theme.of(context);
    final month = controller.lifeFact(activity, 'pregnancy_month');
    final due = controller.lifeFact(activity, 'due_date');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Month of pregnancy, or the expected due date',
              style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (var i = 1; i <= 9; i++)
                ChoiceChip(
                  label: Text('$i'),
                  selected: month == i,
                  onSelected: (_) =>
                      controller.setLifeFact(activity, 'pregnancy_month', i),
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: now.add(const Duration(days: 30)),
                  firstDate: now,
                  lastDate: now.add(const Duration(days: 300)),
                );
                if (picked != null) {
                  unawaited(controller.setLifeFact(activity, 'due_date',
                      '${picked.year}-${picked.month}-${picked.day}'));
                }
              },
              child: Text(
                  due == null ? 'Or add the expected due date' : 'Due $due'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateFact(BuildContext context, String id) {
    final theme = Theme.of(context);
    final title = switch (id) {
      'depart_return' => 'When did you leave?',
      'marriage_date' => 'When was the wedding?',
      _ => id,
    };
    final value = controller.lifeFact(activity, id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
          TextButton(
            onPressed: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: now,
                firstDate: DateTime(now.year - 20),
                lastDate: now,
              );
              if (picked != null) {
                unawaited(controller.setLifeFact(activity, id,
                    '${picked.year}-${picked.month}-${picked.day}'));
              }
            },
            child: Text(value == null ? 'Add a date' : '$value'),
          ),
        ],
      ),
    );
  }

  Widget _chips(
    BuildContext context, {
    required String title,
    required List<String> choices,
    required Object? value,
    required ValueChanged<String> onPick,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final c in choices)
                ChoiceChip(
                  label: Text(c),
                  selected: value == c,
                  onSelected: (_) => onPick(c),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Labels the old Your-details screen must never show again.
List<String> forbiddenQuestionLabels() => List.unmodifiable(_forbiddenAsk);

class _DestinationCityField extends StatefulWidget {
  const _DestinationCityField({required this.initial, required this.onCommit});

  final String initial;
  final ValueChanged<String> onCommit;

  @override
  State<_DestinationCityField> createState() => _DestinationCityFieldState();
}

class _DestinationCityFieldState extends State<_DestinationCityField> {
  late final TextEditingController _ctl =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _ctl,
        decoration: const InputDecoration(
          hintText: 'Destination city',
          isDense: true,
          border: OutlineInputBorder(),
        ),
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onSubmitted: widget.onCommit,
        onEditingComplete: () => widget.onCommit(_ctl.text),
      );
}
