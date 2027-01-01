part of '../vegetation.dart';

/// Meshlet material adapter. Supply grass patches with a row-major 4x4
/// occupancy mask in data.y, or crowns with radius and seed in data.xy.
/// The material provides terrainUV, hash, pi, bilinear and foliageFragment.
final class MetalVegetation {
  MetalVegetation({
    required this.grass,
    required this.tree,
    required this.wind,
    required this.loopSeconds,
  }) {
    if (!loopSeconds.isFinite || loopSeconds <= 0) {
      throw ArgumentError.value(loopSeconds, 'loopSeconds');
    }
  }

  final GrassPatch grass;
  final TreeCrown tree;
  final MeadowWind wind;
  final double loopSeconds;

  List<({int strips, int vertices})> get bands => [
    for (final field in [grass.near, grass.far])
      (strips: field.count, vertices: field.verticesPerStrip),
    (strips: tree.nearStrips, vertices: 6),
    (strips: tree.farStrips, vertices: 6),
  ];

  String get windSource =>
      '''
${meadowSource(wind)}
float2 windAt(float2 p,float seconds){
  return meadowGust(p,seconds*(6.28318530718/$loopSeconds));
}
''';

  String get vertexSource =>
      '''
${grassRootSource(grass)}
constant uint leavesPerBranch=${tree.leaves}u, coarseLeaves=${tree.coarseLeaves}u, leaderCount=${tree.leaders}u;
struct PlantVertex { float4 clip [[position]]; float3 world; float3 color; float2 spray; };

int foliageBand(FoliagePatch patch,float d,bool mirror) {
  if(patch.data.x==0)return d>${grass.lod.cull}?-1:(d<${grass.lod.coarse}&&!mirror?0:1);
  return d>${tree.lod.cull}?-1:(d<${tree.lod.coarse}&&!mirror?2:3);
}
PlantVertex plant(float3 p,float3 color,constant Frame& frame,bool mirror){
  return {frame.vp*float4(p.x,mirror?-p.y:p.y,p.z,1),p,color,float2(0)};
}
PlantVertex lawn(uint v,uint i,uint band,uint id,FoliagePatch patch,
    texture2d<float> heights,constant Frame& frame,bool mirror){
  StrandField field=meadow[band];
  GrassRoot root=grassRoot(id,i);
  uint seed=root.seed;
  float2 offset=root.offset;
  uint2 sub=min(uint2(3),uint2(offset*${4 / grass.size}));
  float2 p=patch.sphere.xz+field.origin+offset;
  uint bit=1u<<(4*sub.y+sub.x);
  bool valid=(uint(patch.data.y)&bit)!=0;
  if(!valid)return {float4(2,2,2,1),float3(0),float3(0),float2(0)};
  float y=heights.sample(bilinear,terrainUV(p,heights),level(0)).r;
  float d=distance(frame.eyeTime.xyz,float3(p.x,y,p.y));
  bool retained=root.retained;
  float rank=rand01(seed+931u);
  float blend=mirror?1.:smoothstep(${grass.lod.blendStart},${grass.blendEnd},d);
  float fade=(1.-smoothstep(${grass.lod.fadeStart}+${grass.fadeSpread}*rank,${grass.lod.fadeEnd - grass.size}+${grass.size}*rank,d))*
             (retained?1.:1.-smoothstep(${grass.blendEnd - 2 * grass.thinSpread}+${grass.thinSpread}*rank,${grass.blendEnd - grass.thinSpread}+${grass.thinSpread}*rank,d));
  float2 axis=direction(2*pi*rand01(seed*7+3));
  float hue=rand01(seed*7+5);
  float3 growth=grassVariation(p);
  float tuft=.34*growth.x+.43*growth.y+.23*growth.z;
  float lush=smoothstep(.15,.83,tuft);
  float h=(.052+.124*rand01(seed*7+4)+.126*lush)*fade;
  float f=float(v/2)*field.stepSize;
  float2 bend=axis*(.18+.46*hue)+.42*windAt(p,frame.eyeTime.w)
      +.22*direction(2*pi*(growth.y+.24*growth.z));
  float radius=retained?mix(meadow[0].radius,meadow[1].radius,blend):field.radius;
  float side=(v&1?1.:-1.)*radius*(.7+.6*rand01(seed*7+6));
  float2 q=p+h*f*(f*bend+field.lean*axis)
      +side*(1.-field.taper*pow(f,field.taperPower))*float2(-axis.y,axis.x);
  y+=h*f*(1.-field.shortening*dot(bend,bend)*f*f)-.019;
  float3 pigment=mix(field.colorA,field.colorB,.09+.36*hue+.31*growth.x+.13*growth.z);
  float3 color=pigment*float3(.33,.31,.23)*(.23+.81*f)*(.66+.55*lush);
  return plant(float3(q.x,y,q.y),color,frame,mirror);
}
PlantVertex canopy(uint v,uint i,uint band,uint id,FoliagePatch patch,
    texture2d<float> heights,constant Frame& frame,bool mirror){
  uint group=2+(band==2?leavesPerBranch:coarseLeaves);
  uint branch=i/group, leaf=i%group;
  uint seed=scramble(id*131u+branch);
  float r=patch.data.x, seconds=frame.eyeTime.w;
  float3 c=patch.sphere.xyz;
  c.y=${tree.baseHeight}+${tree.centerScale}*r+heights.sample(bilinear,terrainUV(c.xz,heights),level(0)).r;
  float d=distance(c,frame.eyeTime.xyz);
  float fade=1.-smoothstep(${tree.lod.fadeStart},${tree.lod.fadeEnd},d);
  float blend=mirror?1.:smoothstep(${tree.lod.blendStart},${tree.lod.coarse},d);
  uint leader=scramble(id*337u+branch%leaderCount);
  float2 dir=direction(float(branch%leaderCount)*2.39996+r+.69*rand01(leader));
  float2 side=float2(-dir.y,dir.x);
  float levelY=.73-float(branch%leaderCount)*${1.44 / tree.leaders}+.31*(rand01(leader+1)-.5);
  float2 reach=dir*(.89+.31*rand01(leader+2)-.64*levelY*levelY);
  float3 start=c+float3(0,-r*(.85-.4*levelY+.19*rand01(leader+3)),0);
  float3 fork=c+float3(reach.x*.64,levelY*.82-.34,reach.y*.64)*r;
  float2 spread=reach*(.8+.32*rand01(seed))+side*(rand01(seed+1)-.5)*.81;
  float3 tip=c+float3(spread.x,levelY+.58*(rand01(seed+2)-.35),spread.y)*r;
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
    float2 axis=direction(rand01(seed+9)*2*pi);
    float radius=r*(.25+.23*rand01(seed+10))*fade;
    float tilt=rand01(seed+11)-.5;
    float2 xz=axis*uv.x+float2(-axis.y,axis.x)*tilt*uv.y;
    p=tip+radius*float3(xz.x,uv.y*.88,xz.y);
    color=pigment*(.47+.31*levelY+.34*rand01(seed+12))*(.81+.34*f);
    PlantVertex result=plant(p,color,frame,mirror);
    result.spray=uv;
    return result;
  }
  if(leaf==0){
    // One leader per fork. The other strips start on the leader.
    float3 a=branch<leaderCount?start:fork;
    p=mix(a,tip,f);
    if(v/2==1)p=branch<leaderCount?fork:mix(fork,tip,.5)-float3(0,.082,0);
    float3 width=normalize(cross(tip-a+float3(.0001),frame.eyeTime.xyz-p));
    p+=width*signSide*mix(branch<leaderCount?.094:.026,.008,f)*fade;
    color=float3(.052,.031,.014);
  }else{
    seed+=leaf*71;
    float along=.48+.52*rand01(seed+3);
    float3 root=mix(fork,tip,along);
    float angle=2*pi*rand01(seed+4);
    float2 axis=direction(angle);
    float rise=rand01(seed+5)-.47;
    float size=(.10+.13*rand01(seed+6))*fade;
    size*=leaf<=coarseLeaves?1.+.45*blend:1.-blend;
    float2 wind=windAt(root.xz,seconds);
    float flutter=sin(angle+seconds*(6.2831853*31./$loopSeconds)+root.x);
    float2 xz=axis*(.27*r*rand01(seed+7)*fade+size*f)+wind*.45*size*f;
    xz+=float2(-axis.y,axis.x)*signSide*size*(v/2==1?.39:.018);
    p=root+float3(xz.x,rise*(r*.54*fade+size*f)+size*f*(.27*flutter-.4*f),xz.y);
    color=pigment;
    color*=(.62+.54*levelY+.62*rand01(seed+8))*(.77+.47*f+.13*flutter);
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
''';
}

