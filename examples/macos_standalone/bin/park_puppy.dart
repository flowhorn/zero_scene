import 'dart:math' as math;
import 'dart:typed_data';

import 'package:scene_groom/scene_groom.dart';

// Metal patch IDs are local to the demo. The file refers to named surfaces.
final _surfaces = [
  'back',
  'ruff',
  'haunch',
  'head',
  'leftEar',
  'rightEar',
  'leftMuzzle',
  'rightMuzzle',
  'chin',
  'tail',
  for (final leg in ['leftFront', 'rightFront', 'leftHind', 'rightHind'])
    for (final section in ['Upper', 'Lower', 'Paw']) '$leg$section',
];

/// Validate before generating Metal source. The root domain on each patch
/// is longitude and sine latitude, with one seed range per layer.
String puppyRegions(SurfaceGroom groom) {
  final grid = groom.profile.roots;
  if (grid.x != 0 ||
      grid.z != -1 ||
      grid.width != 2 * math.pi ||
      grid.depth != 2 ||
      groom.layerCount > 256 ||
      groom.count > 250000 ||
      groom.profile.segments > 8) {
    throw const FormatException('Unsupported puppy root domain or draw size');
  }
  final entries = <String>[];
  for (final r in groom.regions) {
    final id = r.surface == 'bridge' ? 45 : _surfaces.indexOf(r.surface);
    if (id < 0) throw FormatException('Unknown puppy surface: ${r.surface}');
    final fields =
        '{$id, ${r.length}, ${r.loft}, ${r.clump}, '
        '${r.guardFraction}, ${r.sheen}, ${r.transmission}';
    for (int layer = 0; layer < r.layers; layer++) {
      entries.add('$fields, ${layer < r.undercoatLayers ? 1 : 0}}');
    }
  }
  return '''struct FurRegion {
    uint patch;
    float length, loft, clump, guardFraction, sheen, transmission;
    uint undercoat;
  };
  constant FurRegion regions[] = { ${entries.join(', ')} };''';
}

// Seconds, X, Z. Equal successive points are rests. The camera glides
// independently so planted paws stay at fixed coordinates during a rest.
const _trail = <(double, double, double)>[
  (0, -.17, -.89),
  (1.7, -.17, -.89),
  (2.65, .69, -1.02),
  (3.65, 1.14, -2.36),
  (4.8, -.25, -3.36),
  (5.8, -1.18, -2.35),
  (6.95, -.14, -1.48),
  (7.95, 1.07, -1.78),
  (9.1, 1.38, -3.07),
  (10.4, .03, -3.82),
  (11.4, -.78, -2.87),
  (12.65, .12, -2.27),
  (15.1, .12, -2.27),
  (16.15, .86, -3.08),
  (17.35, .27, -4.25),
  (18.6, -1.42, -4.17),
  (19.8, -1.35, -3.38),
  (20.9, -.52, -2.73),
  (22.15, .52, -3.73),
  (23.55, -.75, -4.72),
  (24.65, -1.96, -3.86),
  (25.95, -1.72, -2.68),
  (27.1, -.95, -2.04),
  (29.4, -.95, -2.04),
  (30.4, -.04, -2.65),
  (31.7, -1.47, -3.75),
  (33, -2.27, -2.24),
  (34.15, -1.48, -1.13),
  (35.2, -.12, -1.42),
  (36.35, .07, -3.01),
  (37.6, -1.55, -3.04),
  (38.72, -1.72, -1.44),
  (40, -.17, -.89),
];

/// Cubic Hermite interpolation with zero velocity at both ends of a rest.
math.Point<double> _position(double time) {
  final t = time % _trail.last.$1;
  final i = _trail.lastIndexWhere((p) => p.$1 <= t);
  math.Point<double> point(int j) {
    final p = _trail[j % (_trail.length - 1)];
    return math.Point(p.$2, p.$3);
  }

  math.Point<double> tangent(int j) {
    final a = point(j - 1), b = point(j), c = point(j + 1);
    if (a == b || b == c) return const math.Point(0.0, 0.0);
    return (c - a) * .5;
  }

  if (point(i) == point(i + 1)) return point(i);
  final u = (t - _trail[i].$1) / (_trail[i + 1].$1 - _trail[i].$1);
  final s = 1 - u;
  return point(i) * (s * s * (1 + 2 * u)) +
      tangent(i) * (u * s * s) +
      point(i + 1) * (u * u * (3 - 2 * u)) -
      tangent(i + 1) * (u * u * s);
}

// Integrate distance once. Tying the paws to distance rather than elapsed
// time lets the stride slow down on a bend and stop without skating.
const _hz = 60;
final _distance = () {
  final table = <double>[0];
  var previous = _position(0);
  for (int i = 1; i <= _trail.last.$1 * _hz; i++) {
    final p = _position(i / _hz);
    table.add(table.last + p.distanceTo(previous));
    previous = p;
  }
  return table;
}();

final _rests = [
  for (var i = 1; i < _trail.length; i++)
    if (_trail[i].$2 == _trail[i - 1].$2 && _trail[i].$3 == _trail[i - 1].$3)
      (_trail[i - 1].$1, _trail[i].$1),
];

