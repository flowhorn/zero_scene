import 'dart:io';
import 'src/bench.dart';

Future<void> main(List<String> args) async {
  if (options(args).flag('build')) {
    await build(entry: 'skyline_compare', target: 'skyline');
  }
  final paths = {
    'flutter': [flutterBinary],
    for (final mode in ['direct', 'loop', 'fixed', 'counted'])
      mode: [binary('skyline', 'skyline_compare'), mode],
  };
  final times = {for (final name in paths.keys) name: <num>[]};
  List<Row>? reference;
  await withSandbox('skyline', (tmp) async {
    final order = paths.keys.toList();
    for (var i = 0; i < order.length; i++) {
      for (final name in [...order.skip(i), ...order.take(i)]) {
        final log = await run(
          paths[name]!,
          env: {'SKYLINE_CAPTURE': '${tmp.path}/$name'},
        );
        final row = records(log, 'SKYLINE ').single;
        final checks = (row['checks'] as List).cast<Row>();
        reference ??= checks;
        if (row['frames'] != 180 ||
            row['path'] != (name == 'flutter' ? 'direct' : name) ||
            !same.equals(checks, reference) ||
            !same.equals(checks.map((r) => r['frame']).toList(), [
              0,
              89,
              179,
            ])) {
          throw StateError('Unexpected workload for $name');
        }
        for (final check in checks) {
          final frame = check['frame'];
          final pixels = capture(
            File('${tmp.path}/$name-$frame.rgba'),
            960 * 540,
          );
          final baseline = capture(
            File('${tmp.path}/flutter-$frame.rgba'),
            960 * 540,
          );
          if (!same.equals(pixels, baseline)) {
            throw StateError('Image mismatch at frame $frame on $name');
          }
        }
        times[name]!.add(row['us']);
        print("$name ${row['us']}");
      }
    }
  });
  save('skyline.json', {
    'frames': 180,
    'checks': reference,
    'elapsedUs': times,
  });
  times.forEach((name, runs) {
    final time = median(runs) / 180000;
    print(
      '${name.padRight(10)} ${time.toStringAsFixed(3)} ms/frame, ${(1000 / time).toStringAsFixed(1)} fps',
    );
  });
}