/// Evaluate [GrassPatch.rootAt] on the GPU. The offset is measured from the
/// lower corner so callers can index a cover mask before adding the origin.
String grassRootSource(GrassPatch grass) =>
    '''
constant StrandField meadow[]={${strandField(grass.near)},${strandField(grass.far)}};
struct GrassRoot { float2 offset; uint seed; bool retained; };
GrassRoot grassRoot(uint id, uint i) {
  const uint coarseCount=${grass.far.count}u;
  uint scale=meadow[0].columns/meadow[1].columns;
  uint coarse=i%coarseCount, layer=i/coarseCount;
  uint2 block=uint2(coarse%meadow[1].columns,coarse/meadow[1].columns);
  uint key=scramble(id*coarseCount+coarse);
  uint slot=(key%(scale*scale)+layer)%(scale*scale);
  uint2 cell=block*scale+uint2(slot%scale,slot/scale);
  uint seed=scramble(key+layer*0x9e3779b9u+meadow[0].firstSeed);
  float2 jitter=float2(rand01(seed*7+1),rand01(seed*7+2));
  // Allow neighboring roots to bunch up. Wrap at patch edges instead of
  // clamping, which would form a line of blades on patch seams.
  float2 offset=${grass.size}*fract((float2(cell)+${grass.jitter}*jitter-(${(grass.jitter - 1) * .5}))*meadow[0].spacing/${grass.size});
  return {offset,seed,layer==0};
}
''';
