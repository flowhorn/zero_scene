part of 'build_city_tiles.dart';

// Pack the material, building seed, orientation and signed plane distance
// near each silhouette. A secondary ray can recover a facade's actual plane
// instead of shading the staircase edges of the rasterized height field.
final surfaces = Uint8List(2048 * 2048 * 4);
final _walls = <(Vector3, Vector3, int)>[];
void rememberWall(Vector3 a, Vector3 b, Vector3 c, int tag) {
  for (final (p, q) in [(a, b), (b, c), (c, a)]) {
    if ((p.y - q.y).abs() < .5 && p.y > 3 && (q - p).length > 1.3) {
      _walls.add((p, q, tag));
    }
  }
}

void _planes() {
  final score = Float32List(2048 * 2048)..fillRange(0, 2048 * 2048, 100);
  for (final (a, b, tag) in _walls) {
    final u = (b - a)..y = 0;
    final length = u.normalize();
    final theta = math.atan2(u.x, -u.z);
    final angle = ((theta / math.pi + 1) * 127.5).round();
    for (int i = 0; i <= length.ceil(); i++) {
      final cx = (a.x + u.x * i).floor(), cz = (a.z + u.z * i).floor();
      for (int z = cz - 3; z <= cz + 3; z++) {
        for (int x = cx - 3; x <= cx + 3; x++) {
          if (x < -1024 || x >= 1024 || z < -1024 || z >= 1024) continue;
          final k = (z + 1024) * 2048 + x + 1024;
          if (heights[k] == 0 || surfaces[4 * k + 1] != tag >> 8) continue;
          final dx = x + .5 - a.x, dz = z + .5 - a.z;
          final along = dx * u.x + dz * u.z;
          if (along < -.6 || along > length + .6) continue;
          final dist = dz * u.x - dx * u.z;
          final cost = dist.abs() + .25 * (heights[k] * 2 - a.y).abs();
          if (cost >= score[k] || dist.abs() > 3.8) continue;
          score[k] = cost;
          surfaces[k * 4 + 2] = angle;
          surfaces[k * 4 + 3] = 128 + (dist * 32).round();
        }
      }
    }
  }
  File('${root.path}/surfaces.bin.gz').writeAsBytesSync(gzip.encode(surfaces));
}

// Half-metre ground texels. RGB holds albedo or a street index (R=0).
// A stores local occlusion. The precise street frame lives in two float4s.
final _segments = Float32List(128 * 128 * 4);
int _segmentCount = 0;
const _size = 4096;
final _ground = Uint8List(_size * _size * 4);
final _roadDistance = Float32List(_size * _size);
final _rng = math.Random(7701);
int _pixel(int x, int z) => z * _size + x;
int _texel(double x) => ((x + 1024) * 2).floor().clamp(0, _size - 1);
void _paint(int i, int rgb) {
  _ground[i * 4] = (rgb >> 16) & 255;
  _ground[i * 4 + 1] = (rgb >> 8) & 255;
  _ground[i * 4 + 2] = rgb & 255;
}

void _pavement() {
  for (int z = 0; z < _size; z++) {
    for (int x = 0; x < _size; x++) {
      final i = _pixel(x, z);
      final px = x * .5 - 1024, pz = z * .5 - 1024;
      int color = 0x9e9a92;
      // The memorial plaza, twin pools and landscaped perimeter.
      final u = px * .975 + pz * .222, v = pz * .975 - px * .222;
      if (u > 33 && u < 278 && v > -143 && v < 14) {
        color = 0xafa99f;
        final pool = math.max(
          (v + 66).abs(),
          math.min((u - 100).abs(), (u - 190).abs()),
        );
        if (pool < 33) {
          color = pool > 30
              ? 0x484441
              : pool > 13
              ? 0x274448
              : 0x122126;
        }
      }
      if ((px < -111 && pz < -423 && px > -334 && pz > -640) ||
          (px > -148 && px < -75 && pz > -39 && pz < 131)) {
        color = 0x526239;
      }
      _paint(i, color);
      _ground[i * 4 + 3] = 255;
    }
  }
}

