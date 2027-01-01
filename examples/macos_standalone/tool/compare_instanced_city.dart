import 'src/bench.dart';

const paths = {
  'Flutter GPU / Dart': (flutter, 'city_cpu'),
  'Direct Metal / Dart': (metal, 'city_cpu'),
  'Direct Metal / compute': (metal, 'city_gpu'),
};

void validateCity(List<Row> rows) {
  final reference = rows.firstWhere((r) => r['backend'] == flutter);
  for (final row in rows) {
    compareWork(reference, row, [
      'width',
      'height',
      'depth',
      'warmup',
      'samples',
      'lots',
      'draws',
    ]);
    if (row['scenario'] == 'city_gpu') {
      if (row['indirectDraws'] != row['samples']) {
        throw StateError('Expected one indirect city draw per frame');
      }
    } else {
      if (row['indirectDraws'] != 0 ||
          row['directInstances'].length != row['samples']) {
        throw StateError('Expected direct draws for every camera position');
      }
      compareWork(reference, row, ['directInstances', 'vertices']);
    }
  }
}

Future<void> main(List<String> args) async {
  if (options(args).flag('build')) await build();
  final rows = <Row>[];
  for (final (trial, order) in launchOrders(paths.keys.toList()).indexed) {
    for (final label in order) {
      final (backend, scenario) = paths[label]!;
      final run = await offscreen(
        backend,
        expected: 1,
        city: true,
        args: [
          if (backend == metal)
            scenario == 'city_cpu' ? '--city-cpu' : '--city-gpu',
        ],
        env: {if (backend == flutter) 'SCENE_INSTANCED_CITY': '1'},
      );
      final row = rowsOf(run).single;
      if (row['scenario'] != scenario) {
        throw StateError('Wrong workload for $label');
      }
      rows.add({...row, 'trial': trial + 1});
      print("${trial + 1}  $label  ${row['wallUs']} us");
    }
  }
  validateCity(rows);
  save('instanced_city.json', rows);
  print(
    '| Backend / culling | FPS | CPU p50 | CPU p95 | GPU sum p50 | Completion p50 |',
  );
  print('| --- | ---: | ---: | ---: | ---: | ---: |');
  paths.forEach((label, path) {
    final runs = rows.where((r) => (r['backend'], r['scenario']) == path);
    final gpu = path.$1 == metal ? "${ms(runs, 'gpuUs')} ms" : '—';
    print(
      "| $label | ${fps(runs)} | ${ms(runs, 'cpuUs')} ms | ${ms(runs, 'cpuUs', percentile: 'p95')} ms | $gpu | ${ms(runs, 'latencyUs')} ms |",
    );
  });
}
