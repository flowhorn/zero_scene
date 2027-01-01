import 'downtown_terrain.dart' show patchQuads, terrainRange, morphStart;
import 'waterfront.dart' show skyFunctions;

const waterColumns = 320, waterRows = 304;
const waterVertices = 6 * waterColumns * waterRows;

const downtownMaterial =
    '$skyFunctions'
    'constant uint patchQuads=$patchQuads; constant float terrainRange=$terrainRange, morphStart=$morphStart;\n'
    'constant uint waterColumns=$waterColumns,waterRows=$waterRows;\n'
    r'''
struct Textures {
  texture2d<float> env [[id(0)]];
  texture2d<float> roofs [[id(1)]];
  texture2d_array<float> facade [[id(2)]];
  texture2d<float> walls [[id(3)]];
  texture2d<float> streets [[id(4)]];
  texture2d<float> segments [[id(5)]];
  texture2d<float> light [[id(6)]];
  texture2d<float> terrain [[id(7)]];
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
  if(max(abs(p.x),abs(p.y))>1023)return 0;return 510*t.roofs.sample(bilinear,.5+p/2048,level(0)).r;
}
// Ray march in the orthographic height field. Fine steps near the surface
// preserve window reflections of nearby towers.
float trace(float3 p,float3 r,constant Textures& t){
  float d=1.6;
  for(int j=0;j<33;j++){
    float3 q=p+d*r;
    if(q.y>550||q.y<0)break;
    if(roof(q.xz,t)>q.y+.8)return d;
    d=1.146*d+1.35;
  }
  return 2000;
}
float3 aerial(float3 color,float d,float3 ray){
  float forward=pow(saturate(dot(ray,sun)),6.0);
  return mix(color,float3(.36,.46,.59)+float3(1,.77,.45)*forward,1-exp(-d*(.00018+.00000023*d)));
}
// Turf below and beyond the drawn blades: leaning streaks over clumps and
// worn patches. Detail fades before it gets smaller than a pixel.
float3 lawnColor(float2 p,float width){
  float2 q=float2(.81*p.x-.59*p.y,.59*p.x+.81*p.y);
  float broad=noise(q*.46), tuft=noise(q*2.65+3.*broad);
  float clump=noise(p*9.2+tuft);
  float2 lean=q+.09*float2(noise(p*6.1),noise(p.yx*5.3));
  float blades=.55*noise(lean*float2(118.,21.))+.45*noise(lean.yx*float2(97.,26.)+41.);
  float near=1.-smoothstep(.004,.014,width), mid=1.-smoothstep(.012,.05,width);
  float3 color=mix(float3(.245,.315,.135),float3(.385,.455,.205),.5*broad+.5*tuft);
  color=mix(color,float3(.43,.40,.235),.5*smoothstep(.66,.95,noise(q*.9+17.)));
  color*=1.+.42*mid*(clump-.5)+.95*near*(blades-.5);
  return color;
}
// Small concrete pavers with worn joints, and grit between them.
float3 pavement(float3 color,float2 p,float width){
  float near=1.-smoothstep(.003,.012,width), mid=1.-smoothstep(.01,.045,width);
  float2 cell=float2(p.x/.61,p.y/.305);
  cell.x+=.5*fmod(abs(floor(cell.y)),2.);
  float2 edge=.5-abs(fract(cell)-.5);
  float joint=min(edge.x*.61,edge.y*.305);
  float gap=1.-smoothstep(.004,.011+width,joint);
  color*=1.+mid*.15*(hash(floor(cell))-.5);
  color*=1.-.34*near*gap*(.5+noise(p*3.7));
  color*=1.+near*(.2*(noise(p*61.)-.5)+.12*(noise(p*13.)-.5));
  return color*(1.-.12*smoothstep(.55,.9,noise(p*.8)));
}
// Resolve stripes in the street's local coordinate frame so that even a
// close pass or a reflection isn't limited to the ground atlas resolution.
float3 streetColor(float2 p,float width,constant Textures& t){
  if(max(abs(p.x),abs(p.y))>=1024)return float3(.17,.18,.19);
  float4 tile=t.streets.read(uint2((p+1024)*2));
  float ao=t.streets.sample(bilinear,.5+p/2048,level(0)).a;
  // Filter both sides of the lawn boundary. Never filter a road index as
  // a color. Four bilinear taps smooth the half-metre land cover raster.
  if(tile.r>.2 && width<.05){
    float2 warp=float2(noise(p*2.7),noise(p.yx*3.1+19.))-.5;
    float2 uv=.5+(p+.24*warp)/2048;
    float2 stepUV=float2(.29,.12)/2048;
    float2 crossUV=float2(-stepUV.y,stepUV.x);
    float3 a=t.streets.sample(bilinear,uv+stepUV,level(0)).rgb;
    float3 b=t.streets.sample(bilinear,uv-stepUV,level(0)).rgb;
    float3 c=t.streets.sample(bilinear,uv+crossUV,level(0)).rgb;
    float3 d=t.streets.sample(bilinear,uv-crossUV,level(0)).rgb;
    if(min(min(a.r,b.r),min(c.r,d.r))>.20){
      float3 soft=.25*(a+b+c+d);
      // Break the blurred edge into tufts that reach onto the paving.
      float stone=smoothstep(.016,.11,soft.b-soft.g+.122);
      float ragged=.44*(noise(p*5.3)-.5)+.5*(noise(p*17.)-.5);
      float turf=1.-smoothstep(.36,.64,stone+ragged*(1.-smoothstep(.012,.04,width)));
      // Take the paving color from the most neutral neighbor.
      float3 paving=soft;
      float neutral=soft.b-soft.g;
      for(float3 tap:{a,b,c,d}){
        if(tap.b-tap.g>neutral){neutral=tap.b-tap.g;paving=tap;}
      }
      paving=pavement(paving,p,width);
      tile.rgb=mix(mix(paving,lawnColor(p,width),turf),tile.rgb,smoothstep(.033,.05,width));
    }
  }
  if(tile.r>0)return pow(tile.rgb,float3(2.2))*ao;
  uint slot=uint(round(tile.g*255))*256+uint(round(tile.b*255));
  uint2 address=uint2((slot%64)*2,slot/64);
  float4 basis=t.segments.read(address);
  float4 road=t.segments.read(address+uint2(1,0));
  float2 offset=p-basis.xy;
  float along=dot(offset,basis.zw)+road.x;
  float edge=min(along,road.y-along);
  float side=abs(dot(offset,float2(-basis.w,basis.z)));
  float curb=road.z-side;
  float aa=clamp(width,.018,.5);
  if(curb<0){
    float joint=step(.966,fract(along*.535));
    float3 cement=float3(.28,.276,.264)*(.86+.19*noise(floor(float2(along,-curb)*.535))-.15*joint);
    if(curb>-.24)cement*=1.43;
    return cement*ao;
  }
  float lanes=abs(road.w);
  float w=road.z*2/lanes;
  float3 blacktop=float3(.058,.061,.067);
  float track=abs(fract(side/3.18)-.5);
  blacktop*=.76+.31*smoothstep(.03,.24,track);
  float paint=0;
  if(road.y>29 && edge>6.9 && edge<10.1){
    paint=1-smoothstep(.23-aa*.43,.23+aa*.43,abs(fract(side*.92)-.5));
  }else if(edge>10.9&&edge<11.26){
    paint=1;
  }else if(edge>12){
    float stripe=abs(fract(side/w+lanes*.5+.5)-.5)*w;
    if(lanes>1 && curb>1 && fract(along/7.8)<.4)paint=1-smoothstep(.09-aa,.09+aa,stripe);
    if(road.z>5.7)paint=max(paint,1-smoothstep(.09-aa,.09+aa,abs(curb-2.22)));
    if(road.w<0 && side<.46){
      paint=0;
      blacktop=mix(blacktop,float3(.68,.42,.045),1-smoothstep(.089-aa,.089+aa,abs(side-.154)));
    }
  }
  return mix(blacktop,float3(.614,.61,.565),paint)*ao;
}
float coast(float x){
  return x<0 ? min(456.,375.-.15*x) : x<216 ? 258 : 380.-.12*x;
}
bool river(float2 p){
  return p.y>coast(p.x) || p.x>1250 || p.y< -1100;
}
// Feed the same hull transform into the wave mesh, bow spray and prop wash.
// The two wave trains spread along the edges of a Kelvin wake.
float3 wake(float2 q){
  float aft=17.5-q.x, side=abs(q.y)-4.25;
  float phase=side-.354*aft;
  float width=2.2+.085*max(aft,0.);
  float strength=smoothstep(-1.,8.,aft)*(1.-smoothstep(42.,228.,aft));
  float ridge=strength*exp(-abs(phase)/width);
  float trail=smoothstep(29.,43.,aft)*(1.-smoothstep(62.,275.,aft));
  float wash=trail*exp(-abs(side)/(1.65+.043*max(aft,0.)));
  return float3(phase,ridge,wash);
}

// World-space Gerstner waves with deep-water dispersion. The two
// derivatives follow the horizontal drift as well as vertical displacement.
struct Swell {float3 p;float3 dx;float3 dz;};
void wave(thread Swell& w,float2 xz,float2 dir,float length,float height,float phase,float time,float distance){
  float k=2*pi/length;
  float a=height*(1-smoothstep(7.*length,24.*length,distance));
  float angle=k*dot(dir,xz)-sqrt(9.81*k)*time+phase;
  float s=sin(angle), c=cos(angle);
  w.p+=a*float3(.74*dir.x*c,s,.74*dir.y*c);
  float3 delta=a*k*float3(-.74*dir.x*s,c,-.74*dir.y*s);
  w.dx+=dir.x*delta;
  w.dz+=dir.y*delta;
}
// A set of waves travels at its group speed. The crests move through the
// envelope at twice that speed and fade as they overtake the leading edge.
void packet(thread Swell& w,float2 p,float2 dir,float length,float height,float2 center,
            float2 radius,float time,float distance){
  float k=2*pi/length;
  float omega=sqrt(9.81*k);
  float2 side=float2(-dir.y,dir.x);
  float2 local=float2(dot(p-center,dir)-.5*omega/k*time,dot(p-center,side));
  float2 q=local/radius;
  float envelope=height*exp(-dot(q,q))*(1-smoothstep(12.*length,29.*length,distance));
  float2 grad=-2.*(dir*q.x/radius.x+side*q.y/radius.y);
  float phase=k*dot(p-center,dir)-omega*time;
  float s=sin(phase), c=cos(phase);
  float3 offset=envelope*float3(-.69*dir.x*s,c,-.69*dir.y*s);
  float3 tangent=-k*envelope*float3(.69*dir.x*c,s,.69*dir.y*c);
  w.p+=offset;
  w.dx+=dir.x*tangent+grad.x*offset;
  w.dz+=dir.y*tangent+grad.y*offset;
}

Swell riverSurface(float2 p,float time,float distance){
  Swell w={float3(p.x,0,p.y),float3(1,0,0),float3(0,0,1)};
  // Wind patches drift with the current. Vary short-wave energy across
  // the channel while longer, crossing swells continue through the lulls.
  float2 flow=p-float2(.71,.2)*time;
  float gust=smoothstep(.22,.74,fbm(flow*float2(.008,.025)));
  float shelter=smoothstep(0.,126.,p.y-coast(p.x));
  float band=noise((p-float2(2.7,1.3)*time)*float2(.021,.036));
  float energy=.14+1.31*smoothstep(.29,.83,band);
  float chop=(.11+1.09*gust)*(.2+.8*shelter)*(.46+.62*energy);
  wave(w,p,float2(.905,.425),41.6,.132,2.1,time,distance);
  wave(w,p,float2(-.37,.929),33.8,.085,4.7,time,distance);
  wave(w,p,float2(.73,.683),24.7,.14*energy,.17,time,distance);
  wave(w,p,float2(.28,.96),16.7,.154*energy,.71,time,distance);
  wave(w,p,float2(-.672,.741),16.1,.125*energy,3.7,time,distance);
  wave(w,p,float2(.91,.414),13.3,.076*energy,2.1,time,distance);
  wave(w,p,float2(-.8,.6),10.2,.15*chop,.3,time,distance);
  wave(w,p,float2(.64,.768),5.72,.136*chop,2.4,time,distance);
  wave(w,p,float2(-.24,.971),3.49,.094*chop,.14,time,distance);
  wave(w,p,float2(-.932,.362),2.13,.053*chop,3.8,time,distance);
  wave(w,p,float2(.881,.473),1.25,.029*chop,1.9,time,distance);
  // Crossing sets of different lengths and lateral extent. Start the next
  // set while the camera is inland. Background waves run continuously.
  float localTime=time-flightDuration*floor((time+24.)/flightDuration);
  packet(w,p,float2(.6,.8),12.8,.86,float2(584,804),float2(10,25),localTime,distance);
  packet(w,p,float2(-.8,.6),8.6,.47,float2(560,790),float2(6,14),localTime,distance);
  packet(w,p,float2(.94,.341),19.7,.73,float2(530,733),float2(21,31),localTime,distance);
  packet(w,p,float2(.28,.96),9.2,.52,float2(413,588),float2(9,24),localTime,distance);
  float2 boat=p-ferryCenter(time);
  float3 trail=wake(boat);
  float amp=trail.y*(1.-smoothstep(110.,370.,distance));
  float phase=1.13*trail.x;
  float h=.71*amp*(.76+.24*cos(.31*boat.x-.9*time));
  w.p.y+=h*cos(phase);
  w.dx.y-=.4*h*sin(phase);
  w.dz.y-=1.13*sign(boat.y)*h*sin(phase);
  return w;
}
struct Water {float4 clip [[position]];float3 p;float3 n;float fold;};
vertex Water surfaceVertex(uint index [[vertex_id]],constant Frame& frame [[buffer(1)]]){
  float3 eye=frame.eyeTime.xyz;
  const uint2 offsets[6]={uint2(0,0),uint2(1,0),uint2(1,1),uint2(0,0),uint2(1,1),uint2(0,1)};
  uint cell=index/6;
  float2 grid=float2(uint2(cell%waterColumns,cell/waterColumns)+offsets[index%6])/float2(waterColumns,waterRows);
  float distance=.7+1040.*pow(grid.y,3.8);
  float2 front=normalize(transpose(frame.vp)[3].xz);
  float angle=(grid.x-.5)*2.65;
  float2 dir=cos(angle)*front+sin(angle)*float2(-front.y,front.x);
  Swell w=riverSurface(eye.xz+distance*dir,frame.eyeTime.w,distance);
  float3 area=cross(w.dz,w.dx);
  return {frame.vp*float4(w.p,1),w.p,normalize(area),1.-area.y};
}

float3 waterLight(float3 p,float3 n,float fold,float2 uv,constant Frame& frame,
                   texture2d<float> reflection,constant Textures& t){
  float3 v=frame.eyeTime.xyz-p;
  float d=length(v);
  v/=d;
  float time=frame.eyeTime.w;
  float2 flow=p.xz-float2(.71,.2)*time;
  float gust=smoothstep(.22,.74,fbm(flow*float2(.008,.025)));
  float2 drift=flow+float2(2.4,1.1)*noise(flow*.072);
  float2 w=float2(.87*drift.x+.5*drift.y,.87*drift.y-.5*drift.x);
  float3 trail=wake(p.xz-ferryCenter(time));
  // Move unresolved waves into the reflected normal as the grid recedes.
  // Filter subpixel ripples at grazing angles to avoid a sparkling horizon.
  float footprint=d*.001/max(.065,abs(v.y));
  float micro=1.-smoothstep(.055,.43,footprint);
  float chop=1.-smoothstep(.62,4.,footprint);
  float a=fbm(w*float2(1.1,3.7)+time*float2(.42,.91));
  float b=fbm(w.yx*float2(3.2,1.6)-time*.7);
  float2 ripples=float2(noise(w*float2(5.1,16.3)+time*2.3),
                       noise(w.yx*float2(14.2,4.7)-time*1.7))-.5;
  float2 capillary=float2(a-.5,b-.5)*micro+.52*ripples*(1.-smoothstep(.012,.087,footprint));
  float2 rough=float2(noise(w*float2(.38,1.22)+time*.58),
                      noise(w.yx*float2(.79,.31)-time*.37))-.5;
  float2 swell=float2(noise(w*float2(.058,.17)+time*.18),
                      noise(w.yx*float2(.124,.041)-time*.26))-.5;
  float2 slopeDetail=(.39*capillary+.26*rough*chop+.14*swell)*(.41+.97*gust+trail.z);
  n=normalize(n+float3(slopeDetail.x,0,slopeDetail.y));
  float3 r=reflect(-v,n);
  float grazing=saturate(dot(v,n));
  float fresnel=.065+.875*pow(1.-grazing,4.2);
  float2 slope=n.xz;
  float2 right=normalize(transpose(frame.vp)[0].xz);
  float2 shift=float2(dot(slope,right),dot(slope,normalize(v.xz)));
  float2 reflected=uv+shift*float2(.19,.62);
  reflected.y=min(reflected.y,uv.y+.74*abs(v.y));
  float3 sky=film(radiance(float3(r.x,abs(r.y),r.z),t));
  float3 towers=reflection.sample(bilinear,reflected,level(0)).rgb;
  float3 env=mix(towers,sky,smoothstep(.22,.53,r.y));
  float crest=smoothstep(.09,.79,p.y);
  float3 body=mix(float3(.045,.127,.144),float3(.123,.223,.201),fbm(flow*.009));
  body*=.45+.84*saturate(dot(n,sun));
  body+=float3(.046,.18,.164)*crest*(.35+.65*saturate(dot(-v,sun)));
  fresnel*=.8+.2*smoothstep(-.4,.15,p.y);
  float3 result=mix(body,env,fresnel);
  float shine=saturate(dot(r,sun));
  result+=float3(1.,.839,.611)*(.42*pow(shine,104.)+2.6*pow(shine,1200.));
  float churn=fbm(drift*float2(.55,1.5)-time*.34);
  float foam=smoothstep(.16,.42,fold)*(.24+.94*crest);
  float spray=1.35*trail.y+1.32*trail.z;
  foam+=spray*(.19+1.25*churn);
  foam+=.62*(1.-smoothstep(.4,3.2,p.z-coast(p.x)))*chop;
  float bubbles=mix(.5,.43*a+.57*churn+.27*ripples.x*micro,chop);
  float froth=smoothstep(.44,.77,bubbles+.23*foam);
  result=mix(result,float3(.87,.91,.9),saturate(foam*froth)*(.61+.36*bubbles));
  return mix(result,sky,smoothstep(1080.,3200.,d));
}
fragment float4 surfaceFragment(Water in [[stage_in]],constant Frame& frame [[buffer(1)]],
    texture2d<float> reflection [[texture(0)]],constant Textures& t [[buffer(2)]]){
  if(!river(in.p.xz))discard_fragment();
  float2 uv=in.clip.xy/float2(reflection.get_width(),reflection.get_height());
  return float4(waterLight(in.p,in.n,in.fold,uv,frame,reflection,t),1);
}
fragment float4 mirrorFragment(Background in [[stage_in]],constant Frame& frame [[buffer(1)]],
    constant Textures& t [[buffer(2)]]){
  return float4(film(radiance(rayFor(in.uv,frame)*float3(1,-1,1),t)),1);
}
float2 terrainUV(float2 p, texture2d<float> heights){
  return (p*.5+512.5)/float2(heights.get_width(),heights.get_height());
}
float3 groundPosition(float3 p,uint tag,texture2d<float> heights){
  // Survey buildings retain their roof elevations. Only street furniture,
  // vegetation and animated vehicles follow the heightfield.
  if((tag&15u)>5u) p.y+=heights.sample(bilinear,terrainUV(p.xz,heights),level(0)).r;
  return p;
}
struct Land { float4 clip [[position]]; float3 world; };
vertex Land terrainVertex(device const float4 *patches [[buffer(0)]],
    constant Frame& frame [[buffer(1)]],texture2d<float> heights [[texture(1)]],
    uint i [[vertex_id]], uint instance [[instance_id]]){
  const uint2 corner[]={uint2(0,0),uint2(1,0),uint2(0,1),uint2(1,0),uint2(1,1),uint2(0,1)};
  float4 tile=patches[instance];
  float spacing=tile.z/float(patchQuads);
  float2 p=tile.xy+spacing*float2(uint2(i/6%patchQuads,i/6/patchQuads)+corner[i%6]);
  float3 world=groundPosition(float3(p.x,0,p.y),6u,heights);
  // Match TerrainLodSelection.morphedVertex, including a second collapse
  // when the adjacent patch is two levels coarser.
  for(uint lod=uint(tile.w);lod<2;lod++,spacing*=2){
    float end=terrainRange*float(1u<<lod)*.95;
    float m=saturate((distance(world,frame.eyeTime.xyz)/end-morphStart)/(1.-morphStart));
    p-=spacing*m*step(float2(.25),fract(p/(2.*spacing)));
    world=groundPosition(float3(p.x,0,p.y),6u,heights);
    if(m<1.)break;
  }
  return {frame.vp*float4(world,1),world};
}
float4 streetLight(float2 p,float dist,float3 r,float3 sky,float slope,constant Textures& t);
fragment float4 terrainFragment(Land in [[stage_in]],constant Frame& frame [[buffer(1)]],
    constant Textures& t [[buffer(2)]]){
  float2 p=in.world.xz;
  float3 n=normalize(cross(dfdx(in.world),dfdy(in.world)));
  if(n.y<0)n=-n;
  float3 land=t.terrain.sample(bilinear,terrainUV(p,t.terrain),level(0)).rgb;
  // Resolve the narrow quay edge analytically inside the two-metre cells.
  if(land.b>.999 || river(p))discard_fragment();
  float3 ray=in.world-frame.eyeTime.xyz;
  float dist=length(ray);
  float3 r=ray/dist;
  float3 sky=dist>0 && max(abs(p.x),abs(p.y))>970 ? film(radiance(r,t)) : float3(0);
  float slope=clamp(dot(n,sun)/sun.y,.55,1.42);
  slope*=1.+land.g*.24*(noise(p*.67)-.5);
  return streetLight(p,dist,r,sky,slope,t);
}
fragment float4 backgroundFragment(Background in [[stage_in]],constant Frame& frame [[buffer(1)]],
    texture2d<float> reflection [[texture(0)]],constant Textures& t [[buffer(2)]]){
  float3 r=rayFor(in.uv,frame);
  float3 sky=film(radiance(r,t));
  if(r.y>=-.0001)return float4(sky,1);
  float dist=-frame.eyeTime.y/r.y;
  float2 p=frame.eyeTime.xz+r.xz*dist;
  if(river(p)){
    return float4(waterLight(float3(p.x,0,p.y),float3(0,1,0),0,float2(in.uv.x,1-in.uv.y),frame,reflection,t),1);
  }
  if(max(abs(p.x),abs(p.y))<1024)return float4(sky,1);
  return streetLight(p,dist,r,sky,1.,t);
}
float4 streetLight(float2 p,float dist,float3 r,float3 sky,float slope,constant Textures& t){
  float3 asphalt=streetColor(p,dist*.00042,t);
  float2 slab=abs(fract(p*.435)-.5);
  float seams=smoothstep(.462,.49,max(slab.x,slab.y));
  asphalt*=.72+.35*noise(p*1.6)+.14*noise(p*.23)-.16*seams*step(.22,asphalt.r);
  float light=t.light.sample(bilinear,.5+p/2048,level(0)).r;
  asphalt*=mix(float3(.21,.26,.33),float3(1.34,1.13,.91)*slope,light);
  float boundary=smoothstep(970.0,1480.0,max(abs(p.x),abs(p.y)));
  return float4(mix(film(aerial(asphalt,dist,r)),sky,boundary),1);
}

struct Finish {
  float3 color;
  float glass;
  float2 panel;
  float2 local;
  float2 size;
};

// Align the floor courses on adjoining faces. Choose window photographs
// by bay and floor, with explicit gradients across the atlas boundaries.
Finish facade(float3 p,float3 n,uint family,float id,float footprint,constant Textures& t){
  float2 side=normalize(float2(n.z,-n.x)+.000001);
  float2 metres=float2(dot(p.xz,side),-p.y);
  float style=hash(float2(id,3)), hue=hash(float2(id,27));
  bool office=family==0u||family==4u;
  float2 size=office?float2(1.28+.58*style,3.54+.7*hue):float2(3.42+style,3.17+.54*hue);
  float2 coord=metres/size+float2(fract(id*.37),.05);
  float2 panel=floor(coord),local=fract(coord);
  float2 seed=panel+float2(id,id*13);
  float variant=hash(seed);
  float2 window=abs(local-.5);
  float2 aa=clamp(footprint/size,.002,.25);
  float3 base;
  float glass;
  if(office){
    float2 uv=metres/float2(9.3,17.1)+fract(id*.37);
    if(family==4u)uv=fract(uv*.57)*float2(.45,.63)+float2(.03,.07);
    float3 src=t.facade.sample(panels,uv,family,level(log2(1+footprint*44))).rgb;
    float3 tint=mix(float3(.14,.235,.29),float3(.33,.355,.36),style);
    if(hue>.78)tint=float3(.22,.195,.162);
    base=tint*(.22+.58*src.b+.21*variant);
    float band=mix(.051,.205,style);
    float transom=smoothstep(band-aa.y,band+aa.y,local.y);
    float rail=1-smoothstep(.008-aa.y,.008+aa.y,abs(local.y-band));
    float seam=smoothstep(.485-aa.x,.485+aa.x,window.x);
    float joint=smoothstep(.49-aa.y,.49+aa.y,window.y);
    float fin=0;
    if(family==4u){
      float interval=style>.4?2:3;
      float bay=abs(fract(coord.x/interval)-.5)*interval;
      fin=smoothstep(interval*.5-.092-aa.x,interval*.5-.092+aa.x,bay);
      base*=.69+.45*src.r;
    }
    float metal=max(max(fin,seam),max(rail,joint));
    float3 trim=mix(float3(.08,.091,.11),float3(.62,.605,.55),hue);
    base=mix(base,trim*mix(.55,1.0,fin),metal);
    glass=(.35+.65*transom)*(1-.96*metal);
  }else{
    // One of 25 paired window crops, kept upright at all viewing angles.
    bool arches=family==3u && (p.y<12 || fmod(abs(panel.y),16.)==1);
    uint layer=arches?3u:(family==2u?2u:1u);
    float2 cells=layer==1u?float2(5,5):layer==2u?float2(3,4):float2(1);
    float2 pick=floor(float2(variant,hash(seed+91))*cells);
    float2 uv=(pick+local)/cells;
    if(layer==1u)uv=float2(.008,.002)+uv*float2(.996,.994);
    float3 src=t.facade.sample(panels,uv,layer,level(log2(1+footprint*512/(cells.x*size.x)))).rgb;
    float luma=dot(src,float3(.3,.55,.15));
    float3 stone=mix(float3(.65,.572,.463),float3(.926,.91,.86),hue);
    if(layer==1u){
      float2 aperture=abs(float2(window.x-.192,local.y-.44));
      glass=1-smoothstep(-aa.x,aa.x,max(aperture.x-.126,aperture.y-.292));
      float3 body=mix(src,luma*stone*1.28,smoothstep(.17,.61,style));
      base=mix(body,src*float3(.59,.71,.83),glass);
    }else{
      base=src;
      glass=saturate((src.b-src.r)*4.5+.13);
    }
    float pier=smoothstep(.448-aa.x,.448+aa.x,window.x);
    float ledge=1-smoothstep(.042-aa.y,.042+aa.y,local.y);
    float trim=max(ledge,pier*(.35+.62*style));
    float cornice=step(.97,fract((panel.y+.95)/8))*step(.82,local.y);
    base=mix(base,stone*(.33+.36*hue),max(cornice,trim));
    glass*=1-trim;
    base*=.83+.18*variant+.08*noise(metres*.52);
  }
  return {pow(base,float3(2.2)),glass,panel,local,size};
}

// Refine the coarse ray/height hit, then intersect the stored wall plane.
// A second material lookup supplies the actual building's window pattern.
float3 bounce(float3 o,float3 r,float3 env,float distance,constant Textures& t){
  float hi=trace(o,r,t);
  if(hi>1100){
    if(r.y>=-.025)return env;
    float dist=-o.y/r.y;
    float2 ground=o.xz+dist*r.xz;
    return mix(streetColor(ground,dist*.0008,t)*.39,env,smoothstep(240.,1300.,dist));
  }
  float lo=max(.1,(hi-1.35)/1.146);
  for(int k=0;k<6;k++){
    float mid=.5*(lo+hi);
    float3 q=o+mid*r;
    if(roof(q.xz,t)>q.y+.8)hi=mid;else lo=mid;
  }
  float3 q=o+r*hi;
  float2 pixel=floor(q.xz)+.5;
  float4 wall=round(t.walls.read(uint2(pixel+1024))*255);
  float angle=wall.b*(2*pi/255)-pi;
  float3 n=float3(cos(angle),0,sin(angle));
  float slope=dot(n,r);
  if(wall.a>0 && abs(slope)>.045){
    float delta=(dot(pixel-q.xz,n.xz)-(wall.a-128)/32)/slope;
    q+=r*clamp(delta,-1.7,1.7);
  }
  if(slope>0)n=-n;
  float3 secondary;
  if(wall.a==0){
    secondary=float3(.16,.18,.19);
  }else{
    Finish f=facade(q,n,uint(wall.r),wall.g,.088+(distance+hi)*.0019,t);
    float lambert=saturate(dot(n,sun))*smoothstep(8.0,130.0,q.y);
    secondary=f.color*(float3(.34,.44,.55)+lambert*float3(1.15,.93,.72));
    secondary+=f.glass*float3(.075,.118,.165)*(.37+.69*smoothstep(0.,148.,q.y));
  }
  return mix(secondary,env,smoothstep(63.,850.,hi));
}

#ifdef MATERIAL_LOD
// Coarse roof samples retain the darker city reflected in low glass.
// Skip the secondary wall-plane search and second facade evaluation.
float3 distantReflection(float3 p,float3 r,float3 sky,constant Textures& t){
  float distance=7.;
  for(int i=0;i<7;i++){
    float3 q=p+distance*r;
    if(q.y<0.)return float3(.048,.056,.067);
    if(roof(q.xz,t)>q.y+.8){
      float3 building=mix(float3(.036,.054,.072),float3(.145,.168,.184),smoothstep(5.,155.,q.y));
      return mix(building,sky,smoothstep(85.,560.,distance));
    }
    distance*=2.;
  }
  return sky;
}
// At several hundred metres a pane covers only a few pixels. Filter the
// photograph once and approximate room detail and secondary reflections.
float3 distantFacade(float3 p,float3 n,float3 v,uint family,float id,float width,
    float3 skyLight,float3 direct,bool primary,constant Textures& t){
  float2 metres=float2(dot(p.xz,float2(n.z,-n.x)),-p.y);
  float style=hash(float2(id,3)),hue=hash(float2(id,27));
  bool office=family==0u || family==4u;
  float2 size=office?float2(1.28+.58*style,3.54+.7*hue):float2(3.42+style,3.17+.54*hue);
  float2 grid=metres/size+float2(fract(id*.37),.05);
  float2 local=fract(grid);
  float2 uv=metres/float2(9.3,17.1)+fract(id*.37);
  if(family==4u)uv=fract(uv*.57)*float2(.45,.63)+float2(.03,.07);
  if(!office)uv=grid/(family==2u?float2(3,4):float2(5,5));
  uint layer=family==3u?1u:family;
  float3 src=t.facade.sample(panels,uv,layer,level(log2(1+width*42))).rgb;
  float3 trim=mix(float3(.14,.235,.29),float3(.33,.355,.36),style);
  float3 albedo=office?trim*(.45+.56*src.b):src;
  float pane=office?.75:.22;
  if(office){
    float edge=max(abs(local.x-.5),abs(local.y-.5));
    float joint=smoothstep(.395,.50,edge);
    albedo=mix(albedo,float3(.22+.23*hue),joint);
    pane*=1.-joint*.79;
  }
  float3 base=pow(albedo,float3(2.2));
  float3 r=reflect(-v,n);
  float3 env=radiance(r,t);
  if(pane>.06 && primary)env=distantReflection(p+n*1.85,r,env,t);
  float fresnel=.04+.162*pane+.72*pow(1.-saturate(dot(n,v)),5.);
  return base*(skyLight+direct/pi)*(1.-.44*pane)+env*fresnel*(.20+.86*pane);
}
#endif
fragment float4 meshFragment(Surface in [[stage_in]],constant Frame& frame [[buffer(1)]],
    constant Textures& t [[buffer(2)]]){
  applyPageLod(in);
  float3 p=in.world;
  float3 eye=frame.eyeTime.xyz*float3(1,in.mirror,1);
  float3 v=normalize(eye-p);
  float3 n=normalize(in.normal);
  if(dot(n,v)<0)n=-n;
  float d=length(eye-p);
  uint family=in.id&15u;
  float id=float(in.id>>8);
  float3 o=p+n*1.85;
  float visibility=family>5u?t.light.sample(bilinear,.5+p.xz/2048,level(0)).r:(trace(o,sun,t)>1100?1:.035);
  float ndv=max(.001,dot(n,v)),ndl=saturate(dot(n,sun));
  float3 skyLight=float3(.25,.34,.47)*(.41+.59*smoothstep(0.0,198.0,p.y));
  float3 direct=float3(4.15,3.31,2.38)*visibility*ndl;
  if(family>5u){
    const float3 paint[8]={float3(.68,.66,.61),float3(.024,.031,.042),float3(.29,.31,.33),
      float3(.94,.43,.018),float3(.02,.052,.098),float3(.34,.041,.018),float3(.041,.043,.05),float3(.8,.78,.74)};
    float3 color=paint[uint(id)&7];
    if(family==7u)color=float3(.043,.079,.11);
    if(family==8u){
      float2 branch=float2(p.x+p.y*.63,p.z+p.y*.37);
      float leaves=fbm(branch*3.4+id);
      float fleck=noise(branch*15.1+p.y);
      float coverage=.54*leaves+.46*fleck;
      bool spray=id>=128;
#ifdef PARK_WIND
      // The branching tree is complete at 110 m. Erode the baked crown behind
      // it, so there is no distance without leaves.
      if(in.mirror>0 && coverage<1.1*(1.-smoothstep(84.,110.,d)))discard_fragment();
      // Reflections thin it under the cheap crown instead.
      if(in.mirror<=0 && !spray && coverage<.68*(1.-smoothstep(42.,74.,d)))discard_fragment();
#endif
      if(spray){
        float2 local=in.uv*2-1;
        float density=coverage+.26*noise(local*5+id)-.47*dot(local,local);
        if(density<.286)discard_fragment();
      }
      float season=hash(float2(0,fmod(id,128.)));
      float3 leaf=mix(float3(.077,.158,.028),float3(.231,.293,.059),season);
      color=leaf*(.23+1.37*smoothstep(.22,.81,coverage))*(spray?1.:.53);
      // Match the brightness of the branching trees in front.
      if(in.mirror>0)color*=1.45;
      skyLight*=(1.34+.63*n.y)*(.63+.52*fleck);
      direct*=.42;
      direct+=float3(.49,.67,.11)*saturate(-dot(sun,v))*visibility;
    }
    if(family==9u){
      color=float3(.104,.062,.032);
#ifdef PARK_WIND
      // Give the curved trunk the foreground. Preserve the baked timber
      // for reflections, which deliberately use the cheaper tree.
      if(in.mirror>0 && d<110. && noise(p.xz*67.+p.y*41.)>=smoothstep(84.,110.,d))discard_fragment();
      float2 grain=float2(p.x+p.z+.012*sin(3*p.y),p.y*.056);
      color*=.51+.61*noise(grain*38)+.47*noise(grain*129);
#endif
    }
    if(family==10u)color=float3(.036,.039,.037);
    if(family==10u&&id==250)return float4(film(aerial(float3(.003,.004,.006),d,-v)),1);
    if(family==11u)color=float3(.94,.43,.018);
    if(family==12u)color=float3(.021,.18,.106);
    if(family==13u)color=float3(.77,.014,.006);
    if(family==14u)color=float3(.76,.815,.9);
    if(family==15u)color=float3(.265,.269,.27);
    float3 lit=color*(skyLight+direct/pi);
    if(family==13u)lit+=float3(.26,.003,.001);
    if(family==14u)lit+=float3(.21,.21,.17);
    if(family<8u||family==15u){
      float3 r=reflect(-v,n);
      float3 env=radiance(r,t);
      if(family==7u)env=bounce(o,r,env,d,t);
      if(family==7u && ((in.id&240u)>>4)==ferryPath)env*=.2;
      lit+=env*((family==7u?.24:.036)+.32*pow(1-ndv,4.));
      lit+=float3(1,.86,.61)*pow(saturate(dot(r,sun)),98.)*visibility;
      lit*=.48+.52*smoothstep(.1,.83,p.y);
    }
    return float4(film(aerial(lit,d,-v)),1);
  }
  if(family==5u){
    float2 slab=fract(p.xz/4.5);
    float finish=.175+.075*noise(p.xz*1.4)+.04*step(.06,min(slab.x,slab.y));
    finish*=.77+.23*noise(floor(p.xz*float2(.31,.14)));
    return float4(film(aerial(finish*(skyLight+direct/pi),d,-v)),1);
  }
  float footprint=clamp(length(fwidth(p))*.54,.003,1.6);
#ifdef MATERIAL_LOD
  float fade=smoothstep(340.,520.,d);
  float3 distant=float3(0);
  if(fade>0.)distant=distantFacade(p,n,v,family,id,footprint,skyLight,direct,in.mirror>0,t);
  if(fade>=1.)return float4(film(aerial(distant,d,-v)),1);
#endif
  Finish f=facade(p,n,family,id,footprint,t);
  float pane=f.glass;
  float blind=hash(f.panel+id);
  float2 tangent=float2(n.z,-n.x);
  float2 opening=f.local-.5;
  // View-dependent room recess, shades and partitions behind each pane.
  float2 inside=opening-float2(dot(v.xz,tangent),-v.y)*(.63/(ndv+.09))/f.size;
  float frameShade=smoothstep(.43,.51,max(abs(inside.x),abs(inside.y)));
  float shade=(1-smoothstep(blind-.014,blind+.014,f.local.y))*step(.68,hash(f.panel+id+3));
  float3 base=f.color*(.87+.28*noise(float2(dot(p.xz,tangent)*.54,p.y*.047)));
  base+=pane*(float3(.14,.133,.119)*shade+float3(.018,.021,.027)*frameShade);
  float rough=mix(.76,.19,pane);
  float3 f0=mix(float3(.04),float3(.206,.22,.231),pane);
  float3 h=normalize(v+sun);
  float nh=saturate(dot(n,h)),vh=saturate(dot(v,h));
  float a2=pow(rough,4.);
  float den=nh*nh*(a2-1)+1;
  float D=a2/(pi*den*den);
  float k=(rough+1)*(rough+1)*.125;
  float G=ndv/(ndv*(1-k)+k)*ndl/(ndl*(1-k)+k);
  float3 F=f0+(1-f0)*pow(1-vh,5.);
  float3 spec=D*G*F/max(.001,4*ndv*ndl);
  float3 diffuse=base*(1-.38*pane)*(.78+.36*hash(float2(id,14)));
  float3 c=(diffuse*(1-F)/pi+spec)*direct+diffuse*skyLight;
  float2 warp=(float2(blind,hash(f.panel-id))-.5)*.004+opening*.006;
  float3 glassNormal=normalize(n+float3(tangent.x*warp.x,warp.y,tangent.y*warp.x)*pane);
  float3 r=reflect(-v,glassNormal);
  float3 environment=radiance(r,t);
#ifdef MATERIAL_LOD
  float reflectionFade=smoothstep(180.,310.,d);
  if(in.mirror>0 && pane>.06){
    float3 nearColor=reflectionFade<1.?bounce(o,r,environment,d,t):environment;
    float3 farColor=reflectionFade>0.?distantReflection(o,r,environment,t):environment;
    environment=mix(nearColor,farColor,reflectionFade);
  }
#else
  if(in.mirror>0 && pane>.06)environment=bounce(o,r,environment,d,t);
#endif
  float3 fresnel=f0+(1-f0)*pow(1-ndv,5.);
  float3 tint=mix(float3(.68,.845,.94),float3(.925,.93,.91),hash(float2(6,id)));
  c+=environment*tint*fresnel*(.25+pane*1.04)*(.85+.26*blind);
  c+=float3(.12,.078,.035)*step(.979,blind)*pane*(1-frameShade);
#ifdef MATERIAL_LOD
  c=mix(c,distant,fade);
#endif
  return float4(film(aerial(c,d,-v)),1);
}
''';