void _road(List<int> row) {
  final half = row[1] / 20;
  final lanes = row[2].clamp(1, 6), twoWay = row[3] == 1;
  final points = [
    for (int i = 4; i < row.length; i += 2)
      Vector3(row[i] / 10, 0, row[i + 1] / 10),
  ];
  final total = List.generate(
    points.length - 1,
    (i) => (points[i + 1] - points[i]).length,
  ).fold<double>(0, (a, b) => a + b);
  double start = 0;
  for (int i = 1; i < points.length; i++) {
    final a = points[i - 1], b = points[i];
    final u = b - a;
    final len = u.normalize();
    if (len < .01) continue;
    final segment = ++_segmentCount;
    _segments.setAll(segment * 8, [
      a.x,
      a.z,
      u.x,
      u.z,
      start,
      total,
      half,
      twoWay ? -lanes.toDouble() : lanes.toDouble(),
    ]);
    final radius = half + 4;
    final x0 = _texel(math.min(a.x, b.x) - radius),
        x1 = _texel(math.max(a.x, b.x) + radius);
    final z0 = _texel(math.min(a.z, b.z) - radius),
        z1 = _texel(math.max(a.z, b.z) + radius);
    for (int z = z0; z <= z1; z++) {
      for (int x = x0; x <= x1; x++) {
        final dx = x * .5 - 1023.75 - a.x, dz = z * .5 - 1023.75 - a.z;
        final t = dx * u.x + dz * u.z;
        final across = (dx * u.z - dz * u.x).abs();
        final excess = t - t.clamp(0, len);
        final d = math.sqrt(across * across + excess * excess) - half;
        final k = _pixel(x, z);
        if (d > 3.9 || d + 4 > _roadDistance[k]) continue;
        _roadDistance[k] = d + 4;
        _paint(k, segment);
      }
    }
    start += len;
  }
}

void _shade(Vector3 p, double radius, double weight) {
  for (int z = _texel(p.z - radius); z <= _texel(p.z + radius); z++) {
    for (int x = _texel(p.x - radius); x <= _texel(p.x + radius); x++) {
      final dx = x * .5 - 1023.75 - p.x, dz = z * .5 - 1023.75 - p.z;
      final f = 1 - (dx * dx + dz * dz) / (radius * radius);
      final k = 4 * _pixel(x, z) + 3;
      if (f > 0) _ground[k] = (_ground[k] * (1 - weight * f)).round();
    }
  }
}

Soup? _detail(Vector3 p) {
  if (p.x.abs() >= 1020 ||
      p.z.abs() >= 1020 ||
      heights[(p.z.floor() + 1024) * 2048 + p.x.floor() + 1024] > 1) {
    return null;
  }
  return tiles[((p.x / tile).floor(), (p.z / tile).floor())]?.fine;
}

void _quad(Soup s, Vector3 a, Vector3 b, Vector3 c, Vector3 d, int tag) {
  final n = (b - a).cross(c - a)..normalize();
  for (final p in [a, b, c, a, c, d]) {
    s.vertex(p, n, tag);
  }
}

void _box(
  Soup s,
  Vector3 p,
  Vector3 u,
  double length,
  double width,
  double height,
  int tag, {
  double taper = 1,
}) {
  final a = u * (length / 2), b = Vector3(-u.z, 0, u.x) * (width / 2);
  final bottom = [p - a - b, p - a + b, p + a + b, p + a - b];
  final top = [
    for (final q in bottom) p + (q - p) * taper + Vector3(0, height, 0),
  ];
  for (int i = 0; i < 4; i++) {
    final j = (i + 1) % 4;
    _quad(s, bottom[i], bottom[j], top[j], top[i], tag);
  }
  _quad(s, top[0], top[1], top[2], top[3], tag);
}

int _cars = 0, _trees = 0;
void _park(List<int> row) {
  final half = row[1] / 20;
  if (half < 3.5) return;
  for (int i = 6; i < row.length; i += 2) {
    final a = Vector3(row[i - 2] / 10, 0, row[i - 1] / 10),
        u = Vector3(row[i] / 10, 0, row[i + 1] / 10) - a;
    final len = u.normalize();
    final side = Vector3(-u.z, 0, u.x);
    for (final sign in [-1, 1]) {
      for (double d = 10; d < len - 8; d += 33) {
        final pole = a + u * d + side * (sign * (half + .69));
        if (!_near(pole)) continue;
        final soup = _detail(pole);
        if (soup == null) continue;
        _box(soup, pole, u, .19, .19, 7.7, 10);
        _box(
          soup,
          pole + Vector3(0, 7.6, 0) - side * sign.toDouble(),
          u,
          .16,
          2.2,
          .15,
          10,
        );
        _box(
          soup,
          pole + Vector3(0, 7.49, 0) - side * (2.08 * sign),
          u,
          .39,
          .87,
          .19,
          10,
        );
        if (d == 10) {
          _box(soup, pole + Vector3(0, 4.7, 0), u, .3, .86, 1.05, 11);
          _box(soup, pole + Vector3(0, 3.8, 0), u, 1.39, .13, .43, 12);
        }
      }
      for (
        double d = 14 + _rng.nextDouble() * 4;
        d < len - 13;
        d += 6 + _rng.nextDouble() * 7
      ) {
        if (_rng.nextDouble() < .35) continue;
        final p = a + u * d + side * (sign * (half - 1.28));
        final s = _detail(p);
        if (s == null) continue;
        final color = _rng.nextInt(8);
        final v = u * sign.toDouble();
        _vehicle(s, p, v, color, _near(p));
        _shade(p, 3.3, .86);
        _shade(p - Vector3(1, 0, 1.85), 2.6, .64);
        _cars++;
      }
    }
  }
}

