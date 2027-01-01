// RGB tint and facade family. The same geometry drives both water and land.
const waterfrontMaterials = <double>[
  .56,
  .76,
  .87,
  0,
  .34,
  .57,
  .72,
  0,
  .29,
  .39,
  .5,
  0,
  .53,
  .67,
  .68,
  0,
  .80,
  .67,
  .55,
  1,
  .56,
  .34,
  .28,
  1,
  .43,
  .32,
  .28,
  1,
  .62,
  .65,
  .69,
  2,
  1,
  .79,
  .51,
  3,
  .26,
  .22,
  .21,
  4,
  1,
  .21,
  .08,
  3,
  .14,
  .23,
  .14,
  5,
  .67,
  .64,
  .59,
  6,
  .36,
  .51,
  .49,
  7,
  .87,
  .87,
  .84,
  8,
];

const cityMaterial =
    r'''
float3 profile(float3 p,float4 a){
  float bevel=mix(a.y,a.z,p.y);
  float2 q=mix(sign(p.xz)*(1-bevel),p.xz,step(.95,abs(p.xz)));
  return float3(q.x,p.y,q.y*a.x)*float3(1-p.y*(1-a.w),1,1-p.y*(1-a.w));
}

Shape shapeVertex(float3 p,Transform t,float4 a,uint vertexId){
  float3 q=profile(p,a);
  if(vertexId>=96)return {q,float3(0,1,0),q.xz*t.origin.w};
  // Flat normals from each chamfered face. All four vertices of a quad
  // share the same tangent frame even when its coverage is subpixel.
  const float2 ring[8]={float2(-1,-.8),float2(-.8,-1),float2(.8,-1),float2(1,-.8),
    float2(1,.8),float2(.8,1),float2(-.8,1),float2(-1,.8)};
  uint i=(vertexId/4)%8;
  float2 l=ring[i],r=ring[(i+1)%8];
  float3 x=profile(float3(l.x,0,l.y),a);
  float3 y=profile(float3(r.x,0,r.y),a);
  float3 z=profile(float3(l.x,1,l.y),a);
  float3 v=profile(float3(r.x,1,r.y),a);
  float3 tangent=worldPosition(y,t)-worldPosition(x,t)+worldPosition(v,t)-worldPosition(z,t);
  float3 up=worldPosition(z,t)-worldPosition(x,t);
  float3 n=dot(tangent,tangent)<1e-10?float3(0,0,1):normalize(cross(up,tangent));
  float u=length(q-mix(x,z,p.y))*t.origin.w;
  return {q,n,float2(u,p.y*t.rotationHeightMaterial.z)};
}

''' +
    skyFunctions +
    r'''
constant float3 sunDir=float3(-.788,.446,.423);
struct Textures {texture2d<float> env [[id(0)]];texture2d<float> roofs [[id(1)]];};
constexpr sampler linearSampler(filter::linear,address::clamp_to_edge);
float3 sky(float3 ray,texture2d<float> env){
  float2 uv=float2(fract(atan2(ray.z,ray.x)*.15915494+.76),.5-asin(clamp(ray.y,-1.0,1.0))*.31830989);
  float3 light=env.sample(linearSampler,uv).rgb;
  light=light*light*6.0;
  return pow(saturate(light/(light+.42)),float3(.49));
}
fragment float4 mirrorFragment(Background in [[stage_in]],constant Frame& frame [[buffer(1)]],
    constant Textures& textures [[buffer(2)]]){
  return float4(sky(rayFor(in.uv,frame)*float3(1,-1,1),textures.env),1);
}
fragment float4 backgroundFragment(Background in [[stage_in]],constant Frame& frame [[buffer(1)]],
    texture2d<float> reflection [[texture(0)]],constant Textures& textures [[buffer(2)]]){
  auto env=textures.env;
  float3 ray=rayFor(in.uv,frame);
  float time=frame.eyeTime.w;
  if(ray.y>=-.0001)return float4(sky(ray,env),1);
  float d=-frame.eyeTime.y/ray.y;
  float2 p=frame.eyeTime.xz+ray.xz*d;
  float2 waves=float2(p.x*.081+p.y*.029,p.y*.19-p.x*.035);
  float2 speed=float2(.26,-.37)*time;
  float a=fbm(waves+speed),b=fbm(waves*1.86-speed+a);
  float capillary=noise(waves*3.1+speed*.35);
  float crest=a*.54+b*.32+capillary*.14-.5;
  float2 offset=float2((b-.5)*.028,crest*.23)*min(1.0,750/d);
  float2 uv=float2(in.uv.x,1-in.uv.y)+offset;
  float3 image=reflection.sample(linearSampler,uv).rgb;
  float3 water=float3(.105,.152,.173)+float3(.126,.15,.17)*a;
  float fresnel=.32+.42*pow(1-saturate(-ray.y),5.0);
  float3 color=mix(water,image*float3(.81,.88,.92),fresnel);
  color+=float3(.3,.27,.25)*pow(saturate(crest*2.6+.44),7.0);
  color+=float3(.38,.41,.42)*crest;
  color+=float3(.12,.13,.14)*(noise(p*.035+speed*.22)-.5);
  return float4(mix(color,sky(ray,env),smoothstep(1800.0,5200.0,d)),1);
}

// Visibility in the local roof field. Step farther between taps with distance.
float traceCity(texture2d<float> roofs,float3 p,float3 direction){
  float t=4;
  for(int j=0;j<20;j++){
    float3 q=p+direction*t;
    float h=roofs.sample(linearSampler,.5+q.xz/4096.0,level(0)).r*510;
    if(q.y<h-1.0)return t;
    t=t*1.15+1.9;
  }
  return 1000;
}
fragment float4 meshFragment(Surface in [[stage_in]],constant Frame& frame [[buffer(1)]],
    constant Textures& textures [[buffer(2)]]){
  auto env=textures.env;
  auto roofs=textures.roofs;
  float3 n=in.normal;
  float3 eye=frame.eyeTime.xyz*float3(1,in.mirror,1);
  float3 view=normalize(eye-in.world);
  float3 reflected=reflect(-view,n);
  float dist=length(eye-in.world);
  float seed=float(in.id%8191);
  float2 salt=float2(seed,seed*.21);
  float3 tint=in.tint.rgb;
  int type=int(in.tint.a);
  float direct=max(0.0,dot(n,sunDir));
  float ambient=.60+.37*smoothstep(0.0,235.0,in.world.y);
  float shadow=traceCity(roofs,in.world+n*5,sunDir);
  float3 sun=float3(1,.76,.53)*direct*(shadow<990?.15:1.13);
  float3 wall=tint*(float3(.51,.58,.67)+sun*.96)*ambient;
  float f=pow(1-saturate(dot(view,n)),4.0);
  bool masonry=type==1 || type==6;
  float2 cell=in.uv/float2(masonry?2.54:1.48,masonry?3.24:3.98);
  float2 edge=abs(fract(cell)-.5);
  float2 footprint=clamp(dist*.00017*float2(1,.62),.03,.47);
  float2 unit=masonry?float2(.29,.32):float2(.48,.44);
  float2 pane=1-smoothstep(unit-footprint,unit+footprint,edge);
  float2 key=floor(cell)+salt;
  float r=hash(key);
  float blind=hash(float2(floor(cell.x/3),floor(cell.y))+salt);
  float3 color=wall;
  if((type<2||type==6) && n.y<.85){
    float3 glass=sky(reflected,env);
    float hit=traceCity(roofs,in.world+n*18,reflected);
    float3 nearby=float3(.23,.265,.29)+.095*hash(floor((in.world.xz+reflected.xz*hit)/18));
    glass=mix(nearby,glass,smoothstep(40.0,790.0,hit));
    glass*=.92+.135*r+.16*(blind-.5);
    float3 window=glass*mix(tint,float3(1),.19+f*.42)*(.51+.57*ambient);
    if(masonry)window=glass*float3(.22,.27,.325);
    if(blind>.91)window=mix(window,float3(.59,.568,.54),.22);
    float3 frameColor=masonry?wall:mix(wall*.36,window,.63);
    color=mix(frameColor,window,pane.x*pane.y);
    color+=float3(.047,.046,.041)*smoothstep(.39,.5,edge.y)*ambient;
    color*=.945+.085*noise(float2(floor(cell.x),floor(cell.y/9))+salt);
    if(type==6){
      color=mix(color,wall,step(.86,fract(in.uv.x/7.6)));
      color*=.8+.2*step(.14,fract(in.uv.y/12.96));
    }
    if(!masonry){
      color*=.85+.14*smoothstep(.04,.12,fract(cell.y*.25));
      color+=direct*float3(.29,.164,.081)*(.6+.4*blind);
    }
  }else if(type==2){
    color=wall*.75+sky(reflected,env)*.15;
  }else if(type==8){
    color=tint*(.81+.16*direct);
  }else if(type==4){
    color*=.8+.28*noise(in.uv*.47);
  }else if(type==5){
    color=tint*(.37+.68*noise(in.world.xy*.91)+direct*.52)*(.56+.76*r);
  }
  float fog=1-exp(-max(0.0,dist-920)*.00040);
  float3 mist=float3(.708,.761,.817);
  return float4(mix(color,mist,fog),1);
}
''';
const skyFunctions = r'''
float hash(float2 p){
  float3 q=fract(p.xyx*float3(.1031,.1030,.0973));
  q+=dot(q,q.yzx+33.33);
  return fract((q.x+q.y)*q.z);
}
float noise(float2 p){
  float2 i=floor(p),f=fract(p);
  f=f*f*(3-2*f);
  return mix(mix(hash(i),hash(i+float2(1,0)),f.x),
             mix(hash(i+float2(0,1)),hash(i+1),f.x),f.y);
}
float fbm(float2 p){
  return .54*noise(p)+.26*noise(p*2.15+11)+.13*noise(p*4.74)+.07*noise(p*11);
}
float3 rayFor(float2 uv,constant Frame& frame){
  float4x4 rows=transpose(frame.vp);
  float2 xy=uv*2-1;
  return normalize(cross(rows[1].xyz-xy.y*rows[3].xyz,rows[0].xyz-xy.x*rows[3].xyz));
}
''';
