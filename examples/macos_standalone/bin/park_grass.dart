import 'package:scene_groom/scene_groom.dart';

/// Both grass passes use the same guide shape and pigment range. Broader
/// ribbons on the far grid retain coverage with fewer roots and segments.
StrandSet grassField(StrandGrid roots, int segments, double radius) =>
    StrandSet(
      roots: roots,
      segments: segments,
      rootRadius: radius,
      tipRatio: .02,
      taperPower: 1.65,
      lean: .09,
      shortening: .26,
      colorA: (.052, .31, .16),
      colorB: (.535, .72, .155),
    );

final parkGrass = Map<String, StrandSet>.unmodifiable({
  'nearGrass': grassField(
    StrandGrid(columns: 560, rows: 360, x: -5, z: -3, width: 9, depth: 5),
    4,
    .0039,
  ),
  'farGrass': grassField(
    StrandGrid(
      columns: 480,
      rows: 240,
      x: -10,
      z: -10,
      width: 18,
      depth: 7,
      firstSeed: 301219,
    ),
    2,
    .013,
  ),
});

/// Specialize the two Metal vertex functions once when building the layer.
/// The compiler folds the guide parameters into the shader. No individual
/// strands or field uniforms need to be uploaded each frame.
final parkGrassShader = parkGrass.entries
    .map((entry) => _grassShader(entry.key, entry.value))
    .join();

String _grassShader(String entry, StrandSet set) =>
    '''
vertex Sprig $entry(uint v [[vertex_id]], uint i [[instance_id]], constant View& view [[buffer(0)]]) {
  const StrandField field = ${strandField(set)};
  return blade(v, i, view, field);
}
''';

/// Constant Metal initializer shared by ground and surface grooms.
String strandField(StrandSet set) {
  final grid = set.roots;
  String rgb(StrandColor c) => 'float3(${c.$1},${c.$2},${c.$3})';
  return '''{
    ${grid.columns}u, ${grid.firstSeed}u,
    float2(${grid.x},${grid.z}), float2(${grid.cellWidth},${grid.cellDepth}),
    ${1 / set.segments}, ${set.rootRadius}, ${1 - set.tipRatio}, ${set.taperPower},
    ${set.lean}, ${set.shortening}, ${rgb(set.colorA)}, ${rgb(set.colorB)}
  }''';
}
