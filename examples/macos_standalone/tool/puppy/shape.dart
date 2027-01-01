import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../bin/park_skin.dart' show puppyRegionNames;

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _bell(double k, double x) => math.exp(-k * x * x);
double _unit(double x) => x.clamp(0.0, 1.0);

/// Joins two distances with a fillet about [k] wide.
double blend(double a, double b, double k) {
  final h = math.max(0.0, k - (a - b).abs()) / k;
  return math.min(a, b) - h * h * k * .25;
}

/// Joint names with their parents and bind positions, in metres. Every joint
/// has an identity bind rotation. Parents come first.
final puppyJoints = <String, (String?, Vector3)>{
  'Pelvis': (null, _rump),
  'Spine': ('Pelvis', (_rump + _chest) * .5),
  'Chest': ('Spine', _chest),
  'Neck': ('Chest', _ruff.centre),
  'Collar': ('Neck', _neck + Vector3(0, -.004, .003)),
  'Head': ('Neck', _skull),
  'Jaw': ('Head', _skull + Vector3(0, -.07, .045)),
  for (final (side, x) in _sides) ...{
    'Ear.$side': ('Head', _hinge(x)),
    'EarTip.$side': (
      'Ear.$side',
      _hinge(x) + _earFrame(x).transformed(Vector3(0, -.12, 0)),
    ),
  },
  for (var i = 0; i < 4; i++)
    'Tail.$i': (i == 0 ? 'Pelvis' : 'Tail.${i - 1}', _tail(i / 4)),
  for (final end in ['Front', 'Hind'])
    for (final (side, x) in _sides) ...{
      'Upper$end.$side': (
        end == 'Front' ? 'Chest' : 'Pelvis',
        _leg(end == 'Front', x).joint,
      ),
      'Lower$end.$side': ('Upper$end.$side', _leg(end == 'Front', x).knee),
      'Paw$end.$side': ('Lower$end.$side', _leg(end == 'Front', x).paw),
    },
};

const _sides = [('L', -1.0), ('R', 1.0)];
final _chest = Vector3(0, .296, .145), _rump = Vector3(0, .288, -.155);
final _neck = _chest + Vector3(0, .089, .045);
final _skull = _neck + Vector3(0, .083, .069);

// The ears stick out in the bind pose, so they don't fuse with the cheeks.
const _earLift = 1.15;
Vector3 _hinge(double side) => _skull + Vector3(side * .106, .061, -.012);
Matrix3 _earFrame(double side) => Matrix3.rotationZ(side * _earLift);

final _tailRoot = _rump + Vector3(0, .047, -.075);
Vector3 _tail(double s) =>
    _tailRoot +
    Matrix3.rotationX(.4).transformed(Vector3(0, .077 * s * s, -.32 * s));

({Vector3 joint, Vector3 knee, Vector3 paw}) _leg(bool front, double side) {
  final joint =
      (front ? _chest : _rump) + Vector3(.056 * side, 0, front ? .006 : -.004);
  final paw = Vector3(.08 * side, .041, front ? .17 : -.142);
  final reach = joint - paw;
  final outward = Vector3(0, -reach.z, reach.y)..normalize();
  final flex = math.sqrt(.151 * .151 - .25 * reach.length2);
  return (
    joint: joint,
    knee:
        (joint + paw) * .5 +
        outward * ((front ? -.68 : .84) * flex) +
        Vector3(side * .01, 0, 0),
    paw: paw,
  );
}

/// An ellipsoid with its own frame. [warp] undoes a deformation in units of
/// the radii, so the formulas match a point on the unit sphere.
final class Part {
  Part(
    this.region,
    this.centre,
    this.radius, {
    Matrix3? frame,
    required this.bones,
    required this.paint,
    this.warp,
    this.skinReach = .012,
  }) : frame = frame ?? Matrix3.identity();

  final String region;
  final Vector3 centre, radius;
  final Matrix3 frame;

  /// Joint weights at a point on the unit sphere.
  final Map<String, double> Function(Vector3 uv) bones;

  /// Colour and hair direction, in this part's frame.
  final (Vector3, Vector3) Function(Vector3 uv) paint;
  final void Function(Vector3 uv)? warp;

  /// How far this part's joints influence its neighbours.
  final double skinReach;

  Vector3 uv(Vector3 p) {
    final local = frame.transposed().transformed(p - centre)..divide(radius);
    warp?.call(local);
    return local;
  }

