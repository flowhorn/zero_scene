// Scene's skeleton carries one continuous skin. The pose arrives as three rows
// per joint after the park's constants. Local axes are Y up and Z forward.
struct PuppyView { View park; float4 joints[3*puppyJoints]; };
struct SkinVertex {
  packed_float3 position, normal, comb, color;
  uchar4 joints, weights;
  float trunk, unused;
};
struct SurfacePoint {
  float3 position;
  float3 normal;
  float3 comb;
  float3 color;
};
struct Root {
  // Three corners of a triangle and the vertex this hair clumps towards.
  // The top bit of the clump marks undercoat.
  packed_uint3 corners;
  uint clump;
  packed_float2 weights;
  packed_float3 rest, first, second, tip;
  float length, loft, clumping, guardFraction, sheen, transmission;
};
static_assert(sizeof(Root)==96 && sizeof(SkinVertex)==64 && sizeof(SurfacePoint)==64,
              "Unexpected puppy layout");

// Indices and hair roots follow the vertices in the same buffer.
device const uint* puppyIndices(device const SkinVertex* rest) {
  return (device const uint*)(rest+puppyVertices);
}
device const Root* puppyRoots(device const SkinVertex* rest) {
  return (device const Root*)(puppyIndices(rest)+3*puppyTriangles);
}

float3x3 turnY(float a) {
  float c=cos(a), s=sin(a);
  return float3x3(float3(c,0,-s),float3(0,1,0),float3(s,0,c));
}
float3x3 turnX(float a) {
  float c=cos(a), s=sin(a);
  return float3x3(float3(1,0,0),float3(0,c,s),float3(0,-s,c));
}
float3x3 turnZ(float a) {
  float c=cos(a), s=sin(a);
  return float3x3(float3(c,s,0),float3(-s,c,0),float3(0,0,1));
}
struct Bone { float3x3 basis; float3 origin; };
// Where a joint ended up, given its bind position.
Bone bone(uint joint,float3 bind,constant PuppyView& view) {
  float4 x=view.joints[3*joint], y=view.joints[3*joint+1], z=view.joints[3*joint+2];
  float3x3 basis=float3x3(float3(x.x,y.x,z.x),float3(x.y,y.y,z.y),float3(x.z,y.z,z.z));
  return {basis,basis*bind+float3(x.w,y.w,z.w)};
}

// Ambient light, the sun and a warm rim on a point in world space.
float3 puppyLight(float3 color,float3 p,float3 n) {
  float sun=dot(normalize(float3(.79,.92,.35)),n);
  float ao=.58+.42*smoothstep(.042,.29,p.y);
  return color*ao*(float3(.503,.487,.491)+float3(.529,.504,.459)*smoothstep(-.54,1.,sun));
}

kernel void skinPuppy(uint i [[thread_position_in_grid]],
                      constant PuppyView& view [[buffer(0)]],
                      device SurfacePoint* skin [[buffer(1)]],
                      device const SkinVertex* rest [[buffer(2)]]) {
  SkinVertex in=rest[i];
  float4 rows[3]={0.,0.,0.};
  for(uint j=0;j<4;j++) {
    uint joint=3*uint(in.joints[j]);
    for(uint row=0;row<3;row++) rows[row]+=float(in.weights[j])/255.*view.joints[joint+row];
  }
  float4 at=float4(float3(in.position),1);
  float3 p=float3(dot(rows[0],at),dot(rows[1],at),dot(rows[2],at));
  float3 normal=in.normal, comb=in.comb;
  float3 n=normalize(float3(dot(rows[0].xyz,normal),dot(rows[1].xyz,normal),dot(rows[2].xyz,normal)));
  float3 tangent=float3(dot(rows[0].xyz,comb),dot(rows[1].xyz,comb),dot(rows[2].xyz,comb));
  tangent-=dot(n,tangent)*n;
  float3 color=puppyLight(in.color,p,n);
  // The head shades the neck and chest.
  float3 skull=bone(headJoint,headBind,view).origin;
  color*=1.-.235*in.trunk*(1.-smoothstep(.132,.34,distance(p,skull)));
  float3 eye=normalize(view.park.eyeTime.xyz-p);
  float sun=dot(normalize(float3(.79,.92,.35)),n);
  color+=float3(.106,.092,.057)*pow(1.-saturate(dot(eye,n)),3.)*saturate(sun+.26);
  color+=float3(.034,.034,.038)*saturate(n.y);
  skin[i]={p,n,tangent,color};
}

