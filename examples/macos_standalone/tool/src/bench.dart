import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:args/args.dart';
import 'package:collection/collection.dart';

typedef Row = Map<String, dynamic>;
const same = DeepCollectionEquality();
const flutter = 'flutter_gpu', metal = 'metal';
const backends = [flutter, metal];
final example = File.fromUri(Platform.script).parent.parent.path;
final control = '${Directory(example).parent.path}/stress_bench';
final contents =
    '$control/build/macos/Build/Products/Release/stress_bench.app/Contents';
final flutterBinary = '$contents/MacOS/stress_bench';
String binary(String target, [String main = 'benchmark']) =>
    '$example/build/$target/bundle/bin/$main';

ArgResults options(
  List<String> args, {
  List<String> flags = const [],
  Map<String, String?> values = const {},
}) {
  final parser = ArgParser()
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Show this help.')
    ..addFlag(
      'build',
      defaultsTo: true,
      help:
          'Build fresh binaries. Use --no-build to reuse the current release builds.',
    );
  const help = {
    'batches': 'Include fixed-state, bulk generation and static replay.',
    'city': 'Fly through the city for 16 seconds per path.',
    'resume': 'Resume complete rounds with --no-build.',
    'rounds': 'Number of optimization rounds.',
    'runs': 'Number of runs per backend.',
    'report':
        'Summarize an existing JSON file without building or running apps.',
  };
  for (final flag in flags) {
    parser.addFlag(flag, negatable: false, help: help[flag]);
  }
  values.forEach(
    (name, initial) =>
        parser.addOption(name, defaultsTo: initial, help: help[name]),
  );
  try {
    final result = parser.parse(args);
    if (result.rest.isNotEmpty) {
      throw FormatException('Unexpected arguments ${result.rest}');
    }
    if (result.flag('help')) {
      print(parser.usage);
      exit(0);
    }
    return result;
  } on FormatException catch (error) {
    stderr.writeln('${error.message}\n${parser.usage}');
    exit(64);
  }
}

int positive(ArgResults args, String name) {
  final value = int.tryParse(args.option(name)!);
  if (value == null || value < 1) {
    throw ArgumentError('--$name requires a positive integer');
  }
  return value;
}

Future<String> run(
  List<String> command, {
  String? cwd,
  Map<String, String> env = const {},
  void Function(String)? onLine,
  bool log = false,
  Duration? timeout,
}) async {
  final process = await Process.start(
    command.first,
    command.sublist(1),
    workingDirectory: cwd ?? example,
    environment: env,
  );
  final err = process.stderr.forEach(stderr.add);
  final text = StringBuffer();
  final output = process.stdout
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .forEach((line) {
        if (log) stderr.writeln(line);
        if (onLine == null) {
          text.writeln(line);
        } else {
          onLine(line);
        }
      });
  final status = timeout == null
      ? process.exitCode
      : process.exitCode.timeout(
          timeout,
          onTimeout: () {
            process.kill(ProcessSignal.sigkill);
            throw StateError('Timed out running ${command.first}');
          },
        );
  await Future.wait([
    output,
    err,
    status.then((code) {
      if (code != 0) {
        throw ProcessException(
          command.first,
          command.sublist(1),
          text.toString(),
          code,
        );
      }
    }),
  ]);
  return text.toString();
}

Future<void> build({
  String? entry,
  String target = 'bench',
  bool standalone = false,
}) async {
  if (!standalone) {
    await run(
      [
        'flutter',
        'build',
        'macos',
        '--release',
        '-t',
        'lib/${entry ?? 'metal_compare'}.dart',
      ],
      cwd: control,
      log: true,
    );
  }
  await run(['dart', 'pub', 'get'], log: true);
  await run([
    'dart',
    'build',
    'cli',
    '-t',
    'bin/${entry ?? 'benchmark'}.dart',
    '-o',
    'build/$target',
  ], log: true);
}

Future<void> buildNative({bool executable = false}) async {
  await run([
    'xcrun',
    'clang++',
    '-std=c++17',
    '-fobjc-arc',
    if (!executable) '-dynamiclib',
    '-O3',
    '-framework',
    'Foundation',
    '-framework',
    'Metal',
    executable
        ? 'native/draw_compare.mm'
        : '../../packages/scene_metal/native/command_stream.mm',
    '-o',
    executable ? 'build/metal_draws' : 'build/command_stream.dylib',
  ], log: true);
}

