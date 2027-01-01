import 'dart:math' as math;

import 'package:scene_groom/scene_groom.dart';
import 'package:scene_groom/strand_sampling.dart';

import 'vegetation.dart';

/// Lightweight crown for instanced trees. One leader supports multiple
/// boughs. Each bough has a stem, individual leaves and a background spray.
final class TreeCrown {
  TreeCrown({
    this.leaders = 12,
    this.boughsPerLeader = 8,
    this.leaves = 32,
    this.coarseLeaves = 8,
    this.baseHeight = 1,
    this.centerScale = 1.52,
    VegetationLod? lod,
  }) : lod =
           lod ??
           VegetationLod(
             blendStart: 24,
             coarse: 39,
             fadeStart: 77,
             fadeEnd: 104,
             cull: 104,
           ) {
    RangeError.checkValueInInterval(leaders, 1, 0xffffffff, 'leaders');
    RangeError.checkValueInInterval(
      boughsPerLeader,
      1,
      0xffffffff ~/ leaders,
      'boughsPerLeader',
    );
    RangeError.checkValueInInterval(
      leaves,
      1,
      0xffffffff ~/ branches - 2,
      'leaves',
    );
    RangeError.checkValueInInterval(coarseLeaves, 1, leaves, 'coarseLeaves');
    if (!baseHeight.isFinite ||
        baseHeight < 0 ||
        !centerScale.isFinite ||
        centerScale <= 0) {
      throw ArgumentError('Invalid crown dimensions');
    }
  }

  final int leaders, boughsPerLeader, leaves, coarseLeaves;
  final double baseHeight, centerScale;
  final VegetationLod lod;

  int get branches => leaders * boughsPerLeader;
  int get nearStrips => branches * (leaves + 2);
  int get farStrips => branches * (coarseLeaves + 2);

  double centerHeight(double radius) => baseHeight + centerScale * radius;
  double radiusForHeight(double height) =>
      (height - baseHeight) / (1 + centerScale);
}

/// A cubic limb in root-local metres, tapered from base to tip.
final class TreeLimb {
  TreeLimb(this.base, this.first, this.second, this.tip, this.radii) {
    for (final (x, y, z) in [base, first, second, tip]) {
      if (!x.isFinite || !y.isFinite || !z.isFinite) {
        throw ArgumentError('Expected finite limb controls');
      }
    }
    if (!radii.$1.isFinite ||
        radii.$1 <= 0 ||
        !radii.$2.isFinite ||
        radii.$2 <= 0 ||
        first == base ||
        second == tip) {
      throw ArgumentError('Expected positive radii and nonzero end tangents');
    }
  }

  final GroomVector base, first, second, tip;
  final (double, double) radii;

  GroomVector pointAt(double t) {
    if (!t.isFinite || t < 0 || t > 1) throw RangeError.value(t);
    final s = 1 - t;
    double sample(double a, double b, double c, double d) =>
        s * s * s * a + 3 * t * s * (s * b + t * c) + t * t * t * d;
    return (
      sample(base.$1, first.$1, second.$1, tip.$1),
      sample(base.$2, first.$2, second.$2, tip.$2),
      sample(base.$3, first.$3, second.$3, tip.$3),
    );
  }
}

/// Author the trunk and main limbs, then grow four shoots per generation
/// from the last [terminals] limbs. The last generation carries leaves.
final class BranchingTree {
  BranchingTree({
    required Iterable<TreeLimb> limbs,
    required this.terminals,
    this.generations = 3,
    this.shootLength = .54,
    this.lengthVariation = .38,
    this.lengthDecay = .68,
    this.taper = .55,
    this.leavesPerShoot = 32,
    this.segments = 20,
    this.sides = 20,
  }) : limbs = List<TreeLimb>.unmodifiable(limbs) {
    RangeError.checkValueInInterval(
      terminals,
      1,
      this.limbs.length,
      'terminals',
    );
    if (!shootLength.isFinite ||
        shootLength <= 0 ||
        !lengthVariation.isFinite ||
        lengthVariation < 0 ||
        !(lengthDecay > 0 && lengthDecay <= 1) ||
        !(taper > 0 && taper <= 1)) {
      throw ArgumentError('Invalid shoot length, decay or taper');
    }
    RangeError.checkValueInInterval(generations, 1, 15, 'generations');
    RangeError.checkValueInInterval(
      segments,
      1,
      0xffffffff ~/ this.limbs.length,
      'segments',
    );
    RangeError.checkValueInInterval(sides, 3, 0x7ffffffe, 'sides');
    if (twigCount > 0xffffffff) throw ArgumentError('Too many twigs');
    RangeError.checkValueInInterval(
      leavesPerShoot,
      1,
      0xffffffff ~/ tips,
      'leavesPerShoot',
    );
  }

