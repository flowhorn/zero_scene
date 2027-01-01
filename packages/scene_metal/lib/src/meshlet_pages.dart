part of '../scene_metal.dart';

/// GPU equivalent of the two-level perspective selector. Spheres are packed
/// as world-space center.xyz and radius. Both ranges are relative to threshold.
final class MetalScreenLod {
  const MetalScreenLod({
    required this.spheres,
    required this.threshold,
    required this.blend,
    required this.hysteresis,
  });
  final Float32List spheres;
  final double threshold, blend, hysteresis;
}

/// One-based object IDs shared by the coarse and detailed cluster rows.
/// Zero keeps the highest resident detail. Coverage is copied on submission.
final class MetalMeshletLod {
  const MetalMeshletLod({
    required this.groups,
    required this.count,
    required this.coverage,
    this.gpu,
  });

  /// When present, run selection on Metal instead of calling [coverage].
  final MetalScreenLod? gpu;
  final Uint32List groups;
  final int count;
  final Float32List Function(MeshletCamera camera) coverage;
}

/// Two spatial LODs. A page is a list of padded triangle clusters. Vertices
/// use signed xyz in 5 cm units, a uint16 surface tag and a signed byte normal
/// followed by packed UNORM4 UVs (U in the low nibble). The base LOD stays resident.
/// Each bounds row holds a cluster center and radius, the tile center in
/// XZ, a signed one-based page number (negative for base) and vertex offset.
final class MetalMeshletPages {
  MetalMeshletPages({
    required Float32List bounds,
    required this.base,
    required List<int> pageSizes,
    required this.readPage,
    required this.triangles,
    this.capacity = 48,
    this.pinDetail = false,
    this.lod,
  }) : pageSizes = List.unmodifiable(pageSizes) {
    final vertices = triangles * 3;
    if (capacity < 1 ||
        triangles < 1 ||
        triangles > 128 ||
        pageSizes.isEmpty ||
        base.isEmpty ||
        base.length % (vertices * 12) != 0 ||
        bounds.isEmpty ||
        bounds.any((v) => !v.isFinite) ||
        bounds.length % 8 != 0 ||
        pageSizes.any((s) => s <= 0 || s % (vertices * 12) != 0)) {
      throw ArgumentError('Invalid tile or cluster dimensions');
    }
    if (lod case final selection?) {
      if (selection.gpu case final settings?) {
        if (settings.spheres.length != selection.count * 4 ||
            settings.spheres.any((v) => !v.isFinite) ||
            !(settings.threshold > 0 && settings.threshold.isFinite) ||
            !(settings.blend > 0 && settings.blend < 1) ||
            !(settings.hysteresis >= 0 &&
                settings.hysteresis < settings.blend)) {
          throw ArgumentError('Invalid screen LOD configuration');
        }
      }
      if (selection.count < 1 ||
          selection.groups.length != bounds.length ~/ 8 ||
          selection.groups.any((i) => i > selection.count)) {
        throw ArgumentError('Invalid cluster LOD groups');
      }
    }
    final rows = Float32List(bounds.length);
    final attributes = Float32List(bounds.length ~/ 2);
    final centers = <int, (double, double)>{};
    final levels = <int>{};
    for (var k = 0; k < bounds.length; k += 8) {
      final page = bounds[k + 6], offset = bounds[k + 7];
      if (bounds[k + 3] < 0 ||
          page == 0 ||
          page.abs() > pageSizes.length ||
          page != page.truncate() ||
          offset < 0 ||
          offset % vertices != 0 ||
          (offset + vertices) * 12 >
              (page < 0 ? base.length : pageSizes[page.toInt() - 1])) {
        throw ArgumentError('Invalid page reference at cluster ${k ~/ 8}');
      }
      final center = (bounds[k + 4], bounds[k + 5]);
      if (centers.putIfAbsent(page.abs().toInt(), () => center) != center) {
        throw ArgumentError('Inconsistent LOD centers for tile $page');
      }
      levels.add(page.toInt());
      rows.setRange(k, k + 4, bounds, k);
      rows[k + 4] = bounds[k + 3];
      attributes.setRange(k ~/ 2, k ~/ 2 + 4, bounds, k + 4);
    }
    if (levels.length != 2 * pageSizes.length) {
      throw ArgumentError('Every tile needs both a fallback and a detail LOD');
    }
    // A single repeated index range drives vertex pulling. The vertex shader
    // fetches the actual positions from the selected page and cluster.
    final xyz = Float32List(vertices * 3);
    xyz.setAll(0, [-1, -1, -1, 1, 1, 1]);
    scene = MeshletScene(
      geometry: MeshletGeometry(
        positions: xyz,
        indices: Uint32List.fromList(List.generate(vertices, (i) => i)),
        maxTriangles: triangles,
        maxVertices: vertices,
      ),
      instances: rows,
      attributes: attributes,
      materials: Float32List(4),
    );
  }
  final Uint8List base;
  final List<int> pageSizes;
  final int triangles, capacity;

  final MetalMeshletLod? lod;

