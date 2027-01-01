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

// A pause in panting coincides with a head tilt and a small ear lift.
float listening(constant View& view,float t) {
  return view.gait.y*smoothstep(.04,.77,sin(t*16.+.21));
}

Patch puppyPatch(uint id,constant View& view) {
  float run=view.gait.x, step=view.dog.w, t=tau*view.eyeTime.w/40.;
  float turn=view.gait.z, jump=view.gait.w;
  float bow=view.gesture.x, sniff=view.gesture.y;
  float pant=.5+.5*sin(71.*t+.9*sin(17.*t));
  float listen=listening(view,t);
  float open=(1.-sniff)*(1.-.95*listen);
  float breath=.005*sin(t*21.)+.003*pant;
  float bounce=run*(.031-.017*cos(step*2.-.54))+.14*jump+breath;
  float rock=.031*run*cos(step-.23);
  float3 chest=float3(.053*turn,.296+bounce-rock-.138*bow-.08*sniff,.145+.04*bow);
  float3 rump=float3(-.022*turn,.288+bounce+rock+.022*bow,-.155+.025*run*cos(step));
  float3 honey=mix(coat.colorA,coat.colorB,.63);
  float3 pale=float3(.94,.797,.607), cream=float3(.986,.806,.565);
  float3x3 unit=float3x3(1.);
  if(id==0) return {mix(chest,rump,.5),float3(.106,.111,.267),turnY(atan2(chest.x-rump.x,chest.z-rump.z))*turnX(atan2(rump.y-chest.y,chest.z-rump.z)),honey};

  if(id==2) return {rump,float3(.097,.104,.104),unit,honey};

  // A soft inquisitive head tilt during rests. Keep the nose mostly in
  // the direction of travel when running.
  float2 toEye=view.eyeTime.xz-view.dog.xy;
  float eyeYaw=atan2(toEye.x,toEye.y)-view.dog.z;
  float look=atan2(sin(eyeYaw),cos(eyeYaw));
  float rest=view.gait.y*(1.-sniff);
  float yaw=mix(.41*turn+.073*sin(look),clamp(look,-1.29,1.29),rest)+.085*sin(17.*t)+.19*sniff*sin(43.*t)+.048*listen;
  float roll=.084*listen+rest*(.243*sin(t*19.)+.074*sin(t*33.))+.042*sin(step-.38)*run-.24*turn;
  float pitch=.047+.046*listen+.04*sin(29.*t)-.071*run*cos(step-.75)+sniff*(.89+.06*sin(110.*t))-.16*bow;
  float3x3 head=turnY(yaw)*turnZ(roll)*turnX(pitch);
  float3 neck=chest+float3(0,.089-.029*bow-.056*sniff,.045+.038*bow);
  float3 skull=neck+turnY(yaw)*float3(0,.083+.019*run*cos(step-.53)-.089*sniff,.069+.058*sniff+.033*run);
  if(id==1) {
    // The ruff bridges the sternum and the skull even when looking sideways.
    Patch ruff=limb(skull-head*float3(0,.028,.027),chest-float3(0,.026,0),.106,cream);
    ruff.radius.z*=1.08;
    return ruff;
  }
  if(id==3) return {skull,float3(.138,.128,.124),head,mix(honey,cream,.47)};
  if(id==4 || id==5) {
    float side=id==4 ? -1. : 1.;
    float flap=.088*listen*(1.+.38*side)+run*(.16+.21*cos(step*2.-1.7+side*.4)+.17*jump)+.045*sin(t*25.+side);
    float3x3 ear=head*turnZ(side*(.15+flap+.09*bow))*turnX(.11+.27*run+.10*run*sin(step)-.51*sniff);
    float3 hinge=skull+head*float3(side*.106,.061,-.012);
    return {hinge+ear*float3(0,-.081,0),float3(.039,.106,.075),ear,coat.colorA};
  }
  if(id==6 || id==7) return {skull+head*float3(id==6 ? -.017:.017,-.052,.114),
    float3(.055,.035,.065),head,pale};
  if(id==8) return {skull+head*float3(0,-.089-(.013+.009*pant)*open,.102+.004*open),float3(.057,.021,.063),head,cream};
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
    float3 joint=(front ? chest:rump)+float3(.056*side,side*.018*turn,front ? .006:-.004);
    float4 foot=view.paw[leg];
    float3 paw=foot.xyz+float3(0,.152*jump,(front ? .066:-.05)*jump);
    float3x3 wrist=turnX(foot.w+.30*jump);
    float3 toJoint=joint-paw;
    float3 outward=normalize(float3(0,-toJoint.z,toJoint.y));
    float flex=sqrt(max(.00025,.151*.151-.25*dot(toJoint,toJoint)));
    float3 knee=mix(joint,paw,.5)+outward*(front ? -.68:.84)*flex+float3(side*.01,0,0);
    if(id>=33) return {paw+wrist*float3((float(index%3)-1.)*.022,-.009,.033),
      float3(.018,.021,.021),wrist,pale};
    if(index%3==0) return limb(joint,knee,front ? .044:.058,honey);
    if(index%3==1) return limb(knee,paw,front ? .033:.031,cream);
    return {paw,float3(.046,.036,.056),wrist,pale};
  }

  if(id==22 || id==23 || id==24 || id==25) {
    float side=(id&1) ? 1. : -1.;
    float blink=smoothstep(.992,1.,cos(t*13.+.6));
    float3 eye=skull+head*float3(side*.056,.014,.109);
    return {eye,float3(.023,.0215*(1.-.96*blink),.012),head,float3(.092,.048,.032)};
  }
  if(id==26) return {skull+head*float3(0,-.029,.178),float3(.034,.024,.021),head,float3(.092,.066,.059)};
  if(id==27 || id==28) return {skull+head*float3(id==27 ? -.016:.016,-.029,.196),
    float3(.008,.0062,.004),head*turnZ(id==27 ? .47:-.47),float3(.019,.012,.014)};
  if(id==29) return {skull+head*float3(0,-.073-.003*open,.10),float3(.065,.019+(.013+.005*pant)*open,.064),head,float3(.14,.035,.038)};
  if(id==30) return {skull+head*float3(.002,-.081,.094+.054*open),float3(.028,.008,.095),
    head*turnZ(.12+.053*sin(27.*t)),float3(.909,.386,.421)};
  if(id==31 || id==32) {
    float3x3 collar=turnY(yaw*.72)*turnX(.49+.76*sniff);
    float3 center=neck+turnY(yaw)*float3(0,-.004,.003);
    if(id==31) return {center,float3(.12,.018,.127),collar,float3(.019,.486,.508)};
    return {center+collar*float3(0,-.018,.126),float3(.015,.016,.005),
            collar*turnX(-.16),float3(1.18,.69,.122)};
  }
  // Bridge of the nose.
  return {skull+head*float3(0,-.038,.105),float3(.071,.044,.072),head,cream};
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
    point.xz*=1.-.082*uv.y-.12*exp(-22.*(uv.y-.12)*(uv.y-.12));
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
    // A broad skull narrows at the temples and flows into the nose bridge.
    point.x*=1.-.043*uv.y-.036*exp(-23.*uv.y*uv.y);
    float2 face=float2(abs(uv.x),uv.y);
    float socket=length((face-float2(.433,.138))*float2(1.,.98));
    float brow=length((face-float2(.391,.356))*float2(.7,1.));
    float mask=smoothstep(.35,.8,uv.z);
    point.z+=mask*(.008*exp(-47.*brow*brow)-.008*exp(-47.*socket*socket));
    normal=normalize(normal+float3(0,mask*(.25*exp(-34.*socket*socket)-.23*exp(-26.*brow*brow)),0));
    point.y-=.004*smoothstep(.15,.55,uv.y)*saturate(uv.z);
    float blaze=1.-smoothstep(.055,.29,abs(uv.x+.025*sin(uv.y*6.))+.16*uv.y);
    color=mix(color,float3(.99,.88,.69),blaze*.74*smoothstep(.35,.76,uv.z));
    color*=1.-.47*smoothstep(.63,.93,abs(uv.x));

    color*=1.-.64*(1.-smoothstep(.113,.282,socket))*saturate(uv.z*2.);
    color=mix(color,float3(1.07,.919,.725),.97*(1.-smoothstep(.053,.19,brow))*mask);
    float cheek=length((face-float2(.56,-.32))*float2(1.,.89));
    color=mix(color,float3(1.,.865,.657),.92*(1.-smoothstep(.04,.495,cheek))*mask);
    point.z+=mask*(.022*exp(-14.*cheek*cheek)+.019*exp(-19.*uv.x*uv.x-8.*(uv.y+.26)*(uv.y+.26)));
    normal=normalize(normal+float3(0,.19*mask*exp(-13.*cheek*cheek),0));
    flow=float3(1.2*uv.x,1.52*uv.y-.16,-.95);
  } else if(id==4 || id==5) {
    point.x*=1.+.26*uv.y;
    point.z*=1.+.33*uv.y;
    point.z-=.015*uv.y*uv.y;
    point.x+=.006*sin(uv.z*5.+uv.y*2.);
    normal=normalize(normal+float3(0,0,-.33*cos(uv.z*5.+uv.y*2.)));
    point.x+=(id==4 ? -1.:1.)*.007*(1.-uv.y*uv.y);
    color=mix(color,coat.colorB,.23+.165*uv.y);
    flow=float3(.15*uv.x,-1.23,.23*uv.z+.15*sin(uv.y*5.+uv.z*9.));
    color*=.94+.08*sin(uv.z*6.+uv.y*1.6);
    color*=1.-.19*smoothstep(.22,.93,-uv.y);
  } else if(id==6 || id==7) {
    point.x*=1.-.236*uv.z;
    point.y-=.004*uv.z;
    color=mix(color,float3(1.,.888,.693),.64);
    point.z-=.006*uv.y;
    normal=normalize(normal+float3(0,.29*uv.z,0));
    point.y+=.003*uv.x*uv.x;
    color*=1.-.24*smoothstep(.45,.95,-uv.y);
    point.y-=.002*uv.z;
    flow=float3(uv.x,-.54,-.67);
    color=mix(color,float3(.983,.835,.638),smoothstep(.0,.84,uv.y));
    color*=1.-.31*smoothstep(.42,.97,-uv.y);
  } else if(id==24 || id==25) {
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
  } else if(id==29) {
    point.y+=.014*uv.x*uv.x-.013*uv.z;
    point.y-=.008*smoothstep(.35,.91,-uv.z);
    point.x*=1.-.18*abs(uv.y);
    point.y-=.004*smoothstep(.28,.92,uv.z);
    point.x*=1.-.25*uv.z;
    color*=.89+.31*uv.x*uv.x;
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
  } else if(id==45) {
    point.y-=.015*uv.z;
    point.x*=1.-.39*uv.z;
    flow=float3(uv.x,.4,-1.);
    color=mix(float3(1.,.885,.71),color,smoothstep(.07,.93,uv.y));
  } else if(id==31) {
    point.xz*=1.+.49*uv.y*uv.y;
    normal=normalize(float3(uv.x,uv.y*.42,uv.z));
    color*=.83+.28*uv.y;
  }
  if(id>=10 && id<22 && (id-10)%3==0) {
    // Smooth the upper leg into the shoulder or hip.
    point.x*=1.-.12*uv.y;
    point.xz*=1.+.32*uv.y*uv.y;
    normal=normalize(float3(uv.x,.39*uv.y,uv.z));
    point.xz*=1.-.22*smoothstep(.02,.91,-uv.y);
    flow=float3(0,-1.,-.22);
    // Let the coat at the top of the limb follow the trunk's lighting.
    float3 flank=transpose(part.basis)*float3((id==10 || id==16) ? -1.:1.,-.18,0.);
    normal=normalize(mix(normal,flank,.64*smoothstep(-.35,.49,uv.y)));
    color*=.924+.026*uv.y;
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
  // Skin in dog space. Each joint transforms the same rest vertex about
  // its bind pivot. Weighting happens before attaching the coat.
  float3 local=part.center+part.basis*point;
  float3x3 frame=part.basis;
  if(id==0) {
    // A soft spine between the pelvis and shoulder girdle. Preserve the
    // length of the back in a play bow and let the shoulders counter-roll.
    float3 pelvis=puppyPatch(2,view).center;
    float3 shoulders=2.*part.center-pelvis;
    float roll=.115*view.gait.x*sin(view.dog.w-.28);
    float bend=.22*view.gait.z;
    float3x3 hip=part.basis*turnY(-bend)*turnZ(-roll);
    float3x3 chest=part.basis*turnY(bend)*turnZ(roll);
    float w=smoothstep(-.154,.154,point.z);
    local=mix(pelvis+hip*(point+float3(0,.004,.15)),
              shoulders+chest*(point-float3(0,.004,.15)),w);
    frame=hip*(1.-w)+chest*w;
  } else if(id==4 || id==5) {
    // The top follows the skull. The lower ear swings about its hinge,
    // with an additional delayed bend in the last third.
    Patch skull=puppyPatch(3,view);
    float side=id==4 ? -1.:1.;
    float3 hinge=skull.center+skull.basis*float3(side*.106,.061,-.012);
    float3x3 base=skull.basis*turnZ(.12*side);
    float w=smoothstep(-.66,.47,-uv.y);
    frame=base*(1.-w)+part.basis*w;
    float bend=.19*view.gait.x*cos(2.*view.dog.w-2.35+side*.4);
    float3x3 tip=part.basis*turnX(bend);
    float f=smoothstep(.15,.95,-uv.y);
    local=mix(hinge+frame*(point-float3(0,.081,0)),
              part.center+tip*point,f);
    frame=frame*(1.-f)+tip*f;
  } else if(id>=10 && id<22 && (id-10)%3==0) {
    // Let the shoulder and thigh merge into the moving trunk.
    Patch spine=puppyPatch(0,view);
    float w=.56*smoothstep(-.22,.84,uv.y);
    float3 pivot=float3(0,part.radius.y*.73,0);
    frame=part.basis*(1.-w)+spine.basis*w;
    local=part.center+part.basis*pivot+frame*(point-pivot);
  }
  float3x3 facing=turnY(view.dog.z);
  float3 p=facing*local+float3(view.dog.x,0,view.dog.y);
  float3 n=normalize(facing*frame*normal);
  float3 tangent=facing*frame*flow;
  tangent-=dot(n,tangent)*n;
  float3 light=normalize(float3(.79,.92,.35));
  float3 eye=normalize(view.eyeTime.xyz-p);
  float sun=dot(light,n);
  float rim=pow(1.-saturate(dot(eye,n)),3.)*saturate(sun+.26);
  float ao=.58+.42*smoothstep(.042,.29,p.y);
  color*=ao*(float3(.503,.487,.491)+float3(.529,.504,.459)*smoothstep(-.54,1.,sun));
  if(id<3) {
    float shadow=1.-smoothstep(.132,.34,distance(local,puppyPatch(3,view).center));
    color*=1.-.235*shadow;
  }
  if(id==30) color*=1.15;
  if(id<22 || id==45) {
    color+=float3(.106,.092,.057)*rim;
    color+=float3(.034,.034,.038)*saturate(n.y);
    if(id==6 || id==7 || id==45) color*=1.-.32*smoothstep(.58,.98,uv.z)*saturate(uv.y+.51);
  } else if(id==22 || id==23) {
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
  return {p,n,tangent,color};
}

// The skin strip and all attached roots address the same 32 x 25 grid.
// The seam is shared. Only the nose bridge has a non-contiguous patch ID.
float3 patchUV(uint i) {
  float2 d=direction(tau*float(i%32)/32.);
  float a=tau*(float(i/32)/24.-.5)*.5;
  return float3(cos(a)*d.x,sin(a),cos(a)*d.y);
}

kernel void skinPuppy(uint i [[thread_position_in_grid]],
                      constant View& view [[buffer(0)]],
                      device SurfacePoint* skin [[buffer(1)]]) {
  uint patch=i/800;
  skin[i]=puppySurface(patch==22 ? 45:patch,patchUV(i%800),view);
}

struct Root {
  uint indices;
  packed_float3 weights, rest, first, second, tip;
};
static_assert(sizeof(Root)==64 && sizeof(SurfacePoint)==64, "Unexpected skin layout");

uint patchBase(uint id) { return (id==45 ? 22:id)*800; }

SurfacePoint attachRoot(uint id,device const SurfacePoint* skin,Root root,thread float3& lockOffset) {
  uint base=patchBase(id);
  uint i=root.indices;
  SurfacePoint a=skin[base+(i&1023)], b=skin[base+((i>>10)&1023)], c=skin[base+(i>>20)];
  float3 w=root.weights;
  float3 n=normalize(float3x3(a.normal,b.normal,c.normal)*w);
  float3 comb=float3x3(a.comb,b.comb,c.comb)*w;
  float3 position=float3x3(a.position,b.position,c.position)*w;
  // Neighbours share a stable mesh corner as a small clump centre. Its
  // offset is tangent to the skin, so a lock cannot pull roots inward.
  float3 centre=w.x>=max(w.y,w.z) ? a.position : (w.y>w.z ? b.position : c.position);
  lockOffset=centre-position;
  lockOffset-=n*dot(n,lockOffset);
  return {position,n,
          comb-n*dot(n,comb),float3x3(a.color,b.color,c.color)*w};
}

vertex Sprig puppySkin(uint v [[vertex_id]],uint i [[instance_id]],
                       constant View& view [[buffer(0)]],device const SurfacePoint* skin [[buffer(1)]]) {
  uint id=i/24;
  uint j=(i%24+(v&1))*32+(v/2)%32;
  bool coated=id<22 || id==45;
  float3 uv=patchUV(j);
  // Lids are rings. Preserve the angle at both rims even at the poles.
  if(id==24 || id==25) uv.xz=direction(tau*float(j%32)/32.);
  SurfacePoint point=coated ? skin[patchBase(id)+j] : puppySurface(id,uv,view);
  float3 color=point.color*(coated ? .883:1.);
  return {view.vp*float4(point.position,1),color,float2(0),puppyMaterial};
}

vertex Sprig puppyFur(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]],
                      device const SurfacePoint* skin [[buffer(1)]],device const Root* roots [[buffer(2)]]) {
  FurRegion region=regions[i/coatCount];
  uint id=region.patch;
  uint seed=(coat.firstSeed+i)*7;
  Root root=roots[i];
  float3 uv=root.rest;
  float3 lockOffset;
  SurfacePoint point=attachRoot(id,skin,root,lockOffset);
  float u=float(v/2)*coat.stepSize, side=(v&1) ? 1. : -1.;
  float3 n=point.normal;
  // Rest-space variation follows the skin through every pose.
  float lock=sin(uv.x*17.+uv.z*9.+sin(uv.y*11.))*cos(uv.z*16.-uv.y*9.);
  float curl=sin(uv.z*31.+4.*uv.x+2.6*lock);
  float3 tangent=point.comb;
  float3 binormal=cross(n,tangent);
  float3 noise=float3(rand01(seed+3),rand01(seed+4),rand01(seed+5))-.5;
  float3 comb=tangent*(1.+.14*lock)+binormal*region.clump*(.34*lock+.22*curl)+.15*noise;
  bool soft=region.undercoat!=0;
  float guard=!soft && rand01(seed^0x951da531u)<region.guardFraction ? 1.:0.;
  float len=region.length*(.69+.55*rand01(seed+6))*(1.+.32*lock+.46*guard);
  if(id==3) {
    float brow=exp(-66.*(abs(uv.x)-.44)*(abs(uv.x)-.44)-48.*(uv.y-.325)*(uv.y-.325))*saturate(uv.z);
    len*=(1.-.67*smoothstep(.36,.88,uv.z))*(1.28-.22*uv.y)+.22*brow;
    comb.y-=.29*brow;
  }
  if(id==1) len*=.39+.61*smoothstep(.02,.32,abs(uv.y-.12));
  float3 drift=float3(.094,.052,.04)*sin(31.*view.eyeTime.w*tau/40.+uv.y*8.+uv.z*3.);
  // Transport the authored cubic into the deformed comb frame. The
  // derivative supplies the ribbon orientation and anisotropic highlight.
  float3x3 basis=float3x3(comb*(.83+coat.lean),n*(.5+region.loft),binormal);
  float3 first=basis*float3(root.first);
  float3 second=basis*float3(root.second);
  float3 tip=basis*float3(root.tip);
  float wave=sin(uv.z*22.+uv.y*4.+.9*curl);
  float3 extra=drift+binormal*.25*region.clump*curl+n*.13*guard;
  if(id==4 || id==5 || id==1 || id==9) {
    second+=binormal*.29*wave;
    tip+=binormal*.18*wave+n*(.07*curl+.05*lock);
    len*=1.11;
  }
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
    float pull=region.clump*(.66-.46*guard)/max(len,2.1*length(lockOffset));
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
  float sheen=region.sheen*pow(saturate(1.-h*h),17.)*smoothstep(-.28,.87,sun);
  float edge=pow(1.-saturate(dot(n,eye)),3.)*saturate(sun+.43);
  float3 color=point.color*(.717+.184*rand01(seed+7)+.21*u+.088*lock);
  if(soft) {
    color*=float3(.952,.935,.912);
    sheen*=.24;
  }
  color+=float3(.046,.036,.023)*guard*u;
  if(id==4 || id==5) color*=.956+.104*wave;
  color+=float3(.16,.149,.126)*sheen*(.31+.69*u);
  color+=float3(.55,.375,.182)*region.transmission*edge*u;
  return {view.vp*float4(p,1),color,float2(side,u),puppyMaterial};
}

// A few stiff, long whiskers grow from the same moving muzzle surfaces.
// Keep them distinct from the soft coat and taper them to subpixel tips.
vertex Sprig puppyWhisker(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]],
                          device const SurfacePoint* skin [[buffer(1)]],device const Root* roots [[buffer(2)]]) {
  float side=(i&1) ? 1.:-1.;
  float x=.37+.15*float((i/2)%4);
  float y=.17-.23*float(i/8)+.065*rand01(30+i);
  float3 unused;
  SurfacePoint root=attachRoot(6+(i&1),skin,roots[whiskerOffset+i],unused);
  float u=float(v/2)*.25;
  float3x3 facing=turnY(view.dog.z)*puppyPatch(3,view).basis;
  float3 reach=facing*float3(side*(.016+.023*rand01(i)),.031*y-.01*u,.026-.03*x);
  float3 axis=normalize(cross(reach,view.eyeTime.xyz-root.position));
  float width=mix(.00028,.000035,u);
  float3 p=root.position+u*reach+axis*((v&1) ? width:-width);
  float3 color=mix(root.color*.52,float3(.615,.542,.461),smoothstep(.02,.6,u));
  return {view.vp*float4(p,1),color,float2(0),puppyMaterial};
}
