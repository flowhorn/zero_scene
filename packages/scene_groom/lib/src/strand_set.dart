import 'dart:math' as math;

import 'strand_grid.dart';

typedef StrandColor = (double r, double g, double b);

/// A field of tapered ribbons with a shared cubic guide profile. All lengths
/// are in local units. The application supplies the length, heading and bend
/// of each strand, so wind and other animation stay outside the asset.
final class StrandSet {
  StrandSet({
    required this.roots,
    required this.segments,
    required this.rootRadius,
    required this.colorA,
    required this.colorB,
    this.tipRatio = 0,
    this.taperPower = 1,
    this.lean = 0,
    this.shortening = 0,
  }) {
    RangeError.checkValueInInterval(segments, 1, 0x7ffffffe, 'segments');
    if (!rootRadius.isFinite ||
        rootRadius <= 0 ||
        !taperPower.isFinite ||
        taperPower <= 0 ||
        !tipRatio.isFinite ||
        tipRatio < 0 ||
        tipRatio > 1 ||
        !lean.isFinite ||
        !shortening.isFinite ||
        shortening < 0) {
      throw ArgumentError('Invalid strand profile');
    }
    for (final (r, g, b) in [colorA, colorB]) {
      if (!r.isFinite ||
          !g.isFinite ||
          !b.isFinite ||
          r < 0 ||
          g < 0 ||
          b < 0) {
        throw ArgumentError('Expected finite nonnegative RGB components');
      }
    }
  }

  final StrandGrid roots;
  final int segments;
  final double rootRadius, tipRatio, taperPower;

  /// Linear offset along the heading and cubic height loss under bending.
  final double lean, shortening;

  /// Endpoints for interpolation of unlit strand pigment.
  final StrandColor colorA, colorB;

  int get count => roots.count;
  int get verticesPerStrip => 2 * (segments + 1);

  /// Evaluate one cross-section without tessellating the whole field.
  /// [heading] is in radians in XZ. [bend] is a horizontal displacement
  /// relative to length. [pigment] interpolates the two colours in [0,1].
  ({double x, double y, double z, double radius, StrandColor color}) sample(
    int index,
    int station, {
    required double length,
    double heading = 0,
    (double, double) bend = (0, 0),
    double radiusScale = 1,
    double pigment = 0,
  }) {
    RangeError.checkValueInInterval(station, 0, segments, 'station');
    final root = roots.rootAt(index);
    final (bx, bz) = bend;
    if (!length.isFinite ||
        length < 0 ||
        !heading.isFinite ||
        !bx.isFinite ||
        !bz.isFinite ||
        !radiusScale.isFinite ||
        radiusScale < 0 ||
        !pigment.isFinite ||
        pigment < 0 ||
        pigment > 1) {
      throw ArgumentError('Invalid strand sample parameters');
    }
    final t = station / segments;
    double mix(double a, double b) => a + pigment * (b - a);
    return (
      x: root.x + length * t * (t * bx + lean * math.cos(heading)),
      y: length * t * (1 - shortening * (bx * bx + bz * bz) * t * t),
      z: root.z + length * t * (t * bz + lean * math.sin(heading)),
      radius:
          rootRadius *
          radiusScale *
          (1 - (1 - tipRatio) * math.pow(t, taperPower)),
      color: (
        mix(colorA.$1, colorB.$1),
        mix(colorA.$2, colorB.$2),
        mix(colorA.$3, colorB.$3),
      ),
    );
  }

  /// Conservative local bounds for all headings, given application limits
  /// on length, magnitude of bend and radius multiplier.
  ({
    double minX,
    double minY,
    double minZ,
    double maxX,
    double maxY,
    double maxZ,
  })
  bounds({
    required double maxLength,
    double maxBend = 0,
    double maxRadiusScale = 1,
  }) {
    if (!maxLength.isFinite ||
        maxLength < 0 ||
        !maxBend.isFinite ||
        maxBend < 0 ||
        !maxRadiusScale.isFinite ||
        maxRadiusScale < 0) {
      throw ArgumentError('Expected finite nonnegative strand limits');
    }
    final pad =
        maxLength * (maxBend + lean.abs()) + rootRadius * maxRadiusScale;
    return (
      minX: roots.x - pad,
      minY: math.min(0.0, maxLength * (1 - shortening * maxBend * maxBend)),
      minZ: roots.z - pad,
      maxX: roots.x + roots.width + pad,
      maxY: maxLength,
      maxZ: roots.z + roots.depth + pad,
    );
  }
}
