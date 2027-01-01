part of '../vegetation.dart';

/// Extend a 4x4 blade mask by one cell on all sides for filtering across
/// patch boundaries. Two 18-bit integers fit losslessly into data.zw.
/// Outside the field is bare. The original mask in data.y still gates roots.
(int, int) grassNeighborhood(Uint16List masks, int columns, int x, int z) {
  if (columns <= 0 || masks.length % columns != 0) {
    throw ArgumentError('Invalid mask grid');
  }
  final rows = masks.length ~/ columns;
  RangeError.checkValidIndex(x, masks, 'x', columns);
  RangeError.checkValidIndex(z, masks, 'z', rows);
  int half(int start) {
    int bits = 0;
    for (int j = 0; j < 3; j++) {
      final v = z * 4 + start + j;
      if (v < 0 || v >= rows * 4) continue;
      for (int i = 0; i < 6; i++) {
        final u = x * 4 + i - 1;
        if (u < 0 || u >= columns * 4) continue;
        final mask = masks[(v >> 2) * columns + (u >> 2)];
        final bit = (mask >> ((v & 3) * 4 + (u & 3))) & 1;
        bits |= bit << (6 * j + i);
      }
    }
    return bits;
  }

  return (half(-1), half(2));
}

/// When to simplify a branching tree. [full], [limbs] and [twigs] are metres
/// for a tree six metres tall and scale with its height.
abstract final class _TreeDetail {
  static const full = 7.0, limbs = 16.0, twigs = 24.0;

  /// The baked tree has taken over at this distance in metres.
  static const end = 132.0;

  /// Rings per limb and sides per ring of the coarse scaffold.
  static const segments = 5, sides = 6;
}

/// All but the last generation of shoots, which come last in the draw.
int _coarseTwigs(BranchingTree model) =>
    math.max(1, model.twigCount - model.tips);

/// Meshlet material adapter. Supply grass patches with a row-major 4x4
/// occupancy mask in data.y, or crowns with radius and seed in data.xy.
/// The material provides terrainUV, hash, pi, bilinear and foliageFragment.
final class MetalVegetation {
  MetalVegetation({
    required this.grass,
    this.closeTree,
    required this.tree,
    required this.wind,
    required this.loopSeconds,
  }) {
    if (!loopSeconds.isFinite || loopSeconds <= 0) {
      throw ArgumentError.value(loopSeconds, 'loopSeconds');
    }
  }

  /// Use the same branching model as a standalone tree in the main view, up
  /// to 132 m. The application draws more distant trees itself.
  /// Enable MetalMeshletFoliage.multiBand when this is set.
  final BranchingTree? closeTree;
  final GrassPatch grass;
  final TreeCrown tree;
  final MeadowWind wind;
  final double loopSeconds;

  List<({int strips, int vertices})> get bands => [
    for (final field in [grass.near, grass.far])
      (strips: field.count, vertices: field.verticesPerStrip),
    (strips: tree.nearStrips, vertices: 6),
    (strips: tree.farStrips, vertices: 6),
    if (closeTree case final model?) ...[
      (strips: model.limbStrips, vertices: model.ringVertices),
      (strips: model.twigCount, vertices: 8),
      (strips: model.leafCount, vertices: 8),
      (
        strips: model.limbs.length * _TreeDetail.segments,
        vertices: (_TreeDetail.sides + 1) * 2,
      ),
      (strips: _coarseTwigs(model), vertices: 8),
      (strips: model.leafCount ~/ 4, vertices: 8),
      (strips: model.leafCount ~/ 16, vertices: 4),
      (strips: model.leafCount ~/ 64, vertices: 4),
    ],
  ];

  String get windSource =>
      '''
${meadowSource(wind)}
float2 windAt(float2 p,float seconds){
  return meadowGust(p,seconds*(6.28318530718/$loopSeconds));
}
''';

