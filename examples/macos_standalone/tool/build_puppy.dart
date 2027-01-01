import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:scene_formats_groom/groom.dart';
import 'package:scene_groom/scene_groom.dart';
import 'package:vector_math/vector_math.dart';

import '../bin/park_skin.dart';
import 'puppy/shape.dart';
import 'puppy/surface.dart';

/// Sculpts the puppy and writes assets/puppy.glb, a skinned mesh any glTF
/// reader can open. Also moves the coat's guides onto the new mesh.
///
/// The tangents hold the direction of the fur. The texture coordinates hold
/// the coat region and how flat the fur lies.
void main() {
  final coatFile = File('assets/puppy.groom.json');
  final model = File('assets/puppy.glb');
  final coat = readGroom(coatFile.readAsBytesSync());
  final anchors = guideAnchors(coat, model.readAsBytesSync());
  final skin = buildPuppy(coat, model);
  // Projecting again would only add rounding, so an unchanged mesh keeps its
  // guides and the build gives the same files every time.
  if (coat.topology != skin.topology) rebind(coat, anchors, skin, coatFile);
  stdout.writeln(
    '${skin.positions.length} vertices, ${skin.triangles.length} triangles',
  );
}

/// Bind positions of every guide on the mesh the coat was made for.
List<List<Vector3>> guideAnchors(SurfaceGroom coat, Uint8List glb) {
  final data = ByteData.sublistView(glb);
  final jsonLength = data.getUint32(12, Endian.little);
  final json =
      jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + jsonLength)))
          as Map<String, dynamic>;
  // This tool always writes the positions first.
  final views = json['bufferViews'] as List<dynamic>;
  final length = (views.first as Map<String, dynamic>)['byteLength'] as int;
  final positions = Float32List.sublistView(
    Uint8List.fromList(
      Uint8List.sublistView(glb, 28 + jsonLength, 28 + jsonLength + length),
    ),
  );
  return [
    for (final region in coat.regions)
      [
        for (final guide in region.guides)
          () {
            final (a, b, c) = guide.root.indices;
            final (u, v, w) = guide.root.weights;
            return Vector3.array(positions, 3 * a) * u +
                Vector3.array(positions, 3 * b) * v +
                Vector3.array(positions, 3 * c) * w;
          }(),
      ],
  ];
}

void rebind(
  SurfaceGroom coat,
  List<List<Vector3>> anchors,
  PuppySkin skin,
  File file,
) {
  final groom = SurfaceGroom(
    topology: skin.topology,
    profile: coat.profile,
    regions: [
      for (final (i, r) in coat.regions.indexed)
        GroomRegion(
          surface: r.surface,
          length: r.length,
          layers: r.layers,
          undercoatLayers: r.undercoatLayers,
          loft: r.loft,
          clump: r.clump,
          guardFraction: r.guardFraction,
          sheen: r.sheen,
          transmission: r.transmission,
          guides: [
            for (final (j, g) in r.guides.indexed)
              GroomGuide(
                root: skin.nearest(anchors[i][j], r.surface),
                first: g.first,
                second: g.second,
                tip: g.tip,
              ),
          ],
        ),
    ],
  );
  // Edit in place to keep the file readable: only the roots change.
  final roots = [
    for (final r in groom.regions)
      for (final g in r.guides) g.root,
  ].iterator;
  file.writeAsStringSync(
    file
        .readAsStringSync()
        .replaceFirst(coat.topology!, skin.topology)
        .replaceAllMapped(_root, (_) {
          final (a, b, c) = (roots..moveNext()).current.indices;
          final (u, v, w) = roots.current.weights;
          return '"triangle": [$a, $b, $c], "weights": [$u, $v, $w]';
        }),
  );
}