  double distance(Vector3 p) {
    final q = uv(p);
    final k = q.length;
    if (k < 1e-6) return -math.min(radius.x, math.min(radius.y, radius.z));
    final slope = math.sqrt(
      math.pow(q.x / radius.x, 2) +
          math.pow(q.y / radius.y, 2) +
          math.pow(q.z / radius.z, 2),
    );
    return k * (k - 1) / slope;
  }
}

Map<String, double> Function(Vector3) _only(String bone) {
  final weights = {bone: 1.0};
  return (_) => weights;
}

Vector3 _mix(Vector3 a, Vector3 b, double t) => a + (b - a) * t;

Part _limb(
  String region,
  Vector3 a,
  Vector3 b,
  double r, {
  required Map<String, double> Function(Vector3) bones,
  required (Vector3, Vector3) Function(Vector3) paint,
  required void Function(Vector3) warp,
  double deep = 1,
}) {
  final y = (a - b)..normalize();
  final x = y.cross(Vector3(0, 0, 1))..normalize();
  return Part(
    region,
    (a + b) * .5,
    Vector3(r, a.distanceTo(b) * .5 + r * .7, r * deep),
    frame: Matrix3.columns(x, y, x.cross(y)),
    bones: bones,
    paint: paint,
    warp: warp,
  );
}

final _cream = Vector3(.986, .806, .565), _pale = Vector3(.94, .797, .607);

final _ruff = _limb(
  'ruff',
  _skull - Vector3(0, .028, .027),
  _chest - Vector3(0, .026, 0),
  .106,
  deep: 1.08,
  bones: (uv) {
    final up = _smooth(-.75, .0, uv.y), top = _smooth(-.05, .8, uv.y);
    return {'Chest': 1 - up, 'Neck': up * (1 - top), 'Head': top};
  },
  paint: (uv) => (_cream, Vector3(.28 * uv.x, -1, -.35)),
  warp: (uv) {
    final s = 1 - .082 * uv.y - .07 * _bell(22, uv.y - .12);
    uv
      ..x /= s
      ..z /= s;
  },
);

/// The puppy as one blended solid, with everything the skin needs at a point.
final class PuppyShape {
  PuppyShape(this.dark, this.light) {
    final honey = _mix(dark, light, .63);
    final trunk = ((_chest + _rump) * .5);
    _body = Part(
      'back',
      trunk,
      Vector3(.106, .111, .267),
      bones: (uv) {
        final t = _smooth(-.62, .0, uv.z), u = _smooth(.0, .62, uv.z);
        return {'Pelvis': 1 - t, 'Spine': t * (1 - u), 'Chest': u};
      },
      paint: (uv) {
        final bib = _smooth(.3, 1, -uv.y);
        return (
          _mix(honey, Vector3(.993, .87, .698), .79 * bib),
          Vector3(.14 * uv.x, -.62 - .5 * bib, -1),
        );
      },
      warp: (uv) {
        final waist = _bell(19, uv.z + .24);
        final s = (1 + .32 * uv.z * uv.z) * (1 - .105 * waist);
        uv
          ..y -= .16 * waist * (.55 - .45 * uv.y)
          ..x /= s
          ..y /= s;
      },
    );
    _haunch = Part(
      'haunch',
      _rump,
      Vector3(.097, .104, .104),
      bones: _only('Pelvis'),
      paint: (uv) => (honey, Vector3(.14 * uv.x, -.62, -1)),
    );
    _neckPart = Part(
      _ruff.region,
      _ruff.centre,
      _ruff.radius,
      frame: _ruff.frame,
      bones: _ruff.bones,
      warp: _ruff.warp,
      paint: (uv) {
        final bib = _smooth(-.05, .96, uv.z - .64 * uv.y);
        final base = _mix(_cream, light, _unit(.52 + .4 * uv.y));
        return (
          _mix(base, Vector3(.993, .87, .698), .79 * bib),
          Vector3(.28 * uv.x, -1, -.35),
        );
      },
    );
    _head = Part(
      'head',
      _skull,
      Vector3(.138, .128, .124),
      bones: _only('Head'),
      paint: (uv) => (_face(_mix(honey, _cream, .47), uv), _faceFlow(uv)),
      warp: _warpFace,
      skinReach: .008,
    );
    _bridge = Part(
      'bridge',
      _skull + Vector3(0, -.038, .105),
      Vector3(.071, .044, .072),
      bones: _only('Head'),
      paint: (uv) => (
        _mix(Vector3(1, .885, .71), _cream, _smooth(.07, .93, uv.y)) *
            (1 - .32 * _smooth(.58, .98, uv.z) * _unit(uv.y + .51)),
        Vector3(uv.x, .4, -1),
      ),
      warp: (uv) => uv
        ..x /= 1 - .39 * uv.z.clamp(-1.0, 1.0)
        ..y += .34 * uv.z,
      skinReach: .004,
    );
    for (final (side, x) in _sides) {
      _muzzle.add(_muzzlePart(side == 'L' ? 'left' : 'right', x));
      _ears.add(_earPart(side, x));
    }
    for (final front in [true, false]) {
      for (final (side, x) in _sides) {
        _legs.add(_legParts(front, side, x, honey));
      }
    }
    _tailPaint = honey;
  }

