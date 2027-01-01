import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math.dart';

typedef Surface = ({List<Vector3> vertices, List<(int, int, int)> triangles});

/// Turns a signed distance function into one indexed mesh. Each sheet
/// of skin that crosses a cell gets its own vertex, so close folds stay apart.
Surface polygonize(
  double Function(Vector3) distance,
  Vector3 Function(Vector3) normal, {
  required Vector3 low,
  required Vector3 high,
  required double cell,
}) {
  final nx = ((high.x - low.x) / cell).ceil() + 1;
  final ny = ((high.y - low.y) / cell).ceil() + 1;
  final nz = ((high.z - low.z) / cell).ceil() + 1;
  int at(int x, int y, int z) => x + nx * (y + ny * z);
  Vector3 point(int x, int y, int z) =>
      Vector3(low.x + x * cell, low.y + y * cell, low.z + z * cell);
  // Only visit blocks of cells that may contain the surface. The distances
  // are approximate, so allow for twice the block's own radius.
  const block = 4;
  final radius = block * cell * math.sqrt(3) / 2;
  final cells = <(int, int, int)>[];
  for (var z = 0; z < nz - 1; z += block) {
    for (var y = 0; y < ny - 1; y += block) {
      for (var x = 0; x < nx - 1; x += block) {
        final centre = point(x, y, z) + Vector3.all(block * cell / 2);
        if (distance(centre).abs() > 2 * radius) continue;
        for (var k = z; k < math.min(z + block, nz - 1); k++) {
          for (var j = y; j < math.min(y + block, ny - 1); j++) {
            for (var i = x; i < math.min(x + block, nx - 1); i++) {
              cells.add((i, j, k));
            }
          }
        }
      }
    }
  }
  final field = Float64List(nx * ny * nz)
    ..fillRange(0, nx * ny * nz, double.nan);
  double sample(int x, int y, int z) {
    final i = at(x, y, z);
    final known = field[i];
    return known.isNaN ? field[i] = distance(point(x, y, z)) : known;
  }

  final vertices = <Vector3>[];
  // Vertex for each crossed cell edge. An edge is 3 * its lower corner + axis.
  final ids = <int, Int32List>{};
  for (final (x, y, z) in cells) {
    final values = [
      for (var c = 0; c < 8; c++)
        sample(x + (c & 1), y + ((c >> 1) & 1), z + (c >> 2)),
    ];
    final crossed = [
      for (var a = 0; a < 8; a++)
        for (var axis = 0; axis < 3; axis++)
          if (a >> axis & 1 == 0 &&
              (values[a] < 0) != (values[a | 1 << axis] < 0))
            3 * a + axis,
    ];
    if (crossed.isEmpty) continue;
    for (final sheet in _sheets(values, crossed)) {
      final p = Vector3.zero();
      for (final edge in sheet) {
        final a = edge ~/ 3, axis = edge % 3;
        final t = values[a] / (values[a] - values[a | 1 << axis]);
        p.add(point(x + (a & 1), y + ((a >> 1) & 1), z + (a >> 2)));
        p[axis] += t * cell;
      }
      p.scale(1 / sheet.length);
      // Settle on the surface, staying near the cell.
      for (var i = 0; i < 2; i++) {
        final d = distance(p).clamp(-.3 * cell, .3 * cell);
        p.sub(normal(p) * d);
      }
      final slots = ids[at(x, y, z)] ??= Int32List(24);
      for (final edge in sheet) {
        slots[edge] = vertices.length;
      }
      vertices.add(p);
    }
  }

  final triangles = <(int, int, int)>[];
  void quad(int a, int b, int c, int d, bool flip) {
    // Split along the shorter diagonal.
    final short =
        vertices[a].distanceToSquared(vertices[c]) <=
        vertices[b].distanceToSquared(vertices[d]);
    final pair = short ? [(a, b, c), (a, c, d)] : [(b, c, d), (b, d, a)];
    for (final (i, j, k) in pair) {
      triangles.add(flip ? (i, k, j) : (i, j, k));
    }
  }

  for (final (x, y, z) in cells) {
    if (x == 0 || y == 0 || z == 0) continue;
    final inside = sample(x, y, z) < 0;
    int id(int dx, int dy, int dz, int axis) =>
        ids[at(x - dx, y - dy, z - dz)]![3 * (dx | dy << 1 | dz << 2) + axis];
    if (inside != sample(x + 1, y, z) < 0) {
      quad(
        id(0, 1, 1, 0),
        id(0, 0, 1, 0),
        id(0, 0, 0, 0),
        id(0, 1, 0, 0),
        !inside,
      );
    }
    if (inside != sample(x, y + 1, z) < 0) {
      quad(
        id(1, 0, 1, 1),
        id(1, 0, 0, 1),
        id(0, 0, 0, 1),
        id(0, 0, 1, 1),
        !inside,
      );
    }
    if (inside != sample(x, y, z + 1) < 0) {
      quad(
        id(1, 1, 0, 2),
        id(0, 1, 0, 2),
        id(0, 0, 0, 2),
        id(1, 0, 0, 2),
        !inside,
      );
    }
  }
  return _largest((vertices: vertices, triangles: triangles));
}

