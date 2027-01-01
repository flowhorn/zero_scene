/// Metal adapters for the pure Dart grass and tree profiles in scene_vegetation.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:scene_groom/scene_groom.dart';
import 'package:scene_vegetation/scene_vegetation.dart';

part 'src/vegetation_patches.dart';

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

/// Include once before the plant shaders. Both the reflected and main
/// passes evaluate these fields at the same world coordinates.
String meadowSource(MeadowWind wind) =>
    '''
struct StrandField {
  uint columns, firstSeed;
  float2 origin, spacing;
  float stepSize, radius, taper, taperPower;
  float lean, shortening;
  float3 colorA, colorB;
};

uint scramble(uint x) {
  x ^= x >> 16;
  x *= 0x7feb352du;
  x ^= x >> 15;
  x *= 0x846ca68bu;
  return x ^ (x >> 16);
}
float rand01(uint x) { return float(scramble(x)>>8)*(1.0/16777216.0); }
float2 direction(float a) { return float2(cos(a),sin(a)); }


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
  float broad=meadowValue(q*${wind.broad});
  float2 warp=q+(broad-.5)*float2(.73,-.51);
  float tuft=meadowValue(float2(warp.x+warp.y,warp.y-warp.x)*${wind.tuft});
  float fine=meadowValue(p*${wind.fine}+tuft*.63);
  return float3(broad,tuft,fine);
}
float2 meadowGust(float2 p,float t){
  float2 wave=3.1*float2(cos(2*t),sin(2*t));
  float gust=meadowValue(p*${wind.gust}+wave);
  float curl=meadowValue(${wind.curl}*float2(p.y,-p.x)+wave.yx*1.72);
  return ${wind.strength}*float2(.09+.33*gust*gust+.12*(curl-.5),.31*(curl-.5));
}
''';

