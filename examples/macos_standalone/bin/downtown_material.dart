import 'waterfront.dart' show skyFunctions;

const downtownMaterial =
    skyFunctions +
    r'''
struct Textures {
  texture2d<float> env [[id(0)]];
  texture2d<float> roofs [[id(1)]];
  texture2d_array<float> facade [[id(2)]];
};
constexpr sampler bilinear(filter::linear,address::clamp_to_edge);
constexpr sampler panels(filter::linear,mip_filter::linear,s_address::mirrored_repeat,t_address::repeat,max_anisotropy(4));
constant float3 sun=float3(.363,.504,.784);
constant float pi=3.14159265;
float3 radiance(float3 r,constant Textures& t){
  float2 uv=float2(fract(atan2(r.z,r.x)*.15915494+.76),.5-asin(clamp(r.y,-1.0,1.0))*.31830989);
  float3 l=t.env.sample(bilinear,uv,level(0)).rgb;
  return l*l*4.4;
}
float3 film(float3 x){
  x=max(x,float3(0));
  return pow(saturate((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14)),float3(.4545));
}
float roof(float2 p,constant Textures& t){
  return 510*t.roofs.sample(bilinear,.5+p/2048,level(0)).r;
}
// Ray march in the orthographic height field. Fine steps near the surface
// preserve window reflections of nearby towers.
float trace(float3 p,float3 r,constant Textures& t){
  float d=1.6;
  for(int j=0;j<33;j++){
    float3 q=p+d*r;
    if(q.y>550)break;
    if(roof(q.xz,t)>q.y+.8)return d;
    d=1.146*d+1.35;
  }
  return 2000;
}
float3 aerial(float3 color,float d,float3 ray){
  float forward=pow(saturate(dot(ray,sun)),6.0);
  return mix(color,float3(.36,.46,.59)+float3(1,.77,.45)*forward,1-exp(-d*(.00018+.00000023*d)));
}
fragment float4 mirrorFragment(Background in [[stage_in]],constant Frame& frame [[buffer(1)]],
    constant Textures& t [[buffer(2)]]){
  return float4(film(radiance(rayFor(in.uv,frame)*float3(1,-1,1),t)),1);
}
fragment float4 backgroundFragment(Background in [[stage_in]],constant Frame& frame [[buffer(1)]],
    texture2d<float> reflection [[texture(0)]],constant Textures& t [[buffer(2)]]){
  float3 r=rayFor(in.uv,frame);
  float3 sky=film(radiance(r,t));
  if(r.y>=-.0001)return float4(sky,1);
  float dist=-frame.eyeTime.y/r.y;
  float2 p=frame.eyeTime.xz+r.xz*dist;
  float time=frame.eyeTime.w;
  float coast=p.x<0 ? 423 : p.x<216 ? 258 : 377-max(0.0,p.x-550)*.28;
  if(p.y>coast || p.x>1250 || p.y< -1100){
    float2 w=p*float2(.091,.22);
    float a=fbm(w+time*.34),b=fbm(w.yx*1.6-time*.29);
    float2 uv=float2(in.uv.x,1-in.uv.y)+(float2(a,b)-.5)*float2(.014,.115);
    float3 reflected=reflection.sample(bilinear,uv,level(0)).rgb;
    float3 col=mix(float3(.06,.17,.22),reflected,.36+.5*pow(1+r.y,5.0))+.16*(a+b-1);
    return float4(mix(col,sky,smoothstep(520.0,2600.0,dist)),1);
  }
  float2 grid=float2(p.x*.975+p.y*.221,p.y*.975-p.x*.221);
  float2 curb=abs(fract(grid/float2(94,159))-.5)*float2(94,159);
  float lane=min(curb.x,curb.y);
  float3 asphalt=mix(float3(.047,.054,.062),float3(.136,.134,.127),smoothstep(6.7,7.2,lane));
  float2 zone=floor(grid/float2(94,159));
  float2 paving=abs(fract(grid/3.5)-.5);
  if(lane>7)asphalt*=.8+.2*smoothstep(0.0,.026,min(paving.x,paving.y));
  if(hash(zone)>.74&&lane>12){
    float tree=fbm(p*.29);
    asphalt=mix(float3(.017,.039,.012),float3(.14,.20,.061),smoothstep(.24,.81,tree));
  }
  asphalt*=.63+.58*noise(p*.7);
  float along=curb.x<curb.y?grid.y:grid.x;
  asphalt+=.34*step(lane,.14)*step(.42,fract(along*.19));
  float shadow=trace(float3(p.x,.4,p.y),sun,t);
  asphalt*=shadow>1100?float3(1.34,1.13,.91):float3(.21,.26,.34);
  float boundary=smoothstep(970.0,1480.0,max(abs(p.x),abs(p.y)));
  return float4(mix(film(aerial(asphalt,dist,r)),sky,boundary),1);
}

fragment float4 meshFragment(Surface in [[stage_in]],constant Frame& frame [[buffer(1)]],
    constant Textures& t [[buffer(2)]]){
  float3 p=in.world;
  float3 eye=frame.eyeTime.xyz*float3(1,in.mirror,1);
  float3 v=normalize(eye-p);
  float3 n=normalize(in.normal);
  if(dot(n,v)<0)n=-n;
  float d=length(eye-p);
  uint family=in.id&255u;
  float id=float(in.id>>8);
  float3 o=p+n*1.85;
  float shadow=trace(o,sun,t);
  float visibility=shadow>1100?1:.035;
  float ndv=max(.001,dot(n,v)),ndl=saturate(dot(n,sun));
  float3 skyLight=float3(.25,.34,.47)*(.41+.59*smoothstep(0.0,198.0,p.y));
  float3 direct=float3(4.15,3.31,2.38)*visibility*ndl;
  if(family>=5u){
    float2 slab=fract(p.xz/4.5);
    float finish=.175+.075*noise(p.xz*1.4)+.04*step(.06,min(slab.x,slab.y));
    finish*=.77+.23*noise(floor(p.xz*float2(.31,.14)));
    return float4(film(aerial(finish*(skyLight+direct/pi),d,-v)),1);
  }
  // Reserve ornate arches for podiums and cornice courses.
  if(family==3u && p.y>19 && fract(p.y/38)>.125)family=1u;
  const float2 scale[5]={float2(9.3,17.1),float2(17,17.5),float2(13.6,15.6),float2(3.55,4.75),float2(14,28)};
  float2 side=normalize(float2(n.z,-n.x)+.000001);
  float2 metres=float2(dot(p.xz,side),-p.y);
  float2 uv=metres/scale[family]+fract(id*.37);
  float3 photo=t.facade.sample(panels,uv,family).rgb;
  if(family==0u)photo=photo.b*float3(.37,.54,.66);
  if(family==1u)photo=mix(photo,float3(dot(photo,float3(.3,.55,.15))),.15+.68*hash(float2(id,3)));
  float3 base=pow(photo,float3(2.2));
  float weather=noise(float2(metres.x*.54,metres.y*.047));
  base*=.79+.31*weather;
  float pane=saturate((photo.b-photo.r)*5.5+.14);
  if(family==0u)pane=.92;
  if(family==4u)pane=max(.44,pane);
  if(family==3u)pane*=.42;
  if(family==1u || family==3u){
    float floorBand=fract(uv.y);
    float cornice=1-smoothstep(.01,.025,floorBand);
    float pillar=1-smoothstep(.022,.035,abs(fract(uv.x*.5+.5)-.5));
    float trim=max(cornice,pillar);
    base=mix(base,float3(.21,.177,.14)*(.65+.54*weather),trim);
    base*=1-.32*step(.025,floorBand)*step(floorBand,.042);
    pane*=1-trim;
  }
  float rough=mix(.76,.19,pane);
  float3 f0=mix(float3(.04),float3(.153,.162,.17),pane);
  float3 h=normalize(v+sun);
  float nh=saturate(dot(n,h)),vh=saturate(dot(v,h));
  float a2=pow(rough,4.);
  float den=nh*nh*(a2-1)+1;
  float D=a2/(pi*den*den);
  float k=(rough+1)*(rough+1)*.125;
  float G=ndv/(ndv*(1-k)+k)*ndl/(ndl*(1-k)+k);
  float3 F=f0+(1-f0)*pow(1-vh,5.);
  float3 spec=D*G*F/max(.001,4*ndv*ndl);
  float3 diffuse=base*(1-.79*pane)*(.78+.36*hash(float2(id,14)));
  float3 c=(diffuse*(1-F)/pi+spec)*direct+diffuse*skyLight;
  float3 r=reflect(-v,n);
  r.y+=.004*sin(p.y*1.65)*pane;
  float hit=trace(o,r,t);
  float3 environment=radiance(r,t);
  if(hit<1100){
    float3 q=p+r*hit;
    float floors=step(.24,fract(q.y/3.82));
    float pattern=noise(floor(float2((q.x+q.z)/2.3,q.y/3.82)));
    float3 neighbor=float3(.075,.104,.15)*(.6+pattern+floors*.51)*(.5+smoothstep(0.0,175.0,q.y));
    environment=mix(neighbor,environment,smoothstep(120.0,1200.0,hit));
  }
  float3 fresnel=f0+(1-f0)*pow(1-ndv,5.);
  float2 window=floor(float2(dot(p.xz,side)/1.52,p.y/3.8));
  float blinds=hash(window+id);
  float3 tint=mix(float3(.84,.92,.97),photo,.32);
  if(family==0u || family==4u){
    float2 cell=abs(fract(metres/float2(1.55,3.8))-.5);
    float2 edge=smoothstep(float2(.467,.425),float2(.496,.482),cell);
    float frame=max(edge.x,edge.y)*(1-smoothstep(105.0,360.0,d));
    tint*=1-.72*frame;
    c+=frame*float3(.025,.027,.028)*(.55+visibility*ndl);
  }
  c+=environment*tint*fresnel*(.32+pane*1.17)*(.84+.27*blinds);
  c+=float3(.036,.022,.011)*step(.991,blinds)*pane;
  return float4(film(aerial(c,d,-v)),1);
}
''';