  /// Pigment of the ears and the brightest coat.
  final Vector3 dark, light;
  late final Part _body, _haunch, _neckPart, _head, _bridge;
  final _muzzle = <Part>[], _ears = <Part>[];
  final _legs = <List<Part>>[];
  late final Vector3 _tailPaint;

  // The chin hangs open in the bind pose. The mouth is cut out behind it.
  final _chin = Part(
    'chin',
    _skull + Vector3(0, -.1085, .106),
    Vector3(.057, .021, .063),
    bones: _only('Jaw'),
    paint: (uv) => (_cream, Vector3(uv.x * .3, -.52, -1)),
    skinReach: .003,
  );
  final _mouth = Part(
    'mouth',
    _skull + Vector3(0, -.0885, .145),
    Vector3(.085, .0075, .085),
    bones: _only('Head'),
    paint: (_) => (Vector3(.14, .035, .038), Vector3(0, 0, -1)),
  );

  static (double, double, double, double) _features(Vector3 uv) {
    final x = uv.x.abs(), y = uv.y;
    double length(double a, double b) => math.sqrt(a * a + b * b);
    return (
      _smooth(.35, .8, uv.z),
      length(x - .433, (y - .138) * .98),
      length((x - .391) * .7, y - .356),
      length(x - .56, (y + .32) * .89),
    );
  }

  static void _warpFace(Vector3 uv) {
    final (mask, socket, brow, cheek) = _features(uv);
    uv
      ..y += .03 * _smooth(.15, .55, uv.y) * _unit(uv.z)
      ..z -=
          mask *
          (.065 * _bell(47, brow) -
              .065 * _bell(47, socket) +
              .177 * _bell(14, cheek) +
              .153 *
                  math.exp(-19 * uv.x * uv.x - 8 * (uv.y + .26) * (uv.y + .26)))
      ..x /= 1 - .043 * uv.y - .036 * _bell(23, uv.y);
  }

  static Vector3 _faceFlow(Vector3 uv) {
    final brow =
        math.exp(
          -66 * math.pow(uv.x.abs() - .44, 2) - 48 * math.pow(uv.y - .325, 2),
        ) *
        _unit(uv.z);
    return Vector3(1.2 * uv.x, 1.52 * uv.y - .16 - .29 * brow, -.95);
  }

  static Vector3 _face(Vector3 base, Vector3 uv) {
    final (mask, socket, brow, cheek) = _features(uv);
    final blaze =
        1 -
        _smooth(
          .055,
          .29,
          (uv.x + .025 * math.sin(uv.y * 6)).abs() + .16 * uv.y,
        );
    var color = _mix(
      base,
      Vector3(.99, .88, .69),
      blaze * .74 * _smooth(.35, .76, uv.z),
    );
    color *= 1 - .47 * _smooth(.63, .93, uv.x.abs());
    color *= 1 - .5 * (1 - _smooth(.113, .282, socket)) * _unit(uv.z * 2);
    color = _mix(
      color,
      Vector3(1, .919, .725),
      .5 * (1 - _smooth(.053, .19, brow)) * mask,
    );
    return _mix(
      color,
      Vector3(1, .865, .657),
      .92 * (1 - _smooth(.04, .495, cheek)) * mask,
    );
  }

  Part _muzzlePart(String side, double x) => Part(
    '${side}Muzzle',
    _skull + Vector3(.017 * x, -.052, .114),
    Vector3(.055, .035, .065),
    bones: _only('Head'),
    skinReach: .004,
    paint: (uv) {
      var color = _mix(_pale, Vector3(1, .888, .693), .64);
      color *= 1 - .24 * _smooth(.45, .95, -uv.y);
      color = _mix(color, Vector3(.983, .835, .638), _smooth(0, .84, uv.y));
      color *= 1 - .31 * _smooth(.42, .97, -uv.y);
      color *= 1 - .32 * _smooth(.58, .98, uv.z) * _unit(uv.y + .51);
      return (color, Vector3(uv.x, -.54, -.67));
    },
    warp: (uv) => uv
      ..x /= 1 - .236 * uv.z.clamp(-1.0, 1.0)
      ..y += .17 * uv.z
      ..z += .09 * uv.y,
  );