// One instance per triangle.
vertex Sprig puppySkin(uint v [[vertex_id]],uint i [[instance_id]],
                       constant PuppyView& view [[buffer(0)]],
                       device const SurfacePoint* skin [[buffer(1)]],
                       device const SkinVertex* rest [[buffer(2)]]) {
  SurfacePoint point=skin[puppyIndices(rest)[3*i+v]];
  return {view.park.vp*float4(point.position,1),point.color*.883,float2(0),puppyMaterial};
}

// Small rigid parts that ride on the head and the collar: eyes, lids, nose,
// nostrils, tongue, collar and tag. Each is a deformed 32 x 25 sphere.
struct Patch {
  float3 center;
  float3 radius;
  float3x3 basis;
  float3 tint;
};

// A pause in panting hides the tongue. The rig tilts the head at that time.
float listening(constant View& view,float t) {
  return view.gait.y*smoothstep(.04,.77,sin(t*16.+.21));
}

Patch puppyPatch(uint id,constant PuppyView& puppy) {
  constant View& view=puppy.park;
  float t=tau*view.eyeTime.w/40.;
  if(id==31 || id==32) {
    Bone collar=bone(collarJoint,collarBind,puppy);
    if(id==31) return {collar.origin,float3(.12,.018,.127),collar.basis,float3(.019,.486,.508)};
    return {collar.origin+collar.basis*float3(0,-.018,.126),float3(.015,.016,.005),
            collar.basis*turnX(-.16),float3(1.18,.69,.122)};
  }
  Bone bones=bone(headJoint,headBind,puppy);
  float3x3 head=bones.basis;
  float3 skull=bones.origin;
  if(id<26) {
    float side=(id&1) ? 1. : -1.;
    float blink=smoothstep(.992,1.,cos(t*13.+.6));
    float3 eye=skull+head*float3(side*.056,.014,.109);
    return {eye,float3(.023,.0215*(1.-.96*blink),.012),head,float3(.092,.048,.032)};
  }
  if(id==26) return {skull+head*float3(0,-.029,.178),float3(.034,.024,.021),head,float3(.092,.066,.059)};
  if(id<29) return {skull+head*float3(id==27 ? -.016:.016,-.029,.196),
    float3(.008,.0062,.004),head*turnZ(id==27 ? .47:-.47),float3(.019,.012,.014)};
  float open=(1.-view.gesture.y)*(1.-.95*listening(view,t));
  return {skull+head*float3(.002,-.081,.094+.054*open),float3(.028,.008,.095),
    head*turnZ(.12+.053*sin(27.*t)),float3(.909,.386,.421)};
}

