import 'dart:io';
import 'package:scene_metal/src/launcher/hot_reload.dart';
import 'package:test/test.dart';

void main() {
  test(
    'track edits, atomic replacement, deletion and recreation outside the cache',
    () {
      final root = Directory.systemTemp.createTempSync('sources-');
      addTearDown(() => root.deleteSync(recursive: true));
      final file = File('${root.path}/a file.dart')..writeAsStringSync('foo');
      final uri = file.uri.toString();
      final cache = '${root.path}/cache';
      final files = Sources(cache: cache)
        ..add(uri)
        ..add(File('$cache/b.dart').uri.toString());
      expect(files.files.keys, [uri]);
      expect(files.changes(), isEmpty);
      file.writeAsStringSync('different');
      expect(files.changes(), {uri});
      final replacement = File('${root.path}/tmp')
        ..writeAsStringSync('different');
      replacement.renameSync(file.path);
      expect(files.changes(), {uri});
      file.deleteSync();
      expect(files.changes(), {uri});
      file.writeAsStringSync('fixed');
      expect(files.changes(), {uri});
      expect(files.changes(), isEmpty);
    },
  );

  test('batch quiet intervals and manual flush', () {
    final saves = <Set<String>>[
      {'a'},
      {'a', 'b'},
      {},
      {},
      {'c'},
      {'d'},
      {},
    ];
    final watcher = Watcher(() => saves.removeAt(0));
    expect(watcher.poll(), isEmpty);
    expect(watcher.poll(), isEmpty);
    expect(watcher.poll(), {'a', 'b'});
    expect(watcher.poll(), isEmpty);
    expect(watcher.poll(), isEmpty);
    expect(watcher.poll(force: true), {'c', 'd'});
    expect(watcher.poll(), isEmpty);
  });

  test(
    'compiler and VM rejections keep pending edits until acceptance',
    () async {
      final commands = <String>[];
      final compiler = Compiler(
        commands.add,
        Stream.fromIterable([
          'result a',
          'a',
          'a delta 1',
          'result b',
          'b',
          'result c',
          'c',
          'c delta 0',
          'result d',
          'd',
          'result e',
          'e',
          'e delta 0',
        ]),
      );
      addTearDown(compiler.close);
      var calls = 0;
      for (final file in ['a', 'b', 'c']) {
        await compiler.reload({
          'file:///$file.dart',
        }, () async => {'success': ++calls == 2});
      }
      expect(calls, 2);
      final lines = commands.expand((command) => command.split('\n'));
      expect(lines.where((s) => s == 'reject'), hasLength(2));
      expect(lines.where((s) => s == 'file:///a.dart'), hasLength(3));
      expect(lines.last, 'accept');
      expect(compiler.pending, isEmpty);
    },
  );
}
