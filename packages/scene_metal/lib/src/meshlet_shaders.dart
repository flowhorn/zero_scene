part of '../scene_metal.dart';

// Buffer layouts match MeshletScene, packBounds and the 192-byte frame uniform.
// IDs refer to MTLArgumentEncoder fields, not individual vertex buffer slots.
const _meshletSource = r'''
#include <metal_stdlib>
using namespace metal;
struct Cluster { packed_float3 center; uint start; packed_float3 extent; uint count; };
struct Instance { float4 origin; float4 parameters; };
struct Transform { float4 origin; float4 rotationHeightMaterial; };
struct SceneTable {
  device const packed_float3 *positions [[id(0)]];
  device const Instance *instances [[id(1)]];
  device const Cluster *clusters [[id(2)]];
  device const float4 *materials [[id(3)]];
  device const float4 *attributes [[id(4)]];
#ifdef TERRAIN
  texture2d<float> heights [[id(5)]];
#endif
};
struct Frame {
  float4x4 vp;
  float4 planes[6];
  float4 eyeTime;
  uint count, clusters, flags;
  float aspect;
};
struct Draw { uint indices; atomic_uint instances; uint start; int base; uint first; };

#ifdef GPU_LOD
// One thread per sphere, not per cluster. The serial Metal queue owns
// history, so it remains ordered even with three frames in flight.
kernel void selectBuildingLod(constant Frame& frame [[buffer(1)]],
    device const float4 *spheres [[buffer(7)]],device float *weights [[buffer(8)]],
    uint i [[thread_position_in_grid]]) {
  if(i>=LOD_COUNT)return;
  float4 s=spheres[i];
  float scale=length(float3(frame.vp[0].y,frame.vp[1].y,frame.vp[2].y));
  float d=distance(s.xyz,frame.eyeTime.xyz);
  float ratio=s.w*scale/(max(.0001f,d)*LOD_THRESHOLD);
  float value=(ratio-1.0f)/(2.0f*LOD_BLEND)+.5f;
  float previous=weights[i];
  float margin=previous<0 ? 0.0f : LOD_HYSTERESIS/(2.0f*LOD_BLEND);
  weights[i]=d<=s.w?1.0f:saturate(clamp(previous,value-margin,value+margin));
}
#endif
kernel void animateScene(constant SceneTable& scene [[buffer(0)]],
    constant Frame& frame [[buffer(1)]], device Transform *out [[buffer(2)]],
#ifdef PAGED_GEOMETRY
    device const int *pages [[buffer(5)]], device atomic_uint *feedback [[buffer(6)]],
#ifdef SCREEN_LOD
    device const uint *groups [[buffer(7)]], device const float *weights [[buffer(8)]],
#endif
#endif
    uint i [[thread_position_in_grid]]) {
  if(i>=frame.count) return;
  Instance item=scene.instances[i];
#ifdef PAGED_GEOMETRY
  float4 tile=scene.attributes[i];
  uint id=uint(abs(tile.z))-1;
  int slot=pages[id];
#ifndef PIN_DETAIL
  float d=distance(tile.xy,frame.eyeTime.xz);
  atomic_store_explicit(&feedback[id],d<876 ? uint(d*100) : 0xffffffffu,memory_order_relaxed);
#endif
#ifdef SCREEN_LOD
  uint group=groups[i];
  float detail=slot<0 ? 0.0f : (group==0 ? 1.0f : saturate(weights[group-1]));
#elif defined(PIN_DETAIL)
  float detail=1.0f;
#else
  float detail=d<705 && slot>=0 ? 1.0f : 0.0f;
#endif
  // Positive fine and negative coarse cover complementary screen samples.
  float fade=tile.z>0 ? detail : detail-1.0f;
  float offset=fade==0 ? -1.0f : tile.w+(tile.z>0 ? float(slot) : 0.0f);
  out[i]={item.origin,float4(1,fade,item.origin.w,offset)};
#else
  float4 p=item.parameters;
  float height=p.x*(1.0f+p.w*sin(frame.eyeTime.w*1.6f+float(i%137)*0.73f));
  out[i]={item.origin,float4(cos(p.y),sin(p.y),height,p.z)};
#endif
}
kernel void resetClusters(constant SceneTable& scene [[buffer(0)]],
    constant Frame& frame [[buffer(1)]], device Draw *args [[buffer(3)]],
    uint i [[thread_position_in_grid]]) {
  if(i>=frame.clusters) return;
  args[i].indices=scene.clusters[i].count;
  atomic_store_explicit(&args[i].instances,0,memory_order_relaxed);
  args[i].start=scene.clusters[i].start;
  args[i].base=0;
  args[i].first=i*frame.count;
}

float3 worldPosition(float3 p,Transform t){
  float4 r=t.rotationHeightMaterial;
  return t.origin.xyz+float3((p.x*r.x-p.z*r.y)*t.origin.w,p.y*r.z,(p.x*r.y+p.z*r.x)*t.origin.w);
}

kernel void compactClusters(constant SceneTable& scene [[buffer(0)]],
    constant Frame& frame [[buffer(1)]],device const Transform *transforms [[buffer(2)]],
    device Draw *args [[buffer(3)]],device uint *visible [[buffer(4)]],
    uint2 gid [[thread_position_in_grid]]) {
  uint i=gid.x, group=gid.y;
  bool keep=i<frame.count;
  if(keep){
    Transform t=transforms[i];
#ifdef PAGED_GEOMETRY
    keep=t.rotationHeightMaterial.w>=0;
    t.rotationHeightMaterial.y=0; // Coverage occupies the unused sine lane.
#endif
    Cluster cluster=scene.clusters[group];
    float3 c=worldPosition(float3(cluster.center),t);
    float3 e=float3(cluster.extent);
    float4 r=t.rotationHeightMaterial;
    float3 ax=float3(r.x,0,r.y)*(t.origin.w*e.x);
    float3 az=float3(-r.y,0,r.x)*(t.origin.w*e.z);
    bool reflected=keep && (frame.flags&2u)!=0;
    for(uint k=0;k<6;k++){
      float4 plane=frame.planes[k];
      float radius=abs(dot(plane.xyz,ax))+abs(plane.y)*r.z*e.y+abs(dot(plane.xyz,az));
      float distance=dot(plane,float4(c,1))+radius;
      keep=keep && distance>=-0.0001f;
      reflected=reflected && distance-2*plane.y*c.y>=-0.0001f;
      if(!keep && !reflected)break;
    }
    keep=keep||reflected;
  }
  // One allocation per SIMD group, including the partially populated tail.
  uint n=simd_sum(uint(keep)),rank=simd_prefix_exclusive_sum(uint(keep));
  uint offset=0;
  if(n && simd_is_first()) offset=atomic_fetch_add_explicit(&args[group].instances,n,memory_order_relaxed);
  offset=simd_broadcast_first(offset);
  if(keep)visible[group*frame.count+offset+rank]=i;
}

struct Surface {
  float4 clip [[position]];
  float3 world;
  float3 local;
  float4 tint [[flat]];
  uint id [[flat]];
#ifdef PAGED_GEOMETRY
  float3 normal;
#else
  float3 normal [[flat]];
#endif
  float2 uv;
  float mirror [[flat]];
};

struct Shape {float3 p;float3 normal;float2 uv;};
// Custom deformations must remain inside each source cluster's bounds.
Shape shapeVertex(float3 p,Transform t,float4 attributes,uint vertexId);
#ifdef PAGED_GEOMETRY
struct CityVertex {packed_short3 position; ushort tag; packed_char4 normal;};
#ifdef HIZ
// Only fully opaque, stationary buildings in the current LOD can occlude.
// Excluding both sides of a fade also excludes the dither holes.
vertex float4 occluderVertex(constant Frame& frame [[buffer(1)]],
    device const Transform *transforms [[buffer(2)]],device const uint *visible [[buffer(3)]],
    device const CityVertex *vertices [[buffer(4)]],
    uint v [[vertex_id]],uint instance [[instance_id]]){
  float4 r=transforms[visible[instance]].rotationHeightMaterial;
  CityVertex p=vertices[uint(r.w)+v];
  if(abs(r.y)<1.0f || (p.tag&15u)>5u) return float4(0,0,-1,1);
  return frame.vp*float4(float3(p.position)*.05,1);
}

// Four levels of conservative reversed-Z minima. Padding at the edge is
// empty sky, which can only prevent culling. Each level packs rows tightly.
constant uint2 screenSize=uint2(HIZ_WIDTH,HIZ_HEIGHT);
uint2 levelSize(uint block){return (screenSize+block-1u)/block;}
kernel void reduceDepth(depth2d<float,access::read> depth [[texture(0)]],
    device float *pyramid [[buffer(0)]],constant uint &block [[buffer(1)]],
    uint2 pos [[thread_position_in_grid]]){
  uint2 size=levelSize(block);
  if(any(pos>=size))return;
  uint offset=0,prev=0;
  for(uint step=4;step<block;step*=4){
    prev=offset;
    uint2 dims=levelSize(step);
    offset+=dims.x*dims.y;
  }
  float z=1.0f;
  uint2 src=levelSize(block/4);
  for(uint y=0;y<4;y++)for(uint x=0;x<4;x++){
    uint2 p=4*pos+uint2(x,y);
    float d=0;
    if(all(p<src))d=block==4?depth.read(p):pyramid[prev+p.y*src.x+p.x];
    z=min(z,d);
  }
  pyramid[offset+pos.y*size.x+pos.x]=z;
}

bool passesDepth(float4 sphere,constant Frame& frame,device const float *pyramid){
  float4 c=frame.vp*float4(sphere.xyz,1);
  // Project a conservative box around the cluster. Near-plane intersections
  // are always visible. Test the nearest depth against every covered block.
  float4 e=(abs(frame.vp[0])+abs(frame.vp[1])+abs(frame.vp[2]))*sphere.w;
  if(c.w<=e.w || c.z+e.z>=c.w-e.w)return true;
  float2 low=c.xy-e.xy,high=c.xy+e.xy;
  float2 a=min(low/(c.w+e.w),low/(c.w-e.w));
  float2 b=max(high/(c.w+e.w),high/(c.w-e.w));
  if(any(a>1.0f)||any(b< -1.0f))return false;
  float2 dims=float2(screenSize);
  float2 l=float2(a.x,-b.y)*.5+.5,h=float2(b.x,-a.y)*.5+.5;
  uint2 first=uint2(clamp(l*dims-1.,float2(0),dims-1.));
  uint2 last=uint2(clamp(h*dims+1.,float2(0),dims-1.));
  uint block=4,offset=0;
  while(block<256 && any((last-first)>block*3u)){
    uint2 size=levelSize(block);
    offset+=size.x*size.y;
    block*=4;
  }
  uint pitch=levelSize(block).x;
  float closest=(c.z+e.z)/(c.w-e.w)+.000001f;
  for(uint y=first.y/block;y<=last.y/block;y++)
    for(uint x=first.x/block;x<=last.x/block;x++)
      if(closest>=pyramid[offset+y*pitch+x])return true;
  return false;
}

kernel void occludeClusters(constant Frame& frame [[buffer(1)]],
    device const Transform *transforms [[buffer(2)]],
    device Draw *args [[buffer(3)]],device uint *visible [[buffer(4)]],
    device const uint *inputIDs [[buffer(5)]],device const uint *inputDraw [[buffer(6)]],
    device const float *pyramid [[buffer(7)]],uint i [[thread_position_in_grid]]){
  if(i>=inputDraw[1])return;
  uint id=inputIDs[i];
  if(passesDepth(transforms[id].origin,frame,pyramid)){
    uint dst=atomic_fetch_add_explicit(&args[0].instances,1,memory_order_relaxed);
    visible[dst]=id;
  }
}
#endif
#ifdef ANIMATE_PAGES
float3 pagePosition(float3 p,uint tag,float seconds);
#endif
#ifdef TERRAIN
float3 groundPosition(float3 p,uint tag,texture2d<float> heights);
#endif
#define PAGE_PARAM device const CityVertex *vertices [[buffer(4)]],
#define PAGE_INPUT device const CityVertex *vertices,
#define PAGE_ARG vertices,
#else
#define PAGE_PARAM
#define PAGE_INPUT
#define PAGE_ARG
#endif
Surface projectVertex(constant SceneTable& scene, constant Frame& frame, device const Transform *transforms,
    device const uint *visible, PAGE_INPUT uint vertexId, uint instanceId){
  uint i=(frame.flags&1u)?instanceId:visible[instanceId];
  Transform t=transforms[i];
#ifdef PAGED_GEOMETRY
  CityVertex v=vertices[uint(t.rotationHeightMaterial.w)+vertexId];
  float3 world=float3(v.position)*.05;
#ifdef ANIMATE_PAGES
  world=pagePosition(world,uint(v.tag),frame.eyeTime.w);
#endif
#ifdef TERRAIN
  world=groundPosition(world,uint(v.tag),scene.heights);
#endif
  float3 normal=float3(v.normal.xyz)/127.0;
  uint uv=uchar(v.normal.w);
  return {frame.vp*float4(world,1),world,world,float4(1,1,1,t.rotationHeightMaterial.y),uint(v.tag),normal,float2(uv&15u,uv>>4)/15.0,1.0};
#else
  float3 p=float3(scene.positions[vertexId]);
  Shape shape=shapeVertex(p,t,scene.attributes[i],vertexId);
  float3 world=worldPosition(shape.p,t);
  return {frame.vp*float4(world,1),world,shape.p,scene.materials[uint(t.rotationHeightMaterial.w)],i,shape.normal,shape.uv,1.0};
#endif
}
vertex Surface meshVertex(constant SceneTable& scene [[buffer(0)]],
    constant Frame& frame [[buffer(1)]], device const Transform *transforms [[buffer(2)]],
    device const uint *visible [[buffer(3)]], PAGE_PARAM uint vertexId [[vertex_id]], uint instanceId [[instance_id]]){
  return projectVertex(scene,frame,transforms,visible,PAGE_ARG vertexId,instanceId);
}
vertex Surface mirrorVertex(constant SceneTable& scene [[buffer(0)]],
    constant Frame& frame [[buffer(1)]], device const Transform *transforms [[buffer(2)]],
    device const uint *visible [[buffer(3)]], PAGE_PARAM uint vertexId [[vertex_id]], uint instanceId [[instance_id]]){
  Surface s=projectVertex(scene,frame,transforms,visible,PAGE_ARG vertexId,instanceId);
  s.clip=frame.vp*float4(s.world*float3(1,-1,1),1);
  s.mirror=-1;
  return s;
}
void applyPageLod(Surface in) {
#ifdef SCREEN_LOD
  float fade=in.tint.w;
  if(abs(fade)<1.0f){
    float rank=fract(52.982f*fract(dot(floor(in.clip.xy),float2(.06711056f,.00583715f))));
    if(fade>0 ? rank>=fade : rank<1.0f+fade) discard_fragment();
  }
#endif
}
struct Background {float4 clip [[position]];float2 uv;};
vertex Background overlayVertex(uint i [[vertex_id]],constant Frame& frame [[buffer(1)]],texture2d<float> image [[texture(0)]]){
  float2 uv=float2(i&1,i>>1);
  float2 size=.164*float2(1,frame.aspect*float(image.get_height())/image.get_width());
  float2 pos=float2(1-.018-size.x,.018*frame.aspect)+uv*size;
  return {float4(pos*float2(2,-2)+float2(-1,1),0,1),uv};
}
fragment float4 overlayFragment(Background in [[stage_in]],texture2d<float> image [[texture(0)]]){
  constexpr sampler s(filter::linear);
  return image.sample(s,in.uv);
}
vertex Background backgroundVertex(uint i [[vertex_id]]){
  float2 uv=float2((i<<1)&2,i&2);
  return {float4(uv*2-1,1,1),uv};
}
''';

const _defaultMeshletMaterial = r'''
Shape shapeVertex(float3 p,Transform t,float4 attributes,uint vertexId){
  return {p,float3(0),float2(0)};
}
fragment float4 mirrorFragment(Background in [[stage_in]]){
  return float4(0.025,0.04,0.075,1);
}
fragment float4 backgroundFragment(Background in [[stage_in]],constant Frame& frame [[buffer(1)]]){
  return float4(0.025,0.04,0.075,1);
}
fragment float4 meshFragment(Surface in [[stage_in]],constant Frame& frame [[buffer(1)]]){
  applyPageLod(in);
  float3 normal=normalize(cross(dfdx(in.world),dfdy(in.world)));
  float light=0.25+0.75*abs(dot(normal,normalize(float3(0.5,1,0.3))));
  return float4(in.tint.rgb*light,1);
}
''';
