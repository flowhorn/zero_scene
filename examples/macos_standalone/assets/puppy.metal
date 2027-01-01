// Local axes are Y up and Z forward. The skin and the coat evaluate the same
// animated patches so roots stay attached even on the ears and the tail.
struct Patch {
  float3 center;
  float3 radius;
  float3x3 basis;
  float3 tint;
};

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
Patch limb(float3 a,float3 b,float r,float3 color) {
  float3 y=normalize(a-b), x=normalize(cross(y,float3(0,0,1)));
  return {mix(a,b,.5),float3(r,length(b-a)*.5+r*.70,r),float3x3(x,y,cross(x,y)),color};
}

Patch puppyPatch(uint id,constant View& view) {
  float run=view.gait.x, step=view.dog.w, t=tau*view.eyeTime.w/40.;
  float turn=view.gait.z, jump=view.gait.w;
  float bow=view.gesture.x, sniff=view.gesture.y;
  float pant=.5+.5*sin(71.*t+.9*sin(17.*t));
  float breath=.005*sin(t*21.)+.003*pant;
  float bounce=run*(.031-.017*cos(step*2.-.54))+.14*jump+breath;
  float rock=.031*run*cos(step-.23);
  float3 chest=float3(.053*turn,.296+bounce-rock-.138*bow-.08*sniff,.145+.04*bow);
  float3 rump=float3(-.022*turn,.288+bounce+rock+.022*bow,-.155+.025*run*cos(step));
  float3 honey=mix(coat.colorA,coat.colorB,.52);
  float3 pale=float3(.94,.797,.607), cream=float3(.986,.806,.565);
  float3x3 unit=float3x3(1.);
  if(id==0) return {mix(chest,rump,.5),float3(.109,.115,.267),turnY(atan2(chest.x-rump.x,chest.z-rump.z))*turnX(atan2(rump.y-chest.y,chest.z-rump.z)),honey};

  if(id==2) return {rump,float3(.097,.104,.104),unit,honey};

  // A soft inquisitive head tilt during rests. Keep the nose mostly in
  // the direction of travel when running.
  float2 toEye=view.eyeTime.xz-view.dog.xy;
  float eyeYaw=atan2(toEye.x,toEye.y)-view.dog.z;
  float look=atan2(sin(eyeYaw),cos(eyeYaw));
  float rest=view.gait.y*(1.-sniff);
  float yaw=mix(.41*turn+.073*sin(look),clamp(look,-1.29,1.29),rest)+.085*sin(17.*t)+.19*sniff*sin(43.*t);
  float roll=rest*(.243*sin(t*19.)+.074*sin(t*33.))+.042*sin(step-.38)*run-.24*turn;
  float pitch=.028+.04*sin(29.*t)-.071*run*cos(step-.75)+sniff*(.89+.06*sin(110.*t))-.16*bow;
  float3x3 head=turnY(yaw)*turnZ(roll)*turnX(pitch);
  float3 neck=chest+float3(0,.089-.029*bow-.056*sniff,.045+.038*bow);
  float3 skull=neck+turnY(yaw)*float3(0,.083+.019*run*cos(step-.53)-.089*sniff,.069+.058*sniff+.033*run);
  if(id==1) {
    // The ruff bridges the sternum and the skull even when looking sideways.
    Patch ruff=limb(chest-float3(0,.026,0),skull-head*float3(0,.028,.027),.106,cream);
    ruff.radius.z*=1.08;
    return ruff;
  }
  if(id==3) return {skull,float3(.126,.116,.12),head,mix(honey,cream,.26)};
  if(id==4 || id==5) {
    float side=id==4 ? -1. : 1.;
    float flap=run*(.16+.21*cos(step*2.-1.7+side*.4)+.17*jump)+.045*sin(t*25.+side);
    float3x3 ear=head*turnZ(side*(.15+flap+.09*bow))*turnX(.11+.27*run+.10*run*sin(step)-.51*sniff);
    float3 hinge=skull+head*float3(side*.096,.055,-.008);
    return {hinge+ear*float3(0,-.076,0),float3(.031,.099,.063),ear,coat.colorA};
  }
  if(id==6 || id==7) return {skull+head*float3(id==6 ? -.018:.018,-.048,.129),
    float3(.045,.039,.068),head,pale};
  if(id==8) return {skull+head*float3(0,-.101-.007*pant+.023*sniff,.116),float3(.053,.021,.065),head,cream};
  if(id==9) {
    float wag=(.32+.51*rest)*sin(77.*t+.72*sin(11.*t))-.33*turn;
    return {rump+float3(0,.047,-.075),float3(.037,.037,.295),
            turnY(wag)*turnX(.31+.23*rest+.14*sin(38.*t)+.15*bow),honey};
  }

  if((id>=10 && id<22) || (id>=33 && id<45)) {
    uint index=id>=33 ? id-33 : id-10;
    uint leg=index/3;
    float side=(leg&1) ? 1. : -1.;
    bool front=leg<2;
    float3 joint=(front ? chest:rump)+float3(.062*side,side*.018*turn,front ? .006:-.004);
    float4 foot=view.paw[leg];
    float3 paw=foot.xyz+float3(0,.152*jump,(front ? .066:-.05)*jump);
    float3x3 wrist=turnX(foot.w+.30*jump);
    float3 toJoint=joint-paw;
    float3 outward=normalize(float3(0,-toJoint.z,toJoint.y));
    float flex=sqrt(max(.00025,.151*.151-.25*dot(toJoint,toJoint)));
    float3 knee=mix(joint,paw,.5)+outward*(front ? -.68:.84)*flex+float3(side*.01,0,0);
    if(id>=33) return {paw+wrist*float3((float(index%3)-1.)*.023,-.01,.036),
      float3(.019,.024,.024),wrist,pale};
    if(index%3==0) return limb(joint,knee,front ? .044:.058,honey);
    if(index%3==1) return limb(knee,paw,front ? .033:.031,cream);
    return {paw,float3(.046,.036,.056),wrist,pale};
  }

  if(id==22 || id==23 || id==24 || id==25) {
    float side=(id&1) ? 1. : -1.;
    float blink=smoothstep(.992,1.,cos(t*13.+.6));
    float3 eye=skull+head*float3(side*.054,.016,.103);
    if(id>=24) return {eye+head*float3(.004,.006,.0105),float3(.0022)*(1.-.995*blink),head,float3(1)};
    return {eye,float3(.020,.0179*(1.-.96*blink),.012),head,float3(.092,.048,.032)};
  }
  if(id==26) return {skull+head*float3(0,-.023,.192),float3(.030,.021,.022),head,float3(.092,.066,.059)};
  if(id==27 || id==28) return {skull+head*float3(id==27 ? -.015:.015,-.022,.210),
    float3(.007,.0052,.003),head*turnZ(id==27 ? .37:-.37),float3(.019,.012,.014)};
  if(id==29) return {skull+head*float3(0,-.072,.122),float3(.059,.033+.006*pant-.018*sniff,.063),head,float3(.14,.035,.038)};
  if(id==30) return {skull+head*float3(.002,-.082,.158),float3(.028,.008,.095),
    head*turnZ(.12+.053*sin(27.*t)),float3(.909,.386,.421)};
  if(id==31 || id==32) {
    float3x3 collar=turnY(yaw*.72)*turnX(.49+.76*sniff);
    float3 center=neck+turnY(yaw)*float3(0,-.004,.003);
    if(id==31) return {center,float3(.12,.018,.127),collar,float3(.019,.486,.508)};
    return {center+collar*float3(0,-.029,.13),float3(.016,.017,.005),
            collar*turnX(-.16),float3(1.18,.69,.122)};
  }
  // Bridge of the nose.
  return {skull+head*float3(0,-.027,.119),float3(.053,.038,.077),head,cream};
}

