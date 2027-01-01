import 'src/bench.dart';

Future<void> main(List<String> args) async {
  if (options(args).flag('build')) {
    await build(target: 'meshlets', entry: 'meshlet_bench', standalone: true);
  }
  final output = await run([binary('meshlets', 'meshlet_bench')]);
  final rows = records(output, 'MESHLET ');
  for (final line in output.split('\n')) {
    if (!line.startsWith('MESHLET ') && line.isNotEmpty) print(line);
  }
  if (rows.length != 9) throw StateError('Expected three trials per mode');
  save('meshlets.json', rows);
  print('| Mode | Frames/s | CPU p50 | GPU p50 | GPU p95 |');
  print('| --- | ---: | ---: | ---: | ---: |');
  for (final mode in ['direct', 'objects', 'meshlets']) {
    final runs = rows.where((r) => r['mode'] == mode);
    print(
      '| $mode | ${fps(runs)} | ${ms(runs, "cpuUs")} ms | ${ms(runs, "gpuUs")} ms | ${ms(runs, "gpuUs", percentile: "p95")} ms |',
    );
  }
}