bool _near(Vector3 p) => p.x > -15 && p.x < 595 && p.z > -610 && p.z < 60;

// Preserve the exact census and terrain scatter for the animated close LOD.
final _treeRoots = <double>[];

void _plant(Vector3 p, double r) {
  final s = _detail(p);
  if (s == null) return;
  _trees++;
  final c = p + Vector3(0, r * 1.52 + 1, 0);
  final tag = 8 | (_rng.nextInt(128) << 8);
  _treeRoots.addAll([p.x, p.z, r, (tag >> 8).toDouble()]);
  _box(s, p, Vector3(1, 0, 0), .37, .37, c.y, 9, taper: .43);
  _crown(s, c, _near(p) ? r * .72 : r, tag);
  if (_near(p)) {
    _box(s, p, Vector3(1, 0, 0), 1.35, 1.35, .055, 9);
    for (int j = 0; j < 9; j++) {
      final a = j * 2.4 + r;
      final tip =
          c +
          Vector3(math.cos(a), 1.08 - j * .2, math.sin(a)) *
              (r * (.78 + .22 * _rng.nextDouble()));
      final start = p + Vector3(0, c.y * .42 + j * .105, 0);
      final side = Vector3(-math.sin(a), 0, math.cos(a));
      for (final axis in [side, side.cross(tip - start).normalized()]) {
        _quad(
          s,
          start - axis * .095,
          start + axis * .095,
          tip + axis * .03,
          tip - axis * .03,
          9,
        );
      }
      final radius = r * (.39 + .20 * _rng.nextDouble());
      _crown(s, tip, radius * .61, tag);
      _sprays(s, tip, radius, tag);
    }
  }
  _shade(p, r * 1.62, .36);
  _shade(p, 1.26, .77);
  _shade(p - Vector3(.72, 0, 1.56) * c.y, r * 1.23, .72);
}

// Fibonacci directions keep the leaf sprays distributed over a branch.
// Each spray has its own orientation, independent of the camera.
void _sprays(Soup s, Vector3 c, double r, int tag) {
  for (int j = 0; j < 17; j++) {
    final y = (j - 8) / 8.5,
        radial = math.sqrt(1 - y * y),
        a = 2.39996 * j + c.x;
    final n = Vector3(radial * math.cos(a), y, radial * math.sin(a));
    final mid = c + n * (.81 * r);
    final axis = n.cross(Vector3(0, 1, 0)).normalized();
    final up = n.cross(axis);
    final u = (axis * math.cos(a) + up * math.sin(a)) * (r * .86);
    final v = (up * math.cos(a) - axis * math.sin(a)) * (r * .86);
    for (final uv in [0, 15, 255, 255, 240, 0]) {
      final offset =
          u * ((uv & 15) == 0 ? -1.0 : 1.0) + v * (uv < 16 ? -1.0 : 1.0);
      s.vertex(
        mid + offset,
        (n + offset * (.34 / r)).normalized(),
        tag | 32768,
        uv: uv,
      );
    }
  }
}

void _crown(Soup s, Vector3 c, double r, int tag) {
  // Two irregular rings with smooth crown normals.
  final rings = [
    for (final h in [-.54, .35])
      [
        for (int j = 0; j < 7; j++)
          c +
              Vector3(
                    math.cos(j * 2 * math.pi / 7 + h * .3),
                    h,
                    math.sin(j * 2 * math.pi / 7 + h * .3),
                  ) *
                  (r * (.72 + _rng.nextDouble() * .41)),
      ],
  ];
  final top = c + Vector3(0, r * 1.13, 0), bottom = c - Vector3(0, r, 0);
  for (int i = 0; i < 7; i++) {
    final j = (i + 1) % 7;
    final a = rings.first[i],
        b = rings.first[j],
        d = rings.last[i],
        e = rings.last[j];
    for (final q in [a, b, bottom, a, b, d, b, e, d, e, d, top]) {
      s.vertex(q, (q - c).normalized(), tag);
    }
  }
}