/// Specialize the tree scaffold and path traversal to the supplied model.
/// Include after [meadowSource] for the shared random and heading functions.
String branchingTreeSource(BranchingTree model) {
  String point(GroomVector p) => '{${p.$1},${p.$2},${p.$3}}';
  String limb(TreeLimb l) =>
      '{${point(l.base)},${point(l.first)},${point(l.second)},${point(l.tip)},{${l.radii.$1},${l.radii.$2}}}';
  return '''
constant uint treeSegments=${model.segments}u, treeSides=${model.sides}u;
constant uint terminalStart=${model.firstTerminal}u, terminalCount=${model.terminals}u;
constant uint treeDepth=${model.generations}u, treeTips=${model.tips}u, terminalLeaves=${model.leavesPerShoot}u;
struct Limb { float3 a,b,c,d; float2 radius; };
constant Limb treeLimbs[] = {
  ${model.limbs.map(limb).join(',\n  ')}
};
float3 at(Limb l,float u) {
  float s=1.-u;
  return (s*s*s)*l.a+3.*u*s*(s*l.b+u*l.c)+(u*u*u)*l.d;
}

// Shared by rigid and flexible geometry so the joints stay connected.
float3 sway(float3 p,float t) {
  float f=.5+.5*sin(p.z*1.7+p.x-9.*t);
  return p+smoothstep(2.,4.6,length(p))*float3(.11*f,.034*sin(p.x*3.-t*12.),.035*f);
}

Limb shoot(uint path,uint depth) {
  uint stride=terminalCount;
  Limb l=treeLimbs[terminalStart+path%stride];
  for(uint j=0;j<depth;j++) {
    uint parent=path%stride;
    uint bud=(path/stride)%4u;
    uint k=(parent+bud*stride)*13+j*7719;
    stride*=4u;
    float u=bud==3 ? 1. : .31+.22*bud+.12*rand01(k);
    float3 p=at(l,u);
    float3 axis=normalize(p-at(l,u-.08));
    float angle=bud*2.4+6.28318530718*rand01(parent*13+j*7719+1);
    float2 d=direction(angle);
    float3 dir=normalize(.66*axis+float3(d.x,rand01(k+2)-.58,d.y));
    float len=(${model.shootLength}+${model.lengthVariation}*rand01(k+3))*pow(${model.lengthDecay},float(j));
    float r=l.radius.y*(.74+.28*rand01(k+4));
    l={p,p+len*(.20*axis+.14*dir),p+len*(.63*dir+float3(0,-.12,0)),
       p+len*dir,float2(r,r*${model.taper})};
  }
  return l;
}

Limb twigAt(uint i) {
  uint depth=1, count=terminalCount*4;
  while(i>=count && depth<treeDepth) {
    i-=count;
    count*=4;
    depth++;
  }
  return shoot(i,depth);
}

// Layer elongated patches of cork over deeper meandering fissures.
// Coordinates follow each limb so the grain stays put as the camera moves.
float barkNoise(float2 p) {
  uint2 cell=as_type<uint2>(int2(floor(p)));
  uint k=cell.x+cell.y*65537u;
  float2 f=fract(p);
  f=f*f*(3.-2.*f);
  return mix(mix(rand01(k),rand01(k+1),f.x),
             mix(rand01(k+65537),rand01(k+65538),f.x),f.y);
}
float3 bark(float2 uv,float3 color) {
  float patch=barkNoise(uv*float2(7,4));
  uv.x+=.053*patch+.018*barkNoise(uv*float2(21,9));
  float ridges=barkNoise(uv*float2(33,4));
  float fine=barkNoise(uv*float2(85,18));
  float split=smoothstep(.22,.51,ridges+.26*(fine-.5));
  color*=.39+.46*split+.45*patch+.40*(fine-.4);
  return color+float3(.16,.18,.14)*smoothstep(.68,.82,patch*.68+fine*.32);
}

struct TreeRing {float3 p,normal; float2 uv; float flare;};
TreeRing treeRing(uint v,uint i,float time,float width=1.,
    uint segments=treeSegments,uint sides=treeSides){
  uint id=i/segments;
  Limb l=treeLimbs[id];
  float u=float(i%segments+(v&1))/float(segments);
  float3 p=at(l,u);
  float3 axis=normalize(at(l,u+.001)-at(l,u-.001));
  float3 x=normalize(cross(axis,float3(0,0,1)));
  float theta=6.28318530718*float(v/2)/float(sides);
  float3 n=x*cos(theta)+cross(axis,x)*sin(theta);
  float flare=id==0 ? exp(-5.*max(p.y,0.)) : .0;
  float rib=sin(5.*theta+3.*u)+.55*cos(8.*theta-u*4.);
  float r=mix(l.radius.x,l.radius.y,u)+flare*(.145+.088*rib);
  p=sway(p,time)+n*(r*width*(1.+.037*rib));
  return {p,n,float2(theta*l.radius.x,u*distance(l.a,l.d)),flare};
}

float3 treeLeaf(uint v,uint i,float t,float scale){
  uint path=i/terminalLeaves, seed=i*11;
  Limb l=shoot(path,treeDepth);
  float s=(float(i%terminalLeaves)+rand01(seed))/float(terminalLeaves);
  float3 p=sway(at(l,s),t);
  float2 d=direction(2.40*(i%terminalLeaves)+4.*rand01(path)+rand01(seed+1));
  float wave=sin(21.*t+p.x*5.+p.z*7.);
  float3 aim=normalize(float3(d.x,rand01(seed+2)-.69+.21*wave,d.y)+.56*normalize(l.d-l.a));
  float3 crosswise=normalize(cross(aim,float3(.43*wave,1.,rand01(seed+3)-.5)));
  float u=float(v/2)/3., side=(v&1) ? 1. : -1.;
  float w=sin(3.14159*u);
  float size=(.078+.068*rand01(seed+4))*(.74+.56*rand01(path+371));
  p+=scale*size*(aim*u+crosswise*side*w*.34+float3(0,.17*w,0));
  return p;
}
''';
}