  /// Keep all detail pages resident. With [lod] the base stays resident too.
  /// Call waitForPages before timing the first frame in this mode.
  final bool pinDetail;
  final Future<Uint8List> Function(int id) readPage;
  late final MeshletScene scene;
}

final class _PagePool {
  _PagePool(this.source, MetalMeshletRenderer renderer) {
    stride = source.pageSizes.reduce(math.max);
    final bytes = source.pinDetail
        ? baseBytes + source.pageSizes.reduce((a, b) => a + b)
        : source.base.length + source.capacity * stride;
    if (bytes > renderer._device.maxBufferLength || bytes ~/ 12 >= 1 << 24) {
      throw ArgumentError('Geometry exceeds the page address range');
    }
    vertices = _Buffer(renderer._device, .hostVisible, bytes);
    renderer._buffers.add(vertices);
    if (baseBytes > 0) {
      vertices.overwrite(ByteData.sublistView(source.base));
    }
  }
  final MetalMeshletPages source;
  int get baseBytes =>
      source.pinDetail && source.lod == null ? 0 : source.base.length;
  late final _Buffer vertices;
  late final int stride;
  final _slots = <int, int>{};
  final _pins = <int, int>{};
  final _loading = <int, Future<void>>{};
  final _ready = <int, Uint8List>{};
  final _failed = <int>{};
  int uploads = 0, evictions = 0, serial = 0, latest = 0;
  int get count => source.pageSizes.length;
  Int32List? _fixed;
  Future<void>? _preload;
  bool get needsPreload => source.pinDetail && _fixed == null;

  Future<void> _pack() async {
    final offsets = Int32List(count);
    int byteOffset = baseBytes;
    for (int id = 0; id < count; id++) {
      final page = await source.readPage(id);
      if (page.length != source.pageSizes[id]) {
        throw FormatException('Truncated tile $id');
      }
      offsets[id] = byteOffset ~/ 12;
      vertices.overwrite(
        ByteData.sublistView(page),
        destinationOffsetInBytes: byteOffset,
      );
      byteOffset += page.length;
      uploads++;
    }
    _fixed = offsets;
  }

  // Per-frame page tables ensure that an evicted slot is never overwritten
  // while an older command buffer can still address it.
  void capture(_ClusterFrame frame) {
    if (_fixed case final offsets?) {
      if (frame.serial == 0) {
        frame.pageTable!.overwrite(ByteData.sublistView(offsets));
        frame.serial = ++serial;
      }
      return;
    }
    frame.serial = ++serial;
    final table = Int32List(count)..fillRange(0, count, -1);
    _slots.forEach((id, slot) {
      table[id] = (source.base.length + slot * stride) ~/ 12;
      _pins[slot] = (_pins[slot] ?? 0) + 1;
    });
    frame.pageTable!.overwrite(ByteData.sublistView(table));
    frame.pinned.addAll(_slots.values);
  }

  void release(_ClusterFrame frame) {
    for (final slot in frame.pinned) {
      _pins[slot] = _pins[slot]! - 1;
    }
    frame.pinned.clear();
  }

  Future<void> _read(int id) async {
    try {
      final bytes = await source.readPage(id);
      if (bytes.length != source.pageSizes[id]) {
        throw FormatException('Truncated tile $id');
      }
      _ready[id] = bytes;
    } catch (e) {
      _failed.add(id);
      stderr.writeln('Tile $id will use the base LOD. $e');
    } finally {
      _loading.remove(id);
    }
  }

  Future<void> settle() async {
    if (source.pinDetail) {
      await (_preload ??= _pack());
    } else {
      await Future.wait(_loading.values.toList());
    }
  }

  void update(_ClusterFrame frame) {
    if (source.pinDetail) return;
    if (frame.serial < latest) return;
    latest = frame.serial;
    final distance = Uint32List.sublistView(frame.feedback!._map());
    final wanted = [
      for (var i = 0; i < count; i++)
        if (distance[i] != 0xffffffff) i,
    ]..sort((a, b) => distance[a].compareTo(distance[b]));
    final keep = wanted.take(source.capacity).toSet();
    _slots.removeWhere((id, slot) {
      if (keep.contains(id)) return false;
      evictions++;
      return true;
    });
    _ready.removeWhere((id, _) => !keep.contains(id));
    final used = _slots.values.toSet();
    final free = [
      for (var i = 0; i < source.capacity; i++)
        if (!used.contains(i) && (_pins[i] ?? 0) == 0) i,
    ];
    for (final id in keep) {
      if (_slots.containsKey(id) || _failed.contains(id)) continue;
      if (_ready.containsKey(id)) {
        if (free.isEmpty) continue;
        final slot = free.removeLast();
        vertices.overwrite(
          ByteData.sublistView(_ready.remove(id)!),
          destinationOffsetInBytes: source.base.length + slot * stride,
        );
        _slots[id] = slot;
        uploads++;
      } else if (!_loading.containsKey(id)) {
        _loading[id] = _read(id);
      }
    }
  }
}