  String _branchSource(BranchingTree model) =>
      '''
${branchingTreeSource(model)}

// Crown height over the model's six units. All detail distances scale with
// it, so a tall tree keeps its leaves although its crown is far above the eye.
float treeScale(float r){return (${tree.baseHeight}+${1 + tree.centerScale}*r)/6.;}

// Share of the leaves to draw. The rest shrink away one by one while the
// remaining leaves grow, so the crown stays equally dense.
float leafShare(float d,float scale){
  // Tall trees thin out a little sooner, because their leaves are larger.
  float near=${_TreeDetail.full}*pow(scale,.65)/max(d,.01);
  return clamp(near*near,${1 / 64},1.);
}

// Reflections keep the cheap crown. The main view uses one branching model
// from up close until the distant baked tree takes over.
uint foliageMask(FoliagePatch p,float d,bool mirror){
  if(p.data.x==0||mirror){
    int level=foliageBand(p,d,mirror);
    return level<0?0u:1u<<level;
  }
  if(d>=${_TreeDetail.end})return 0;
  float scale=treeScale(p.data.x), e=d/scale, share=leafShare(d,scale);
  uint mask=e<${_TreeDetail.limbs}?1u<<4:1u<<7;
  mask|=e<${_TreeDetail.twigs}?1u<<5:1u<<8;
  return mask|(share>.25?1u<<6:share>${1 / 16}?1u<<9:share>${1 / 64}?1u<<10:1u<<11);
}

float2 rotateTree(float2 p,float2 axis){
  return p.x*axis+p.y*float2(-axis.y,axis.x);
}

PlantVertex detailedTree(uint v,uint i,uint band,FoliagePatch patch,
    texture2d<float> heights,constant Frame& frame){
  float r=patch.data.x;
  float3 center=patch.sphere.xyz;
  float d=distance(center,frame.eyeTime.xyz);
  float3 base=float3(center.x,heights.sample(bilinear,terrainUV(center.xz,heights),level(0)).r,center.z);
  uint seed=uint(patch.data.y);
  float2 axis=direction(2.*pi*rand01(seed+92u));
  float width=r*.255;
  float height=treeScale(r);
  float3 scale=float3(width,height,width*(.89+.22*rand01(seed+61u)));
  float time=frame.eyeTime.w*(6.28318530718/$loopSeconds)+rand01(seed+16u)*6.28;
  float fade=1.-smoothstep(${_TreeDetail.end - 12},${_TreeDetail.end},d);
  float3 p,color;
  float2 uv=float2(-1);
  if(band==4||band==7){
    TreeRing ring=band==4?treeRing(v,i,time,fade):
      treeRing(v,i,time,fade,${_TreeDetail.segments}u,${_TreeDetail.sides}u);
    p=ring.p;
    float2 n=rotateTree(ring.normal.xz,axis);
    float light=saturate(dot(float3(n.x,ring.normal.y,n.y),normalize(float3(.36,.5,.78))));
    color=mix(float3(.062,.042,.026),float3(.18,.131,.084),.25+.68*light);
    color*=1.-.56*ring.flare;
    uv=ring.uv;
  }else if(band==5||band==8){
    Limb l=twigAt(i);
    float u=float(v/2)/3.;
    p=sway(at(l,u),time);
    float3 eye=frame.eyeTime.xyz-base;
    eye.xz=rotateTree(eye.xz,float2(axis.x,-axis.y));
    float3 across=normalize(cross(l.d-l.a,p-eye/scale));
    // The thinnest shoots taper away before the coarse set drops them.
    float fine=i<${_coarseTwigs(model)}u?1.:1.-smoothstep(${.6 * _TreeDetail.twigs},${.97 * _TreeDetail.twigs},d/height);
    p+=((v&1)?1.:-1.)*across*mix(l.radius.x,l.radius.y,u)*fade*fine;
    color=float3(.092,.066,.034);
  }else{
    // Coarser draws use every 4th, 16th and 64th leaf of the full crown.
    i*=band==6?1u:band==9?4u:band==10?16u:64u;
    uint path=i/terminalLeaves;
    float share=leafShare(d,height);
    float rank=rand01(i*11u+9341u);
    rank=i%64u==0?rank*${1 / 64}:i%16u==0?mix(${1 / 64},${1 / 16},rank):i%4u==0?mix(${1 / 16},.25,rank):mix(.25,1.,rank);
    float leafScale=share>=1.?1.:1.-smoothstep(.7*share,share,rank);
    // Beyond the smallest share every remaining leaf stays.
    leafScale=i%64u==0?1.:leafScale;
    float arrive=rand01(path+71u)*12.;
    leafScale*=1.-smoothstep(${_TreeDetail.end - 20}+arrive,${_TreeDetail.end - 12}+arrive,d);
    // Small leaves are diamonds: the base, the widest pair and the tip.
    // Enlarge them to cover the same area as the rounded outline.
    bool diamond=band>=10;
    if(diamond)v=v==0?0:v==3?6:v+1;
    p=treeLeaf(v,i,time,leafScale*(diamond?1.38:1.2)*pow(share,-.47));
    float exposure=saturate(.17*p.y+.24*rand01(path+88u)-.27+.11*sin(p.z*4.-3.*p.y));
    float warmth=rand01(path+seed*911u);
    // The same seasonal green as the baked tree further away.
    float season=hash(float2(0,patch.data.y));
    float3 green=mix(float3(.053,.118,.021),float3(.158,.212,.043),season);
    color=green*mix(.42,1.5,exposure);
    color=mix(color,float3(.22,.17,.036),smoothstep(.95,1.,warmth)*.45);
    color*=(.65+.65*rand01(i*11u+6u))*(.82+.24*float(v/2)/3.);
  }
  p*=scale;
  p.xz=rotateTree(p.xz,axis);
  PlantVertex result=plant(base+p,color,frame,false);
  result.barkUV=uv;
  return result;
}
''';

