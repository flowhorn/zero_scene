import 'package:scene_groom/scene_groom.dart';
import 'package:scene_metal/vegetation.dart';
import 'package:scene_vegetation/scene_vegetation.dart';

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
