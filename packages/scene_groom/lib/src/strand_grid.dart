/// One jittered root per cell on an XZ rectangle, in row-major order.
/// The seed is also the stable strand identifier for appearance and motion.
final class StrandGrid {
  StrandGrid({
    required this.columns,
    required this.rows,
    required this.x,
    required this.z,
    required this.width,
    required this.depth,
    this.firstSeed = 0,
  }) {
    RangeError.checkValueInInterval(columns, 1, 0xffffffff, 'columns');
    RangeError.checkValueInInterval(rows, 1, 0xffffffff ~/ columns, 'rows');
    RangeError.checkValueInInterval(
      firstSeed,
      0,
      0xffffffff - count + 1,
      'firstSeed',
    );
    if (!x.isFinite ||
        !z.isFinite ||
        width <= 0 ||
        depth <= 0 ||
        !(x + width).isFinite ||
        !(z + depth).isFinite) {
      throw ArgumentError('Expected a finite rectangle with positive extent');
    }
  }

  final int columns, rows, firstSeed;
  final double x, z, width, depth;

  int get count => columns * rows;
  double get cellWidth => width / columns;
  double get cellDepth => depth / rows;

  /// Random access without allocating a root buffer. A renderer can evaluate
  /// the same cell and 24-bit jitter from the instance index on the GPU.
  /// [layer] selects a new seed range for the same cells on a layered groom.
  ({int seed, double x, double z}) rootAt(int index, {int layer = 0}) {
    RangeError.checkValidIndex(index, this, 'index', count);
    if (layer != 0) {
      RangeError.checkValueInInterval(
        layer,
        0,
        (0x100000000 - firstSeed) ~/ count - 1,
        'layer',
      );
    }
    final seed = firstSeed + layer * count + index;
    return (
      seed: seed,
      x: x + (index % columns + _random(seed * 7 + 1)) * cellWidth,
      z: z + (index ~/ columns + _random(seed * 7 + 2)) * cellDepth,
    );
  }
}

// Split the product to keep its low 32 bits exact on JavaScript targets.
int _mul32(int a, int b) =>
    ((a & 0xffff) * b + ((a >>> 16) * (b & 0xffff) << 16)) & 0xffffffff;

double _random(int seed) {
  var x = seed & 0xffffffff;
  x = _mul32(x ^ (x >>> 16), 0x7feb352d);
  x = _mul32(x ^ (x >>> 15), 0x846ca68b);
  return ((x ^ (x >>> 16)) >>> 8) / 16777216;
}