void buildDetail() {
  _planes();
  _sunlight();
  final data = jsonDecode(
    utf8.decode(gzip.decode(File('assets/streets.json.gz').readAsBytesSync())),
  );
  final roads = [
    for (final row in data['roads'] as List) (row as List).cast<int>(),
  ];
  _roadDistance.fillRange(0, _roadDistance.length, 8);
  _pavement();
  for (final road in roads) {
    _road(road);
  }
  for (final road in roads) {
    _park(road);
  }
  _traffic();
  for (final row in data['trees'] as List) {
    final r = 1.6 + (row[3] as int).clamp(0, 32) * .114;
    _plant(Vector3(row[1] / 10, 0, row[2] / 10), r);
  }
  // Fill open plazas in the route with small groves, away from curbs.
  for (int x = 112; x < 431; x += 14) {
    for (int z = -411; z < -161; z += 13) {
      final p = Vector3(
        x + _rng.nextDouble() * 4,
        0,
        z + _rng.nextDouble() * 4,
      );
      if (_roadDistance[_pixel(_texel(p.x), _texel(p.z))] < 7.8 ||
          _rng.nextDouble() < .35) {
        continue;
      }
      _plant(p, 2.4 + _rng.nextDouble() * 1.75);
    }
  }
  for (int i = 0; i < 19; i++) {
    for (int j = 0; j < 12; j++) {
      final u = 45.0 + 11 * i, v = -126.0 + 11 * j;
      if ((u - 100).abs() < 37 && (v + 66).abs() < 39 ||
          (u - 190).abs() < 37 && (v + 66).abs() < 39) {
        continue;
      }
      _plant(
        Vector3(.975 * u - .222 * v, 0, .222 * u + .975 * v),
        3 + _rng.nextDouble(),
      );
    }
  }
  _promenade();
  File('${root.path}/trees.bin.gz').writeAsBytesSync(
    gzip.encode(Float32List.fromList(_treeRoots).buffer.asUint8List()),
  );
  File('${root.path}/ground.bin.gz').writeAsBytesSync(gzip.encode(_ground));
  File(
    '${root.path}/segments.bin.gz',
  ).writeAsBytesSync(gzip.encode(_segments.buffer.asUint8List()));
  print('$_cars parked vehicles, $_trees canopies');
}

