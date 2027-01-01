import 'src/bench.dart';

const draws = {
  'packed': 1,
  'ids': 1,
  'lod': 3,
  'hiz': 4,
  'lodFirst': 3,
  'temporal': 6,
};

Future<void> main(List<String> args) async {
  if (options(args).flag('build')) {
    await build(target: 'visibility', standalone: true);
  }
  final rows = <Row>[];
  // A single balanced square covers all six positions and predecessor pairs.
  final orders = launchOrders(draws.keys.toList()).take(draws.length);
  for (final (trial, order) in orders.indexed) {
    for (final mode in order) {
      final run = await offscreen(
        metal,
        target: 'visibility',
        expected: 1,
        city: true,
        args: ['--city-gpu', '--visibility=$mode'],
      );
      final row = rowsOf(run).single;
      if (row['scenario'] != 'city_gpu' ||
          row['visibility'] != mode ||
          row['indirectDraws'] != draws[mode]! * row['samples']) {
        throw StateError('Unexpected visibility workload for $mode');
      }
      if (rows.isNotEmpty) {
        compareWork(rows.first, row, [
          'width',
          'height',
          'samples',
          'warmup',
          'lots',
          'depth',
        ]);
      }
      rows.add({...row, 'trial': trial + 1});
      print("${trial + 1}  $mode  ${row['wallUs']} us");
    }
  }
  save('visibility.json', rows);
  print(
    '| Visibility | FPS | CPU p50 | GPU sum p50 | GPU sum p95 | Completion p50 |',
  );
  print('| --- | ---: | ---: | ---: | ---: | ---: |');
  for (final mode in draws.keys) {
    final runs = rows.where((row) => row['visibility'] == mode);
    print(
      "| $mode | ${fps(runs)} | ${ms(runs, 'cpuUs')} ms | ${ms(runs, 'gpuUs')} ms | ${ms(runs, 'gpuUs', percentile: 'p95')} ms | ${ms(runs, 'latencyUs')} ms |",
    );
  }
}
