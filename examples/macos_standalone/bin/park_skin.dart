import 'dart:math' as math;
import 'dart:typed_data';

import 'package:scene_groom/scene_groom.dart';

/// Each patch is 24 strips of 32 quads. Column 32 wraps to column zero.
/// Only the 22 furry body parts and the nose bridge need cached vertices.
const puppyTopology = 'park.puppy.32x24.v1';
const skinVertices = 23 * 800;
const whiskerCount = 24;

final _rest = List<GroomVector>.generate(800, (i) {
  final a = 2 * math.pi * (i % 32) / 32;
  final b = math.pi * ((i ~/ 32) / 24 - .5);
  return (math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b));
});

/// Match the diagonal between the second and third strip vertices. At
/// the poles use the one nondegenerate face of each collapsed quad.
TriangleBinding puppyTriangle(double longitude, double sineLatitude) {
  final x = (longitude / (2 * math.pi) * 32) % 32;
  final y = (math.asin(sineLatitude) / math.pi + .5) * 24;
  final col = x.floor(), row = math.min(23, y.floor());
  final u = x - col, v = y - row;
  final a = row * 32 + col, b = a + 32;
  final c = row * 32 + (col + 1) % 32, d = c + 32;
  if (row == 0) return TriangleBinding((b, c, d), ((1 - u) * v, 1 - v, u * v));
  if (row == 23) {
    return TriangleBinding((a, b, c), ((1 - u) * (1 - v), v, u * (1 - v)));
  }
  if (u + v <= 1) return TriangleBinding((a, b, c), (1 - (u + v), v, u));
  return TriangleBinding((b, c, d), (1 - u, 1 - v, u + v - 1));
}

// Canonical strip order, excluding the collapsed triangle at each pole.
final _faces = <(int, int, int)>{
  for (int a = 0; a < 24 * 32; a++) ...[
    if (a >= 32) (a, a + 32, a % 32 == 31 ? a - 31 : a + 1),
    if (a < 23 * 32)
      (a + 32, a % 32 == 31 ? a - 31 : a + 1, a % 32 == 31 ? a + 1 : a + 33),
  ],
};

/// Bake once at load time. Each Metal Root contains three 10-bit vertex
/// indices, three barycentric weights, a rest point and three cubic controls.
/// No vertex positions, skinning matrices or per-frame state are baked in.
ByteData puppyBindings(SurfaceGroom groom) {
  if (groom.topology != puppyTopology) {
    throw const FormatException('Coat targets a different puppy mesh');
  }
  final floats = Float32List((groom.count + whiskerCount) * 16);
  final words = Uint32List.view(floats.buffer);
  void put(int i, TriangleBinding root, GuideField? field) {
    final (a, b, c) = root.indices;
    final base = 16 * i;
    words[base] = a | (b << 10) | (c << 20);
    void write(int j, GroomVector v) {
      floats[base + j] = v.$1;
      floats[base + j + 1] = v.$2;
      floats[base + j + 2] = v.$3;
    }

    write(1, root.weights);
    final p = root.resolve(_rest);
    write(4, p);
    if (field != null) {
      final curve = field.controlsAt(p);
      write(7, curve.first);
      write(10, curve.second);
      write(13, curve.tip);
    }
  }

  final grid = groom.profile.roots;
  var layer = 0;
  for (final region in groom.regions) {
    if (region.guides.isEmpty ||
        region.guides.length > 64 ||
        region.guides.any((g) => !_faces.contains(g.root.indices))) {
      throw FormatException('Invalid guides on ${region.surface}');
    }
    final field = GuideField(_rest, region.guides);
    for (int j = 0; j < region.layers; j++, layer++) {
      for (int k = 0; k < grid.count; k++) {
        final root = grid.rootAt(k, layer: layer);
        put(layer * grid.count + k, puppyTriangle(root.x, root.z), field);
      }
    }
  }
  for (int i = 0; i < whiskerCount; i++) {
    final x = (i.isOdd ? 1 : -1) * (.37 + .15 * ((i ~/ 2) % 4));
    final y = .17 - .23 * (i ~/ 8) + .065 * ((i * 17) % 23) / 23;
    put(
      groom.count + i,
      puppyTriangle(math.atan2(math.sqrt(1 - x * x - y * y), x), y),
      null,
    );
  }
  return ByteData.sublistView(floats);
}
