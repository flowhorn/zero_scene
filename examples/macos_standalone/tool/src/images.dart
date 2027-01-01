import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'bench.dart';

/// Compare completed frames outside the timer. The orrery tolerates bounded
/// noise at moving edges, every other workload must match exactly.
Row checkImages(
  Directory folder,
  List<Row> rows,
  Map<String, Uint32List> reference,
) {
  final checks = <String, dynamic>{};
  for (final row in rows) {
    final key = row['scenario'] as String;
    final count = row['width'] * row['height'] as int;
    final pixels = capture(File('${folder.path}/$key.rgba'), count);
    final baseline = reference.putIfAbsent(key, () => pixels);
    if (baseline.length != count) {
      throw StateError('Capture size changed for $key');
    }
    var changed = 0, error = 0, peak = 0;
    for (var i = 0; i < count; i++) {
      final a = pixels[i], b = baseline[i];
      if (a == b) continue;
      changed++;
      for (var shift = 0; shift < 32; shift += 8) {
        final delta = (((a >> shift) & 255) - ((b >> shift) & 255)).abs();
        error += delta;
        peak = max(peak, delta);
      }
    }
    if (changed > 0 &&
        (key != 'orrery' ||
            changed * 5000 > count ||
            error * 4000 > 4 * count ||
            peak > 32)) {
      throw StateError(
        '$key differs at $changed/$count pixels, total absolute channel error $error, peak $peak',
      );
    }
    checks[key] = {
      'changedPixels': changed,
      'absoluteError': error,
      'peakError': peak,
    };
  }
  return checks;
}
