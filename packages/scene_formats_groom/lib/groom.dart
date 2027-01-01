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

StrandColor _rgb(_Object object, String key) {
  if (object[key] case [num r, num g, num b]) {
    return (r.toDouble(), g.toDouble(), b.toDouble());
  }
  throw FormatException('Expected three components for $key');
}

/// Read a complete recipe. Invalid structure, unsupported versions and
/// values outside the runtime's valid ranges throw [FormatException].
SurfaceGroom readGroom(List<int> bytes) {
  final data = jsonDecode(utf8.decode(bytes));
  if (data is! _Object ||
      data['format'] != 'scene.groom' ||
      _field<int>(data, 'version') != 1) {
    throw const FormatException('Expected scene.groom version 1');
  }
  final grid = _field<_Object>(data, 'grid');
  final profile = _field<_Object>(data, 'profile');
  final regions = _field<List<dynamic>>(data, 'regions');
  GroomRegion region(dynamic entry) {
    if (entry is! _Object) {
      throw const FormatException('Expected region object');
    }
    return GroomRegion(
      surface: _field<String>(entry, 'surface'),
      length: _scalar(entry, 'length'),
      layers: _field<int>(entry, 'layers'),
      loft: _scalar(entry, 'loft'),
      clump: _scalar(entry, 'clump'),
      guardFraction: _scalar(entry, 'guardFraction'),
      sheen: _scalar(entry, 'sheen'),
      transmission: _scalar(entry, 'transmission'),
    );
  }

  try {
    return SurfaceGroom(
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
        colorA: _rgb(profile, 'colorA'),
        colorB: _rgb(profile, 'colorB'),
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
  List<double> rgb(StrandColor c) => [c.$1, c.$2, c.$3];
  return utf8.encode(
    jsonEncode({
      'format': 'scene.groom',
      'version': 1,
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
        'colorA': rgb(p.colorA),
        'colorB': rgb(p.colorB),
      },
      'regions': [
        for (final r in groom.regions)
          {
            'surface': r.surface,
            'layers': r.layers,
            'length': r.length,
            'loft': r.loft,
            'clump': r.clump,
            'guardFraction': r.guardFraction,
            'sheen': r.sheen,
            'transmission': r.transmission,
          },
      ],
    }),
  );
}
