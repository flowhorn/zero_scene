part of 'build_city_tiles.dart';

// An illustrative marina and esplanade on the demo's simplified waterline.
double _bank(double x) => terrain.bank(x);

// The canopy class includes overhanging branches. Retain the census trunk
// where the scan supports it, then find additional crowns in uncensused parks.
void _plantSurvey(List census) {
  Uint8List read(String name) => Uint8List.fromList(
    gzip.decode(File('${root.path}/$name.bin.gz').readAsBytesSync()),
  );
  final cover = read('cover'), crowns = read('crowns');
  if (cover.length != 4096 * 3072 || crowns.length != 2048 * 1536) {
    throw const FormatException('Invalid 2017 land cover or canopy raster');
  }
  for (int j = 0; j < 3072; j++) {
    final z = j * .5 - 1024;
    for (int i = 0; i < 4096; i++) {
      final x = i * .5 - 1024, k = _pixel(i, j);
      if (z > _bank(x) - 2 ||
          _roadDistance[k] < 4 ||
          heights[(j ~/ 2) * 2048 + i ~/ 2] != 0) {
        continue;
      }
      final c = cover[k];
      if (c == 2) {
        _paint(k, 0x526239);
      } else if (c == 1) {
        // Estimate understory only beside mapped lawn, never across roads.
        bool meadow = false;
        if (i > 10 && i < 4085 && j > 10 && j < 3061) {
          for (final delta in const [-8, 8, -32768, 32768, -24582, 24582]) {
            if (cover[k + delta] == 2) {
              meadow = true;
              break;
            }
          }
        }
        if (meadow) _paint(k, 0x475432);
      } else if (_bank(x) - z < 100 && c == 7) {
        _paint(k, 0x767475);
      }
    }
  }

  final occupied = Uint8List(crowns.length);
  double crownAt(int k) {
    // A single high return may be a roof edge. Require nearby support.
    int n = 0, total = 0;
    for (int dz = -1; dz <= 1; dz++) {
      for (int dx = -1; dx <= 1; dx++) {
        final v = crowns[k + dx + dz * 2048];
        if (v > 0) {
          n++;
          total += v;
        }
      }
    }
    return n < 5 ? 0 : total / (n * 5);
  }

  void place(double x, double z, double height) {
    if (height < 3.6 ||
        x.abs() > 1018 ||
        z.abs() > 1018 ||
        z >= 507 ||
        z > _bank(x) - 3) {
      return;
    }
    final k = (z.floor() + 1024) * 2048 + x.floor() + 1024;
    if (occupied[k] != 0 || _roadDistance[_pixel(_texel(x), _texel(z))] < 2.8) {
      return;
    }
    final p = Vector3(x, 0, z);
    if (_detail(p) == null) return;
    final r = _treeProfile.radiusForHeight(height).clamp(1.35, 7.8);
    _plant(p, r);
    final gap = math.max(3.6, r * 1.52);
    for (int dz = -gap.ceil(); dz <= gap.ceil(); dz++) {
      for (int dx = -gap.ceil(); dx <= gap.ceil(); dx++) {
        if (dx * dx + dz * dz > gap * gap) continue;
        final index = k + dz * 2048 + dx;
        if (index >= 0 && index < occupied.length) occupied[index] = 1;
      }
    }
  }

  for (final row in census) {
    final x = row[1] / 10 as double, z = row[2] / 10 as double;
    if (x.abs() > 1018 || z.abs() > 1018 || z >= 507) continue;
    final k = (z.floor() + 1024) * 2048 + x.floor() + 1024;
    double best = 0;
    for (int j = -2; j <= 2; j++) {
      for (int i = -2; i <= 2; i++) {
        best = math.max(best, crownAt(k + j * 2048 + i));
      }
    }
    place(x, z, best);
  }
  print('$_trees census trunks with canopy support');
  final peaks = <(int, double)>[];
  for (int j = 5; j < 1531; j++) {
    for (int i = 5; i < 2043; i++) {
      final k = j * 2048 + i;
      if (crowns[k] == 0 || occupied[k] != 0) continue;
      final h = crownAt(k);
      if (h >= 4) peaks.add((k, h));
    }
  }
  peaks.sort(
    (a, b) => a.$2 == b.$2 ? a.$1.compareTo(b.$1) : b.$2.compareTo(a.$2),
  );
  for (final (k, height) in peaks) {
    if (occupied[k] == 0) place(k % 2048 - 1023.5, k ~/ 2048 - 1023.5, height);
  }
}

final _east = Vector3(0, 0, -1), _south = Vector3(1, 0, 0);

Soup _pierPage(Vector3 p) {
  final key = ((p.x / tile).floor(), (p.z / tile).floor());
  return (tiles[key] ?? tiles[(key.$1, key.$2 - 1)] ?? tiles[(1, 1)]!).fine;
}