typedef PuppyPose = ({
  double x,
  double z,
  double yaw,
  double stride,
  double turn,
  double run,
  double attention,
});

PuppyPose puppyPose(double seconds) {
  final t = seconds % _trail.last.$1;
  final p = _position(t);
  math.Point<double> direction(double at) =>
      _position(at + .04) - _position(at - .04);
  final velocity = direction(t);
  final speed = velocity.magnitude / .08;
  var yaw = math.atan2(velocity.x, velocity.y);
  // Anticipate a stop before turning to face the camera. Include the
  // approach to the first rest from the previous lap.
  var attention = 0.0;
  for (final (start, end) in _rests) {
    final time = start == 0 && t > _trail.last.$1 - 1 ? t - _trail.last.$1 : t;
    final gap = math.max(start - time, time - end);
    attention = math.max(attention, _smooth(1 - gap / .64));
    if (time < start || time > end) continue;
    final a = direction(start), b = direction(end);
    final u = _smooth((t - start) / (end - start));
    yaw = math.atan2(a.x, a.y) * (1 - u) + math.atan2(b.x, b.y) * u;
  }
  final sample = t * _hz;
  final j = sample.floor();
  final d = _distance[j] + (_distance[j + 1] - _distance[j]) * (sample - j);
  final ahead = direction(t + .16);
  final turn = math.atan2(ahead.x, ahead.y) - yaw;
  return (
    x: p.x,
    z: p.y,
    yaw: yaw,
    stride: d * _cycles / _distance.last,
    turn: math.sin(turn) * _smooth(speed / 1.1),
    run: _smooth(speed / 1.1),
    attention: attention,
  );
}

// The left and right limbs are staggered in a canter. Front and hind
// landings bracket the gathered and extended parts of each stride.
final _cycles = (_distance.last / .78).round();
const _landings = [-.056, .056, .405, .535];
final _footprints = List.generate(
  4,
  (leg) => List.generate(_cycles, (i) {
    final distance =
        ((i + _landings[leg]) % _cycles) * _distance.last / _cycles;
    var lo = 0, hi = _distance.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) ~/ 2;
      if (_distance[mid] < distance) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final f = (distance - _distance[lo]) / (_distance[hi] - _distance[lo]);
    final pose = puppyPose((lo + f) / _hz);
    final x = leg.isEven ? -.079 : .079, z = leg < 2 ? .16 : -.137;
    final c = math.cos(pose.yaw), s = math.sin(pose.yaw);
    return math.Point(pose.x + x * c + z * s, pose.z + z * c - x * s);
  }),
);

double _smooth(double t) {
  final s = t.clamp(0.0, 1.0);
  return s * s * (3 - 2 * s);
}

/// Fill the puppy portion of the park camera block. Only the four foot
/// targets and pose parameters change per frame, even for a dense coat.
void writePuppyPose(Float32List block, double seconds) {
  final t = seconds % _trail.last.$1;
  final pose = puppyPose(t);
  double event(double a, double b, double c, double d) =>
      _smooth((t - a) / (b - a)) * _smooth((d - t) / (d - c));
  final bow = event(.75, 1.17, 1.46, 1.89) + event(28.52, 28.96, 29.24, 29.62);
  final sniff =
      event(12.18, 12.76, 13.13, 13.68) + event(26.65, 27.28, 27.8, 28.29);
  // Parabolic flight between takeoff and landing, with a short easing
  // interval where the legs absorb the change in vertical velocity.
  double leap(double apex) {
    final u = (t - apex) / .205;
    final h = math.max(0.0, 1 - u * u);
    return h * _smooth(h / .24);
  }

  final jump = leap(2.12) + leap(6.67) + leap(20.46) + leap(29.92);
  block.setAll(20, [
    pose.x,
    pose.z,
    pose.yaw,
    pose.stride * 2 * math.pi,
    pose.run,
    pose.attention,
    pose.turn,
    jump,
    bow,
    sniff,
    0,
    0,
  ]);
  final c = math.cos(pose.yaw), s = math.sin(pose.yaw);
  for (var leg = 0; leg < 4; leg++) {
    final stride = pose.stride - _landings[leg];
    final i = stride.floor();
    final u = ((stride - i - .17) / .66).clamp(0.0, 1.0);
    final feet = _footprints[leg];
    final a = feet[i % _cycles], b = feet[(i + 1) % _cycles];
    final at = a + (b - a) * _smooth(u);
    final dx = at.x - pose.x, dz = at.y - pose.z;
    final side = leg.isEven ? -1.0 : 1.0;
    final front = leg < 2;
    final restX = side * (.08 + .029 * bow);
    final restZ = front ? .17 + .148 * bow : -.142;
    final lift = math.pow(math.sin(math.pi * u), 1.6) * pose.run;
    block.setAll(32 + 4 * leg, [
      restX + (dx * c - dz * s - restX) * pose.run,
      .041 + lift * (front ? .135 : .114),
      restZ + (dx * s + dz * c - restZ) * pose.run,
      lift * (.69 - u) * 1.75,
    ]);
  }
}