  Part _earPart(String side, double x) => Part(
    side == 'L' ? 'leftEar' : 'rightEar',
    _hinge(x) + _earFrame(x).transformed(Vector3(0, -.081, 0)),
    Vector3(.039, .106, .075),
    frame: _earFrame(x),
    skinReach: .005,
    bones: (uv) {
      final ear = _smooth(-.95, -.25, -uv.y), tip = _smooth(.05, .8, -uv.y);
      return {
        'Head': 1 - ear,
        'Ear.$side': ear * (1 - tip),
        'EarTip.$side': ear * tip,
      };
    },
    paint: (uv) {
      var color = _mix(dark, light, .23 + .165 * uv.y);
      color *= .94 + .08 * math.sin(uv.z * 6 + uv.y * 1.6);
      color *= 1 - .19 * _smooth(.22, .93, -uv.y);
      return (
        color,
        Vector3(
          .15 * uv.x,
          -1.23,
          .23 * uv.z + .15 * math.sin(uv.y * 5 + uv.z * 9),
        ),
      );
    },
    warp: (uv) {
      final y = uv.y.clamp(-1.0, 1.0);
      uv
        ..x -= x * .18 * (1 - y * y) + .15 * math.sin(uv.z * 5 + y * 2)
        ..z += .2 * y * y
        ..x /= 1 + .26 * y
        ..z /= 1 + .33 * y;
    },
  );

  List<Part> _legParts(bool front, String side, double x, Vector3 honey) {
    final end = front ? 'Front' : 'Hind';
    final name = '${side == 'L' ? 'left' : 'right'}$end';
    final (:joint, :knee, :paw) = _leg(front, x);
    return [
      _limb(
        '${name}Upper',
        joint,
        knee,
        front ? .044 : .058,
        bones: _only('Upper$end.$side'),
        paint: (uv) => (
          _mix(
            honey * (.924 + .026 * uv.y),
            Vector3(.965, .786, .547),
            .28 - .21 * uv.y,
          ),
          Vector3(0, -1, -.22),
        ),
        warp: (uv) {
          final y = uv.y.clamp(-1.2, 1.2);
          final s = (1 + .32 * y * y) * (1 - .22 * _smooth(.02, .91, -y));
          uv
            ..x /= s * (1 - .12 * y)
            ..z /= s;
        },
      ),
      _limb(
        '${name}Lower',
        knee,
        paw,
        front ? .033 : .031,
        bones: _only('Lower$end.$side'),
        paint: (uv) => (
          _mix(_cream, Vector3(.821, .594, .345), _unit(.58 + .62 * uv.y)),
          Vector3(.07 * uv.x, -1, -.15),
        ),
        warp: (uv) {
          final y = uv.y.clamp(-1.2, 1.2);
          final s = 1 + .62 * y * y + .08 * y;
          if (!front) uv.z += 1.19 * math.max(0, 1 - y * y);
          uv
            ..x /= s
            ..z /= s;
        },
      ),
      Part(
        '${name}Paw',
        paw,
        Vector3(.046, .036, .056),
        bones: _only('Paw$end.$side'),
        paint: (_) => (_pale, Vector3(0, -.52, -1)),
        skinReach: .007,
      ),
      for (var toe = -1; toe <= 1; toe++)
        Part(
          '${name}Paw',
          paw + Vector3(toe * .022, -.009, .033),
          Vector3(.018, .021, .021),
          bones: _only('Paw$end.$side'),
          paint: (_) => (_pale, Vector3(0, -.52, -1)),
          skinReach: .004,
        ),
    ];
  }

  late final _core = [
    _body,
    _haunch,
    _neckPart,
    _head,
    _bridge,
    ..._muzzle,
    _chin,
    ..._ears,
  ];

  ({double distance, double along}) _tailAt(Vector3 p) {
    var best = double.infinity, along = 0.0;
    const steps = 20;
    for (var i = 0; i < steps; i++) {
      final a = _tail(i / steps), b = _tail((i + 1) / steps);
      final ab = b - a;
      final t = _unit((p - a).dot(ab) / ab.length2);
      final s = (i + t) / steps;
      final r = .027 * math.sqrt(math.max(0, 1 - math.pow(s, 2.4)));
      final d = p.distanceTo(a + ab * t) - r;
      if (d < best) {
        best = d;
        along = s;
      }
    }
    return (distance: best, along: along);
  }

