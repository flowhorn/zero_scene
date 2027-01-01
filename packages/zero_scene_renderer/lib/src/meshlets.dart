import 'dart:math' as math;
import 'dart:typed_data';

/// A spatially bounded range in a shared uint32 triangle index buffer.
final class Meshlet {
  const Meshlet._(
    this.firstIndex,
    this.indexCount,
    this.vertexCount,
    this.center,
    this.extent,
  );
  final int firstIndex, indexCount, vertexCount;
  final (double, double, double) center, extent;
}

/// Partition a triangle list into bounded clusters in input order. Vertices
/// remain in the original shared buffer, so the direct control uses identical
/// indices. Order triangles spatially before partitioning for tighter bounds.
final class MeshletGeometry {
  MeshletGeometry._(this.positions, this.indices, this.clusters);

  factory MeshletGeometry({
    required Float32List positions,
    required Uint32List indices,
    int maxVertices = 64,
    int maxTriangles = 64,
  }) {
    if (maxVertices < 3 || maxTriangles < 1) {
      throw ArgumentError('A meshlet must fit at least one triangle');
    }
    if (positions.isEmpty ||
        positions.length % 3 != 0 ||
        positions.any((x) => !x.isFinite)) {
      throw ArgumentError('Expected finite xyz positions');
    }
    if (indices.isEmpty || indices.length % 3 != 0) {
      throw ArgumentError('Expected indexed triangles');
    }
    final clusters = <Meshlet>[];
    final vertices = <int>{};
    var first = 0;
    void flush(int end) {
      final low = List<double>.filled(3, double.infinity),
          high = List<double>.filled(3, double.negativeInfinity);
      for (final v in vertices) {
        for (var axis = 0; axis < 3; axis++) {
          final x = positions[v * 3 + axis];
          low[axis] = math.min(low[axis], x);
          high[axis] = math.max(high[axis], x);
        }
      }
      double mid(int i) => (high[i] + low[i]) * .5;
      double half(int i) => (high[i] - low[i]) * .5;
      clusters.add(
        Meshlet._(
          first,
          end - first,
          vertices.length,
          (mid(0), mid(1), mid(2)),
          (half(0), half(1), half(2)),
        ),
      );
      first = end;
      vertices.clear();
    }

    for (var i = 0; i < indices.length; i += 3) {
      final a = indices[i], b = indices[i + 1], c = indices[i + 2];
      if (math.max(a, math.max(b, c)) >= positions.length ~/ 3) {
        throw RangeError('Triangle ${i ~/ 3} exceeds the vertex buffer');
      }
      final extra =
          (vertices.contains(a) ? 0 : 1) +
          (b == a || vertices.contains(b) ? 0 : 1) +
          (c == a || c == b || vertices.contains(c) ? 0 : 1);
      if (i - first >= maxTriangles * 3 ||
          vertices.length + extra > maxVertices) {
        flush(i);
      }
      vertices
        ..add(a)
        ..add(b)
        ..add(c);
    }
    flush(indices.length);
    return MeshletGeometry._(
      Float32List.fromList(positions).asUnmodifiableView(),
      Uint32List.fromList(indices).asUnmodifiableView(),
      List.unmodifiable(clusters),
    );
  }

  final Float32List positions;
  final Uint32List indices;
  final List<Meshlet> clusters;

  /// Two float4s per cluster. The fourth lanes hold uint32 draw fields.
  Float32List packBounds() {
    final data = Float32List(clusters.length * 8);
    final words = Uint32List.view(data.buffer);
    for (final (i, m) in clusters.indexed) {
      final at = i * 8;
      data.setAll(at, [m.center.$1, m.center.$2, m.center.$3]);
      words[at + 3] = m.firstIndex;
      data.setAll(at + 4, [m.extent.$1, m.extent.$2, m.extent.$3]);
      words[at + 7] = m.indexCount;
    }
    return data;
  }
}

/// Packed immutable inputs for GPU transform evaluation. Instance rows contain
/// xyz, horizontal scale, vertical scale, yaw, material index and pulse amplitude.
final class MeshletScene {
  MeshletScene({
    required this.geometry,
    required Float32List instances,
    required Float32List materials,
    Float32List? attributes,
  }) : instances = Float32List.fromList(instances).asUnmodifiableView(),
       attributes =
           (attributes == null
                   ? Float32List(instances.length ~/ 2)
                   : Float32List.fromList(attributes))
               .asUnmodifiableView(),
       materials = Float32List.fromList(materials).asUnmodifiableView() {
    if (this.attributes.length != instances.length ~/ 2 ||
        this.attributes.any((x) => !x.isFinite)) {
      throw ArgumentError('Expected four finite custom values per instance');
    }
    if (materials.isEmpty ||
        materials.length % 4 != 0 ||
        materials.any((x) => !x.isFinite)) {
      throw ArgumentError('Expected finite RGBA material rows');
    }
    if (instances.isEmpty ||
        instances.length % 8 != 0 ||
        instances.any((x) => !x.isFinite)) {
      throw ArgumentError('Expected eight floats per instance');
    }
    for (var i = 0; i < instances.length; i += 8) {
      final id = instances[i + 6];
      if (id < 0 ||
          id >= materials.length ~/ 4 ||
          id != id.truncate() ||
          instances[i + 3] <= 0 ||
          instances[i + 4] <= 0 ||
          instances[i + 7].abs() >= 1) {
        throw ArgumentError(
          'Invalid material, scale or amplitude on instance ${i ~/ 8}',
        );
      }
    }
  }
  final MeshletGeometry geometry;
  final Float32List instances, materials;

  /// Four custom vertex shader inputs per instance, zero by default.
  final Float32List attributes;
  int get count => instances.length ~/ 8;
  int get candidates => count * geometry.clusters.length;
}