/// Groups the crossed edges of a cell by the sheet of surface they belong to.
/// Where a face is ambiguous its two inside corners stay separate. Both cells
/// at that face decide the same way, so the sheets join up.
List<List<int>> _sheets(List<double> values, List<int> crossed) {
  final sheet = {for (final edge in crossed) edge: edge};
  void join(int a, int b) {
    final from = sheet[a]!, to = sheet[b]!;
    sheet.updateAll((_, id) => id == from ? to : id);
  }

  for (var n = 0; n < 3; n++) {
    final u = (n + 1) % 3, v = (n + 2) % 3;
    for (final base in [0, 1 << n]) {
      // The edges along u and v that meet in each corner of this face.
      (int, int) at(int corner) =>
          (3 * (corner & ~(1 << u)) + u, 3 * (corner & ~(1 << v)) + v);
      final corners = [
        base,
        base | 1 << u,
        base | 1 << v,
        base | 1 << u | 1 << v,
      ];
      final edges = {
        for (final c in corners) ...[at(c).$1, at(c).$2],
      }.where(sheet.containsKey).toList();
      if (edges.length == 2) join(edges[0], edges[1]);
      if (edges.length < 4) continue;
      for (final c in corners) {
        if (values[c] < 0) join(at(c).$1, at(c).$2);
      }
    }
  }
  return [
    for (final id in sheet.values.toSet())
      [
        for (final edge in crossed)
          if (sheet[edge] == id) edge,
      ],
  ];
}

/// Drops crumbs that are not connected to the main surface.
Surface _largest(Surface mesh) {
  final parent = List<int>.generate(mesh.vertices.length, (i) => i);
  int find(int i) {
    while (parent[i] != i) {
      i = parent[i] = parent[parent[i]];
    }
    return i;
  }

  for (final (a, b, c) in mesh.triangles) {
    parent[find(a)] = find(b);
    parent[find(b)] = find(c);
  }
  final sizes = <int, int>{};
  for (var i = 0; i < parent.length; i++) {
    sizes.update(find(i), (n) => n + 1, ifAbsent: () => 1);
  }
  final main = sizes.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  final ids = <int, int>{};
  final vertices = <Vector3>[];
  for (var i = 0; i < parent.length; i++) {
    if (find(i) != main) continue;
    ids[i] = vertices.length;
    vertices.add(mesh.vertices[i]);
  }
  return (
    vertices: vertices,
    triangles: [
      for (final (a, b, c) in mesh.triangles)
        if (ids.containsKey(a)) (ids[a]!, ids[b]!, ids[c]!),
    ],
  );
}
