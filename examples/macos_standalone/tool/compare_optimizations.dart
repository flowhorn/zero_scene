import 'dart:io';
import 'dart:typed_data';

import 'src/bench.dart';
import 'src/images.dart';

const modes = [
  'none',
  'qos',
  'memoryless',
  'fences',
  'mapped',
  'bindings',
  'all',
  'flutter',
];
const shifts = [0, 4, 2, 6, 1, 5, 3, 7];
List<String> schedule(int round) => launchOrders(modes)[shifts[round % 8]];

Map<int, double> rates(List<Row> runs, int index, String mode) => {
  for (final run in runs)
    if (run['mode'] == mode) run['round'] as int: rate(rowsOf(run)[index]),
};

(double, int) pairedChange(Map<int, num> control, Map<int, num> candidate) {
  if (control.isEmpty ||
      !same.equals(control.keys.toSet(), candidate.keys.toSet())) {
    throw StateError('Compare complete rounds only');
  }
  final ratios = control.keys.map((i) => candidate[i]! / control[i]!);
  return ((median(ratios) - 1) * 100, ratios.where((x) => x > 1).length);
}

void show(List<Row> runs) {
  validate(runs);
  final scenes = rowsOf(runs.first);
  void header(List<String> labels) {
    print("| Scene | ${labels.join(' | ')} |");
    print("|---|${'---:|' * labels.length}");
  }

  header(modes);
  for (final (i, scene) in scenes.indexed) {
    final values = modes.map(
      (mode) => median(rates(runs, i, mode).values).toStringAsFixed(1),
    );
    print("| ${scene['scenario']} | ${values.join(' | ')} |");
  }
  print('Median FPS change within rounds vs none (wins)');
  final candidates = modes.sublist(1, modes.length - 1);
  header(candidates);
  for (final (i, scene) in scenes.indexed) {
    final control = rates(runs, i, 'none');
    final values = candidates.map((mode) {
      final (delta, wins) = pairedChange(control, rates(runs, i, mode));
      return "${delta.isNegative ? '' : '+'}${delta.toStringAsFixed(1)}% ($wins/${control.length})";
    });
    print("| ${scene['scenario']} | ${values.join(' | ')} |");
  }
  print('Median of frame p50s (none -> all)');
  for (final (i, scene) in scenes.indexed) {
    double metric(String mode, String name) => median(
      runs
          .where((r) => r['mode'] == mode)
          .map<num>((r) => rowsOf(r)[i]['metrics'][name]['p50']),
    );
    const keys = [
      'animateUs',
      'updateUs',
      'traversalUs',
      'passesUs',
      'renderUs',
      'uploadUs',
      'encoderOpenUs',
      'submitUs',
      'waitUs',
      'commits',
      'memorylessAttachments',
      'foldedFences',
      'uploadBytes',
      'mappingReuses',
      'skippedBindings',
      'offsetOnlyBindings',
    ];
    final stats = keys.map(
      (k) => "$k=${metric('none', k)}->${metric('all', k)}",
    );
    print("${scene['scenario']} ${stats.join(' ')}");
  }
}

Future<void> main(List<String> args) async {
  final opts = options(
    args,
    flags: ['resume'],
    values: {'rounds': '8', 'report': null},
  );
  final report = opts.option('report');
  if (report != null) {
    final runs = readRuns(report);
    if (runs.isEmpty || runs.length % modes.length != 0) {
      throw StateError('Report requires complete rounds');
    }
    return show(runs);
  }
  final rounds = positive(opts, 'rounds');
  if (opts.flag('resume') && opts.flag('build')) {
    throw ArgumentError('--resume requires --no-build');
  }
  if (opts.flag('build')) await build();
  const file = 'optimizations.json';
  final runs = opts.flag('resume') ? readRuns('$example/build/$file') : <Row>[];
  // Repeat incomplete rounds, including their capture validation.
  runs.length -= runs.length % modes.length;
  final reference = <String, Uint32List>{};
  for (var trial = runs.length ~/ modes.length; trial < rounds; trial++) {
    for (final mode in schedule(trial)) {
      print('Round ${trial + 1}/$rounds $mode');
      final folder = mode != 'flutter' && trial == 0
          ? Directory.systemTemp.createTempSync('scene-')
          : null;
      try {
        final result = mode == 'flutter'
            ? await offscreen(flutter)
            : await offscreen(
                metal,
                args: ['--optimizations=$mode'],
                env: {if (folder != null) 'SCENE_BENCH_CAPTURE': folder.path},
              );
        if (folder != null) {
          result['captures'] = checkImages(folder, rowsOf(result), reference);
        }
        runs.add({'mode': mode, 'round': trial + 1, ...result});
        validate(runs);
        save(file, runs);
      } finally {
        folder?.deleteSync(recursive: true);
      }
    }
    show(runs);
  }
}