SurfacePoint puppyDetail(uint id,float3 uv,constant PuppyView& puppy) {
  constant View& view=puppy.park;
  Patch part=puppyPatch(id,puppy);
  float3 point=part.radius*uv;
  float3 normal=normalize(uv/part.radius);
  float3 color=part.tint;
  if(id==24 || id==25) {
    // Roll a dark wet lid over the cornea into the warmer orbital fur.
    // The opening follows the blink while the outer socket stays put.
    float2 d=uv.xz;
    float r=uv.y*.5+.5;
    float outer=d.x*(id==24 ? -1.:1.);
    float x=d.x*mix(.0205,.032,r);
    float y=d.y*mix(part.radius.y*(d.y>0. ? .786:.74),.03,r);
    y*=1.-.25*abs(outer);
    y-=.0014*outer+.0014*outer*outer;
    float z=mix(.007,-.014,r)+.0011*sin(tau*.5*r);
    z-=x*(id==24 ? -.43:.43);
    point=float3(x,y,z);
    normal=normalize(float3(d.x*.48,d.y*.72,.85));
    color=mix(float3(.089,.043,.033),float3(.452,.298,.185),smoothstep(.018,.28,r));
    color=mix(color,float3(.925,.712,.465),smoothstep(.23,.83,r));
    color*=.92-.04*d.y;
  } else if(id==22 || id==23) {
    // A soft upper lid follows the brow.
    float outer=(id==22 ? -1.:1.)*uv.x;
    point.y*=1.-.16*abs(outer);
    point.y-=.0014*outer+.0014*outer*outer;
    point.z-=.003*uv.y*uv.y;
    point.z-=(id==22 ? -.010:.010)*uv.x;
    color*=1.-.74*smoothstep(.38,.86,uv.y);
  } else if(id==26) {
    point.x*=1.+.22*uv.y;
    point.y-=.002*smoothstep(.22,.88,uv.y)+.001*exp(-24.*uv.x*uv.x);
    point.z+=.004*exp(-18.*uv.x*uv.x)*saturate(-uv.y);
    point.z-=.003*exp(-43.*uv.x*uv.x)*saturate(-uv.y);
    point.y+=.003*uv.y*uv.y*saturate(-uv.y);
  } else if(id==30) {
    // Sweep a shallow, grooved cross-section over the lip and around
    // the tip. Panting changes how far it extends, with a delayed curl.
    float u=.5+.5*uv.y;
    float t=view.eyeTime.w*tau/40.;
    float pant=.5+.5*sin(71.*t+.9*sin(17.*t));
    float listen=listening(view,t);
    float reach=(.72+.21*pant+.07*view.gait.x)*(1.-view.gesture.y)*(1.-.99*listen);
    float curve=1.33*u;
    float wide=sqrt(saturate(1.-uv.y*uv.y));
    float x=uv.x/max(.0001,wide);
    float groove=exp(-106.*x*x)*(1.-smoothstep(.62,.95,u));
    float y=uv.z*.008-wide*(.004*groove+.004*x*x);
    point=float3(.023*uv.x+.005*u*u*sin(39.*t),
      -.060*u*u*reach+y*cos(curve),
      .071*sin(curve)*reach+y*sin(curve));
    normal=normalize(float3(uv.x*.54-.20*groove*sign(x),
      uv.z*cos(curve)-uv.y*sin(curve)*.34, uv.z*sin(curve)+uv.y*cos(curve)*.34));
    color=mix(float3(.46,.129,.15),float3(.929,.518,.509),smoothstep(.19,.82,u));
    color*=1.-.16*groove;
    color+=float3(.12,.078,.073)*exp(-45.*(abs(x)-.27)*(abs(x)-.27))*smoothstep(.46,.79,u);
  } else if(id==31) {
    point.xz*=1.+.49*uv.y*uv.y;
    normal=normalize(float3(uv.x,uv.y*.42,uv.z));
    color*=.83+.28*uv.y;
  }
  float3 p=part.center+part.basis*point;
  float3 n=normalize(part.basis*normal);
  color=puppyLight(color,p,n);
  float3 light=normalize(float3(.79,.92,.35));
  float3 eye=normalize(view.eyeTime.xyz-p);
  if(id==30) color*=1.15;
  if(id==22 || id==23) {
    float spec=pow(saturate(dot(n,normalize(eye+light))),48.);
    float t=view.eyeTime.w*tau/40.;
    float shift=.074*sin(17.*t);
    float2 irisUV=uv.xy-float2(shift+(id==22 ? .098:-.098),-.036+.053*sin(13.*t));
    float iris=smoothstep(.365,.484,length(irisUV))*(1.-smoothstep(.714,.878,length(irisUV)));
    color*=.29+.48*iris;
    color+=float3(.378,.183,.068)*smoothstep(-.05,.58,-uv.y)*iris;
    color+=float3(.178,.218,.282)*smoothstep(.22,.84,n.y)+.115*spec;
    float2 glint=uv.xy-float2(-.3,-.17);
    color+=float3(.22,.165,.11)*exp(-133.*dot(glint,glint));
    float2 sky=uv.xy-float2(.19,.28);
    color+=float3(1.6,1.63,1.68)*exp(-87.*dot(sky,sky));
    float2 pin=uv.xy-float2(-.18,.34);
    color+=.49*exp(-202.*dot(pin,pin));
  } else if(id==26 || id==32) {
    color+=.29*pow(saturate(dot(n,normalize(eye+light))),21.);
    if(id==26) color+=.052*rand01(uint((uv.x+1.)*128.)+257*uint((uv.y+1.)*128.));
    color+=float3(.057,.071,.091)*saturate(n.y);
  }
  return {p,n,float3(0),color};
}

