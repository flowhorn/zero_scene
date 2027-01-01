import 'dart:io';
import 'package:crypto/crypto.dart';
import 'src/bench.dart';

const sizes = [100, 300, 1000, 3000, 10000, 30000, 100000];
// Native uses the Dart packet path. Metal runs without a Dart VM.
const controls = ['flutter', 'dart', 'native', 'metal'];
const batches = ['fixed', 'bulk', 'replay'];

String checkImage(File file, int count) {
  final bytes = file.readAsBytesSync();
  if (bytes.length != 1600 * 1000 * 4) {
    throw StateError('Incorrect grid size in ${file.path}');
  }
  // Each 4x4 cell holds a triangle with 3, 2, 1, 0 red samples per row.
  for (var y = 0; y < 1000; y++) {
    final cells = (count - y ~/ 4 * 400).clamp(0, 400);
    for (var x = 0; x < 1600; x++) {
      final expected = x < cells * 4 && x % 4 + y % 4 < 3 ? 255 : 0;
      if (bytes[4 * (y * 1600 + x)] != expected) {
        throw StateError('Incorrect triangle at ($x,$y) in ${file.path}');
      }
    }
  }
  return sha256.convert(bytes).toString();
}

Future<List<Row>> sample(
  String name,
  List<String> command,
  Directory tmp,
  Row checks,
) async {
  final prefix = '${tmp.path}/$name';
  final log = await run(command, env: {'DRAW_CAPTURE': prefix});
  final rows = records(log, 'DRAWS ');
  if (!same.equals(rows.map((r) => r['draws']).toList(), sizes)) {
    throw StateError('Incomplete $name benchmark');
  }
  for (final row in rows) {
    final count = row['draws'] as int;
    final file = File('$prefix-$count.rgba');
    final digest = checkImage(file, count);
    file.deleteSync();
    final check = {
      'sha256': digest,
      'frames': row['frames'],
      'warmup': row['warmup'],
    };
    final samples = (row['samples'] as List).cast<Row>();
    checks['$count'] ??= check;
    if (row['path'] != name ||
        row['depth'] != 3 ||
        row['elapsedUs'] <= 0 ||
        samples.length != row['frames'] ||
        !same.equals(checks['$count'], check)) {
      throw StateError('Image or workload mismatch on $name at $count');
    }
    if ((name == 'native' || batches.contains(name)) &&
        samples.any((s) => s['calls'] != 1)) {
      throw StateError('Expected one packet submission per pass');
    }
  }
  return rows;
}

void report(List<List<Row>> runs, Iterable<String> paths) {
  print(
    'draws  path     drained ms    fps   cpu ms  loop ms  packet ms  gpu ms  setup ms',
  );
  for (final (i, count) in sizes.indexed) {
    for (final name in paths) {
      final rows = runs.map((r) => r[i]).where((r) => r['path'] == name);
      final drained =
          median(rows.map<num>((row) => row['elapsedUs'] / row['frames'])) /
          1000;
      final samples = rows.map((r) => (r['samples'] as List).cast<Row>());
      String cell(num? us) =>
          (us == null ? '-' : (us / 1000).toStringAsFixed(3)).padLeft(8);
      final stats = [
        for (final key in ['cpuUs', 'loopUs', 'nativeUs', 'gpuUs'])
          cell(
            samples.every((run) => run.every((s) => s.containsKey(key)))
                ? median(
                    samples.map((run) => median(run.map<num>((s) => s[key]))),
                  )
                : null,
          ),
        cell(
          (name == 'native' || batches.contains(name)) &&
                  rows.every((r) => r.containsKey('setupUs'))
              ? median(rows.map<num>((r) => r['setupUs']))
              : null,
        ),
      ];
      print(
        "${'$count'.padLeft(6)} ${name.padRight(7)} ${drained.toStringAsFixed(3).padLeft(9)} ${(1000 / drained).toStringAsFixed(1).padLeft(8)} ${stats.join(' ')}",
      );
    }
  }
}

Future<void> main(List<String> args) async {
  final opts = options(args, flags: ['batches']);
  if (opts.flag('build')) {
    await build(entry: 'draw_compare', target: 'draws');
    await buildNative();
    await buildNative(executable: true);
  }
  final extended = opts.flag('batches');
  final paths = {
    for (final mode in [...controls, if (extended) ...batches])
      mode: switch (mode) {
        'flutter' => [flutterBinary],
        'metal' => ['$example/build/metal_draws'],
        _ => [binary('draws', 'draw_compare'), mode],
      },
  };
  final checks = <String, dynamic>{};
  final runs = <List<Row>>[];
  await withSandbox('draws', (tmp) async {
    for (final order in launchOrders(paths.keys.toList())) {
      print(order.join(' '));
      for (final name in order) {
        runs.add(await sample(name, paths[name]!, tmp, checks));
      }
    }
  });
  save(extended ? 'draws-batches.json' : 'draws-four.json', {
    'checks': checks,
    'runs': runs,
  });
  report(runs, paths.keys);
}