// Captures must stay inside the sandbox of the Flutter control app.
Future<void> withSandbox(
  String prefix,
  Future<void> Function(Directory) body,
) async {
  final id = (await run([
    'plutil',
    '-extract',
    'CFBundleIdentifier',
    'raw',
    '-o',
    '-',
    '$contents/Info.plist',
  ])).trim();
  final scratch = Directory(
    '${Platform.environment['HOME']}/Library/Containers/$id/Data/tmp',
  );
  if (!scratch.existsSync()) {
    await run([flutterBinary], cwd: control);
  }
  final tmp = scratch.createTempSync('$prefix-');
  try {
    await body(tmp);
  } finally {
    tmp.deleteSync(recursive: true);
  }
}

void save(String file, Object data) {
  File(
    '$example/build/$file',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(data)}\n');
}

List<Row> readRuns(String path) =>
    (jsonDecode(File(path).readAsStringSync()) as List).cast<Row>();

List<Row> records(String log, String marker) => [
  for (final line in const LineSplitter().convert(log))
    if (line.contains(marker))
      jsonDecode(line.substring(line.indexOf(marker) + marker.length)) as Row,
];

double median(Iterable<num> values) {
  final ordered = values.sorted((a, b) => a.compareTo(b));
  if (ordered.isEmpty) throw StateError('No measurements');
  return (ordered[(ordered.length - 1) ~/ 2] + ordered[ordered.length ~/ 2]) /
      2;
}

double rate(Row row) => row['samples'] * 1e6 / row['wallUs'];
String fps(Iterable<Row> rows) => median(rows.map(rate)).toStringAsFixed(1);
String ms(
  Iterable<Row> rows,
  String key, {
  String percentile = 'p50',
  int digits = 3,
}) {
  final value = median(rows.map<num>((row) => row[key][percentile]));
  return (value / 1000).toStringAsFixed(digits);
}

const work = [
  'scenario',
  'width',
  'height',
  'warmup',
  'samples',
  'depth',
  'draws',
  'vertices',
];
void compareWork(Row a, Row b, Iterable<String> keys) {
  for (final key in keys) {
    if (!a.containsKey(key) ||
        !b.containsKey(key) ||
        !same.equals(a[key], b[key])) {
      throw StateError(
        "${a['scenario']} differs in $key (expected ${a[key]}, got ${b[key]})",
      );
    }
  }
}

List<Row> rowsOf(Row run) => (run['rows'] as List).cast<Row>();
void validate(List<Row> runs) {
  final reference = rowsOf(runs.first);
  for (final trial in runs) {
    final rows = rowsOf(trial);
    if (rows.length != reference.length) {
      throw StateError('Incomplete workload');
    }
    for (final (i, row) in rows.indexed) {
      compareWork(reference[i], row, work);
    }
  }
}

Future<Row> offscreen(
  String backend, {
  List<String> args = const [],
  Map<String, String> env = const {},
  int expected = 6,
  String target = 'bench',
  bool city = false,
}) async {
  final rows = <Row>[];
  double? first;
  final clock = Stopwatch()..start();
  await run(
    [backend == flutter ? flutterBinary : binary(target), ...args],
    cwd: backend == flutter ? control : example,
    env: env,
    timeout: city ? const Duration(seconds: 120) : null,
    onLine: (line) {
      if (line.startsWith('OFFSCREEN_READY')) {
        first = clock.elapsedMicroseconds / 1000;
      } else if (line.startsWith('OFFSCREEN_JSON ')) {
        final row = jsonDecode(line.substring('OFFSCREEN_JSON '.length)) as Row;
        if (row['backend'] != backend ||
            backend == metal && !row.containsKey('gpuUs')) {
          throw StateError('Unexpected $backend data');
        }
        rows.add(row);
      } else {
        stderr.writeln(line);
      }
    },
  );
  if (rows.length != expected || (!city && first == null)) {
    throw StateError('Incomplete $backend run');
  }
  return {'backend': backend, 'first_ms': first, 'rows': rows};
}

// A balanced Latin square. For odd sizes include the reverse of each row.
List<List<String>> launchOrders(List<String> paths) {
  final n = paths.length;
  final orders = [
    for (var i = 0; i < n; i++)
      [
        for (var j = 0; j < n; j++)
          paths[(i + (j.isOdd ? (j + 1) ~/ 2 : -(j ~/ 2))) % n],
      ],
  ];
  return [
    ...orders,
    if (n.isOdd)
      for (final row in orders) row.reversed.toList()
    else
      ...orders.reversed,
  ];
}

Uint32List capture(File file, int pixels) {
  final bytes = file.readAsBytesSync();
  if (pixels < 1 || bytes.length != pixels * 4) {
    throw StateError('Incorrect capture size in ${file.path}');
  }
  final words = Uint32List.sublistView(bytes);
  if (words.every((x) => x == words.first)) {
    throw StateError('Empty capture in ${file.path}');
  }
  return words;
}
