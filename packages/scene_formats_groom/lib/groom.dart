/// Versioned, UTF-8 JSON recipes for procedural surface grooms.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:scene_groom/scene_groom.dart';

typedef _Object = Map<String, dynamic>;

T _field<T>(_Object object, String key) {
  final value = object[key];
  if (value is T) return value;
  throw FormatException('Expected $key to be $T');
}

double _scalar(_Object object, String key) =>
    _field<num>(object, key).toDouble();

GroomVector _triple(_Object object, String key) {
  if (object[key] case [num r, num g, num b]) {
    return (r.toDouble(), g.toDouble(), b.toDouble());
  }
  throw FormatException('Expected three components for $key');
}

GroomGuide _guide(dynamic entry) {
  if (entry is! _Object) throw const FormatException('Expected guide object');
  if (entry['triangle'] case [int a, int b, int c]) {
    return GroomGuide(
      root: TriangleBinding((a, b, c), _triple(entry, 'weights')),
      first: _triple(entry, 'first'),
      second: _triple(entry, 'second'),
      tip: _triple(entry, 'tip'),
    );
  }
  throw const FormatException('Expected three triangle indices');
}

/// Read a complete recipe. Invalid structure, unsupported versions and
/// values outside the runtime's valid ranges throw [FormatException].
SurfaceGroom readGroom(List<int> bytes) {
  final data = jsonDecode(utf8.decode(bytes));
  if (data is! _Object || data['format'] != 'scene.groom') {
    throw const FormatException('Expected scene.groom');
  }
  final version = _field<int>(data, 'version');
  if (version != 1 && version != 2) {
    throw FormatException('Unsupported groom version $version');
  }
  if (version == 1 && data.containsKey('topology')) {
    throw const FormatException('Mesh topology requires version 2');
  }
  final grid = _field<_Object>(data, 'grid');
  final profile = _field<_Object>(data, 'profile');
  final regions = _field<List<dynamic>>(data, 'regions');
  GroomRegion region(dynamic entry) {
    if (entry is! _Object) {
      throw const FormatException('Expected region object');
    }
    if (version == 1 &&
        (entry.containsKey('guides') || entry.containsKey('undercoatLayers'))) {
      throw const FormatException('Mesh regions require version 2');
    }
    return GroomRegion(
      guides: entry.containsKey('guides')
          ? _field<List<dynamic>>(entry, 'guides').map(_guide)
          : const [],
      surface: _field<String>(entry, 'surface'),
      length: _scalar(entry, 'length'),
      layers: _field<int>(entry, 'layers'),
      undercoatLayers: entry.containsKey('undercoatLayers')
          ? _field<int>(entry, 'undercoatLayers')
          : 0,
      loft: _scalar(entry, 'loft'),
      clump: _scalar(entry, 'clump'),
      guardFraction: _scalar(entry, 'guardFraction'),
      sheen: _scalar(entry, 'sheen'),
      transmission: _scalar(entry, 'transmission'),
    );
  }

  try {
    return SurfaceGroom(
      topology: version == 2 ? _field<String>(data, 'topology') : null,
      profile: StrandSet(
        roots: StrandGrid(
          columns: _field<int>(grid, 'columns'),
          rows: _field<int>(grid, 'rows'),
          x: _scalar(grid, 'x'),
          z: _scalar(grid, 'z'),
          width: _scalar(grid, 'width'),
          depth: _scalar(grid, 'depth'),
          firstSeed: _field<int>(grid, 'firstSeed'),
        ),
        segments: _field<int>(profile, 'segments'),
        rootRadius: _scalar(profile, 'rootRadius'),
        tipRatio: _scalar(profile, 'tipRatio'),
        taperPower: _scalar(profile, 'taperPower'),
        lean: _scalar(profile, 'lean'),
        shortening: _scalar(profile, 'shortening'),
        colorA: _triple(profile, 'colorA'),
        colorB: _triple(profile, 'colorB'),
      ),
      regions: regions.map(region),
    );
  } on ArgumentError catch (error) {
    throw FormatException('Invalid groom value: ${error.message}');
  }
}

/// Write the shared grid, profile and ordered region bindings without
/// expanding procedural roots into individual strand records.
Uint8List writeGroom(SurfaceGroom groom) {
  final p = groom.profile;
  final g = p.roots;
  List<double> triple(GroomVector c) => [c.$1, c.$2, c.$3];
  return utf8.encode(
    jsonEncode({
      'format': 'scene.groom',
      'version': groom.topology == null ? 1 : 2,
      if (groom.topology != null) 'topology': groom.topology,
      'grid': {
        'columns': g.columns,
        'rows': g.rows,
        'x': g.x,
        'z': g.z,
        'width': g.width,
        'depth': g.depth,
        'firstSeed': g.firstSeed,
      },
      'profile': {
        'segments': p.segments,
        'rootRadius': p.rootRadius,
        'tipRatio': p.tipRatio,
        'taperPower': p.taperPower,
        'lean': p.lean,
        'shortening': p.shortening,
        'colorA': triple(p.colorA),
        'colorB': triple(p.colorB),
      },
      'regions': [
        for (final r in groom.regions)
          {
            'surface': r.surface,
            'layers': r.layers,
            if (r.undercoatLayers > 0) 'undercoatLayers': r.undercoatLayers,
            'length': r.length,
            'loft': r.loft,
            'clump': r.clump,
            'guardFraction': r.guardFraction,
            'sheen': r.sheen,
            'transmission': r.transmission,
            if (r.guides.isNotEmpty)
              'guides': [
                for (final guide in r.guides)
                  {
                    'triangle': [
                      guide.root.indices.$1,
                      guide.root.indices.$2,
                      guide.root.indices.$3,
                    ],
                    'weights': triple(guide.root.weights),
                    'first': triple(guide.first),
                    'second': triple(guide.second),
                    'tip': triple(guide.tip),
                  },
              ],
          },
      ],
    }),
  );
}