vertex Sprig puppyDetails(uint v [[vertex_id]],uint i [[instance_id]],
                          constant PuppyView& view [[buffer(0)]]) {
  const uint ids[]={22,23,24,25,26,27,28,30,31,32};
  uint id=ids[i/24];
  float2 around=direction(tau*float((v/2)%32)/32.);
  float a=tau*(float(i%24+(v&1))/24.-.5)*.5;
  float3 uv=float3(cos(a)*around.x,sin(a),cos(a)*around.y);
  // Lids are rings. Preserve the angle at both rims even at the poles.
  if(id==24 || id==25) uv.xz=around;
  SurfacePoint point=puppyDetail(id,uv,view);
  return {view.park.vp*float4(point.position,1),point.color,float2(0),puppyMaterial};
}

SurfacePoint attachRoot(device const SurfacePoint* skin,Root root) {
  SurfacePoint a=skin[root.corners[0]], b=skin[root.corners[1]], c=skin[root.corners[2]];
  float2 uv=root.weights;
  float3 w=float3(uv,1.-uv.x-uv.y);
  float3 n=normalize(float3x3(a.normal,b.normal,c.normal)*w);
  float3 comb=float3x3(a.comb,b.comb,c.comb)*w;
  return {float3x3(a.position,b.position,c.position)*w,n,
          comb-n*dot(n,comb),float3x3(a.color,b.color,c.color)*w};
}

