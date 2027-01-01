// Positions are relative to the lawn centre. Alpha stores a signed circle of
// confusion until the final pass (0 = near, .5 = sharp, 1 = distant).
struct View { float4x4 vp; float4 eyeTime; float4 dog; float4 gait; float4 gesture; float4 paw[4]; };
struct Screen { float4 clip [[position]]; float2 uv; };
struct Sprig { float4 clip [[position]]; float3 color [[centroid_perspective]]; float2 acrossHeight [[centroid_perspective]]; float gloss [[flat]]; };
constexpr sampler linearEdge(filter::linear, address::clamp_to_edge);
// Gloss is nonnegative for grass. Other strips use it as a material tag.
constant float woodMaterial = -2.;
constant float leafMaterial = -3.;
constant float puppyMaterial = -4.;
constant float dashMaterial = -5.;
constant float soilMaterial = -6.;
constant float tau = 6.28318530718;

vertex Screen fullscreen(uint i [[vertex_id]]) {
  float2 uv = float2((i<<1)&2,i&2);
  return {float4(uv*float2(2,-2)+float2(-1,1),0,1),uv};
}

// A patch of sunlight with softer shadows from foliage on the promenade.
float dapples(float2 p, float t) {
  float2 q = p+float2(.055*sin(6*t+p.y*2),.04*cos(t*10+p.x));
  float shade = sin(dot(q,float2(2.4,1.3)))+.72*cos(dot(q,float2(-1.6,4.7)))
              +.42*sin(q.x*10+sin(q.y*13))+.33*cos(q.y*18+q.x*5);
  return smoothstep(-1.08,.22,shade+.38);
}
#ifdef PARK_DASH
float parkGround(float2 p);
float parkRoute(float2 p);
#endif

fragment float4 backdrop(Screen s [[stage_in]], texture2d<float> skyline [[texture(0)]]) {
  float3 c = skyline.sample(linearEdge,s.uv).rgb;
  // Lift the haze behind the meadow and retain the blue of the glass towers.
  c = mix(c*float3(1.05,1.015,.98),float3(.80,.86,.98),.04);
  c = (c-.62)*1.29+.575;
  c *= mix(float3(.82,.93,1.),float3(1.,.992,.96),smoothstep(.08,.72,s.uv.y+.18*s.uv.x));
  return float4(c,.93);
}