struct SurfacePoint {
  float3 position;
  float3 normal;
  float3 comb;
  float3 color;
};

SurfacePoint puppySurface(uint id,float3 uv,constant View& view) {
  Patch part=puppyPatch(id,view);
  float3 point=part.radius*uv;
  float3 normal=normalize(uv/part.radius);
  float3 flow=float3(0,-.52,-1);
  float3 color=part.tint;
  if(id==0) {
    // Broaden the rib cage, tuck the waist and blend into the haunches.
    float waist=exp(-19.*(uv.z+.24)*(uv.z+.24));
    float spread=1.+.32*uv.z*uv.z;
    point.xy*=spread*(1.-.105*waist);
    point.y+=.018*waist*(.55-.45*uv.y);
    normal=normalize(float3(uv.xy,.36*uv.z*spread));
  } else if(id==1) {
    point.xz*=1.-.16*uv.y-.081*exp(-22.*(uv.y+.12)*(uv.y+.12));
    color=mix(color,coat.colorB,.52+.40*uv.y);
  } else if(id==9) {
    // Roll the plume up from the rump, with a paler tip.
    float s=uv.y*.5+.5;
    point=float3(uv.x*.024,uv.z*.026+.077*s*s,-.32*s);
    point.x+=.067*s*s*sin(77.*view.eyeTime.w*tau/40.-2.4*s);
    normal=normalize(float3(uv.x,uv.z+.55*s*uv.y,-uv.y*.55));
    color=mix(color,float3(.982,.843,.648),smoothstep(.62,.95,s));
    flow=float3(.12*sin(tau*s),.62*s,-1);
  } else if(id==3) {
    // A pale blaze down the bridge of the nose, and shadow at the ear roots.
    point.x*=1.-.068*uv.y;
    float2 face=float2(abs(uv.x),uv.y);
    float socket=length((face-float2(.427,.129))*float2(1.,.98));
    float brow=length((face-float2(.425,.326))*float2(.7,1.));
    float mask=smoothstep(.35,.8,uv.z);
    point.z+=mask*(.012*exp(-54.*brow*brow)-.003*exp(-40.*socket*socket));
    normal=normalize(normal+float3(0,mask*(.25*exp(-34.*socket*socket)-.23*exp(-26.*brow*brow)),0));
    point.y-=.008*smoothstep(.15,.55,uv.y)*saturate(uv.z);
    float blaze=1.-smoothstep(.045,.19,abs(uv.x)+.084*uv.y);
    color=mix(color,float3(.99,.88,.69),blaze*.31*smoothstep(.35,.76,uv.z));
    color*=1.-.36*smoothstep(.62,.95,abs(uv.x));

    color*=1.-.68*(1.-smoothstep(.125,.247,socket))*saturate(uv.z*2.);
    color=mix(color,float3(.965,.808,.581),.59*(1.-smoothstep(.036,.16,brow))*saturate(uv.z*2.));
    flow=float3(1.2*uv.x,1.52*uv.y-.16,-.95);
  } else if(id==4 || id==5) {
    point.x*=1.+.18*uv.y;
    point.z*=1.+.19*uv.y;
    point.z-=.015*uv.y*uv.y;
    point.x+=.006*sin(uv.z*5.+uv.y*2.);
    normal=normalize(normal+float3(0,0,-.33*cos(uv.z*5.+uv.y*2.)));
    point.x+=(id==4 ? -1.:1.)*.012*(1.-uv.y*uv.y);
    color=mix(color,coat.colorB,.17+.18*uv.y);
    flow=float3(.15*uv.x,-1.34,.18*uv.z);
    color*=.94+.08*sin(uv.z*6.+uv.y*1.6);
    color*=1.-.19*smoothstep(.22,.93,-uv.y);
  } else if(id==6 || id==7) {
    point.x*=1.-.14*uv.z;
    point.y-=.01*uv.x*uv.x;
    color*=1.-.24*smoothstep(.45,.95,-uv.y);
    point.y-=.004*uv.z;
    flow=float3(uv.x,-.62,-.54);
    color=mix(color,float3(.915,.704,.493),smoothstep(.0,.84,uv.y));
    color*=1.-.31*smoothstep(.42,.97,-uv.y);
  } else if(id==22 || id==23) {
    // A soft upper lid follows the brow.
    point.y*=1.-.23*abs(uv.x);
    point.y+=(id==22 ? .0006:-.0006)*uv.x;
    point.z-=(id==22 ? -.007:.007)*uv.x;
    color*=1.-.74*smoothstep(.38,.86,uv.y);
  } else if(id==26) {
    point.x*=1.+.225*uv.y;
    point.z-=.003*exp(-43.*uv.x*uv.x)*saturate(-uv.y);
    point.y-=.003*exp(-32.*uv.x*uv.x)*saturate(-uv.y);
  } else if(id==29) {
    point.y+=.004*uv.x*uv.x-.016*uv.z;
    color*=.89+.31*uv.x*uv.x;
  } else if(id==30) {
    // Sweep a shallow, grooved cross-section over the lip and around
    // the tip. Panting changes how far it extends, with a delayed curl.
    float u=.5+.5*uv.y;
    float t=view.eyeTime.w*tau/40.;
    float pant=.5+.5*sin(71.*t+.9*sin(17.*t));
    float reach=(.78+.17*pant+.05*view.gait.x)*(1.-.93*view.gesture.y);
    float curve=1.33*u;
    float wide=sqrt(saturate(1.-uv.y*uv.y));
    float x=uv.x/max(.0001,wide);
    float groove=exp(-106.*x*x)*(1.-smoothstep(.62,.95,u));
    float y=uv.z*.008-wide*(.004*groove+.004*x*x);
    point=float3(.021*uv.x+.006*u*u*sin(39.*t),
      -.068*u*u*reach+y*cos(curve),
      .071*sin(curve)*reach+y*sin(curve));
    normal=normalize(float3(uv.x*.54-.20*groove*sign(x),
      uv.z*cos(curve)-uv.y*sin(curve)*.34, uv.z*sin(curve)+uv.y*cos(curve)*.34));
    color=mix(float3(.46,.129,.15),float3(.935,.496,.495),smoothstep(.19,.82,u));
    color*=1.-.16*groove;
    color+=float3(.12,.078,.073)*exp(-45.*(abs(x)-.27)*(abs(x)-.27))*smoothstep(.46,.79,u);
  } else if(id==45) {
    point.y-=.017*uv.z;
    point.x*=1.-.27*uv.z;
    flow=float3(uv.x,.4,-1.);
    color=mix(float3(.97,.793,.589),color,smoothstep(.02,.84,uv.y));
  } else if(id==31) {
    point.xz*=1.+.49*uv.y*uv.y;
    normal=normalize(float3(uv.x,uv.y*.42,uv.z));
    color*=.83+.28*uv.y;
  }
  if(id>=10 && id<22 && (id-10)%3==0) {
    // Smooth the upper leg into the shoulder or hip.
    point.x*=1.-.145*uv.y;
    point.xz*=1.+.32*uv.y*uv.y;
    normal=normalize(float3(uv.x,.39*uv.y,uv.z));
    point.xz*=1.-.23*smoothstep(.02,.91,-uv.y);
    flow=float3(0,-1.,-.22);
    // Let the coat at the top of the limb follow the trunk's lighting.
    float3 flank=transpose(part.basis)*float3((id==10 || id==16) ? -1.:1.,-.18,0.);
    normal=normalize(mix(normal,flank,.64*smoothstep(-.35,.49,uv.y)));
    color*=.93+.055*uv.y;
    color=mix(color,float3(.965,.786,.547),.28-.21*uv.y);
  }
  if(id<3) {
    float bib=id==1 ? smoothstep(-.05,.96,uv.z-.64*uv.y) : smoothstep(.3,1.,-uv.y);
    color=mix(color,float3(.993,.87,.698),.79*bib);
    flow=id==1 ? float3(.28*uv.x,-1.,-.35) : float3(.14*uv.x,-.62-.5*bib,-1.);
  } else if(id>=10 && id<22 && (id-10)%3==1) {
    point.xz*=1.+.62*uv.y*uv.y+.08*uv.y;
    if(id>=16) point.z-=.037*(1.-uv.y*uv.y);
    normal=normalize(float3(uv.x,.24*uv.y,uv.z));
    color=mix(color,float3(.821,.594,.345),saturate(.58+.62*uv.y));
    flow=float3(.07*uv.x,-1.,-.15);
  }
  float3x3 facing=turnY(view.dog.z);
  float3 p=facing*(part.center+part.basis*point)+float3(view.dog.x,0,view.dog.y);
  float3 n=facing*part.basis*normal;
  float3 tangent=facing*part.basis*flow;
  tangent-=dot(n,tangent)*n;
  float3 light=normalize(float3(.79,.92,.35));
  float3 eye=normalize(view.eyeTime.xyz-p);
  float sun=dot(light,n);
  float rim=pow(1.-saturate(dot(eye,n)),3.)*saturate(sun+.26);
  float ao=.58+.42*smoothstep(.042,.29,p.y);
  color*=ao*(float3(.505,.49,.502)+float3(.498,.476,.442)*smoothstep(-.54,1.,sun));
  if(id<3) {
    float shadow=1.-smoothstep(.132,.34,distance(part.center+part.basis*point,puppyPatch(3,view).center));
    color*=1.-.235*shadow;
  }
  if(id==30) color*=1.15;
  if(id<22 || id==45) {
    color+=float3(.106,.092,.057)*rim;
    color+=float3(.034,.034,.038)*saturate(n.y);
    if(id==6 || id==7 || id==45) color*=1.-.37*smoothstep(.58,.98,uv.z)*saturate(uv.y+.51);
  } else if(id==22 || id==23) {
    float spec=pow(saturate(dot(n,normalize(eye+light))),48.);
    float iris=smoothstep(.44,.57,length(uv.xy))*(1.-smoothstep(.75,.92,length(uv.xy)));
    color*=.29+.48*iris;
    color+=float3(.305,.14,.05)*smoothstep(-.05,.58,-uv.y)*iris;
    color+=float3(.201,.239,.28)*smoothstep(.38,.9,n.y)+.95*spec;
  } else if(id==24 || id==25) color=float3(1.1);
  else if(id==26 || id==32) {
    color+=.29*pow(saturate(dot(n,normalize(eye+light))),21.);
    if(id==26) color+=.052*rand01(uint((uv.x+1.)*128.)+257*uint((uv.y+1.)*128.));
    color+=float3(.057,.071,.091)*saturate(n.y);
  }
  return {p,n,tangent,color};
}

