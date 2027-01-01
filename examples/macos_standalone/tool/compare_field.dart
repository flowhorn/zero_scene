import 'src/bench.dart';

Future<void> main(List<String> args) async {
  final opts = options(args, flags: ['city']);
  if (opts.flag('build')) await build(entry: 'field_compare', target: 'field');
  final direct = binary('field', 'field_compare');
  final paths = {
    'Flutter GPU / Dart': [flutterBinary],
    'Direct Metal / Dart': [direct, '--cpu'],
    'Direct Metal / compute': [direct],
  };
  if (opts.flag('city')) {
    for (final entry in paths.entries) {
      print(entry.key);
      await run(entry.value, env: {'SCENE_CITY': '1'}, log: true);
    }
    return;
  }
  final times = {for (final label in paths.keys) label: <int>[]};
  final pattern = RegExp(r'FIELD (\d+) candidates, (\d+) frames, (\d+) us');
  for (final order in launchOrders(paths.keys.toList())) {
    for (final label in order) {
      final log = await run(paths[label]!);
      final match = pattern.firstMatch(log);
      if (match == null || match[1] != '4000000' || match[2] != '120') {
        throw StateError('Unexpected workload for $label\n$log');
      }
      times[label]!.add(int.parse(match[3]!));
      print('$label ${match[0]}');
    }
  }
  save('field_times_us.json', times);
  times.forEach((label, runs) {
    final seconds = median(runs) / 1e6;
    print(
      '$label ${(seconds * 1000).toStringAsFixed(1)} ms per batch, ${(120 / seconds).toStringAsFixed(1)} frames/s',
    );
  });
}