// The adapter in park_grass.dart specializes one entry per StrandSet.
// Match StrandGrid.rootAt and StrandSet.sample without a per-blade buffer.
Sprig blade(uint v, uint i, constant View& view, StrandField field) {
  uint seed = i + field.firstSeed;
  float2 jitter = float2(rand01(seed*7+1),rand01(seed*7+2));
  float2 grid = float2(i%field.columns,i/field.columns);
  float2 p = (grid+jitter)*field.spacing+field.origin;
  float t = view.eyeTime.w*tau/parkDuration;
  float a = tau*rand01(seed*7+3);
  float r = rand01(seed*7+4), hue = rand01(seed*7+5);
  float3 growth=grassVariation(p);
  float tuft = 2.*growth.z-1.;
  float patch = .6*growth.x+.4*growth.y;
  float h = (.067+.081*r+.037*patch+.023*tuft)*(1.+.42*step(.96,r));
  float fraction = float(v/2) * field.stepSize;
  float side = (v&1) ? 1. : -1.;
  float2 axis = direction(a);
  float2 bend = axis*(.18+.45*hue)+meadowGust(p,t)+.16*direction(tau*growth.y);
  float2 across = float2(-axis.y,axis.x);
#ifdef PARK_ANIMAL
  // Press the nearest blades away from the paws. Elongate the moving
  // shadow along the spine and offset it away from the afternoon sun.
  float2 offset = p-view.dog.xy;
  float2 forward = float2(sin(view.dog.z),cos(view.dog.z));
  float2 right = float2(forward.y,-forward.x);
  float2 local = float2(dot(offset,right),dot(offset,forward));
  float2 contact = float2(local.x,local.y-clamp(local.y,-.17,.19));
  float weight = 1.-smoothstep(.06,.206,length(contact));
  bend += weight * (right*contact.x+forward*contact.y)*4.;
  h *= 1.-.56*weight*(1.-view.gait.w);
#endif
  float3 base = float3(p.x,0,p.y);
#ifdef PARK_DASH
  // The route is worn short. The lawn grows back to full height around it,
  // so the grass in front doesn't hide the feet.
  base.y = parkGround(p);
  float route = parkRoute(p);
  float worn = 1.-smoothstep(.1,.25,abs(route)+.07*(growth.z-.5));
  h *= mix(.34,1.,smoothstep(.3,1.9,route))*(1.-.8*worn);
#endif
  float width = field.radius*(.7+.6*rand01(seed*7+6));
  float2 xz = p + h*fraction*(fraction*bend+field.lean*axis)
               + side*width*(1.-field.taper*pow(fraction,field.taperPower))*across;
  float y = h*fraction*(1.-field.shortening*dot(bend,bend)*fraction*fraction);
  float4 clip = view.vp*float4(xz.x,base.y+y,xz.y,1);
  // Translucent yellow-green tips, blue-green shade at the roots. Neighbouring
  // blades vary in pigment and share the same moving pools of sunlight.
  float3 leaf = mix(field.colorA,field.colorB, .52*hue+.28*patch+.2*r);
  float light = dapples(p,t);
  float facing = abs(dot(axis,float2(.45,.89)));
  float sheen = pow(saturate(.6*axis.x+.8*axis.y),12.)*light;
  float3 color = leaf*(.52+.42*facing+.26*rand01(seed*7+7));
  color = mix(color, float3(.94,.83,.37), step(.982,hue)*.67);
  color *= mix(float3(.37,.54,.75),float3(1.13,1.07,.95),light);
  color *= .24+.94*pow(fraction,.78);
  color += float3(.16,.109,.032)*light*fraction*fraction;
  color += float3(.026,.06,.044)*(1.-fraction);
#ifdef PARK_ANIMAL
  float2 shadeOffset = offset+float2(.116,.043);
  float2 shade = float2(dot(shadeOffset,right),dot(shadeOffset,forward)) / float2(.262,.405);
  float shadow = .45*(1.-smoothstep(.17,1.35,length(shade))) + .29*weight;
  shadow *= 1.-.35*view.gait.w;
  color *= 1.-shadow*float3(1.,.86,.58);
  sheen *= 1.-shadow;
#endif
  return {clip,color,float2(side,fraction),sheen};
}