  final List<TreeLimb> limbs;
  final double shootLength, lengthVariation, lengthDecay, taper;
  final int terminals, generations, leavesPerShoot, segments, sides;
  int get firstTerminal => limbs.length - terminals;
  int get limbStrips => limbs.length * segments;
  int get ringVertices => (sides + 1) * 2;
  int get tips => terminals * (1 << (2 * generations));
  int get twigCount => (tips - terminals) * 4 ~/ 3;
  int get leafCount => tips * leavesPerShoot;

  /// Reconstruct one rest-pose shoot. Each generation adds a base-four
  /// digit above its parent's path. The fourth bud grows from the tip.
  TreeLimb shoot(int path, {required int depth}) {
    RangeError.checkValueInInterval(depth, 0, generations, 'depth');
    RangeError.checkValueInInterval(
      path,
      0,
      terminals * (1 << (2 * depth)) - 1,
      'path',
    );
    var limb = limbs[firstTerminal + path % terminals];
    int stride = terminals;
    for (int j = 0; j < depth; j++, stride *= 4) {
      final parent = path % stride, bud = (path ~/ stride) % 4;
      final k = (parent + bud * stride) * 13 + j * 7719;
      final u = bud == 3 ? 1.0 : .31 + .22 * bud + .12 * randomRoot(k);
      final p = limb.pointAt(u);
      final axis = (p - limb.pointAt(u - .08)).unit;
      final angle =
          bud * 2.4 + 2 * math.pi * randomRoot(parent * 13 + j * 7719 + 1);
      final GroomVector lateral = (
        math.cos(angle),
        randomRoot(k + 2) - .58,
        math.sin(angle),
      );
      final dir = (axis * .66 + lateral).unit;
      final length =
          (shootLength + lengthVariation * randomRoot(k + 3)) *
          math.pow(lengthDecay, j);
      final r = limb.radii.$2 * (.74 + .28 * randomRoot(k + 4));
      limb = TreeLimb(
        p,
        p + (axis * .20 + dir * .14) * length,
        p + (dir * .63 + (0.0, -.12, 0.0)) * length,
        p + dir * length,
        (r, r * taper),
      );
    }
    return limb;
  }

  /// Generation and local shoot path for a flat twig instance index.
  ({int depth, int path}) twigAt(int index) {
    RangeError.checkValidIndex(index, this, 'index', twigCount);
    int depth = 1, count = terminals * 4;
    while (index >= count) {
      index -= count;
      count *= 4;
      depth++;
    }
    return (depth: depth, path: index);
  }
}

extension on GroomVector {
  GroomVector operator +(GroomVector b) => ($1 + b.$1, $2 + b.$2, $3 + b.$3);
  GroomVector operator -(GroomVector b) => ($1 - b.$1, $2 - b.$2, $3 - b.$3);
  GroomVector operator *(double k) => ($1 * k, $2 * k, $3 * k);
  GroomVector get unit => this * (1 / math.sqrt($1 * $1 + $2 * $2 + $3 * $3));
}

