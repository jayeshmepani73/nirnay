import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Copies the bundled JPL kernel to app storage once (the engine needs a
/// file path) and returns that path.
Future<String> extractJplKernel() async {
  final directory = await getApplicationDocumentsDirectory();
  final path = '${directory.path}/de440s.bsp';
  final file = File(path);

  const expectedSize = 32726016; // de440s.bsp actual byte size

  var needsExtraction = true;
  if (file.existsSync()) {
    final size = file.lengthSync();
    if (size >= expectedSize) {
      needsExtraction = false;
    } else {
      print('Main: Corrupt kernel detected ($size bytes), re-extracting...');
      await file.delete();
    }
  }

  if (needsExtraction) {
    print('Main: Extracting JPL kernel to local storage...');
    final byteData = await rootBundle.load('assets/kernels/de440s.bsp');
    final bytes = TransferableTypedData.fromList([
      byteData.buffer
          .asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
    ]);
    // The 32 MB write runs off the UI isolate; a temp file keeps it atomic.
    await Isolate.run(() {
      final tempFile = File('$path.tmp')
        ..writeAsBytesSync(bytes.materialize().asUint8List(), flush: true);
      tempFile.renameSync(path);
    });
    print('Main: Extraction complete.');
  }

  return path;
}
