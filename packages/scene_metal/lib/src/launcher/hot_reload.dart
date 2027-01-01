import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

typedef _Stamp = (int, DateTime, DateTime)?;

_Stamp _stamp(String uri) {
  final info = File.fromUri(Uri.parse(uri)).statSync();
  return info.type == FileSystemEntityType.notFound
      ? null
      : (info.size, info.modified, info.changed);
}

/// Only poll local files reported by the front end, including path packages.
class Sources {
  Sources({String? cache})
    : cache =
          cache ??
          Platform.environment['PUB_CACHE'] ??
          '${Platform.environment['HOME']}/.pub-cache';
  final String cache;
  final files = <String, _Stamp>{};

  void add(String uri) {
    final path = Uri.parse(uri).toFilePath();
    if (path.endsWith('.dart') && !p.isWithin(cache, path)) {
      files.putIfAbsent(uri, () => _stamp(uri));
    }
  }

  Set<String> changes() {
    final changed = <String>{};
    files.updateAll((uri, previous) {
      final next = _stamp(uri);
      if (previous != next) changed.add(uri);
      return next;
    });
    return changed;
  }
}

/// Batch rapid edits until one quiet interval, or flush on manual reload.
class Watcher {
  Watcher(this.changes);
  final Set<String> Function() changes;
  var _pending = <String>{};
  Set<String> poll({bool force = false}) {
    final edits = changes();
    _pending.addAll(edits);
    if (edits.isNotEmpty && !force) return {};
    final result = _pending;
    _pending = {};
    return result;
  }
}

class Compiler {
  Compiler(this.send, Stream<String> output) : _lines = StreamIterator(output);
  final void Function(String) send;
  final StreamIterator<String> _lines;
  final sources = Sources();
  final pending = <String>{};

  Future<void> close() => _lines.cancel();

  Future<bool> compile([Set<String>? edits]) async {
    if (edits == null) {
      send('compile ${File('bin/main.dart').absolute.uri}');
    } else {
      pending.addAll(edits);
      final key =
          'delta-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
      send(['recompile $key', ...(pending.toList()..sort()), key].join('\n'));
    }
    String? boundary;
    while (await _lines.moveNext()) {
      final line = _lines.current;
      if (line.startsWith('result ')) {
        boundary = line.split(' ')[1];
      } else if (boundary != null && line.startsWith('$boundary ')) {
        return line.split(' ').last == '0';
      } else if (line.startsWith('+file:')) {
        sources.add(line.substring(1));
      } else if (line.startsWith('-file:')) {
        sources.files.remove(line.substring(1));
      } else if (line != boundary) {
        print(line);
      }
    }
    throw StateError('Flutter Zero compiler exited unexpectedly.');
  }

  void accept() {
    send('accept');
    pending.clear();
  }

  Future<void> _reject() async {
    send('reject');
    String? boundary;
    while (await _lines.moveNext()) {
      final line = _lines.current;
      if (line.startsWith('result ')) {
        boundary = line.split(' ')[1];
      } else if (line.trim() == boundary) {
        return;
      }
    }
    throw StateError('Could not roll back the incremental compiler.');
  }

  Future<void> reload(
    Set<String> edits,
    Future<Map<String, dynamic>> Function() apply,
  ) async {
    final clock = Stopwatch()..start();
    if (!await compile(edits)) {
      await _reject();
      print('Compilation failed. Keeping the last working code.');
      return;
    }
    final report = await apply();
    if (report['success'] != true) {
      await _reject();
      print("Reload rejected. ${report['notices'] ?? ''} Press R to restart.");
      return;
    }
    accept();
    print('Reloaded in ${clock.elapsedMilliseconds} ms.');
  }
}

Stream<String> _lines(Stream<List<int>> stream) =>
    stream.transform(utf8.decoder).transform(const LineSplitter());

Future<Map<String, dynamic>> _rpc(
  Uri service,
  String method, [
  Map<String, String>? params,
]) async {
  final client = HttpClient()..findProxy = (_) => 'DIRECT';
  const limit = Duration(seconds: 10);
  try {
    final request = await client
        .getUrl(service.resolve(method).replace(queryParameters: params))
        .timeout(limit);
    request.followRedirects = false;
    final response = await request.close().timeout(limit);
    final reply = jsonDecode(
      await response.transform(utf8.decoder).join().timeout(limit),
    );
    if (reply['error'] != null) throw StateError(reply['error']['message']);
    return reply['result'];
  } on IOException {
    throw StateError('Local VM service request failed for $method');
  } finally {
    client.close(force: true);
  }
}

Future<void> _stop(Process process) async {
  process.kill();
  await process.exitCode.timeout(
    const Duration(seconds: 3),
    onTimeout: () {
      process.kill(ProcessSignal.sigkill);
      return process.exitCode;
    },
  );
}