vertex Sprig puppyFur(uint v [[vertex_id]],uint i [[instance_id]],constant PuppyView& puppy [[buffer(0)]],
                      device const SurfacePoint* skin [[buffer(1)]],
                      device const SkinVertex* rest [[buffer(2)]]) {
  constant View& view=puppy.park;
  uint seed=(coat.firstSeed+i)*7;
  Root root=puppyRoots(rest)[i];
  float3 uv=9.*float3(root.rest);
  SurfacePoint point=attachRoot(skin,root);
  float u=float(v/2)*coat.stepSize, side=(v&1) ? 1. : -1.;
  float3 n=point.normal;
  // Neighbours share a stable vertex as a small clump centre. Its offset is
  // tangent to the skin, so a lock cannot pull roots inward.
  float3 lockOffset=skin[root.clump&0x7fffffffu].position-point.position;
  lockOffset-=n*dot(n,lockOffset);
  // Rest-space variation follows the skin through every pose.
  float lock=sin(uv.x*17.+uv.z*9.+sin(uv.y*11.))*cos(uv.z*16.-uv.y*9.);
  float curl=sin(uv.z*31.+4.*uv.x+2.6*lock);
  float3 tangent=point.comb;
  float3 binormal=cross(n,tangent);
  float3 noise=float3(rand01(seed+3),rand01(seed+4),rand01(seed+5))-.5;
  float3 comb=tangent*(1.+.14*lock)+binormal*root.clumping*(.34*lock+.22*curl)+.15*noise;
  bool soft=(root.clump>>31)!=0;
  float guard=!soft && rand01(seed^0x951da531u)<root.guardFraction ? 1.:0.;
  float len=root.length*(.69+.55*rand01(seed+6))*(1.+.32*lock+.46*guard);
  float3 drift=float3(.094,.052,.04)*sin(31.*view.eyeTime.w*tau/40.+uv.y*8.+uv.z*3.);
  // Transport the authored cubic into the deformed comb frame. The
  // derivative supplies the ribbon orientation and anisotropic highlight.
  float3x3 basis=float3x3(comb*(.83+coat.lean),n*(.5+root.loft),binormal);
  float3 first=basis*float3(root.first);
  float3 second=basis*float3(root.second);
  float3 tip=basis*float3(root.tip);
  float3 extra=drift+binormal*.25*root.clumping*curl+n*.13*guard;
  if(soft) {
    // A compact, crimped inner coat fills the gaps under longer locks.
    len*=.67;
    first+=n*.09;
    second+=noise*.21+n*.19;
    tip+=n*.21;
    extra*=.35;
  } else {
    // Tip attraction preserves individual strand lengths and vanishes
    // at the root. Limit pull on elongated triangles and fine guard hairs.
    float pull=root.clumping*(.66-.46*guard)/max(len,2.1*length(lockOffset));
    extra+=pull*lockOffset;
  }
  float s=1.-u;
  float3 delta=3.*s*s*u*first+3.*s*u*u*second+u*u*u*tip
      +u*u*extra-.32*coat.shortening*u*u*u*n;
  float3 derivative=3.*s*s*first+6.*s*u*(second-first)+3.*u*u*(tip-second)
      +2.*u*extra-.96*coat.shortening*u*u*n;
  float3 fibre=normalize(derivative);
  float3 eye=normalize(view.eyeTime.xyz-point.position);
  float3 axis=normalize(cross(fibre,eye));
  float radius=coat.radius*(soft ? 1.08 : .95-.36*guard)*(1.-coat.taper*pow(u,coat.taperPower));
  float3 p=point.position+len*delta+side*radius*axis;

  // Occluded roots, broad fibre sheen and warm transmission at grazing angles.
  float3 light=normalize(float3(.79,.92,.35));
  float sun=dot(light,n);
  float h=dot(fibre,normalize(eye+light))-.11;
  float sheen=root.sheen*pow(saturate(1.-h*h),17.)*smoothstep(-.28,.87,sun);
  float edge=pow(1.-saturate(dot(n,eye)),3.)*saturate(sun+.43);
  float3 color=point.color*(.717+.184*rand01(seed+7)+.21*u+.088*lock);
  if(soft) {
    color*=float3(.952,.935,.912);
    sheen*=.24;
  }
  color+=float3(.046,.036,.023)*guard*u;
  color+=float3(.16,.149,.126)*sheen*(.31+.69*u);
  color+=float3(.55,.375,.182)*root.transmission*edge*u;
  return {view.vp*float4(p,1),color,float2(side,u),puppyMaterial};
}

// A few stiff, long whiskers grow from the same moving muzzle surfaces.
// Keep them distinct from the soft coat and taper them to subpixel tips.
vertex Sprig puppyWhisker(uint v [[vertex_id]],uint i [[instance_id]],constant PuppyView& puppy [[buffer(0)]],
                          device const SurfacePoint* skin [[buffer(1)]],
                          device const SkinVertex* rest [[buffer(2)]]) {
  constant View& view=puppy.park;
  float side=(i&1) ? 1.:-1.;
  float x=.37+.15*float((i/2)%4);
  float y=.17-.23*float(i/8)+.065*rand01(30+i);
  SurfacePoint root=attachRoot(skin,puppyRoots(rest)[whiskerOffset+i]);
  float u=float(v/2)*.25;
  float3x3 facing=bone(headJoint,headBind,puppy).basis;
  float3 reach=facing*float3(side*(.016+.023*rand01(i)),.031*y-.01*u,.026-.03*x);
  float3 axis=normalize(cross(reach,view.eyeTime.xyz-root.position));
  float width=mix(.00028,.000035,u);
  float3 p=root.position+u*reach+axis*((v&1) ? width:-width);
  float3 color=mix(root.color*.52,float3(.615,.542,.461),smoothstep(.02,.6,u));
  return {view.vp*float4(p,1),color,float2(0),puppyMaterial};
}
