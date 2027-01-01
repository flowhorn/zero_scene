import 'dart:math' as math;
import 'dart:typed_data';

import 'package:scene_groom/scene_groom.dart';
import 'package:vector_math/vector_math.dart';

const whiskerCount = 24;

/// Coat regions in the order the mesh stores them. The mouth has no fur.
final puppyRegionNames = List<String>.unmodifiable([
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
  'bridge',
  'mouth',
]);

typedef SkinFace = (int, int, int);

/// Names the vertex order, so a coat can't be used with another mesh.
String puppyTopology(int vertices, List<SkinFace> triangles) {
  var hash = 0x811c9dc5;
  for (final (a, b, c) in triangles) {
    for (final i in [a, b, c]) {
      hash = ((hash ^ i) * 0x01000193) & 0xffffffff;
    }
  }
  return 'park.puppy.$vertices.${hash.toRadixString(16).padLeft(8, '0')}';
}

/// Averages values stored per vertex with their neighbours along the surface.
final class SurfaceFilter {
  SurfaceFilter(this.count, List<SkinFace> triangles)
    : neighbours = List.generate(count, (_) => <int>{}) {
    for (final (a, b, c) in triangles) {
      neighbours[a].addAll([b, c]);
      neighbours[b].addAll([a, c]);
      neighbours[c].addAll([a, b]);
    }
  }

  final int count;
  final List<Set<int>> neighbours;

  /// [values] holds [width] numbers per vertex.
  Float64List smooth(Float64List values, int width, int passes) {
    var from = values, to = Float64List(values.length);
    for (var pass = 0; pass < passes; pass++) {
      for (var i = 0; i < count; i++) {
        final near = neighbours[i];
        for (var j = 0; j < width; j++) {
          var sum = 0.0;
          for (final n in near) {
            sum += from[n * width + j];
          }
          to[i * width + j] = (from[i * width + j] + sum / near.length) / 2;
        }
      }
      final next = identical(from, values) ? Float64List(values.length) : from;
      from = to;
      to = next;
    }
    return from;
  }
}

/// The puppy's skin in its bind pose.
final class PuppySkin {
  PuppySkin({
    required this.positions,
    required this.regions,
    required this.triangles,
  });

  final List<Vector3> positions;

  /// Index into [puppyRegionNames] per vertex.
  final List<int> regions;
  final List<SkinFace> triangles;
  late final topology = puppyTopology(positions.length, triangles);
  late final _filter = SurfaceFilter(positions.length, triangles);

  /// How much each vertex belongs to each region. Soft along the borders, so
  /// the coat changes gradually from one region to the next. The borders are
  /// tighter around the muzzle, where the fur is far shorter than on the head.
  late final Float64List influence = () {
    final width = puppyRegionNames.length;
    final values = Float64List(positions.length * width);
    for (final (i, region) in regions.indexed) {
      values[i * width + region] = 1;
    }
    final soft = _filter.smooth(values, width, 10);
    final short = [
      for (final name in const ['leftMuzzle', 'rightMuzzle', 'chin', 'bridge'])
        puppyRegionNames.indexOf(name),
    ];
    for (var i = 0; i < soft.length; i += width) {
      final share = short.fold(0.0, (sum, region) => sum + soft[i + region]);
      if (share < .01) continue;
      var total = 0.0;
      for (var j = i; j < i + width; j++) {
        total += soft[j] = math.pow(soft[j], 1 + 3 * share).toDouble();
      }
      for (var j = i; j < i + width; j++) {
        soft[j] /= total;
      }
    }
    return soft;
  }();

  /// How much of each vertex lies in the shadow region below the head.
  double trunk(int vertex) {
    final i = vertex * puppyRegionNames.length;
    return influence[i] + influence[i + 1] + influence[i + 2];
  }

  /// The nearest surface point, on a triangle touching [region].
  TriangleBinding nearest(Vector3 p, String region) {
    final id = puppyRegionNames.indexOf(region);
    var best = double.infinity;
    late TriangleBinding binding;
    for (final t in triangles) {
      final (a, b, c) = t;
      if (regions[a] != id && regions[b] != id && regions[c] != id) continue;
      final (w, d) = _closest(p, positions[a], positions[b], positions[c]);
      if (d >= best) continue;
      best = d;
      binding = TriangleBinding(t, w);
    }
    if (best.isInfinite) throw FormatException('No skin in region $region');
    return binding;
  }

  Vector3 at(TriangleBinding root) {
    final (a, b, c) = root.indices;
    final (u, v, w) = root.weights;
    return positions[a] * u + positions[b] * v + positions[c] * w;
  }