/// Spreading elm with eight supporting limbs and sixteen terminal limbs.
final spreadingElm = BranchingTree(
  terminals: 16,
  limbs: [
    TreeLimb((0, -.12, 0), (-.24, .64, .04), (.19, .88, 0), (.11, 1.58, .04), (
      .312,
      .226,
    )),
    TreeLimb(
      (.10, 1.40, .04),
      (-.14, 2, .15),
      (-.72, 2.14, .20),
      (-.78, 3.43, .34),
      (.211, .10),
    ),
    TreeLimb(
      (.10, 1.28, 0),
      (.54, 2.13, -.09),
      (1.19, 1.59, -.34),
      (1.85, 2.50, -.43),
      (.162, .078),
    ),
    TreeLimb(
      (.08, 1.59, 0),
      (.17, 2.51, -.14),
      (.61, 2.58, -.32),
      (.48, 3.59, -.56),
      (.154, .071),
    ),
    TreeLimb(
      (-.24, 1.97, .16),
      (-.92, 2.51, .21),
      (-1.42, 1.99, .53),
      (-2.15, 2.81, .59),
      (.133, .06),
    ),
    TreeLimb(
      (.23, 1.53, -.05),
      (.78, 1.97, -.8),
      (.26, 2.15, -1.34),
      (.97, 2.64, -2.14),
      (.095, .046),
    ),
    TreeLimb(
      (-.60, 2.56, .25),
      (-.53, 3.13, .77),
      (.14, 2.96, 1.26),
      (.41, 3.67, 1.82),
      (.096, .04),
    ),
    TreeLimb(
      (1.02, 1.905, -.251),
      (1.33, 1.95, -.09),
      (1.78, 2.01, .54),
      (2.54, 2.37, 1.03),
      (.060, .030),
    ),
    TreeLimb(
      (-.74, 3.15, .31),
      (-.88, 3.66, .48),
      (-.40, 4.38, .49),
      (-.54, 4.79, .73),
      (.104, .03),
    ),
    TreeLimb(
      (-.70, 2.81, .29),
      (-1.1, 3.68, .22),
      (-1.65, 3.39, .10),
      (-2.16, 4.26, .04),
      (.088, .03),
    ),
    TreeLimb(
      (-2.10, 2.75, .58),
      (-2.46, 3.2, .72),
      (-2.89, 2.74, .90),
      (-3.20, 3.1, 1.15),
      (.062, .025),
    ),
    TreeLimb(
      (-1.35, 2.32, .42),
      (-1.29, 2.55, .97),
      (-1.93, 2.31, 1.49),
      (-2.02, 2.66, 1.83),
      (.066, .022),
    ),
    TreeLimb(
      (.48, 3.51, -.53),
      (.61, 4.03, -.57),
      (.98, 4.16, -.58),
      (1.18, 4.82, -.67),
      (.072, .026),
    ),
    TreeLimb(
      (.38, 2.73, -.28),
      (.91, 3.32, -.13),
      (1.58, 2.96, .28),
      (1.97, 3.81, .50),
      (.088, .029),
    ),
    TreeLimb(
      (.96, 2.62, -2.12),
      (1.54, 3.03, -2.25),
      (1.78, 2.73, -2.63),
      (2.11, 3.08, -2.58),
      (.05, .021),
    ),
    TreeLimb(
      (.61, 2.26, -1.46),
      (.40, 2.53, -1.86),
      (-.4, 2.31, -2.24),
      (-.74, 2.71, -2.45),
      (.044, .02),
    ),
    TreeLimb(
      (1.81, 2.46, -.42),
      (2.29, 3.07, -.41),
      (2.56, 2.84, -.35),
      (2.92, 3.43, -.12),
      (.073, .028),
    ),
    TreeLimb(
      (1.42, 2.11, -.36),
      (1.97, 2.36, -.76),
      (2.28, 1.93, -1.03),
      (2.78, 2.29, -1.16),
      (.055, .019),
    ),
    TreeLimb(
      (1.79, 2.44, -.43),
      (2.03, 2.98, -.62),
      (1.64, 3.42, -.75),
      (1.96, 4.05, -1.13),
      (.056, .025),
    ),
    TreeLimb(
      (2.50, 2.35, 1.0),
      (2.89, 2.56, 1.22),
      (3.10, 2.49, 1.48),
      (3.37, 2.91, 1.59),
      (.039, .016),
    ),
    TreeLimb(
      (1.88, 2.13, .54),
      (2.20, 2.50, .90),
      (1.98, 2.83, 1.29),
      (2.24, 3.04, 1.64),
      (.037, .018),
    ),
    TreeLimb(
      (.38, 3.61, 1.8),
      (.82, 4.19, 1.92),
      (1.47, 3.95, 2.05),
      (1.79, 4.26, 2.41),
      (.042, .02),
    ),
    TreeLimb(
      (-.28, 3.04, .98),
      (-.35, 3.6, 1.51),
      (-.97, 3.68, 1.72),
      (-1.13, 4.03, 2.09),
      (.051, .019),
    ),
    TreeLimb(
      (.56, 1.82, -.16),
      (.84, 2.19, .28),
      (.55, 2.64, .72),
      (.95, 2.95, 1.12),
      (.061, .021),
    ),
  ],
);
