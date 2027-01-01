/// A point or offset in mesh or root-local coordinates.
typedef GroomVector = (double x, double y, double z);

bool _finite(GroomVector v) => v.$1.isFinite && v.$2.isFinite && v.$3.isFinite;

/// A root on an indexed triangle. Indices address the same vertices in
/// every pose. Supply posed vertices (after skinning) to [resolve].
final class TriangleBinding {
  TriangleBinding(this.indices, this.weights) {
    final (a, b, c) = indices;
    for (final i in [a, b, c]) {
      RangeError.checkValueInInterval(i, 0, 0xffffffff, 'vertex');
    }
    if (a == b || a == c || b == c) {
      throw ArgumentError('Expected three distinct vertex indices');
    }
    final (u, v, w) = weights;
    if (!_finite(weights) ||
        u < 0 ||
        v < 0 ||
        w < 0 ||
        (u + v + w - 1).abs() > 1e-6) {
      throw ArgumentError(
        'Expected nonnegative barycentric weights summing to one',
      );
    }
  }

  final (int, int, int) indices;
  final GroomVector weights;

  GroomVector resolve(List<GroomVector> vertices) {
    final (a, b, c) = indices;
    return _blend(vertices[a], vertices[b], vertices[c], weights);
  }
}

GroomVector _blend(
  GroomVector a,
  GroomVector b,
  GroomVector c,
  GroomVector w,
) => (
  a.$1 * w.$1 + b.$1 * w.$2 + c.$1 * w.$3,
  a.$2 * w.$1 + b.$2 * w.$2 + c.$2 * w.$3,
  a.$3 * w.$1 + b.$3 * w.$2 + c.$3 * w.$3,
);

/// A cubic Bézier rooted at zero. Control offsets are in units of strand
/// length along the comb, surface normal and normal cross comb, respectively.
final class GroomGuide {
  GroomGuide({
    required this.root,
    required this.first,
    required this.second,
    required this.tip,
  }) {
    if (!_finite(first) ||
        !_finite(second) ||
        !_finite(tip) ||
        first == (0.0, 0.0, 0.0) ||
        second == tip) {
      throw ArgumentError('Expected finite controls and nonzero end tangents');
    }
  }

  final TriangleBinding root;
  final GroomVector first, second, tip;

  /// Return the local displacement and derivative for shading the fibre.
  ({GroomVector offset, GroomVector tangent}) sample(double t) {
    if (!t.isFinite || t < 0 || t > 1) {
      throw ArgumentError.value(t, 't', 'Expected a fraction in [0, 1]');
    }
    final s = 1 - t;
    return (
      offset: _blend(first, second, tip, (
        3 * s * s * t,
        3 * s * t * t,
        t * t * t,
      )),
      tangent: _blend(first, second, tip, (
        3 * s * (s - 2 * t),
        3 * t * (2 * s - t),
        3 * t * t,
      )),
    );
  }
}

/// Interpolate sparse controls once in the bind pose. Neighbour weights
/// stay fixed throughout animation, including on folded or twisting skin.
final class GuideField {
  GuideField(List<GroomVector> restVertices, Iterable<GroomGuide> guides)
    : _anchors = [for (final g in guides) (g.root.resolve(restVertices), g)] {
    if (_anchors.isEmpty || _anchors.any((a) => !_finite(a.$1))) {
      throw ArgumentError('Expected finite guide anchors');
    }
  }

  final List<(GroomVector, GroomGuide)> _anchors;

  /// Shepard interpolation, using squared Euclidean distance on one
  /// connected region. Separate regions prevent blending across seams.
  ({GroomVector first, GroomVector second, GroomVector tip}) controlsAt(
    GroomVector position,
  ) {
    if (!_finite(position)) throw ArgumentError('Invalid root position');
    double sum = 0,
        ax = 0,
        ay = 0,
        az = 0,
        bx = 0,
        by = 0,
        bz = 0,
        cx = 0,
        cy = 0,
        cz = 0;
    for (final (p, g) in _anchors) {
      final dx = p.$1 - position.$1,
          dy = p.$2 - position.$2,
          dz = p.$3 - position.$3;
      final d2 = dx * dx + dy * dy + dz * dz;
      if (d2 == 0) return (first: g.first, second: g.second, tip: g.tip);
      final w = 1 / d2;
      sum += w;
      ax += g.first.$1 * w;
      ay += g.first.$2 * w;
      az += g.first.$3 * w;
      bx += g.second.$1 * w;
      by += g.second.$2 * w;
      bz += g.second.$3 * w;
      cx += g.tip.$1 * w;
      cy += g.tip.$2 * w;
      cz += g.tip.$3 * w;
    }
    return (
      first: (ax / sum, ay / sum, az / sum),
      second: (bx / sum, by / sum, bz / sum),
      tip: (cx / sum, cy / sum, cz / sum),
    );
  }
}
