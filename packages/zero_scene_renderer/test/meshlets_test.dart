import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:zero_scene_renderer/zero_scene_renderer.dart';

void main() {
  final xyz = Float32List.fromList([-2, 0, -1, 0, 4, 1, 2, 0, 1, 4, 0, 5]);
  MeshletGeometry build(
    List<int> indices, {
    int vertices = 64,
    int triangles = 64,
  }) => MeshletGeometry(
    positions: xyz,
    indices: Uint32List.fromList(indices),
    maxVertices: vertices,
    maxTriangles: triangles,
  );
  test(
    'split on unique vertices, preserve degenerate triangles and pack bounds',
    () {
      final g = build([0, 1, 2, 1, 2, 1, 2, 3, 3], vertices: 3);
      expect(g.clusters.map((m) => m.vertexCount), [3, 2]);
      expect(g.clusters.first.center, (0, 2, 0));
      expect(g.clusters.first.extent, (2, 2, 1));
      expect(g.clusters.last.center, (3, 0, 3));
      final data = g.packBounds();
      final words = Uint32List.sublistView(data);
      expect([words[3], words[7], words[11], words[15]], [0, 6, 6, 3]);
      expect(data.sublist(12, 15), [1, 0, 2]);
    },
  );
  test('split on triangle limit even if vertices repeat', () {
    final g = build([0, 1, 2, 2, 1, 0], triangles: 1);
    expect(g.clusters.map((m) => m.firstIndex), [0, 3]);
    expect(() => g.indices[0] = 1, throwsUnsupportedError);
  });
  test('reject malformed meshes', () {
    expect(() => build([1, 2]), throwsArgumentError);
    expect(() => build([0, 1, 4]), throwsRangeError);
    expect(() => build([0, 1, 2], vertices: 2), throwsArgumentError);
    expect(() => build([0, 1, 2], triangles: 0), throwsArgumentError);
  });
  test(
    'copy packed scene inputs and validate scale, animation and material ID',
    () {
      final data = Float32List.fromList([0, 0, 0, 1, 1, 0, 0, .2]);
      MeshletScene scene() => MeshletScene(
        geometry: build([0, 1, 2]),
        instances: data,
        materials: Float32List(4),
      );
      final valid = scene();
      expect(valid.candidates, 1);
      for (final (slot, value) in [
        (3, 0.0),
        (4, -1.0),
        (6, .5),
        (6, 1.0),
        (7, -1.0),
        (7, double.nan),
      ]) {
        data[slot] = value;
        expect(scene, throwsArgumentError);
        data[slot] = valid.instances[slot];
      }
      expect(valid.instances[3], 1);
    },
  );
}
