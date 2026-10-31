import 'package:flutter/material.dart';

import '../kundli_controller.dart';

/// Create or edit a birth profile.
class BirthFormScreen extends StatefulWidget {
  const BirthFormScreen({required this.controller, super.key, this.profile});

  final KundliController controller;
  final KundliProfile? profile;

  @override
  State<BirthFormScreen> createState() => _BirthFormScreenState();
}

class _BirthFormScreenState extends State<BirthFormScreen> {
  final _form = GlobalKey<FormState>();
  late final KundliProfile _base = widget.profile ?? KundliProfile.defaults;
  late final _name = TextEditingController(text: widget.profile?.name ?? '');
  late final _place =
      TextEditingController(text: widget.profile == null ? '' : _base.place);
  late final _tz = TextEditingController(text: '${_base.birth['timezone']}');
  late final _lat = TextEditingController(text: '${_base.birth['latitude']}');
  late final _lon = TextEditingController(text: '${_base.birth['longitude']}');
  late final _alt = TextEditingController(text: '${_base.birth['altitude']}');
  late DateTime _date = DateTime(
    _base.birth['year']! as int,
    _base.birth['month']! as int,
    _base.birth['day']! as int,
  );
  late int _h = _base.birth['hour']! as int;
  late int _m = _base.birth['minute']! as int;
  late final _s = TextEditingController(text: '${_base.birth['second']}');

  @override
  void dispose() {
    for (final c in [_name, _place, _tz, _lat, _lon, _alt, _s]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _num(String? v, double min, double max) {
    final d = double.tryParse(v ?? '');
    if (d == null || d < min || d > max) {
      return 'Enter a number from $min to $max';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      return;
    }
    final id =
        widget.profile?.id ?? 'p${DateTime.now().millisecondsSinceEpoch}';
    final p = KundliProfile(
      id: id,
      name: _name.text.trim(),
      birth: normalizeBirth({
        'year': _date.year,
        'month': _date.month,
        'day': _date.day,
        'hour': _h,
        'minute': _m,
        'second': int.parse(_s.text),
        'timezone': _tz.text.trim(),
        'latitude': double.parse(_lat.text),
        'longitude': double.parse(_lon.text),
        'altitude': double.tryParse(_alt.text) ?? 0,
        'place': _place.text.trim(),
      }),
    );
    await widget.controller.saveProfile(p);
    if (mounted) {
      Navigator.pop(context, p);
    }
  }

  @override
  Widget build(BuildContext context) {
    String two(int v) => '$v'.padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.profile == null
              ? 'New birth profile'
              : 'Edit birth profile')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Name', prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: const Text('Date of birth'),
              subtitle:
                  Text('${_date.year}-${two(_date.month)}-${two(_date.day)}'),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(1800),
                  lastDate: DateTime(2150),
                );
                if (d != null) {
                  setState(() => _date = d);
                }
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: const Text('Time of birth (local)'),
              subtitle: Text('${two(_h)}:${two(_m)}'),
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: _h, minute: _m),
                );
                if (t != null) {
                  setState(() {
                    _h = t.hour;
                    _m = t.minute;
                  });
                }
              },
            ),
            TextFormField(
              controller: _s,
              decoration: const InputDecoration(labelText: 'Seconds'),
              keyboardType: TextInputType.number,
              validator: (v) {
                final i = int.tryParse(v ?? '');
                return i == null || i < 0 || i > 59 ? '0 to 59' : null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _place,
              decoration: const InputDecoration(
                  labelText: 'Place', prefixIcon: Icon(Icons.place_outlined)),
            ),
            TextFormField(
              controller: _tz,
              decoration: const InputDecoration(
                  labelText: 'Time zone (IANA, e.g. Asia/Kolkata)'),
              validator: (v) => (v ?? '').contains('/') || v == 'UTC'
                  ? null
                  : 'Use an IANA zone name',
            ),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _lat,
                  decoration: const InputDecoration(labelText: 'Latitude (N+)'),
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                  validator: (v) => _num(v, -90, 90),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _lon,
                  decoration:
                      const InputDecoration(labelText: 'Longitude (E+)'),
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                  validator: (v) => _num(v, -180, 180),
                ),
              ),
            ]),
            TextFormField(
              controller: _alt,
              decoration: const InputDecoration(labelText: 'Altitude (m)'),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Save profile')),
          ],
        ),
      ),
    );
  }
}