// Each flower uses one stem, a pair of tapered leaves, twelve individually
// curved petals and a raised pollen disk. The stem and bloom share the wind.
vertex Sprig flowers(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]]) {
  uint id = i/16, part = i%16;
  uint group = id/5;
  float2 root = float2(rand01(23*group+4),rand01(23*group+7))*float2(12,9)-float2(7,7);
  root += .43*direction(rand01(id*9+1)*tau)*rand01(id*9+2);
  float t = view.eyeTime.w*tau/parkDuration;
  // A few blooms close enough to resolve their individual petals.
  if (id<5) root=float2(-.61+.083*float(id),-.49+.21*sin(4.5*id));
  if (id==5) root=float2(.29,-.24);
  float h = .15+.15*rand01(id*9+3);
  float size = .018+.016*rand01(id*9+4);
  float2 lean = .26*direction(tau*rand01(id*9+5))+meadowGust(root,t);
  // Taller seed heads catch the light above the green blades.
  bool seedHead = id>5 && group%5==1;
  if (seedHead) h *= 1.32;
  float3 base = float3(root.x,0,root.y);
#ifdef PARK_DASH
  base.y = parkGround(root);
  if (abs(parkRoute(root))<.3) return {float4(2,2,2,1),float3(0),float2(0),-1.};
#endif
  float3 arc = float3(lean.x,0,lean.y)*h;
  float3 tip = base+float3(0,h,0)+arc;
  float side = (v&1) ? 1. : -1.;
  float u = float(v/2)*.25;
  float3 pos, color;
  float light = dapples(root,t);
  if (part==0) {
    pos = base+float3(side*.0016,h*u,0)+arc*u*u;
    color = float3(.27,.44,.085)*(.4+.6*u);
  } else if (part<=2) {
    float q = part==1 ? .35 : .55;
    float2 d = direction(3.14*part+rand01(id*9+6)*tau);
    float2 offset = .07*u*d+.012*side*sin(3.14*u)*float2(-d.y,d.x);
    pos = base+float3(offset.x,h*q+.05*u-.032*u*u,offset.y)+arc*q*q;
    color = mix(float3(.12,.29,.035),float3(.51,.68,.12),u);
  } else {
    if (seedHead) {
      float k=float(part-3)/12.;
      float2 d=direction(part*2.4+id);
      float3 A=normalize(float3(lean.x*2.,1,lean.y*2.));
      float3 grain=float3(d.x,.0,d.y)*(.011-.007*k);
      pos=tip+A*(.081*k+.035*u)+grain*u+float3(side*.0024*sin(u*3.14),0,0);
      color=mix(float3(.53,.56,.17),float3(1.10,.93,.51),u*.55+k*.45)*(.56+.58*light);
      return {view.vp*float4(pos,1),color,float2(side,u),-1.};
    }
    float2 slope = .62*direction(tau*rand01(id*9+7))+lean;
    float3 n = normalize(float3(slope.x,1,slope.y+.38));
    float3 b = normalize(cross(n,float3(0,0,1))), c = cross(n,b);
    bool golden = rand01(group*23+1)>.72;
    if (part==15) {
      float r = 2*u-1;
      float w = sqrt(max(0.,1.-r*r));
      pos = tip+size*(.32*(b*r+c*side*w)+n*(.07+.12*w));
      color = mix(float3(.69,.31,.015),float3(1.16,.85,.1),w);
    } else {
      float a = part*(tau/12)+id*.41;
      float3 axis = cos(a)*b+sin(a)*c;
      float len = .88+.25*rand01(i);
      pos = tip + size*(axis*(.14+len*.85*u)+cross(n,axis)*side*.18*sqrt(max(0.,sin(3.14159*u)))
              + n*(.15*sin(3.14*u)-.18*u*u+.2*u*sin(17*a)));
      color = golden ? float3(1.13,.77,.07) : float3(1.07,1.05,.96);
      color *= .77+.23*sin(2.7*u)+.08*cos(a);
    }
  }
  color *= mix(float3(.59,.68,.74),float3(1.08,1.025,.95),light);
  return {view.vp*float4(pos,1),color,float2(side,u),-1.};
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

fragment float4 shade(Sprig in [[stage_in]]
#ifdef PARK_DASH
                      ,texture2d<float> baked [[texture(1)]]
#endif
                      ) {
  float3 c = in.color;
  float x = in.acrossHeight.x;
  if(in.gloss>=0) {
    c *= 1.+.085*x+.095*exp(-abs(x)*12.);
    c += float3(.32,.33,.23)*in.gloss*in.acrossHeight.y*exp(-3.*abs(x-.25));
  }
  float blur = clamp(.5+.39*(1.-1.38*in.clip.w),0.,1.);
  if(in.gloss == woodMaterial) {
    c = bark(in.acrossHeight,c);
    blur = mix(.5,blur,.43);
  }
  if(in.gloss == leafMaterial) blur = mix(.5,blur,.61);
  if(in.gloss == puppyMaterial) blur = mix(.5,blur,.48);
#ifdef PARK_DASH
  if(in.gloss == dashMaterial) {
    constexpr sampler linearMip(filter::linear, mip_filter::linear, address::repeat);
    c *= baked.sample(linearMip,in.acrossHeight).rgb;
    blur = mix(.5,blur,.48);
  }
  if(in.gloss == soilMaterial) {
    float2 p = in.acrossHeight;
    float grain = meadowValue(p*61.)*.6+meadowValue(p*190.)*.4;
    float worn = 1.-smoothstep(.08,.27,abs(parkRoute(p))+.11*(meadowValue(p*9.)-.5));
    c *= mix(float3(.085,.155,.05),float3(.50,.385,.25),worn)*(.62+.66*grain);
  }
#endif
  return float4(c,blur);
}

float4 finishPark(Screen s,texture2d<float> image) {
  float4 center = image.sample(linearEdge,s.uv);
  float radius = abs(center.a-.5)*2.;
  float3 c = center.rgb;
  if(radius>.08) {
    float2 delta = float2(1./1920,1./1080)*radius*(center.a>.5?5.:9.);
    float3 sum = c*c;
    float weight = 1.;
    float2 d = float2(.707,.707);
    for(int j=0;j<20;j++){
      d = float2(-.73737*d.x-.67549*d.y,.67549*d.x-.73737*d.y);
      float4 tap = image.sample(linearEdge,s.uv+delta*sqrt((j+.5)/20.)*d);
      float w = smoothstep(.028,.15,abs(tap.a-.5))+.07;
      sum += w*tap.rgb*tap.rgb;
      weight += w;
    }
    c = sqrt(sum/weight);
  }
  float2 q = s.uv-.5;
  c *= 1.045-.41*dot(q,q);
  float glow = exp(-4.2*distance(s.uv,float2(.78,.08)));
  c += float3(.087,.054,.018)*glow;
  return float4(c,1);
}

fragment float4 resolve(Screen s [[stage_in]],texture2d<float> image [[texture(0)]]) {
  return finishPark(s,image);
}

// Composite at drawable resolution after lens blur and colour grading.
fragment float4 resolveOverlay(Screen s [[stage_in]],texture2d<float> image [[texture(0)]],
                               texture2d<float> hud [[texture(1)]]) {
  float4 c=finishPark(s,image);
  float aspect=float(image.get_width())/image.get_height();
  float2 size=.164*float2(1,aspect*float(hud.get_height())/hud.get_width());
  float2 uv=(s.uv-float2(1.-.018-size.x,.018*aspect))/size;
  if(all(uv>=0.) && all(uv<=1.)) {
    float4 panel=hud.sample(linearEdge,uv);
    c.rgb=mix(c.rgb,panel.rgb,panel.a);
  }
  return c;
}

constant float3 root = float3(-6.00,0,-7.55);
float3 elmPosition(float3 p) {
  // Lean the upper crown inland to frame the tower across the river.
  p.x-=.16*max(p.x,0.)+.06*p.y+.34*smoothstep(2.,4.,p.x);
  return root+p;
}
vertex Sprig branches(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]]) {
  uint id=i/treeSegments;
  Limb l=treeLimbs[id];
  float u=float(i%treeSegments+(v&1))/float(treeSegments);
  float3 p=at(l,u);
  float3 axis=normalize(at(l,u+.001)-at(l,u-.001));
  float3 x=normalize(cross(axis,float3(0,0,1)));
  float theta=tau*float(v/2)/float(treeSides);
  float3 n=x*cos(theta)+cross(axis,x)*sin(theta);
  float flare=id==0 ? exp(-5.*max(p.y,0.)) : .0;
  float rib=sin(5.*theta+3.*u)+.55*cos(8.*theta-u*4.);
  float r=mix(l.radius.x,l.radius.y,u)+flare*(.145+.088*rib);
  p=sway(p,view.eyeTime.w*tau/parkDuration)+n*(r*(1.+.037*rib));
  float sun=saturate(dot(n,normalize(float3(.82,.55,.31))));
  float3 color=mix(float3(.104,.094,.084),float3(.25,.201,.154),n.y*.26+.34+.29*sun);
  color+=float3(.285,.219,.149)*sun*dapples(p.xy+float2(0,1.42),view.eyeTime.w*tau/parkDuration);
  color*=1.-.67*flare;
  float2 uv=float2(theta*l.radius.x,u*distance(l.a,l.d));
  return {view.vp*float4(elmPosition(p),1),color,uv,woodMaterial};
}