  /// Nearest clump centre for each vertex, measured along the surface. Hair
  /// on an ear can't join a clump on the cheek behind it.
  List<int> clumps(double spacing) {
    final order = List<int>.generate(positions.length, (i) => i)
      ..shuffle(math.Random(7));
    final cells = <(int, int, int), List<int>>{};
    (int, int, int) cell(Vector3 p) => (
      (p.x / spacing).floor(),
      (p.y / spacing).floor(),
      (p.z / spacing).floor(),
    );
    final centres = <int>[];
    for (final i in order) {
      final p = positions[i];
      final (x, y, z) = cell(p);
      var free = true;
      for (var n = 0; n < 27 && free; n++) {
        final near = cells[(x + n % 3 - 1, y + n ~/ 3 % 3 - 1, z + n ~/ 9 - 1)];
        free =
            near == null ||
            near.every((j) => positions[j].distanceTo(p) >= spacing);
      }
      if (!free) continue;
      (cells[(x, y, z)] ??= []).add(i);
      centres.add(i);
    }
    final owner = List<int>.filled(positions.length, -1);
    final reach = List<double>.filled(positions.length, double.infinity);
    var front = <int>{};
    for (final i in centres) {
      owner[i] = i;
      reach[i] = 0;
      front.add(i);
    }
    while (front.isNotEmpty) {
      final next = <int>{};
      for (final i in front) {
        for (final j in _filter.neighbours[i]) {
          final d = reach[i] + positions[i].distanceTo(positions[j]);
          if (d >= reach[j]) continue;
          reach[j] = d;
          owner[j] = owner[i];
          next.add(j);
        }
      }
      front = next;
    }
    return owner;
  }
}

/// The nearest point of a triangle as barycentric weights, and its distance.
(GroomVector, double) _closest(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
  final ab = b - a, ac = c - a, n = ab.cross(ac), ap = p - a;
  final area = n.length2;
  if (area > 1e-18) {
    final v = ap.cross(ac).dot(n) / area, w = ab.cross(ap).dot(n) / area;
    if (v >= 0 && w >= 0 && v + w <= 1) {
      return ((1 - v - w, v, w), ap.dot(n).abs() / math.sqrt(area));
    }
  }
  double along(Vector3 u, Vector3 v) {
    final d = v - u;
    return ((p - u).dot(d) / math.max(d.length2, 1e-18)).clamp(0.0, 1.0);
  }

  final s = along(a, b), t = along(b, c), r = along(c, a);
  final edges = [
    ((1 - s, s, 0.0), p.distanceTo(a + ab * s)),
    ((0.0, 1 - t, t), p.distanceTo(b + (c - b) * t)),
    ((r, 0.0, 1 - r), p.distanceTo(c + (a - c) * r)),
  ];
  return edges.reduce((x, y) => x.$2 <= y.$2 ? x : y);
}

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Binds every strand to the skin once at load time. Each record has 24 words:
/// three vertices, the clump vertex (top bit: undercoat), two barycentric
/// weights, the bind position, three cubic controls, then length, loft, clump,
/// guard fraction, sheen and transmission. The whiskers follow the coat.
///
/// [head] and [collar] are bind positions of those joints.
Uint32List bindPuppyCoat(
  PuppySkin skin,
  SurfaceGroom groom, {
  required Vector3 head,
  required Vector3 collar,
}) {
  if (groom.topology != skin.topology) {
    throw const FormatException('Coat targets a different puppy mesh');
  }
  final grid = groom.profile.roots;
  if (groom.count > 250000 || groom.profile.segments > 8) {
    throw const FormatException('Unsupported puppy coat size');
  }
  const stride = 24;
  final floats = Float32List((groom.count + whiskerCount) * stride);
  final words = Uint32List.view(floats.buffer);
  final clumps = skin.clumps(.016);
  final faces = skin.triangles.toSet();
  final rest = [for (final p in skin.positions) (p.x, p.y, p.z)];

  final ids = <int>[], fields = <GuideField>[];
  for (final r in groom.regions) {
    final id = puppyRegionNames.indexOf(r.surface);
    if (id < 0 || r.surface == 'mouth') {
      throw FormatException('Unknown puppy surface: ${r.surface}');
    }
    if (r.guides.isEmpty ||
        r.guides.length > 64 ||
        r.guides.any((g) => !faces.contains(g.root.indices))) {
      throw FormatException('Invalid guides on ${r.surface}');
    }
    ids.add(id);
    fields.add(GuideField(rest, r.guides));
  }

  void place(int i, TriangleBinding root, {bool undercoat = false}) {
    final (a, b, c) = root.indices;
    final (u, v, w) = root.weights;
    final corner = u >= math.max(v, w) ? a : (v > w ? b : c);
    words.setAll(i * stride, [
      a,
      b,
      c,
      clumps[corner] | (undercoat ? 0x80000000 : 0),
    ]);
    final p = skin.at(root);
    floats.setAll(i * stride + 4, [u, v, p.x, p.y, p.z]);
  }

  final areas = [
    for (final (a, b, c) in skin.triangles)
      (skin.positions[b] - skin.positions[a])
              .cross(skin.positions[c] - skin.positions[a])
              .length /
          2,
  ];
  final width = puppyRegionNames.length;
  final influence = skin.influence;
  var layer = 0;
  for (final (r, region) in groom.regions.indexed) {
    // Spread the strands evenly over the region, fading out at its border.
    final totals = Float64List(skin.triangles.length + 1);
    for (final (i, (a, b, c)) in skin.triangles.indexed) {
      final share =
          influence[a * width + ids[r]] +
          influence[b * width + ids[r]] +
          influence[c * width + ids[r]];
      totals[i + 1] = totals[i] + areas[i] * share;
    }
    for (var j = 0; j < region.layers; j++, layer++) {
      final random = math.Random(grid.firstSeed + layer);
      var t = 0;
      for (var k = 0; k < grid.count; k++) {
        final target = (k + random.nextDouble()) / grid.count * totals.last;
        while (t < skin.triangles.length - 1 && totals[t + 1] <= target) {
          t++;
        }
        final s = math.sqrt(random.nextDouble()), q = random.nextDouble();
        final root = TriangleBinding(skin.triangles[t], (
          1 - s,
          s * (1 - q),
          s * q,
        ));
        final i = layer * grid.count + k;
        place(i, root, undercoat: j < region.undercoatLayers);
        _style(
          floats,
          i * stride,
          skin,
          root,
          groom,
          r,
          ids,
          fields,
          head,
          collar,
        );
      }
    }
  }

  for (var i = 0; i < whiskerCount; i++) {
    final side = i.isOdd ? 1 : -1;
    final x = side * (.37 + .15 * ((i ~/ 2) % 4));
    final y = .17 - .23 * (i ~/ 8) + .065 * ((i * 17) % 23) / 23;
    final z = math.sqrt(1 - x * x - y * y);
    place(
      groom.count + i,
      skin.nearest(
        head +
            Vector3(side * .017 + .055 * x, -.052 + .035 * y, .114 + .065 * z),
        side < 0 ? 'leftMuzzle' : 'rightMuzzle',
      ),
    );
  }
  return words;
}

