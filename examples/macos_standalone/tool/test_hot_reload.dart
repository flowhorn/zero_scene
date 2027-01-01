// Opt-in Apple Silicon test. Exercise a local path dependency in a temporary app.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  final example = File.fromUri(Platform.script).parent.parent;
  final root = example.parent.createTempSync('reload-');
  final manual = args.contains('--manual');
  try {
    void copy(String from, String to) {
      final result = Process.runSync('cp', [
        '-R',
        '${example.path}/$from',
        '${root.path}/$to',
      ]);
      if (result.exitCode != 0) throw StateError(result.stderr);
    }

    void spec(String from, String to, String key, String replacement) {
      final text = File(
        '${example.path}/$from/pubspec.yaml',
      ).readAsStringSync();
      File(
        '${root.path}/$to/pubspec.yaml',
      ).writeAsStringSync(text.replaceAll(key, replacement));
    }

    Directory('${root.path}/tool').createSync();
    copy('bin', 'bin');
    copy('tool/Info.plist', 'tool/Info.plist');
    Directory('${root.path}/stress_scenes').createSync();
    copy('../stress_scenes/lib', 'stress_scenes/lib');
    spec(
      '../stress_scenes',
      'stress_scenes',
      'path: ../../',
      'path: ../../../',
    );
    spec('.', '.', '../stress_scenes', 'stress_scenes');
    final pub = await Process.run('dart', [
      'pub',
      'get',
      '--offline',
    ], workingDirectory: root.path);
    if (pub.exitCode != 0) throw StateError(pub.stderr);
    final cache = Directory('${example.path}/.dart_tool/flutter_zero')
      ..createSync(recursive: true);
    Link('${root.path}/.dart_tool/flutter_zero').createSync(cache.path);
    final source = File('${root.path}/stress_scenes/lib/orrery.dart');
    final code = source.readAsStringSync().replaceFirst(
      '  void animate(double seconds) {',
      r'''
  int ticks = 0;
  void animate(double seconds) {
    if (++ticks % 20 == 0) print('original $ticks ${identityHashCode(this)}');''',
    );
    source.writeAsStringSync(code);
    final app = await Process.start('dart', [
      'run',
      'bin/main.dart',
      '--hot',
      if (manual) '--no-watch',
      '--frames=2400',
    ], workingDirectory: root.path);
    final errors = app.stderr.forEach(stderr.add);
    final lines = StreamIterator(
      app.stdout.transform(utf8.decoder).transform(const LineSplitter()),
    );
    Future<Match> expect(String pattern, {int seconds = 30}) async {
      final regex = RegExp(pattern);
      final clock = Stopwatch()..start();
      while (await lines.moveNext().timeout(
        Duration(seconds: seconds) - clock.elapsed,
      )) {
        print(lines.current);
        final match = regex.firstMatch(lines.current);
        if (match != null) return match;
      }
      throw StateError('App exited before $pattern');
    }

    try {
      await expect('Hot reload ready', seconds: 180);
      final before = await expect(r'original (\d+) (\d+)');
      source.writeAsStringSync('$code\ninvalid code !!!!\n');
      if (manual) app.stdin.write('r');
      await expect('Compilation failed');
      await expect('original ');
      File('${source.path}.tmp')
        ..writeAsStringSync(code.replaceAll('original', 'changed'))
        ..renameSync(source.path);
      if (manual) app.stdin.write('r');
      await expect('Reloaded in');
      final after = await expect(r'changed (\d+) (\d+)');
      if (before[2] != after[2] ||
          int.parse(after[1]!) <= int.parse(before[1]!)) {
        throw StateError('Reload lost the running model');
      }
      if (manual) {
        app.stdin.write('R');
        await expect('Hot reload ready', seconds: 90);
        await expect('changed 20 ');
      }
    } finally {
      app.stdin.write('q');
      await lines.cancel();
      final status = await app.exitCode.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          app.kill();
          return app.exitCode;
        },
      );
      await errors;
      if (status != 0) throw StateError('Debug runner exited with $status');
    }
  } finally {
    root.deleteSync(recursive: true);
  }
}
