@TestOn('mac-os')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:scene_metal/scene_metal.dart';
import 'package:test/test.dart';
import 'package:vector_math/vector_math.dart';

import '../bin/downtown.dart';
import '../bin/traffic.dart';

void main() {
  Uint8List asset(String name) => Uint8List.fromList(
    gzip.decode(File('assets/downtown/$name.bin.gz').readAsBytesSync()),
  );

  test('street index only references normalized, finite road segments', () {
    final ground = asset('ground'),
        segments = Float32List.sublistView(asset('segments'));
    expect(ground.length, 4096 * 4096 * 4);
    expect(segments.length, 128 * 128 * 4);
    expect(asset('light').length, 2048 * 2048);
    expect(asset('surfaces').length, 2048 * 2048 * 4);
    final ids = <int>{};
    for (int k = 0; k < ground.length; k += 4) {
      if (ground[k] == 0) ids.add(ground[k + 1] * 256 + ground[k + 2]);
    }
    expect(ids, isNotEmpty);
    for (final id in ids) {
      final k = id * 8;
      expect(id, inInclusiveRange(1, segments.length ~/ 8 - 1));
      final x = segments[k + 2], z = segments[k + 3];
      expect(x * x + z * z, closeTo(1, .00001));
      expect(segments[k + 6], greaterThan(0));
      expect(segments[k + 7].abs(), greaterThanOrEqualTo(1));
    }
  });

  test(
    'traffic paths stay inside the streamed cluster bounds and clear buildings',
    () {
      final bounds = Float32List.sublistView(asset('bounds'));
      final heights = asset('roofs');
      final index = jsonDecode(
        File('assets/downtown/index.json').readAsStringSync(),
      );
      final count = (index['batch'] as int) * 3;
      final routes = <int>{};
      int current = -1;
      late ByteData page;
      for (int i = 0; i < bounds.length; i += 8) {
        final tile = bounds[i + 6].toInt() - 1;
        if (tile < 0) continue;
        if (tile != current) {
          current = tile;
          page = ByteData.sublistView(asset('$tile'));
        }
        final center = Vector3(bounds[i], bounds[i + 1], bounds[i + 2]);
        for (int j = 0; j < count; j++) {
          final k = (bounds[i + 7].toInt() + j) * 12;
          final path = page.getUint8(k + 6) >> 4;
          if (path == 0) continue;
          routes.add(path);
          final route = trafficMotion[path - 1];
          final pos = Vector3(
            page.getInt16(k, Endian.little) / 20,
            page.getInt16(k + 2, Endian.little) / 20,
            page.getInt16(k + 4, Endian.little) / 20,
          );
          final delta = Vector3(route.$1, 0, route.$2);
          if (center.distanceTo(pos) > bounds[i + 3] ||
              center.distanceTo(pos + delta) > bounds[i + 3]) {
            fail('Tile $tile culls path $path too early');
          }
          for (int step = 0; step <= 128; step++) {
            final x = (pos.x + delta.x * step / 128).floor(),
                z = (pos.z + delta.z * step / 128).floor();
            if (heights[(z + 1024) * 2048 + x + 1024] > 1) {
              fail('Path $path hits ($x, $z)');
            }
          }
        }
      }
      expect(
        routes,
        unorderedEquals(List.generate(trafficMotion.length, (i) => i + 1)),
      );
    },
  );
  test('the complete flight clears the roof field', () {
    final heights = gzip.decode(
      File('assets/downtown/roofs.bin.gz').readAsBytesSync(),
    );
    expect(heights.length, 2048 * 2048);
    for (int frame = 0; frame < 60 * flightSeconds; frame++) {
      final eye = downtownCamera(frame / 60).eye;
      for (int dx = -5; dx <= 5; dx++) {
        for (int dz = -5; dz <= 5; dz++) {
          final i =
              (1024 + eye.z.floor() + dz) * 2048 + 1024 + eye.x.floor() + dx;
          if (heights[i] * 2 + 4 >= eye.y) {
            fail('Obstacle near $eye at frame $frame');
          }
        }
      }
    }
  });

  // One coarse and one fine cluster per tile. The orthographic test
  // frustum covers both so that only LOD selection affects the visible IDs.
  MetalMeshletPages pages({
    int offset = 0,
    required Future<Uint8List> Function(int) read,
  }) => MetalMeshletPages(
    bounds: Float32List.fromList([
      0,
      0,
      0,
      1,
      0,
      0,
      -1,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      1,
      offset.toDouble(),
      0,
      0,
      0,
      1,
      600,
      0,
      -2,
      3,
      0,
      0,
      0,
      1,
      600,
      0,
      2,
      0,
    ]),
    base: Uint8List(72),
    pageSizes: [36, 36],
    triangles: 1,
    capacity: 1,
    readPage: read,
  );
  test('rejects clusters extending past the page', () {
    expect(
      () => pages(offset: 3, read: (id) async => Uint8List(36)),
      throwsArgumentError,
    );
  });

  test(
    'GPU requests change LOD, evict and fall back on missing geometry',
    () async {
      final backend = installMetal(
        root: Directory.current,
        engine: Directory('../../packages/scene3d'),
        optimizations: MetalOptimization.values,
      );
      final requests = <int>[];
      final data = pages(
        read: (id) async {
          requests.add(id);
          return Uint8List(requests.length == 3 ? 0 : 36);
        },
      );
      final renderer = MetalMeshletRenderer(
        backend,
        data.scene,
        width: 32,
        height: 32,
        pages: data,
      );
      addTearDown(renderer.dispose);
      final target = backend.context.createTexture(.devicePrivate, 32, 32);
      addTearDown(() => backend.host.releaseTexture(target));
      Future<void> check(double x, List<int> ids) async {
        await renderer.draw(
          target,
          MeshletCamera(
            viewProjection: Matrix4.identity(),
            eye: Vector3(x, 0, 1),
            seconds: 0,
          ),
          inspect: (groups) => expect(groups.single, unorderedEquals(ids)),
        );
        await renderer.waitForPages();
      }

      await check(0, [0, 2]);
      await check(0, [0, 2]);
      await check(0, [1, 2]);
      await check(600, [1, 2]);
      await check(600, [0, 2]);
      await check(600, [0, 3]);
      expect(renderer.residentPages, 1);
      expect(renderer.pageEvictions, 1);
      expect(renderer.pageUploads, 2);
      await check(0, [0, 3]);
      await check(0, [0, 2]);
      await check(0, [0, 2]);
      expect(requests, [0, 1, 0]);
      expect(renderer.residentPages, 0);
    },
  );
}