/// Mixes the shape of a strand from all regions around its root. Its [own]
/// region always counts, even at the lips where the bare mouth takes over.
void _style(
  Float32List out,
  int base,
  PuppySkin skin,
  TriangleBinding root,
  SurfaceGroom groom,
  int own,
  List<int> ids,
  List<GuideField> fields,
  Vector3 head,
  Vector3 collar,
) {
  final width = puppyRegionNames.length;
  final (a, b, c) = root.indices;
  final (u, v, w) = root.weights;
  final p = skin.at(root);
  final values = Float64List(15);
  var total = 0.0, onHead = 0.0, onRuff = 0.0, wavy = 0.0;
  for (final (r, region) in groom.regions.indexed) {
    final id = ids[r];
    var share =
        skin.influence[a * width + id] * u +
        skin.influence[b * width + id] * v +
        skin.influence[c * width + id] * w;
    if (r == own) share = math.max(share, .01);
    if (share < .01) continue;
    total += share;
    if (region.surface == 'head') onHead += share;
    if (region.surface == 'ruff') onRuff += share;
    if (const {
      'leftEar',
      'rightEar',
      'ruff',
      'tail',
    }.contains(region.surface)) {
      wavy += share;
    }
    final curve = fields[r].controlsAt((p.x, p.y, p.z));
    for (final (i, x) in [
      curve.first.$1, curve.first.$2, curve.first.$3, //
      curve.second.$1, curve.second.$2, curve.second.$3,
      curve.tip.$1, curve.tip.$2, curve.tip.$3,
      region.length, region.loft, region.clump,
      region.guardFraction, region.sheen, region.transmission,
    ].indexed) {
      values[i] += share * x;
    }
  }
  for (var i = 0; i < values.length; i++) {
    values[i] /= total;
  }
  onHead /= total;
  onRuff /= total;
  wavy /= total;

  // Longer locks on the ears, ruff and tail curl sideways.
  final wave = math.sin(200 * p.z + 36 * p.y + 60 * p.x);
  values[5] += .29 * wave * wavy;
  values[8] += .18 * wave * wavy;
  var length = 1 + .11 * wavy;

  // Short on the face with bushier brows, clear of the eyes, and pressed
  // flat under the collar.
  final face = (p - head)..divide(Vector3(.138, .128, .124));
  final brow =
      math.exp(
        -66 * math.pow(face.x.abs() - .44, 2) - 48 * math.pow(face.y - .325, 2),
      ) *
      face.z.clamp(0.0, 1.0);
  final short =
      (1 - .67 * _smooth(.36, .88, face.z)) * (1.28 - .22 * face.y) +
      .22 * brow;
  length *= 1 + (short - 1) * onHead;
  final eye = Vector3(p.x.abs(), p.y, p.z)
    ..sub(head + Vector3(.056, .014, .109));
  length *= .25 + .75 * _smooth(.022, .036, eye.length);
  final band = (p - collar).dot(Vector3(0, math.cos(.49), math.sin(.49)));
  length *= 1 - .61 * onRuff * (1 - _smooth(.004, .05, band.abs()));
  values[9] *= length;
  out.setAll(base + 9, values);
}
