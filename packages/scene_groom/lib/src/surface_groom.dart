import 'guide.dart';
import 'strand_set.dart';

/// One or more root grids on a named surface. The host resolves the name
/// to an animated surface and supplies the root frame and comb direction.
final class GroomRegion {
  GroomRegion({
    required this.surface,
    required this.length,
    this.layers = 1,
    this.undercoatLayers = 0,
    this.loft = .5,
    this.clump = 0,
    this.guardFraction = 0,
    this.sheen = 0,
    this.transmission = 0,
    Iterable<GroomGuide> guides = const [],
  }) : guides = List.unmodifiable(guides) {
    if (surface.trim().isEmpty || !length.isFinite || length <= 0) {
      throw ArgumentError('Expected a surface name and a positive length');
    }
    RangeError.checkValueInInterval(layers, 1, 0xffffffff, 'layers');
    RangeError.checkValueInInterval(
      undercoatLayers,
      0,
      layers,
      'undercoatLayers',
    );
    for (final value in [loft, clump, guardFraction, sheen, transmission]) {
      if (!value.isFinite || value < 0 || value > 1) {
        throw ArgumentError('Expected a finite coefficient in [0, 1]');
      }
    }
  }

  final String surface;

  /// Sparse shape controls anchored to triangles on this named surface.
  final List<GroomGuide> guides;
  final int layers;

  /// Number of leading layers assigned to dense, short underfur.
  final int undercoatLayers;

  /// Rest length in local units, and lift away from the surface.
  final double length, loft;

  /// Strength of grouping and the fraction of longer outer hairs.
  final double clump, guardFraction;

  /// Artistic weights for highlights along fibres and transmitted light.
  final double sheen, transmission;
}

/// Regions share a strand profile and root domain. Each layer consumes a
/// consecutive range of seeds in region order. No strand buffers are stored.
final class SurfaceGroom {
  SurfaceGroom({
    required this.profile,
    required Iterable<GroomRegion> regions,
    this.topology,
  }) : regions = List.unmodifiable(regions) {
    final names = <String>{};
    if (this.regions.isEmpty) {
      throw ArgumentError('Expected at least one region');
    }
    if (topology != null && topology!.trim().isEmpty) {
      throw ArgumentError('Expected a nonempty topology identifier');
    }
    final grid = profile.roots;
    var layers = 0;
    for (final region in this.regions) {
      if ((region.guides.isNotEmpty || region.undercoatLayers > 0) &&
          topology == null) {
        throw ArgumentError('Mesh regions require a topology identifier');
      }
      if (!names.add(region.surface)) {
        throw ArgumentError('Repeated surface ${region.surface}');
      }
      layers += region.layers;
      if (layers > (0x100000000 - grid.firstSeed) ~/ grid.count) {
        throw ArgumentError('Groom exceeds the 32-bit seed range');
      }
    }
    layerCount = layers;
  }

  /// Identifies the host mesh layout, including its vertex order.
  final String? topology;
  final StrandSet profile;
  final List<GroomRegion> regions;
  late final int layerCount;
  int get count => layerCount * profile.count;

  /// Return the surface binding and jittered domain coordinates for a
  /// global strand index without materializing the other roots.
  ({GroomRegion region, int seed, double x, double z}) rootAt(int index) {
    RangeError.checkValidIndex(index, this, 'index', count);
    final layer = index ~/ profile.count;
    final root = profile.roots.rootAt(index % profile.count, layer: layer);
    var end = 0;
    for (final region in regions) {
      end += region.layers;
      if (layer < end) {
        return (region: region, seed: root.seed, x: root.x, z: root.z);
      }
    }
    throw StateError('Missing layer binding');
  }
}
