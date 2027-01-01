@TestOn('mac-os')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:scene_metal/scene_metal.dart';
import 'package:test/test.dart';
import 'package:vector_math/vector_math.dart';

import '../bin/downtown.dart';

void main() {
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
