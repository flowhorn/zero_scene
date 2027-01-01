import 'dart:typed_data';

import 'package:scene_metal/scene_metal.dart';
import 'package:scene_metal/vegetation.dart';
import 'package:scene_vegetation/scene_vegetation.dart';

import 'downtown_terrain.dart';
import 'traffic.dart' show flightSeconds;

final _plants = MetalVegetation(
  grass: GrassPatch(),
  tree: TreeCrown(),
  closeTree: spreadingElm,
  wind: MeadowWind(strength: 2),
  loopSeconds: flightSeconds.toDouble(),
);

MetalMeshletFoliage downtownFoliage(
  Float32List atlas,
  Uint8List streets,
  Uint8List roofs,
  Float32List trees,
) {
  if (trees.isEmpty || trees.length % 4 != 0) {
    throw const FormatException('Invalid tree table');
  }
  final patches = <double>[];
  const columns = terrainWidth - 1, rows = terrainHeight - 1;
  final masks = Uint16List(columns * rows);
  for (int z = 0; z < terrainHeight - 1; z++) {
    for (int x = 0; x < terrainWidth - 1; x++) {
      final a = (z * terrainWidth + x) * 4;
      final b = a + terrainWidth * 4;
      if (atlas[a + 1] + atlas[a + 5] + atlas[b + 1] + atlas[b + 5] == 0) {
        continue;
      }
      // Use the half-metre promenade mask inside mixed cells. A single
      // terrain sample would grow grass over narrow paths and curbs.
      int mask = 0;
      for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
          final u = x * 4 + i, v = z * 4 + j;
          final offset = (v * 4096 + u) * 4;
          final rgb =
              (streets[offset] << 16) |
              (streets[offset + 1] << 8) |
              streets[offset + 2];
          if ((rgb == 0x475432 || rgb == 0x526239) &&
              roofs[(v ~/ 2) * 2048 + u ~/ 2] == 0 &&
              v * .5 - 1024 + .5 <= bank(u * .5 - 1024)) {
            mask |= 1 << (j * 4 + i);
          }
        }
      }
      masks[z * columns + x] = mask;
    }
  }

  for (int z = 0; z < rows; z++) {
    for (int x = 0; x < columns; x++) {
      final mask = masks[z * columns + x];
      if (mask == 0) continue;
      final (upper, lower) = grassNeighborhood(masks, columns, x, z);
      final a = (z * terrainWidth + x) * 4;
      final b = a + terrainWidth * 4;
      final y = (atlas[a] + atlas[a + 4] + atlas[b] + atlas[b + 4]) * .25;
      patches.addAll([
        x * 2.0 - 1023,
        y,
        z * 2.0 - 1023,
        2,
        0,
        mask.toDouble(),
        upper.toDouble(),
        lower.toDouble(),
      ]);
    }
  }
  for (int i = 0; i < trees.length; i += 4) {
    final x = trees[i], z = trees[i + 1], r = trees[i + 2];
    if (r <= 0 || x.abs() >= 1024 || z.abs() >= 1024 || z >= 512) {
      throw const FormatException('Invalid tree root');
    }
    final y = atlas[(((z + 1024) ~/ 2) * terrainWidth + (x + 1024) ~/ 2) * 4];
    patches.addAll([
      x,
      y + _plants.tree.centerHeight(r),
      z,
      2 * r + 1,
      r,
      trees[i + 3],
      0,
      0,
    ]);
  }
  return MetalMeshletFoliage(
    patches: Float32List.fromList(patches),
    bands: _plants.bands,
    multiBand: true,
  );
}

final parkWind = '#define PARK_WIND 1\n${_plants.windSource}';

final foliageShader =
    _plants.vertexSource +
    r'''
fragment float4 foliageFragment(PlantVertex in [[stage_in]],constant Frame& frame [[buffer(1)]],
    constant Textures& t [[buffer(2)]]){
  float3 ray=in.world-frame.eyeTime.xyz;
  float2 uv=.5+in.world.xz/2048;
  float light=t.light.sample(bilinear,uv,level(0)).r;
  float ao=t.streets.sample(bilinear,uv,level(0)).a;
  float shading=1.;
  if(any(in.spray!=float2(0))){
    float2 q=in.spray;
    float a=noise(q*4.9+in.world.y);
    float b=noise(q*17.+in.world.xz*1.72);
    float density=.52*a+.48*b;
    if(density<.17+.48*dot(q,q))discard_fragment();
    shading=.18+1.05*smoothstep(.3,.81,density);
  }
  float3 pigment=in.barkUV.x>=0.?bark(in.barkUV,in.color):in.color;
  float3 lit=pigment*shading*mix(float3(.28,.34,.45),float3(1.43,1.18,.92),light)*(.42+.58*ao);
  return float4(film(aerial(lit,length(ray),normalize(ray))),1);
}
''';
