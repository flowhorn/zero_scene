import 'dart:typed_data';

import 'package:scene_groom/scene_groom.dart';
import 'package:scene_metal/scene_metal.dart';

import 'downtown_terrain.dart';
import 'park_grass.dart';
import 'traffic.dart' show flightSeconds;

// Each coarse cell keeps one randomly selected fine root. The remaining
// roots fade independently before the patch changes its strip count.
StrandSet _lawn(int n, int segments, double width) => grassField(
  StrandGrid(columns: n, rows: n, x: -1, z: -1, width: 2, depth: 2),
  segments,
  width,
);
final _near = _lawn(36, 3, .007);
final _far = _lawn(12, 2, .019);

/// The near tree draws 96 small boughs, each carrying 32 leaves. The far
/// representation keeps a subset on the same scaffold, then fades into the
/// original canopy meshlets. Nothing is scattered again as the view moves.
const _branches = 96, _leaves = 32;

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
  for (int z = 0; z < terrainHeight - 1; z++) {
    for (int x = 0; x < terrainWidth - 1; x++) {
      final a = (z * terrainWidth + x) * 4;
      final b = a + terrainWidth * 4;
      if (atlas[a + 1] + atlas[a + 5] + atlas[b + 1] + atlas[b + 5] == 0) {
        continue;
      }
      // Use the half-metre promenade mask inside mixed cells. A single
      // terrain sample would grow grass over narrow paths and curbs.
      int mask = 0, promenade = 0;
      for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
          final u = x * 4 + i, v = z * 4 + j;
          final offset = (v * 4096 + u) * 4;
          final rgb =
              (streets[offset] << 16) |
              (streets[offset + 1] << 8) |
              streets[offset + 2];
          final waterfront = rgb == 0x475432 || rgb == 0x767475;
          if ((waterfront || rgb == 0x526239) &&
              roofs[(v ~/ 2) * 2048 + u ~/ 2] == 0 &&
              v * .5 - 1024 + .5 <= bank(u * .5 - 1024)) {
            if (waterfront) promenade |= 1 << (j * 4 + i);
            if (rgb != 0x767475) mask |= 1 << (j * 4 + i);
          }
        }
      }
      if (mask == 0) continue;
      final y = (atlas[a] + atlas[a + 4] + atlas[b] + atlas[b + 4]) * .25;
      patches.addAll([
        x * 2.0 - 1023,
        y,
        z * 2.0 - 1023,
        2,
        0,
        mask.toDouble(),
        promenade.toDouble(),
        0,
      ]);
    }
  }
  for (int i = 0; i < trees.length; i += 4) {
    final x = trees[i], z = trees[i + 1], r = trees[i + 2];
    if (r <= 0 || x.abs() >= 1024 || z.abs() >= 1024 || z >= 512) {
      throw const FormatException('Invalid tree root');
    }
    final y = atlas[(((z + 1024) ~/ 2) * terrainWidth + (x + 1024) ~/ 2) * 4];
    patches.addAll([x, y + r * 1.52 + 1, z, 2 * r + 1, r, trees[i + 3], 0, 0]);
  }
  return MetalMeshletFoliage(
    patches: Float32List.fromList(patches),
    bands: [
      for (final field in [_near, _far])
        (strips: field.count, vertices: field.verticesPerStrip),
      (strips: _branches * (_leaves + 2), vertices: 6),
      (strips: _branches * (_leaves ~/ 4 + 2), vertices: 6),
    ],
  );
}

const parkWind =
    '''
#define PARK_WIND 1
$meadowNoise
float2 windAt(float2 p,float seconds){
  return 2.*meadowGust(p,seconds*(6.28318530718/$flightSeconds.));
}
''';