vertex Sprig twigs(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]]) {
  Limb l=twigAt(i);
  float u=float(v/2)/3., side=(v&1) ? 1. : -1.;
  float t=view.eyeTime.w*tau/parkDuration;
  float3 p=sway(at(l,u),t);
  float3 across=normalize(cross(l.d-l.a,elmPosition(p)-view.eyeTime.xyz));
  p+=side*across*mix(l.radius.x,l.radius.y,u);
  return {view.vp*float4(elmPosition(p),1),float3(.17,.135,.089)*(1.+.34*side),float2(side,u),-1.};
}

vertex Sprig leaves(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]]) {
  uint path=i/terminalLeaves, seed=i*11;
  Limb l=shoot(path,treeDepth);
  float t=view.eyeTime.w*tau/parkDuration;
  float s=(float(i%terminalLeaves)+rand01(seed))/float(terminalLeaves);
  float3 p=sway(at(l,s),t);
  float2 d=direction(2.40*(i%terminalLeaves)+4.*rand01(path)+rand01(seed+1));
  float wave=sin(21.*t+p.x*5.+p.z*7.);
  float3 aim=normalize(float3(d.x,rand01(seed+2)-.69+.21*wave,d.y)+.56*normalize(l.d-l.a));
  float3 crosswise=normalize(cross(aim,float3(.43*wave,1.,rand01(seed+3)-.5)));
  float u=float(v/2)/3., side=(v&1) ? 1. : -1.;
  float w=sin(3.14159*u);
  float size=(.078+.068*rand01(seed+4))*(.74+.56*rand01(path+371));
  p+=size*(aim*u+crosswise*side*w*.34+float3(0,.17*w,0));
  float light=dot(p,float3(.13,.19,.075))-.46+.37*rand01(path+88);
  light+=.17*sin(3.*p.x+4.*p.y)+.10*cos(p.z*4.-3.*p.y);
  float backlight=saturate(light+.26*rand01(seed+5)-.08);
  float3 color=mix(float3(.036,.103,.069),float3(.33,.48,.086),backlight);
  color=mix(color,float3(.87,.86,.21),pow(backlight,4.)*.83);
  // Colour changes in patches along the same shoot, starting at exposed tips.
  float warmth=.52*rand01((path%(terminalCount*4u*4u))+941)+.29*rand01(path+134)
               +.14*rand01(seed+7)+.19*backlight;
  float3 gold=mix(float3(.29,.103,.028),float3(1.23,.86,.084),backlight);
  gold.g*=.60+.49*rand01(path+868);
  color=mix(color,gold,smoothstep(.57,.81,warmth));
  color*=(.52+.57*rand01(seed+6))*(.83+.24*u+.065*side);
  return {view.vp*float4(elmPosition(p),1),color,float2(side,u),leafMaterial};
}