  /// Signed distance to the skin, negative inside. Approximate further away.
  double distance(Vector3 p) {
    var face = blend(_head.distance(p), _bridge.distance(p), .007);
    final pads = blend(_muzzle[0].distance(p), _muzzle[1].distance(p), .003);
    face = blend(face, pads, .005);
    face = blend(face, _chin.distance(p), .012);
    face = math.max(face, -_mouth.distance(p));
    for (final ear in _ears) {
      face = math.min(face, blend(face, ear.distance(p), .014));
    }
    var trunk = blend(_body.distance(p), _haunch.distance(p), .03);
    trunk = blend(trunk, _neckPart.distance(p), .035);
    trunk = blend(trunk, _tailAt(p).distance, .03);
    var skin = trunk;
    for (final leg in _legs) {
      var d = blend(leg[0].distance(p), leg[1].distance(p), .016);
      d = blend(d, leg[2].distance(p), .014);
      for (final toe in leg.skip(3)) {
        d = blend(d, toe.distance(p), .004);
      }
      // Legs blend with the trunk but never with each other.
      skin = math.min(skin, blend(trunk, d, .026));
    }
    final joined = blend(skin, face, .03);
    // Keep the mouth open where the throat would fill it again.
    return math.max(joined, -_mouth.distance(p));
  }

  Vector3 normal(Vector3 p) {
    const e = .0012;
    double slope(Vector3 d) => distance(p + d) - distance(p - d);
    return Vector3(
      slope(Vector3(e, 0, 0)),
      slope(Vector3(0, e, 0)),
      slope(Vector3(0, 0, e)),
    )..normalize();
  }

  /// Colour, hair direction, coat region and joint weights of a skin point.
  ({Vector3 color, Vector3 comb, int region, Map<String, double> weights})
  describe(Vector3 p) {
    final tail = _tailAt(p);
    final parts = [
      ..._core,
      // The thighs nearly touch, so each side only knows its own legs.
      for (final (i, leg) in _legs.indexed)
        if (p.x.abs() < .004 || (p.x > 0) == i.isOdd) ...leg,
    ];
    final distances = [for (final part in parts) part.distance(p)];
    final nearest = math.min(distances.reduce(math.min), tail.distance);
    final color = Vector3.zero(), comb = Vector3.zero();
    final weights = <String, double>{};
    final votes = <String, double>{};
    void add(
      String region,
      double distance,
      double reach,
      (Vector3, Vector3) paint,
      Map<String, double> bones,
    ) {
      final gap = distance - nearest;
      final tint = math.exp(-gap / .005), pull = math.exp(-gap / reach);
      color.add(paint.$1 * tint);
      comb.add(paint.$2.normalized() * tint);
      votes[region] = (votes[region] ?? 0) + tint;
      bones.forEach((bone, w) {
        weights[bone] = (weights[bone] ?? 0) + w * pull;
      });
    }

    for (final (i, part) in parts.indexed) {
      if (distances[i] - nearest > .09) continue;
      final uv = part.uv(p)..normalize();
      final (tint, flow) = part.paint(uv);
      add(part.region, distances[i], part.skinReach, (
        tint,
        part.frame.transformed(flow),
      ), part.bones(uv));
    }
    if (tail.distance - nearest < .09) {
      final s = tail.along;
      final at = s * 4, i = math.min(3, at.floor());
      final t = _smooth(.55, 1, at - i);
      add(
        'tail',
        tail.distance,
        .01,
        (
          _mix(_tailPaint, Vector3(.982, .843, .648), _smooth(.62, .95, s)),
          Matrix3.rotationX(.4).transformed(Vector3(0, .48 * s, -1)),
        ),
        {'Tail.$i': 1 - t, if (i < 3) 'Tail.${i + 1}': t},
      );
    }
    final total = votes.values.fold(0.0, (a, b) => a + b);
    color.scale(1 / total);
    // Shade the creases between the muzzle pads and around them.
    final [left, right] = [for (final pad in _muzzle) pad.distance(p)];
    final pads = math.min(left, right);
    final rest = math.min(_head.distance(p), _bridge.distance(p));
    double crease(double a, double b) =>
        math.exp(-(a - b).abs() / .003) *
        (1 - _smooth(.002, .008, math.min(a, b) - nearest));
    color.scale(
      (1 - .3 * crease(left, right)) * (1 - .24 * crease(pads, rest)),
    );
    var region = votes.entries.reduce((a, b) => a.value > b.value ? a : b).key;
    if (_mouth.distance(p) < .0012) {
      region = 'mouth';
      color.setValues(.14, .035, .038);
    }
    return (
      color: color,
      comb: comb,
      region: puppyRegionNames.indexOf(region),
      weights: weights,
    );
  }
}
