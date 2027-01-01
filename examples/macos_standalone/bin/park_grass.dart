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
final parkGrassShader =
    meadowNoise +
    parkGrass.entries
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

// A continuous meadow in world metres. Warp the sampling coordinates and
// rotate between scales so neither the wind nor the pigment follows grid rows.
// Both the park and the city use this function, including reflected blades.
const meadowNoise = r'''
float meadowValue(float2 p){
  float2 i=floor(p),u=fract(p);
  u=u*u*(3.-2.*u);
  float4 k=i.x+317.*i.y+float4(0,1,317,318);
  float4 h=fract(k*.1031);
  h=h*(h+33.33);
  h=fract(h*(h+h));
  return mix(mix(h.x,h.y,u.x),mix(h.z,h.w,u.x),u.y);
}
float3 grassVariation(float2 p){
  float2 q=float2(.81*p.x-.59*p.y,.59*p.x+.81*p.y);
  float broad=meadowValue(q*.46);
  float2 warp=q+(broad-.5)*float2(.73,-.51);
  float tuft=meadowValue(float2(warp.x+warp.y,warp.y-warp.x)*2.65);
  float fine=meadowValue(p*9.17+tuft*.63);
  return float3(broad,tuft,fine);
}
float2 meadowGust(float2 p,float t){
  float2 wave=3.1*float2(cos(2*t),sin(2*t));
  float gust=meadowValue(p*.71+wave);
  float curl=meadowValue(1.38*float2(p.y,-p.x)+wave.yx*1.72);
  return float2(.09+.33*gust*gust+.12*(curl-.5),.31*(curl-.5));
}
''';