void buildHarbor() {
  final points = [
    Vector3(-1180, 0, 456),
    Vector3(-540, 0, 456),
    Vector3(0, 0, 375),
    Vector3(0, 0, 258),
    Vector3(216, 0, 258),
    Vector3(216, 0, _bank(216)),
    Vector3(1250, 0, _bank(1250)),
  ];
  for (int i = 1; i < points.length; i++) {
    final a = points[i - 1], u = points[i] - a;
    final length = u.normalize();
    final side = Vector3(-u.z, 0, u.x);
    final bays = (length / 12).ceil(), span = length / bays;
    for (int j = 0; j < bays; j++) {
      final mid = a + u * (span * (j + .5)), s = _pierPage(mid);
      _box(s, mid - Vector3(0, 1.3, 0), u, span, 1.8, 2.4, 15);
      _box(s, mid + Vector3(0, 1.1, 0), u, span, 2.1, .19, 6);
      for (int k = 0; k < 4; k++) {
        final p = mid + u * (span * (k / 4 - .5));
        _box(s, p + side * .82 - Vector3(0, .6, 0), u, .39, .62, 2, 10);
        _box(s, p + Vector3(0, 1.27, 0), u, .09, .09, 1, 10);
      }
      _box(s, mid + Vector3(0, 2.2, 0), u, span, .1, .1, 10);
      if (j.isEven) {
        final p = mid - side * 3;
        _box(s, p, u, .18, .18, 6.1, 10);
        _box(s, p + Vector3(0, 6, 0), u, .54, .54, .48, 14);
      }
    }
  }
  // Floating fingers, pilings and moored sailboats in the sheltered basin.
  for (final x in [18.0, 62.0, 106.0, 150.0, 195.0]) {
    final s = _pierPage(Vector3(x, 0, 268));
    _box(s, Vector3(x, .24, 303), _east, 92, 3.8, .89, 15);
    for (int j = 0; j < 7; j++) {
      final z = 266.0 + 12 * j;
      _box(s, Vector3(x - 7, .32, z), _south, 14, 1.55, .59, 15);
      _box(s, Vector3(x - 14, -.5, z), _east, .46, .46, 2.68, 10);
      if (_rng.nextDouble() < .24) continue;
      final length = 10 + _rng.nextDouble() * 7;
      final p = Vector3(x - 4 - length * .5, .02, z + 5.4);
      _box(s, p, _south, length, 3.48, 1.19, 6, taper: 1.12);
      _box(
        s,
        p + Vector3(1, 1.2, 0),
        _south,
        length * .49,
        2.84,
        .85,
        7,
        taper: .78,
      );
      _box(s, p + Vector3(1, 2.05, 0), _south, length * .48, 2.6, .15, 6);
      _box(s, p + Vector3(-1, 1, 0), _south, .135, .135, length * 1.18, 15);
    }
  }

  final s = tiles[(1, 1)]!.fine;
  s.flush();
  s.route = ferryRoute;
  Vector3 point(double x, double y, double z) =>
      Vector3(ferryStart + x, y, ferryLane + z);
  void box(
    double x,
    double y,
    double z,
    double l,
    double w,
    double h,
    int tag, {
    double taper = 1,
  }) => _box(s, point(x, y, z), _south, l, w, h, tag, taper: taper);
  const navy = 6 | (4 << 8), white = 6, amber = 11;
  for (final sign in [-1.0, 1.0]) {
    final z = sign * 4.25;
    // Narrow the twin bows and carry the rubbing strakes up the stem.
    for (final side in [-1.0, 1.0]) {
      for (final (low, high, paint) in [
        (-1.25, 1.34, navy),
        (1.34, 1.73, white),
        (1.73, 2.1, 10),
      ]) {
        Vector3 stern(double h) => point(-17, h, z + side * (1.05 + h * .09));
        Vector3 shoulder(double h) => point(11, h, z + side * (1.05 + h * .09));
        Vector3 nose(double h) =>
            point(16.7 + h * .93, h + .16, z + side * .09);
        _quad(s, stern(low), stern(high), shoulder(high), shoulder(low), paint);
        _quad(s, shoulder(low), shoulder(high), nose(high), nose(low), paint);
      }
    }
    box(-16.94, -1.2, z, .17, 2.3, 3.3, navy);
    box(-1, 2.1, z, 29, 1.25, 1.1, white);
    for (int j = -16; j <= 16; j += 2) {
      box(j.toDouble(), 2.03, sign * 5.25, .1, .1, 1.23, white);
      box(j.toDouble(), 5.19, sign * 4.61, .1, .1, 1.12, white);
    }
    box(0, 3.24, sign * 5.25, 32, .12, .1, white);
    box(0, 6.3, sign * 4.61, 32, .12, .1, white);
    for (int j = -12; j <= 12; j += 2) {
      box(j.toDouble(), 3.18, sign * 4.36, .13, .19, 1.75, white);
      if (j % 4 == 0) {
        box(j.toDouble(), 5.39, sign * 2.35, .61, 2.29, .62, navy);
      }
    }
    box(-10, 5.3, sign * 3.3, 3, 1.2, 2.09, navy, taper: .74);
    box(-10, 7.23, sign * 3.3, 2.29, .94, .33, amber);
  }
  box(-.8, 1.86, 0, 32.6, 10.48, .46, white);
  box(-1, 2.22, 0, 29, 8.85, 1.21, white);
  box(-1, 2.52, 0, 29.3, 8.92, .49, navy);
  box(-1, 3.37, 0, 28.7, 8.75, 1.7, 7, taper: .93);
  box(-1, 5, 0, 30, 9.52, .39, white);
  box(7, 5.34, 0, 8, 7.2, 1.1, white);
  box(7.5, 6.4, 0, 6.81, 7, 1.5, 7, taper: 1.13);
  box(7.5, 7.89, 0, 8, 8, .24, white);
  box(6, 8, 0, .26, .26, 3.85, 15);
  box(6, 10, 0, .39, 3, .24, white);
  for (final z in [-2.4, -1.2, 0.0, 1.2, 2.4]) {
    box(11.16, 6.42, z, .17, .1, 1.5, navy);
  }
  for (final z in [-2.55, 2.55]) {
    box(7.7, 8.15, z, .14, .14, 2.1, 10);
    box(8.7, 8.15, z, .64, .64, .63, white);
  }
  box(6, 11.8, 0, .3, .3, .26, 13);
  s.flush();
  s.route = 0;
}
