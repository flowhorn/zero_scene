import 'dart:io';
import 'src/bench.dart';

void report(List<Row> runs) {
  validate(runs);
  print(
    '| Scene | Backend | Frames/s | CPU p50 | Frame p50 | Frame p95 | Frame p99 | GPU sum p50 |',
  );
  print('|---|---|---:|---:|---:|---:|---:|---:|');
  for (final (i, scene) in rowsOf(runs.first).indexed) {
    for (final backend in backends) {
      final rows = runs
          .where((r) => r['backend'] == backend)
          .map((r) => rowsOf(r)[i]);
      String time(String key, [String percentile = 'p50']) =>
          ms(rows, key, percentile: percentile, digits: 2);
      final gpu = backend == metal ? time('gpuUs') : '—';
      print(
        "| ${scene['scenario']} | $backend | ${fps(rows)} | ${time('cpuUs')} | ${time('latencyUs')} | ${time('latencyUs', 'p95')} | ${time('latencyUs', 'p99')} | $gpu |",
      );
    }
  }
  print('');
  for (final backend in backends) {
    final trials = runs.where((r) => r['backend'] == backend);
    final start = median(trials.map<num>((r) => r['first_ms']));
    final rss =
        median(trials.map<num>((r) => rowsOf(r).last['peakRss'])) / (1 << 20);
    print(
      '- $backend reached the first completed frame in ${start.round()} ms and peaked at ${rss.round()} MiB RSS.',
    );
  }
}

Future<void> main(List<String> args) async {
  final opts = options(args, values: {'runs': '4'});
  final count = positive(opts, 'runs');
  if (opts.flag('build')) await build();
  final runs = <Row>[];
  for (var i = 0; i < count; i++) {
    for (final backend in i.isEven ? backends : backends.reversed) {
      stderr.writeln('Run ${i + 1}/$count $backend');
      runs.add(await offscreen(backend));
      save('comparison.json', runs);
    }
  }
  report(runs);
}
