import 'package:flutter/material.dart';

import 'activity_labels.dart';
import 'verdict_summary.dart';
import 'activity_widgets.dart';

/// Called with a field and its new value (null clears it).
typedef InputChanged = void Function(String field, Object? value);

/// The details an activity reads that the app cannot compute: the rite,
/// event dates (birth, previous journey...) and circumstances. Built from
/// the spec's input_fields types; nothing is pre-filled.
class ActivityInputs extends StatelessWidget {
  const ActivityInputs({
    required this.fieldIds,
    required this.fieldSpecs,
    required this.values,
    required this.stages,
    required this.missing,
    required this.candidateDate,
    required this.onChanged,
    super.key,
  });

  final List<String> fieldIds;
  final Map<String, Object?> fieldSpecs;
  final Map<String, Object?> values;
  final List<String> stages;
  final Set<String> missing;
  final DateTime candidateDate;
  final InputChanged onChanged;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final f in fieldIds)
            _FieldEditor(
              field: f,
              spec: jmap(fieldSpecs[f]),
              value: values[f],
              options: f == 'scope.stage' ? stages : null,
              needed: missing.contains(f),
              candidateDate: candidateDate,
              onChanged: (v) => onChanged(f, v),
            ),
        ],
      );
}

class _FieldEditor extends StatelessWidget {
  const _FieldEditor({
    required this.field,
    required this.spec,
    required this.value,
    required this.options,
    required this.needed,
    required this.candidateDate,
    required this.onChanged,
  });

  final String field;
  final J spec;
  final Object? value;
  final List<String>? options;
  final bool needed;
  final DateTime candidateDate;
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final help = fieldHelp(field);
    final type = spec['type'];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child:
                    Text(fieldLabel(field), style: theme.textTheme.titleSmall),
              ),
              if (needed && value == null)
                Text('Needed',
                    style: theme.textTheme.labelMedium?.copyWith(
                        color: const Color(0xFFB26A00),
                        fontWeight: FontWeight.w700)),
            ],
          ),
          if (help.isNotEmpty) Text(help, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          switch (type) {
            'boolean' => _choices<bool>(const [true, false]),
            'integer' => _IntEditor(
                value: value is int ? value! as int : null,
                min: spec['minimum'] as int?,
                max: spec['maximum'] as int?,
                onChanged: onChanged,
              ),
            'civil_date' => _DateEditor(
                value: value as String?,
                last: candidateDate,
                onChanged: onChanged,
              ),
            'string_set' => _SetEditor(
                options: [
                  for (final v in jlist(spec['referenced_values'])) '$v',
                ],
                value: value is List
                    ? [for (final v in value! as List) '$v']
                    : null,
                onChanged: onChanged,
              ),
            _ => _choices<String>(options ??
                [
                  for (final v
                      in jlist(spec['enum'] ?? spec['referenced_values']))
                    '$v',
                ]),
          },
        ],
      ),
    );
  }

  Widget _choices<T>(List<T> opts) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in opts)
            ChoiceTag(
              label: valueLabel(o),
              selected: value == o,
              onSelected: (on) => onChanged(on ? o : null),
            ),
          if (value != null)
            ChoiceTag(
              label: 'Clear',
              icon: Icons.close,
              onSelected: (_) => onChanged(null),
            ),
        ],
      );
}

class _IntEditor extends StatelessWidget {
  const _IntEditor({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int? value;
  final int? min;
  final int? max;
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context) {
    final lo = min ?? 0;
    final v = value;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        IconButton.outlined(
          tooltip: 'Less',
          icon: const Icon(Icons.remove),
          onPressed: v == null || v <= lo ? null : () => onChanged(v - 1),
        ),
        Text(v == null ? 'Not set' : '$v',
            style: Theme.of(context).textTheme.titleMedium),
        IconButton.outlined(
          tooltip: 'More',
          icon: const Icon(Icons.add),
          onPressed: v != null && max != null && v >= max!
              ? null
              : () => onChanged(v == null ? lo : v + 1),
        ),
        if (v != null)
          ChoiceTag(
            label: 'Clear',
            icon: Icons.close,
            onSelected: (_) => onChanged(null),
          ),
      ],
    );
  }
}

String isoDate(DateTime d) {
  String two(int v) => '$v'.padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

String readableDate(String iso) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final p = iso.split('-');
  if (p.length != 3) {
    return iso;
  }
  final m = int.tryParse(p[1]) ?? 1;
  return '${int.tryParse(p[2]) ?? p[2]} ${months[(m - 1).clamp(0, 11)]} ${p[0]}';
}

class _DateEditor extends StatelessWidget {
  const _DateEditor({
    required this.value,
    required this.last,
    required this.onChanged,
  });

  final String? value;
  final DateTime last;
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context) {
    final v = value;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.event),
          label: Text(v == null ? 'Choose date' : readableDate(v)),
          onPressed: () async {
            final init = v == null ? last : DateTime.tryParse(v) ?? last;
            final d = await showDatePicker(
              context: context,
              initialDate: init.isAfter(last) ? last : init,
              firstDate: DateTime(1800),
              // Not later than the date of the rite (the engine rejects it).
              lastDate: last,
            );
            if (d != null) {
              onChanged(isoDate(d));
            }
          },
        ),
        if (v != null)
          ChoiceTag(
            label: 'Clear',
            icon: Icons.close,
            onSelected: (_) => onChanged(null),
          ),
      ],
    );
  }
}

class _SetEditor extends StatelessWidget {
  const _SetEditor({
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<String> options;
  final List<String>? value;
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context) {
    final v = value;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          ChoiceTag(
            label: valueLabel(o),
            selected: v?.contains(o) ?? false,
            onSelected: (on) {
              final next = {...?v};
              on ? next.add(o) : next.remove(o);
              onChanged(next.isEmpty ? null : (next.toList()..sort()));
            },
          ),
        ChoiceTag(
          label: 'None of these',
          selected: v != null && v.isEmpty,
          onSelected: (on) => onChanged(on ? <String>[] : null),
        ),
        if (v != null)
          ChoiceTag(
            label: 'Clear',
            icon: Icons.close,
            onSelected: (_) => onChanged(null),
          ),
      ],
    );
  }
}