PuppySkin buildPuppy(SurfaceGroom coat, File output) {
  Vector3 pigment(GroomVector c) => Vector3(c.$1, c.$2, c.$3);
  final shape = PuppyShape(
    pigment(coat.profile.colorA),
    pigment(coat.profile.colorB),
  );
  // A grid point can land where two folds of skin almost meet. Shift the grid
  // until the mesh is a clean closed surface.
  const cell = .006;
  Surface sculpt(int attempt) => polygonize(
    shape.distance,
    shape.normal,
    low: Vector3(-.36, -.02, -.62) + Vector3(.31, .47, .23) * (attempt * cell),
    high: Vector3(.36, .66, .50),
    cell: cell,
  );
  final (:vertices, :triangles) = Iterable<int>.generate(8)
      .map(sculpt)
      .firstWhere(
        (mesh) => _closed(mesh.triangles),
        orElse: () => throw StateError('The skin touches itself'),
      );
  final count = vertices.length;
  final joints = puppyJoints.keys.toList(), width = joints.length;
  var weights = Float64List(count * width);
  final normals = <double>[], combs = <double>[], colors = <double>[];
  final uvs = <double>[], regions = <int>[];
  for (final (i, p) in vertices.indexed) {
    final n = shape.normal(p), look = shape.describe(p);
    final comb = look.comb - n * n.dot(look.comb);
    final flat = comb.length;
    normals.addAll(n.storage);
    combs.addAll([...(flat > 1e-4 ? comb / flat : n.cross(_side)).storage, 1]);
    colors.addAll([...look.color.storage.map((c) => math.min(1, c)), 1]);
    uvs.addAll([look.region.toDouble(), math.min(1.2, flat * 1.12)]);
    regions.add(look.region);
    final total = look.weights.values.fold(0.0, (a, b) => a + b);
    look.weights.forEach((joint, w) {
      weights[i * width + joints.indexOf(joint)] = w / total;
    });
  }
  weights = SurfaceFilter(count, triangles).smooth(weights, width, 8);

  final influences = Uint8List(count * 8);
  for (var i = 0; i < count; i++) {
    final order = List<int>.generate(
      width,
      (j) => j,
    )..sort((a, b) => weights[i * width + b].compareTo(weights[i * width + a]));
    final best = order.take(4).toList();
    final total = best.fold(0.0, (sum, j) => sum + weights[i * width + j]);
    var left = 255;
    for (var k = 3; k >= 0; k--) {
      final w = k == 0
          ? left
          : (255 * weights[i * width + best[k]] / total).round();
      left -= w;
      influences[8 * i + k] = w == 0 ? 0 : best[k];
      influences[8 * i + 4 + k] = w;
    }
  }

  final chunks = BytesBuilder(copy: false);
  final views = <Object>[], accessors = <Object>[];
  int add(
    TypedData data,
    int type,
    String shape,
    int length, {
    int? target,
    Map<String, Object> more = const {},
  }) {
    views.add({
      'buffer': 0,
      'byteOffset': chunks.length,
      'byteLength': data.lengthInBytes,
      'target': ?target,
    });
    accessors.add({
      'bufferView': views.length - 1,
      'componentType': type,
      'type': shape,
      'count': length,
      ...more,
    });
    chunks.add(Uint8List.sublistView(data));
    while (chunks.length % 4 != 0) {
      chunks.addByte(0);
    }
    return accessors.length - 1;
  }

  const float = 5126, array = 34962;
  int floats(List<double> values, String shape, [Map<String, Object>? more]) =>
      add(
        Float32List.fromList(values),
        float,
        shape,
        count,
        target: array,
        more: more ?? const {},
      );
  final low = vertices.first.clone(), high = low.clone();
  for (final p in vertices) {
    Vector3.min(low, p, low);
    Vector3.max(high, p, high);
  }
  Uint8List bytes(int offset) => Uint8List.fromList([
    for (var i = 0; i < count; i++)
      for (var k = 0; k < 4; k++) influences[8 * i + offset + k],
  ]);
  final position = floats(
    [for (final p in vertices) ...p.storage],
    'VEC3',
    {'min': low.storage, 'max': high.storage},
  );
  final attributes = {
    'POSITION': position,
    'NORMAL': floats(normals, 'VEC3'),
    'TANGENT': floats(combs, 'VEC4'),
    'TEXCOORD_0': floats(uvs, 'VEC2'),
    'COLOR_0': add(
      Uint16List.fromList([for (final c in colors) (c * 65535).round()]),
      5123,
      'VEC4',
      count,
      target: array,
      more: {'normalized': true},
    ),
    'JOINTS_0': add(bytes(0), 5121, 'VEC4', count, target: array),
    'WEIGHTS_0': add(
      bytes(4),
      5121,
      'VEC4',
      count,
      target: array,
      more: {'normalized': true},
    ),
  };
  final flat = [
    for (final (a, b, c) in triangles) ...[a, b, c],
  ];
  final indices = add(
    count < 65536 ? Uint16List.fromList(flat) : Uint32List.fromList(flat),
    count < 65536 ? 5123 : 5125,
    'SCALAR',
    flat.length,
    target: 34963,
  );
  final inverse = add(
    Float32List.fromList([
      for (final (_, p) in puppyJoints.values)
        ...Matrix4.translation(-p).storage,
    ]),
    float,
    'MAT4',
    width,
  );
  final buffer = chunks.takeBytes();
  final text = utf8.encode(
    jsonEncode({
      'asset': {'version': '2.0', 'generator': 'zero_scene build_puppy'},
      'scene': 0,
      'scenes': [
        {
          'nodes': [0, width],
        },
      ],
      'nodes': [
        for (final MapEntry(key: name, value: (parent, at))
            in puppyJoints.entries)
          {
            'name': name,
            'translation': parent == null
                ? at.storage
                : (at - puppyJoints[parent]!.$2).storage,
            if (puppyJoints.values.any((j) => j.$1 == name))
              'children': [
                for (final (i, child) in joints.indexed)
                  if (puppyJoints[child]!.$1 == name) i,
              ],
          },
        {'name': 'Puppy', 'mesh': 0, 'skin': 0},
      ],
      'skins': [
        {
          'joints': [for (var i = 0; i < width; i++) i],
          'skeleton': 0,
          'inverseBindMatrices': inverse,
        },
      ],
      'materials': [
        {
          'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .9},
        },
      ],
      'meshes': [
        {
          'name': 'Puppy',
          'primitives': [
            {'attributes': attributes, 'indices': indices, 'material': 0},
          ],
        },
      ],
      'buffers': [
        {'byteLength': buffer.length},
      ],
      'bufferViews': views,
      'accessors': accessors,
    }),
  );
  final padded = [...text, for (var i = text.length; i % 4 != 0; i++) 32];
  final size = 28 + padded.length + buffer.length;
  output.writeAsBytesSync([
    ...Uint8List.sublistView(
      Uint32List.fromList([0x46546c67, 2, size, padded.length, 0x4e4f534a]),
    ),
    ...padded,
    ...Uint8List.sublistView(Uint32List.fromList([buffer.length, 0x004e4942])),
    ...buffer,
  ]);
  return PuppySkin(positions: vertices, regions: regions, triangles: triangles);
}

/// Every edge joins exactly two triangles that face the same way.
bool _closed(List<SkinFace> triangles) {
  final edges = <(int, int)>{};
  for (final (a, b, c) in triangles) {
    for (final edge in [(a, b), (b, c), (c, a)]) {
      if (!edges.add(edge)) return false;
    }
  }
  return edges.every((e) => edges.contains((e.$2, e.$1)));
}

final _root = RegExp(r'"triangle":\s*\[[^\]]*\],\s*"weights":\s*\[[^\]]*\]');
final _side = Vector3(1, 0, 0);