// A loft through the belt line, glass and roof. The nearby version adds
// sculpted shoulders, separate glazing, lamps, tires, rims and mirrors.
void _vehicle(Soup s, Vector3 p, Vector3 u, int color, bool detailed) {
  final suv = color == 0 || color == 4 || color == 6;
  final tag = 6 | (color << 8);
  final length = suv
      ? 1.09
      : color == 3
      ? 1.04
      : .979;
  final width = suv ? .995 : .925;
  final top = suv ? 1.78 : 1.48;
  final side = Vector3(-u.z, 0, u.x);
  Vector3 point(double x, double y, double z) =>
      p + u * (length * x) + Vector3(0, y, 0) + side * (z * width);
  if (!detailed) {
    _box(s, p, u, 4.52 * length, 1.9, .92, tag, taper: .96);
    _box(s, point(-.19, .92, 0), u, 3.32, 1.71, top - .94, 7, taper: .67);
    _box(s, point(-.19, top, 0), u, 2.21, 1.14, .085, tag);
    return;
  }
  // Contact patch moves with the chassis, including in the reflected view.
  _quad(
    s,
    point(-2.22, .05, -1.03),
    point(-2.22, .05, 1.03),
    point(2.22, .05, 1.03),
    point(2.22, .05, -1.03),
    10 | (250 << 8),
  );
  List<Vector3> loop(
    double front,
    double rear,
    double height,
    double w,
    double corner,
  ) => [
    for (final (x, z) in [
      (front, w - corner),
      (front - corner, w),
      (rear + corner, w),
      (rear, w - corner),
      (rear, -w + corner),
      (rear + corner, -w),
      (front - corner, -w),
      (front, -w + corner),
    ])
      point(x, height, z),
  ];
  var prev = loop(2.19, -2.16, .19, .924, .25);
  void loft(List<Vector3> next, int material) {
    for (int i = 0; i < 8; i++) {
      final j = (i + 1) % 8;
      _quad(s, prev[i], prev[j], next[j], next[i], material);
    }
    prev = next;
  }

  loft(loop(2.28, -2.25, .36, .991, .24), 10);
  loft(loop(2.24, -2.23, .76, 1, .25), tag);
  loft(loop(2.09, -2.15, .88, .955, .24), tag);
  loft(loop(1.32, suv ? -2.07 : -1.85, .99, .899, .145), tag);
  loft(loop(.53, suv ? -1.82 : -1.13, top - .085, .762, .174), 7);
  loft(loop(.44, suv ? -1.76 : -1.04, top, .728, .15), tag);
  final peak = point(-.29, top + .055, 0);
  for (int i = 0; i < 8; i++) {
    final a = prev[i], b = prev[(i + 1) % 8];
    final n = (b - a).cross(peak - a).normalized();
    for (final q in [a, b, peak]) {
      s.vertex(q, n, tag);
    }
  }
  for (final sign in [-1.0, 1.0]) {
    _quad(
      s,
      point(-.21, 1, .914 * sign),
      point(-.09, 1, .914 * sign),
      point(-.16, top - .07, .77 * sign),
      point(-.28, top - .07, .77 * sign),
      10,
    );
    _box(s, point(.89, 1.06, sign), u, .22, .24, .14, tag);
    _box(s, point(2.22, .712, .605 * sign), u, .124, .48, .16, 14);
    _box(s, point(-2.218, .71, .605 * sign), u, .124, .46, .21, 13);
    for (final axle in [-1.41, 1.43]) {
      final hub = point(axle, .358, sign);
      Vector3 wheel(double a, double r, double offset) =>
          hub +
          u * (math.cos(a) * r) +
          Vector3(0, math.sin(a) * r, 0) +
          side * (sign * offset);
      for (int j = 0; j < 10; j++) {
        final a = j * math.pi / 5, b = a + math.pi / 5;
        _quad(
          s,
          wheel(a, .368, -.182),
          wheel(b, .368, -.182),
          wheel(b, .368, .039),
          wheel(a, .368, .039),
          10,
        );
        _quad(
          s,
          wheel(a, .368, .039),
          wheel(b, .368, .039),
          wheel(b, .221, .042),
          wheel(a, .221, .042),
          10,
        );
        for (final v in [
          wheel(a, .221, .042),
          wheel(b, .221, .042),
          hub + side * (sign * .05),
        ]) {
          s.vertex(v, side * sign, 15);
        }
      }
    }
  }
  _box(s, point(2.274, .516, 0), u, .054, .78, .27, 10);
  _box(s, point(-2.27, .52, 0), u, .06, .36, .16, 11);
  if (color == 3) {
    _box(s, point(-.27, top + .05, 0), u, .47, .86, .27, 14, taper: .74);
  }
}

void _traffic() {
  for (final (path, x, z, paint) in [
    (1, 310.0, -229.4, 3),
    (1, 293.0, -232.5, 1),
    (1, 238.0, -242.7, 7),
    (2, 289.0, -228.1, 0),
    (2, 262.0, -233.1, 5),
    (2, 231.0, -238.8, 3),
    (3, 342.0, -332.0, 6),
    (3, 338.0, -316.0, 3),
    (4, 322.0, -238.0, 4),
    (4, 327.0, -258.0, 0),
  ]) {
    final p = Vector3(x, 0, z);
    final s = _detail(p);
    if (s == null) continue;
    s.flush();
    s.route = path;
    final motion = trafficMotion[path - 1];
    final u = Vector3(motion.$1, 0, motion.$2).normalized();
    _vehicle(s, p, u, paint, true);
    s.flush();
    s.route = 0;
  }
}

// Project the highest blocker along the sun direction. Interpolating a
// few offset scans smooths the horizon without marching per ground pixel.
void _sunlight() {
  final shade = Float32List(2048 * 2048);
  for (int i = -4; i <= 4; i++) {
    final dx = .363 / .784 + i * .003;
    final dy = .504 / .784 + math.sin(i * 2.4) * .009;
    final horizon = Float32List(3456);
    for (int z = 2047; z >= 0; z--) {
      final delta = (2047 - z) * dx;
      final offset = delta.floor();
      final f = delta - offset;
      for (int x = 0; x < 2048; x++) {
        final k = z * 2048 + x, h = 2.0 * heights[k];
        final j = x + offset;
        final above = math.max(horizon[j] - dy, h);
        horizon[j] = above;
        shade[k] +=
            (1 - ((above * (1 - f) + horizon[j + 1] * f) * .38).clamp(0, 1)) /
            9;
      }
    }
  }
  final result = Uint8List(shade.length);
  for (int i = 0; i < result.length; i++) {
    result[i] = (shade[i] * 255).round().clamp(0, 255);
  }
  File('${root.path}/light.bin.gz').writeAsBytesSync(gzip.encode(result));
}