final foliageShader =
    '''
struct StrandField {
  uint columns, firstSeed;
  float2 origin, spacing;
  float stepSize, radius, taper, taperPower;
  float lean, shortening;
  float3 colorA, colorB;
};
constant StrandField meadow[]={${strandField(_near)},${strandField(_far)}};
constant uint leavesPerBranch=${_leaves}u;
'''
    r'''
struct PlantVertex { float4 clip [[position]]; float3 world; float3 color; float2 spray; };

int foliageBand(FoliagePatch patch,float d,bool mirror) {
  if(patch.data.x==0)return d>42?-1:(d<12&&!mirror?0:1);
  return d>104?-1:(d<39&&!mirror?2:3);
}
uint mixSeed(uint x) {
  x ^= x >> 16;
  x *= 0x7feb352du;
  x ^= x >> 15;
  x *= 0x846ca68bu;
  return x ^ (x >> 16);
}
float randomRoot(uint x){return float(mixSeed(x)>>8)*(1./16777216.);}
float2 heading(float a){return float2(cos(a),sin(a));}
PlantVertex plant(float3 p,float3 color,constant Frame& frame,bool mirror){
  return {frame.vp*float4(p.x,mirror?-p.y:p.y,p.z,1),p,color,float2(0)};
}
PlantVertex lawn(uint v,uint i,uint band,uint id,FoliagePatch patch,
    texture2d<float> heights,constant Frame& frame,bool mirror){
  StrandField field=meadow[band];
  uint scale=meadow[0].columns/meadow[1].columns;
  uint coarse=i%stripCount[1], layer=i/stripCount[1];
  uint2 block=uint2(coarse%meadow[1].columns,coarse/meadow[1].columns);
  uint key=mixSeed(id*stripCount[1]+coarse);
  uint slot=(key%(scale*scale)+layer)%(scale*scale);
  uint2 cell=block*scale+uint2(slot%scale,slot/scale);
  uint seed=mixSeed(key+layer*0x9e3779b9u+field.firstSeed);
  float2 jitter=float2(randomRoot(seed*7+1),randomRoot(seed*7+2));
  // Allow neighboring roots to bunch up. Wrap at patch edges instead of
  // clamping, which would form a line of blades on the two-metre seams.
  float2 offset=2.*fract((float2(cell)+1.62*jitter-.31)*meadow[0].spacing*.5);
  uint2 sub=uint2(offset*2);
  float2 p=patch.sphere.xz+field.origin+offset;
  uint bit=1u<<(4*sub.y+sub.x);
  bool valid=(uint(patch.data.z)&bit)!=0 ? !onWalk(p) : (uint(patch.data.y)&bit)!=0;
  if(!valid)return {float4(2,2,2,1),float3(0),float3(0),float2(0)};
  float y=heights.sample(bilinear,terrainUV(p,heights),level(0)).r;
  float d=distance(frame.eyeTime.xyz,float3(p.x,y,p.y));
  bool retained=layer==0;
  float rank=randomRoot(seed+931u);
  float blend=mirror?1.:smoothstep(4.5,10.,d);
  float fade=(1.-smoothstep(23.+6.*rank,38.+2.*rank,d))*
             (retained?1.:1.-smoothstep(4.+3.*rank,7.+3.*rank,d));
  float2 axis=heading(2*pi*randomRoot(seed*7+3));
  float hue=randomRoot(seed*7+5);
  float3 growth=grassVariation(p);
  float tuft=.34*growth.x+.43*growth.y+.23*growth.z;
  float lush=smoothstep(.15,.83,tuft);
  float h=(.052+.124*randomRoot(seed*7+4)+.126*lush)*fade;
  float f=float(v/2)*field.stepSize;
  float2 bend=axis*(.18+.46*hue)+.42*windAt(p,frame.eyeTime.w)
      +.22*heading(2*pi*(growth.y+.24*growth.z));
  float radius=retained?mix(meadow[0].radius,meadow[1].radius,blend):field.radius;
  float side=(v&1?1.:-1.)*radius*(.7+.6*randomRoot(seed*7+6));
  float2 q=p+h*f*(f*bend+field.lean*axis)
      +side*(1.-field.taper*pow(f,field.taperPower))*float2(-axis.y,axis.x);
  y+=h*f*(1.-field.shortening*dot(bend,bend)*f*f)-.019;
  float3 pigment=mix(field.colorA,field.colorB,.09+.36*hue+.31*growth.x+.13*growth.z);
  float3 color=pigment*float3(.33,.31,.23)*(.23+.81*f)*(.66+.55*lush);
  return plant(float3(q.x,y,q.y),color,frame,mirror);
}
PlantVertex canopy(uint v,uint i,uint band,uint id,FoliagePatch patch,
    texture2d<float> heights,constant Frame& frame,bool mirror){
  uint group=2+(band==2?leavesPerBranch:leavesPerBranch/4);
  uint branch=i/group, leaf=i%group;
  uint seed=mixSeed(id*131u+branch);
  float r=patch.data.x, seconds=frame.eyeTime.w;
  float3 c=patch.sphere.xyz;
  c.y=1.+1.52*r+heights.sample(bilinear,terrainUV(c.xz,heights),level(0)).r;
  float d=distance(c,frame.eyeTime.xyz);
  float fade=1.-smoothstep(77.,104.,d);
  float blend=mirror?1.:smoothstep(24.,39.,d);
  uint leader=mixSeed(id*337u+branch%12);
  float2 dir=heading(float(branch%12)*2.39996+r+.69*randomRoot(leader));
  float2 side=float2(-dir.y,dir.x);
  float levelY=.73-float(branch%12)*.12+.31*(randomRoot(leader+1)-.5);
  float2 reach=dir*(.89+.31*randomRoot(leader+2)-.64*levelY*levelY);
  float3 start=c+float3(0,-r*(.85-.4*levelY+.19*randomRoot(leader+3)),0);
  float3 fork=c+float3(reach.x*.64,levelY*.82-.34,reach.y*.64)*r;
  float2 spread=reach*(.8+.32*randomRoot(seed))+side*(randomRoot(seed+1)-.5)*.81;
  float3 tip=c+float3(spread.x,levelY+.58*(randomRoot(seed+2)-.35),spread.y)*r;
  tip.xz+=.18*windAt(tip.xz,seconds);
  tip=mix(fork,tip,fade);
  float f=float(v/2)*.5, signSide=(v&1)?1.:-1.;
  float3 p,color;
  float season=hash(float2(0,patch.data.y));
  float3 pigment=mix(float3(.044,.109,.021),float3(.135,.192,.041),season);
  if(leaf==group-1){
    // A spray of small leaves behind the individual moving tips. Its
    // orientation is fixed in world space, including in the reflection.
    float2 uv=float2(signSide,2*f-1);
    float2 axis=heading(randomRoot(seed+9)*2*pi);
    float radius=r*(.25+.23*randomRoot(seed+10))*fade;
    float tilt=randomRoot(seed+11)-.5;
    float2 xz=axis*uv.x+float2(-axis.y,axis.x)*tilt*uv.y;
    p=tip+radius*float3(xz.x,uv.y*.88,xz.y);
    color=pigment*(.47+.31*levelY+.34*randomRoot(seed+12))*(.81+.34*f);
    PlantVertex result=plant(p,color,frame,mirror);
    result.spray=uv;
    return result;
  }
  if(leaf==0){
    // One leader per fork. The other strips start on the leader.
    float3 a=branch<12?start:fork;
    p=mix(a,tip,f);
    if(v/2==1)p=branch<12?fork:mix(fork,tip,.5)-float3(0,.082,0);
    float3 width=normalize(cross(tip-a+float3(.0001),frame.eyeTime.xyz-p));
    p+=width*signSide*mix(branch<12?.094:.026,.008,f)*fade;
    color=float3(.052,.031,.014);
  }else{
    seed+=leaf*71;
    float along=.48+.52*randomRoot(seed+3);
    float3 root=mix(fork,tip,along);
    float angle=2*pi*randomRoot(seed+4);
    float2 axis=heading(angle);
    float rise=randomRoot(seed+5)-.47;
    float size=(.10+.13*randomRoot(seed+6))*fade;
    size*=leaf<=leavesPerBranch/4?1.+.45*blend:1.-blend;
    float2 wind=windAt(root.xz,seconds);
    float flutter=sin(angle+seconds*(6.2831853*31./flightDuration)+root.x);
    float2 xz=axis*(.27*r*randomRoot(seed+7)*fade+size*f)+wind*.45*size*f;
    xz+=float2(-axis.y,axis.x)*signSide*size*(v/2==1?.39:.018);
    p=root+float3(xz.x,rise*(r*.54*fade+size*f)+size*f*(.27*flutter-.4*f),xz.y);
    color=pigment;
    color*=(.62+.54*levelY+.62*randomRoot(seed+8))*(.77+.47*f+.13*flutter);
  }
  return plant(p,color,frame,mirror);
}
vertex PlantVertex foliageVertex(constant SceneTable& scene [[buffer(0)]],
    constant Frame& frame [[buffer(1)]],device const FoliagePatch *patches [[buffer(2)]],
    device const uint *ids [[buffer(3)]],uint v [[vertex_id]],
    uint instance [[instance_id]],uint base [[base_instance]]){
  uint band=base/2, i=instance-base, strips=stripCount[band];
  uint id=ids[band*patchCount+i/strips];
  bool mirror=(base&1u)!=0;
  if(band<2)return lawn(v,i%strips,band,id,patches[id],scene.heights,frame,mirror);
  return canopy(v,i%strips,band,id,patches[id],scene.heights,frame,mirror);
}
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
  float3 lit=in.color*shading*mix(float3(.28,.34,.45),float3(1.43,1.18,.92),light)*(.42+.58*ao);
  return float4(film(aerial(lit,length(ray),normalize(ray))),1);
}
''';