// Release at actual twig tips in small gusts. Each path repeats only after
// the leaf has settled below the blades, including across the loop boundary.
vertex Sprig fallingLeaves(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]]) {
  uint k=7281+i*17;
  float release=parkDuration*rand01(k);
  float age=parkDuration*fract((view.eyeTime.w-release)/parkDuration);
  if(age>12.) return {float4(2,2,2,1),float3(0),float2(0),leafMaterial};
  uint path=(scramble(k+1)%treeTips/terminalCount)*terminalCount+5+scramble(k+2)%(terminalCount-5);
  float3 p=elmPosition(sway(shoot(path,treeDepth).d,release*tau/parkDuration));
  float duration=p.y/(.62+.31*rand01(k+3));
  float f=saturate(age/duration);
  float phase=tau*rand01(k+4);
  float swing=phase+age*(3.7+rand01(k+5));
  float flutter=sin(swing);
  float lift=sin(3.14159*f);
  float travel=min(age,duration);
  float glide=travel-.29*(1.-exp(-travel/.29));
  float gust=sin(phase+2.25*travel)-sin(phase);
  float2 wind=float2(.68+.65*rand01(k+6),.2+.67*rand01(k+7));
  p.xz+=wind*(glide+.17*gust)+lift*float2(.26*flutter,.21*cos(swing));
  p.y=mix(p.y,.045,f)-.14*smoothstep(duration,duration+.55,age)+lift*(.085*sin(2.*swing)+.08*gust);
  // A curled blade rolls around the midrib as it changes direction.
  float2 d=direction(phase+age*1.56+.92*flutter);
  float pitch=lift*(.57*flutter-.3);
  float roll=lift*(1.38*cos(swing)+.31);
  float3 axis=float3(d.x*cos(pitch),sin(pitch),d.y*cos(pitch));
  float3 wide=float3(-d.y,0,d.x);
  float3 n=cross(wide,axis);
  wide=wide*cos(roll)+n*sin(roll);
  n=cross(wide,axis);
  float u=float(v/2)/6., side=(v&1) ? 1. : -1.;
  float size=(.123+.08*rand01(k+8))*smoothstep(0.,.16,age)*(1.-smoothstep(duration,duration+.55,age));
  float arc=sin(3.14159*u);
  p+=size*((u-.5)*axis+side*.315*arc*wide+(.19*arc-.18*u)*n);
  float3 color=mix(float3(.85,.21,.028),float3(1.18,.81,.11),rand01(k+9));
  color*=(.61+.41*abs(dot(n,normalize(float3(.51,.78,.46)))))*(.79+.31*u+.07*side);
  return {view.vp*float4(p,1),color,float2(side,u),leafMaterial};
}
