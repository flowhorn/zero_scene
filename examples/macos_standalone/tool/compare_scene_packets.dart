import 'dart:io';
import 'dart:typed_data';

import 'src/bench.dart';
import 'src/images.dart';

const general = ['metal', 'packets', 'flutter'];
const terrainModes = [...general, 'fixed', 'bulk', 'replay', 'merged'];

void validateCoverage(List<Row> rows, String mode, bool terrain) {
  for (final row in rows) {
    if (terrain &&
        row['draws'] != (mode == 'merged' ? 3 : 32769) * row['samples']) {
      throw StateError('Unexpected tile count on $mode');
    }
    if (mode == 'flutter') continue;
    final metrics = row['metrics'];
    final draws =
        metrics['directDraws']['p50'] + metrics['indexedDraws']['p50'];
    final packets = mode == 'packets' ? draws : 0;
    final batched = const ['fixed', 'bulk', 'replay'].contains(mode)
        ? 32768
        : 0;
    if (row['draws'] != draws * row['samples'] ||
        metrics['packetDraws']['p50'] != packets ||
        metrics['batchDraws']['p50'] != batched) {
      throw StateError("Incorrect draw coverage on $mode / ${row['scenario']}");
    }
  }
}

Future<Row> measure(
  String mode,
  bool terrain,
  Directory tmp,
  Map<String, Uint32List> reference,
) async {
  final control = mode == 'flutter';
  final run = await offscreen(
    control ? flutter : metal,
    args: [
      if (!control && terrain) '--terrain',
      if (mode == 'packets') '--packets',
      if (!general.contains(mode)) '--tiles=$mode',
    ],
    env: {
      'SCENE_BENCH_CAPTURE': tmp.path,
      'SCENE_INSTANCED_CITY': '0',
      'SCENE_TERRAIN': terrain ? '1' : '0',
    },
    expected: terrain ? 1 : 6,
  );
  final rows = rowsOf(run);
  validateCoverage(rows, mode, terrain);
  return {'mode': mode, ...run, 'captures': checkImages(tmp, rows, reference)};
}

void show(List<Row> runs) {
  for (final terrain in [false, true]) {
    final group = runs.where((r) => r['terrain'] == terrain);
    if (group.isEmpty) continue;
    for (final run in group) {
      validateCoverage(rowsOf(run), run['mode'], terrain);
    }
    print(
      'scenario mode fps cpu_ms gpu_ms passes_ms direct indexed max_direct packet_calls',
    );
    for (final (index, scene) in rowsOf(group.first).indexed) {
      for (final mode in terrain ? terrainModes : general) {
        final rows = group
            .where((r) => r['mode'] == mode)
            .map((r) => rowsOf(r)[index]);
        if (rows.isEmpty) continue;
        final gpu = mode == 'flutter' ? '-' : ms(rows, 'gpuUs');
        double metric(String key) =>
            median(rows.map<num>((row) => row['metrics'][key]['p50']));
        final stats = [
          (metric('passesUs') / 1000).toStringAsFixed(3),
          for (final key in [
            'directDraws',
            'indexedDraws',
            'maxDirectPerPass',
            'packetCalls',
          ])
            if (rows.first['metrics'].containsKey(key)) metric(key),
        ];
        print(
          "${scene['scenario']} $mode ${fps(rows)} ${ms(rows, 'cpuUs')} $gpu ${stats.join(' ')}",
        );
      }
    }
  }
}

Future<void> main(List<String> args) async {
  final opts = options(args, values: {'report': null});
  final report = opts.option('report');
  if (report != null) return show(readRuns(report));
  if (opts.flag('build')) {
    await build();
    await buildNative();
  }
  final runs = <Row>[];
  final reference = <String, Uint32List>{};
  for (final terrain in [false, true]) {
    final orders = terrain
        ? launchOrders(terrainModes).take(terrainModes.length)
        : launchOrders(general);
    List<Row>? baseline;
    for (final (trial, order) in orders.indexed) {
      for (final mode in order) {
        print("${terrain ? 'terrain' : 'general'} ${trial + 1} $mode");
        await withSandbox('packets', (tmp) async {
          final run = await measure(mode, terrain, tmp, reference);
          final rows = rowsOf(run);
          final first = baseline ??= rows;
          for (final (i, row) in rows.indexed) {
            compareWork(
              first[i],
              row,
              work.where((key) => mode != 'merged' || key != 'draws'),
            );
          }
          runs.add({'terrain': terrain, 'round': trial + 1, ...run});
          save('scene-packets.json', runs);
        });
      }
    }
  }
  show(runs);
}