vertex Sprig puppySkin(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]]) {
  uint id=i/24;
  float2 d=direction(tau*float(v/2)/32.);
  float a=tau*((float(i%24+(v&1))/24.)-.5)*.5;
  float3 uv=float3(cos(a)*d.x,sin(a),cos(a)*d.y);
  SurfacePoint point=puppySurface(id,uv,view);
  float3 color=point.color*(id<22 || id==45 ? .89:1.);
  return {view.vp*float4(point.position,1),color,float2(0),puppyMaterial};
}

vertex Sprig puppyFur(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]]) {
  uint patchID=i/coatCount, index=i%coatCount;
  FurRegion region=regions[patchID];
  uint id=region.patch;
  uint seed=(coat.firstSeed+i)*7;
  float2 cell=float2(index%coat.columns,index/coat.columns);
  float2 rootUV=coat.origin+(cell+float2(rand01(seed+1),rand01(seed+2)))*coat.spacing;
  float2 d=direction(rootUV.x)*sqrt(saturate(1.-rootUV.y*rootUV.y));
  float3 uv=float3(d.x,rootUV.y,d.y);
  SurfacePoint point=puppySurface(id,uv,view);
  float u=float(v/2)*coat.stepSize, side=(v&1) ? 1. : -1.;
  float3 n=point.normal;
  // Coherent locks live in rest space, so their patterns move with the skin.
  float lock=sin(uv.x*17.+uv.z*9.+sin(uv.y*11.))*cos(uv.z*16.-uv.y*9.);
  float curl=sin(uv.z*31.+4.*uv.x+2.6*lock);
  float3 tangent=point.comb;
  float3 binormal=cross(n,tangent);
  float3 noise=float3(rand01(seed+3),rand01(seed+4),rand01(seed+5))-.5;
  float3 comb=tangent*(1.+.21*lock)+binormal*region.clump*(.55*lock+.31*curl)+.18*noise;
  float guard=rand01(seed^0x951da531u)<region.guardFraction ? 1.:0.;
  float len=region.length*(.69+.55*rand01(seed+6))*(1.+.32*lock+.46*guard);
  if(id==3) len*=(1.-.72*smoothstep(.36,.88,uv.z))*(1.19-.26*uv.y);
  if(id==1) len*=.39+.61*smoothstep(.02,.32,abs(uv.y+.12));
  float3 drift=float3(.094,.052,.04)*sin(31.*view.eyeTime.w*tau/40.+uv.y*8.+uv.z*3.);
  float3 bend=comb*.34+drift+binormal*.32*region.clump*curl;
  float3 base=comb*(.55+coat.lean)+n*(region.loft+.17*guard);
  float3 delta=base+u*bend-u*u*coat.shortening*n;
  float3 fibre=normalize(base+2.*u*bend-3.*u*u*coat.shortening*n);
  float3 eye=normalize(view.eyeTime.xyz-point.position);
  float3 axis=normalize(cross(fibre,eye));
  float radius=coat.radius*(.95-.4*guard)*(1.-coat.taper*pow(u,coat.taperPower));
  float3 p=point.position+len*u*delta+side*radius*axis;

  // Occluded roots, broad fibre sheen and warm transmission at grazing angles.
  float3 light=normalize(float3(.79,.92,.35));
  float sun=dot(light,n);
  float h=dot(fibre,normalize(eye+light))-.11;
  float sheen=region.sheen*pow(saturate(1.-h*h),17.)*smoothstep(-.28,.87,sun);
  float edge=pow(1.-saturate(dot(n,eye)),3.)*saturate(sun+.43);
  float3 color=point.color*(.758+.142*rand01(seed+7)+.186*u+.069*lock);
  color+=float3(.174,.162,.148)*sheen*(.31+.69*u);
  color+=float3(.55,.375,.182)*region.transmission*edge*u;
  return {view.vp*float4(p,1),color,float2(side,u),puppyMaterial};
}

// A few stiff, long whiskers grow from the same moving muzzle surfaces.
// Keep them distinct from the soft coat and taper them to subpixel tips.
vertex Sprig puppyWhisker(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]]) {
  float side=(i&1) ? 1.:-1.;
  float x=.37+.15*float((i/2)%4);
  float y=.17-.23*float(i/8)+.065*rand01(30+i);
  float3 uv=float3(x*side,y,sqrt(1.-x*x-y*y));
  SurfacePoint root=puppySurface(6+(i&1),uv,view);
  float u=float(v/2)*.25;
  float3x3 facing=turnY(view.dog.z)*puppyPatch(3,view).basis;
  float3 reach=facing*float3(side*(.016+.023*rand01(i)),.031*y-.01*u,.026-.03*x);
  float3 axis=normalize(cross(reach,view.eyeTime.xyz-root.position));
  float width=mix(.00028,.000035,u);
  float3 p=root.position+u*reach+axis*((v&1) ? width:-width);
  float3 color=mix(root.color*.52,float3(.615,.542,.461),smoothstep(.02,.6,u));
  return {view.vp*float4(p,1),color,float2(0),puppyMaterial};
}