// Returning null requests a fresh compiler and a fresh application.
Future<int?> _session(
  Process app,
  Compiler compiler,
  File delta,
  bool watch,
  Queue<int> keys,
) async {
  final ready = Completer<Uri?>();
  final address = RegExp(r'http://127\.0\.0\.1:[0-9]+/[a-zA-Z0-9_=-]+/');
  void relay(String line) {
    final match = address.firstMatch(line);
    if (match == null) {
      print(line);
    } else if (!ready.isCompleted) {
      // Never print the local service capability.
      ready.complete(Uri.parse(match[0]!));
    }
  }

  final streams = Future.wait([
    _lines(app.stdout).forEach(relay),
    _lines(app.stderr).forEach(relay),
  ]);
  int? status;
  unawaited(
    app.exitCode.then((code) {
      status = code;
      if (!ready.isCompleted) ready.complete(null);
    }),
  );
  final clock = Stopwatch()..start();
  try {
    final service = await ready.future.timeout(const Duration(seconds: 30));
    if (service == null) return status;
    String? isolate;
    while (isolate == null) {
      if (status != null) return status;
      final isolates = (await _rpc(service, 'getVM'))['isolates'] as List;
      if (isolates.isNotEmpty) {
        isolate = isolates.first['id'];
      } else {
        if (clock.elapsed.inSeconds >= 30) {
          throw StateError('No running app isolate.');
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
    final params = {
      'isolateId': isolate,
      'rootLibUri': delta.absolute.uri.toString(),
    };
    final watcher = Watcher(compiler.sources.changes);
    final mode = watch ? 'watching local Dart files' : 'manual mode';
    print('Hot reload ready ($mode). r reload • R restart • q quit');
    while (status == null) {
      if (keys.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
      if (status != null) break;
      final key = keys.isEmpty ? '' : String.fromCharCode(keys.removeFirst());
      if (key == 'q') return 0;
      if (key == 'R') return null;
      final manual = key == 'r';
      if (watch || manual) {
        final edits = watcher.poll(force: manual);
        if (edits.isNotEmpty || (manual && compiler.pending.isNotEmpty)) {
          await compiler.reload(
            edits,
            () => _rpc(service, 'reloadSources', params),
          );
        } else if (manual) {
          print('No Dart changes.');
        }
      }
    }
    return status;
  } finally {
    if (status == null) await _stop(app);
    await streams;
  }
}

Future<int> runHot(
  String cache,
  String native,
  String binary,
  List<String> args,
) async {
  final watch = !args.remove('--no-watch');
  final assets = p.join(
    p.dirname(p.dirname(binary)),
    'Resources',
    'flutter_assets',
  );
  File('$cache/vm_isolate_snapshot.bin').copySync('$assets/vm_snapshot_data');
  File('$cache/isolate_snapshot.bin').copySync('$assets/isolate_snapshot_data');
  final delta = File('${p.dirname(native)}/delta.dill');
  final keys = Queue<int>();
  final terminal = stdin.hasTerminal;
  final echo = terminal && stdin.echoMode, line = terminal && stdin.lineMode;
  final keyboard = stdin.listen(keys.addAll);
  final interrupt = ProcessSignal.sigint.watch().listen((_) {
    keys.addFirst('q'.codeUnitAt(0));
  });
  try {
    if (terminal) {
      stdin
        ..echoMode = false
        ..lineMode = false;
    }
    while (true) {
      print('Compiling the debug app…');
      final frontend = await Process.start('$cache/dartaotruntime', [
        '$cache/frontend_server_aot.dart.snapshot',
        '--sdk-root',
        '$cache/flutter_patched_sdk/',
        '--target=flutter',
        '--incremental',
        '--no-link-platform',
        '--packages',
        '.dart_tool/package_config.json',
        '--native-assets',
        native,
        '--output-dill',
        '$assets/kernel_blob.bin',
        '--output-incremental-dill',
        delta.path,
      ]);
      final errors = frontend.stderr.forEach(stderr.add);
      final compiler = Compiler(
        frontend.stdin.writeln,
        _lines(frontend.stdout),
      );
      try {
        if (!await compiler.compile()) return 1;
        compiler.accept();
        final app = await Process.start(binary, args);
        unawaited(app.stdin.close());
        final result = await _session(app, compiler, delta, watch, keys);
        if (result != null) return result;
      } finally {
        await compiler.close();
        await _stop(frontend);
        await errors;
      }
    }
  } finally {
    if (terminal) {
      stdin
        ..lineMode = line
        ..echoMode = echo;
    }
    await interrupt.cancel();
    await keyboard.cancel();
  }
}
