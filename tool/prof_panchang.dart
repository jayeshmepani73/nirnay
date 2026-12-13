// CPU profile of today's panchang (the plain Dart VM samples native frames):
//   dart --profiler --profile-period=1000 --sample-buffer-duration=120 \
//     tool/prof_panchang.dart <kernel.bsp>
import 'dart:developer' as dev;
import 'dart:isolate';

import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:vm_service/vm_service.dart' as vms;
import 'package:vm_service/vm_service_io.dart';

void _p(String s) => print('PROF $s');
Future<vms.VmService?> _vm() async {
  final info = await dev.Service.controlWebServer(enable: true);
  final uri = info.serverWebSocketUri;
  if (uri == null) {
    return null;
  }
  return vmServiceConnectUri(uri.toString());
}

Future<void> _dumpCpu(vms.VmService? vm, String label, int t0) async {
  if (vm == null) {
    return;
  }
  final id = dev.Service.getIsolateId(Isolate.current)!;
  final t1 = (await vm.getVMTimelineMicros()).timestamp!;
  final s = await vm.getCpuSamples(id, t0, t1 - t0);
  final fns = s.functions!;
  final self = <int, int>{};
  final incl = <int, int>{};
  for (final smp in s.samples!) {
    final st = smp.stack!;
    if (st.isEmpty) {
      continue;
    }
    self[st.first] = (self[st.first] ?? 0) + 1;
    for (final f in st.toSet()) {
      incl[f] = (incl[f] ?? 0) + 1;
    }
  }
  String name(int i) {
    final f = fns[i].function;
    if (f is vms.FuncRef) {
      final o = f.owner;
      final on = o is vms.ClassRef
          ? o.name
          : o is vms.FuncRef
              ? o.name
              : '';
      return '$on.${f.name}';
    }
    return (f as dynamic).name?.toString() ?? '?';
  }

  final n = s.samples!.length;
  _p('[$label] cpu samples=$n period=${s.samplePeriod}us');
  for (final e in (self.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)))
      .take(25)) {
    _p('[$label] self ${(100 * e.value / n).toStringAsFixed(1)}% '
        '${name(e.key)}');
  }
  for (final e in (incl.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)))
      .take(60)) {
    _p('[$label] incl ${(100 * e.value / n).toStringAsFixed(1)}% '
        '${name(e.key)}');
  }
}

Future<void> main(List<String> args) async {
  final vm = await _vm();
  final t0 = (await vm!.getVMTimelineMicros()).timestamp!;
  final e = JmeEph()..configureEngine('JPL', jplFile: args[0]);
  final s = PanchangService(e);
  s.getTodayPanchang(
      latitude: 23.25, longitude: 69.67, time: DateTime(2026, 10, 31, 9));
  await _dumpCpu(vm, 'panchang', t0);
  await vm.dispose();
}
