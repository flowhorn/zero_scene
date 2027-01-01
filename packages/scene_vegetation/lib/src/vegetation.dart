import 'package:scene_groom/scene_groom.dart';
import 'package:scene_groom/strand_sampling.dart';

/// Taper, bend and pigment shared by lawn fields of different densities.
StrandSet grassField(StrandGrid roots, int segments, double radius) =>
    StrandSet(
      roots: roots,
      segments: segments,
      rootRadius: radius,
      tipRatio: .02,
      taperPower: 1.65,
      lean: .09,
      shortening: .26,
      colorA: (.052, .31, .16),
      colorB: (.535, .72, .155),
    );

/// Distances in metres. Reflections always use the coarse representation.
final class VegetationLod {
  VegetationLod({
    required this.blendStart,
    required this.coarse,
    required this.fadeStart,
    required this.fadeEnd,
    required this.cull,
  }) {
    if (!(0 <= blendStart &&
        blendStart < coarse &&
        coarse <= fadeStart &&
        fadeStart < fadeEnd &&
        fadeEnd <= cull &&
        cull.isFinite)) {
      throw ArgumentError('Expected ordered vegetation LOD distances');
    }
  }

  final double blendStart, coarse, fadeStart, fadeEnd, cull;

  /// 0 for detailed, 1 for coarse, null beyond the visible range.
  int? level(double distance, {bool reflection = false}) {
    if (!distance.isFinite || distance < 0) {
      throw ArgumentError.value(distance, 'distance');
    }
    if (distance > cull) return null;
    return !reflection && distance < coarse ? 0 : 1;
  }
}

/// Spatial variation and periodic gusts. Frequencies are in world metres⁻¹.
/// Supply the scene's loop duration when evaluating the wind.
final class MeadowWind {
  MeadowWind({
    this.broad = .46,
    this.tuft = 2.65,
    this.fine = 9.17,
    this.gust = .71,
    this.curl = 1.38,
    this.strength = 1,
  }) {
    if ([broad, tuft, fine, gust, curl].any((x) => !x.isFinite || x <= 0) ||
        !strength.isFinite ||
        strength < 0) {
      throw ArgumentError('Invalid meadow variation or wind');
    }
  }

  final double broad, tuft, fine, gust, curl, strength;
}

/// A square patch with nested detail. The coarse draw uses the first
/// [far] roots of the fine draw, with one random survivor per coarse cell.
final class GrassPatch {
  GrassPatch({
    this.size = 2,
    int fineCells = 36,
    int coarseCells = 12,
    double fineRadius = .007,
    double coarseRadius = .019,
    this.jitter = 1.62,
    VegetationLod? lod,
  }) : lod =
           lod ??
           VegetationLod(
             blendStart: 4.5,
             coarse: 12,
             fadeStart: 23,
             fadeEnd: 40,
             cull: 42,
           ),
       near = grassField(_grid(size, fineCells), 3, fineRadius),
       far = grassField(_grid(size, coarseCells), 2, coarseRadius) {
    if (this.lod.blendStart >= blendEnd ||
        this.lod.fadeEnd - this.lod.fadeStart <= size ||
        fineCells % coarseCells != 0 ||
        fineCells <= coarseCells ||
        !jitter.isFinite ||
        jitter < 0 ||
        jitter > 2) {
      throw ArgumentError('Expected nested grass grids and jitter in [0,2]');
    }
  }

  final double size, jitter;
  final VegetationLod lod;
  final StrandSet near, far;

  // Finish thinning before the patch centre switches to the coarse grid.
  double get blendEnd => lod.coarse - size;
  double get thinSpread => blendEnd * .3;
  double get fadeSpread => (lod.fadeEnd - lod.fadeStart - size) * .4;

  static StrandGrid _grid(double size, int cells) => StrandGrid(
    columns: cells,
    rows: cells,
    x: -size / 2,
    z: -size / 2,
    width: size,
    depth: size,
  );

  /// Local coordinates relative to the patch centre. Wrap excess jitter at
  /// the boundary so it never produces a row of clamped blades.
  ({int seed, double x, double z, bool retained}) rootAt(
    int index, {
    required int patch,
  }) {
    RangeError.checkValidIndex(index, this, 'index', near.count);
    RangeError.checkValueInInterval(patch, 0, 0xffffffff, 'patch');
    final n = far.roots.columns, scale = near.roots.columns ~/ n;
    final coarse = index % far.count, layer = index ~/ far.count;
    final key = mixSeed(multiply32(patch, far.count) + coarse);
    final slot = (key + layer) % (scale * scale);
    final seed = mixSeed(key + multiply32(layer, 0x9e3779b9));
    double coordinate(int cell, int salt) {
      final j = (randomRoot(seed * 7 + salt) - .5) * jitter + .5;
      return ((cell + j) * near.roots.cellWidth) % size - size / 2;
    }

    return (
      seed: seed,
      x: coordinate(coarse % n * scale + slot % scale, 1),
      z: coordinate(coarse ~/ n * scale + slot ~/ scale, 2),
      retained: layer == 0,
    );
  }
}