  String get vertexSource =>
      '''
${grassRootSource(grass)}
constant uint leavesPerBranch=${tree.leaves}u, coarseLeaves=${tree.coarseLeaves}u, leaderCount=${tree.leaders}u;
struct PlantVertex {
  float4 clip [[position]]; float3 world; float3 color; float2 spray; float2 barkUV;
};

int foliageBand(FoliagePatch patch,float d,bool mirror) {
  if(patch.data.x==0)return d>${grass.lod.cull}?-1:(d<${grass.lod.coarse}&&!mirror?0:1);
  return d>${tree.lod.cull}?-1:(d<${tree.lod.coarse}&&!mirror?2:3);
}
PlantVertex plant(float3 p,float3 color,constant Frame& frame,bool mirror){
  return {frame.vp*float4(p.x,mirror?-p.y:p.y,p.z,1),p,color,float2(0),float2(-1)};
}
// Quadratic filter over the surrounding cells. At a shared boundary the
// outer tap vanishes and both patches use the same two interior samples.
float3 lawnWeights(float t){
  float2 ends=.5*float2((1.-t)*(1.-t),t*t);
  return float3(ends.x,1.-ends.x-ends.y,ends.y);
}
float lawnRow(uint2 mask,uint row,uint col,float3 weights){
  uint bits=(row<3?mask.x:mask.y)>>(6*(row%3)+col);
  return dot(weights,float3(bits&1,(bits>>1)&1,(bits>>2)&1));
}
float lawnCoverage(uint2 mask,uint2 cell,float2 uv){
  if(all(mask==0u)||all(mask==262143u))return 1.;
  float3 x=lawnWeights(uv.x);
  return dot(lawnWeights(uv.y),float3(lawnRow(mask,cell.y,cell.x,x),
    lawnRow(mask,cell.y+1,cell.x,x),lawnRow(mask,cell.y+2,cell.x,x)));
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
  if(!valid)return {float4(2,2,2,1),float3(0),float3(0),float2(0),float2(-1)};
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
  float coverage=lawnCoverage(uint2(patch.data.zw),sub,fract(offset*${4 / grass.size}));
  float edge=smoothstep(.48,.91,coverage+.14*(growth.y-.5)+.095*(hue-.5));
  float h=(.052+.124*rand01(seed*7+4)+.126*lush)*fade*edge;
  float f=float(v/2)*field.stepSize;
  float2 bend=axis*(.18+.46*hue)+.42*windAt(p,frame.eyeTime.w)
      +.22*direction(2*pi*(growth.y+.24*growth.z));
  float radius=retained?mix(meadow[0].radius,meadow[1].radius,blend):field.radius;
  float side=(v&1?1.:-1.)*edge*radius*(.7+.6*rand01(seed*7+6));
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
${closeTree == null ? '' : _branchSource(closeTree!)}
vertex PlantVertex foliageVertex(constant SceneTable& scene [[buffer(0)]],
    constant Frame& frame [[buffer(1)]],device const FoliagePatch *patches [[buffer(2)]],
    device const uint *ids [[buffer(3)]],uint v [[vertex_id]],
    uint instance [[instance_id]],uint base [[base_instance]]){
  uint band=base/2, i=instance-base, strips=stripCount[band];
  uint id=ids[band*patchCount+i/strips];
  bool mirror=(base&1u)!=0;
#ifdef FOLIAGE_MASK
  if(band>=4)return detailedTree(v,i%strips,band,patches[id],scene.heights,frame);
#endif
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
