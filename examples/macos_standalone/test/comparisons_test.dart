import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';

import '../tool/compare_draws.dart' as draws;
import '../tool/compare_instanced_city.dart' show validateCity;
import '../tool/compare_optimizations.dart' as opt;
import '../tool/compare_scene_packets.dart' show validateCoverage;
import '../tool/src/bench.dart';
import '../tool/src/images.dart';

void checkSchedule(
  List<String> modes,
  List<List<String>> rounds,
  int repetitions,
) {
  for (final row in rounds) {
    expect(row, unorderedEquals(modes));
  }
  for (final index in modes.asMap().keys) {
    expect(
      rounds.map((row) => row[index]),
      unorderedEquals([for (var i = 0; i < repetitions; i++) ...modes]),
    );
  }
  expect(
    [
      for (final row in rounds)
        for (var i = 1; i < row.length; i++) (row[i - 1], row[i]),
    ],
    unorderedEquals([
      for (var i = 0; i < repetitions; i++)
        for (final a in modes)
          for (final b in modes)
            if (a != b) (a, b),
    ]),
  );
}

Row row(int direct, int indexed, {int packets = 0, int batch = 0}) {
  final metrics = {
    'directDraws': direct,
    'indexedDraws': indexed,
    'packetDraws': packets,
    'batchDraws': batch,
  };
  return {
    'scenario': 'test',
    'samples': 180,
    'draws': (direct + indexed) * 180,
    'metrics': metrics.map((k, v) => MapEntry(k, {'p50': v})),
  };
}

Directory scratch() {
  final dir = Directory.systemTemp.createTempSync('captures-');
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

void main() {
  test('draw launches balance positions and predecessors', () {
    for (final modes in [
      draws.controls,
      [...draws.controls, ...draws.batches],
    ]) {
      checkSchedule(modes, launchOrders(modes), 2);
    }
  });
  test('optimization launches balance positions and predecessors', () {
    checkSchedule(opt.modes, List.generate(opt.modes.length, opt.schedule), 1);
  });
  test('pair rates by round before taking the median', () {
    final (delta, wins) = opt.pairedChange(
      {1: 20, 2: 100, 3: 50},
      {2: 80, 3: 60, 1: 40},
    );
    expect(delta, closeTo(20, 1e-8));
    expect(wins, 2);
    expect(() => opt.pairedChange({1: 10}, {2: 10}), throwsStateError);
  });
  test('bounded orrery edge noise', () {
    final dir = scratch();
    final file = File('${dir.path}/orrery.rgba');
    final reference = <String, Uint32List>{};
    final pixels = Uint8List(40000)..[0] = 128;
    Row check() {
      file.writeAsBytesSync(pixels);
      return checkImages(dir, [
        {'scenario': 'orrery', 'width': 100, 'height': 100},
      ], reference);
    }

    check();
    pixels[0]++;
    expect(check()['orrery'], {
      'changedPixels': 1,
      'absoluteError': 1,
      'peakError': 1,
    });
    pixels[0] += 50;
    expect(check, throwsStateError);
  });
  test('reject empty, truncated or changed frames', () {
    final dir = scratch();
    final file = File('${dir.path}/test.rgba');
    final reference = <String, Uint32List>{};
    final pixels = List<int>.generate(8, (i) => i);
    void check() => checkImages(dir, [
      {'scenario': 'test', 'width': 2, 'height': 1},
    ], reference);
    file.writeAsBytesSync(pixels);
    check();
    check();
    for (final bad in [Uint8List(8), Uint8List(4), pixels.reversed.toList()]) {
      file.writeAsBytesSync(bad);
      expect(check, throwsStateError);
    }
  });
  test('draw grid checks the partial row and empty cells', () {
    final file = File('${scratch().path}/grid.rgba');
    final grid = Uint8List(1600 * 1000 * 4);
    for (final i in [0, 1, 2, 1600, 1601, 3200]) {
      grid[i * 4] = 255;
    }
    file.writeAsBytesSync(grid);
    expect(draws.checkImage(file, 1), hasLength(64));
    grid[16] = 255;
    file.writeAsBytesSync(grid);
    expect(() => draws.checkImage(file, 1), throwsStateError);
  });
  test('check indexed and direct draws in the packet stream', () {
    validateCoverage([row(1, 48, packets: 49)], 'packets', false);
    expect(
      () => validateCoverage([row(1, 48, packets: 1)], 'packets', false),
      throwsStateError,
    );
  });
  test('require two tile passes and a fullscreen draw', () {
    for (final mode in draws.batches) {
      validateCoverage([row(32769, 0, batch: 32768)], mode, true);
      expect(
        () => validateCoverage([row(32769, 0, batch: 16384)], mode, true),
        throwsStateError,
      );
      expect(
        () => validateCoverage([row(32768, 0, batch: 32768)], mode, true),
        throwsStateError,
      );
    }
  });
  test('merged control is separate', () {
    validateCoverage([row(3, 0)], 'merged', true);
    expect(
      () => validateCoverage([row(3, 0)], 'metal', true),
      throwsStateError,
    );
  });
  test('city validates direct instance lists and indirect coverage', () {
    final cpu = {
      'backend': flutter,
      'scenario': 'city_cpu',
      'width': 1,
      'height': 1,
      'depth': 3,
      'warmup': 1,
      'samples': 2,
      'lots': 4,
      'draws': 2,
      'indirectDraws': 0,
      'directInstances': [1, 2],
      'vertices': 6,
    };
    final direct = <String, dynamic>{...cpu, 'backend': metal};
    final gpu = <String, dynamic>{
      ...direct,
      'scenario': 'city_gpu',
      'indirectDraws': 2,
    };
    validateCity([cpu, direct, gpu]);
    direct['directInstances'] = [2, 1];
    expect(() => validateCity([cpu, direct]), throwsStateError);
    gpu['indirectDraws'] = 1;
    expect(() => validateCity([cpu, gpu]), throwsStateError);
  });
}
