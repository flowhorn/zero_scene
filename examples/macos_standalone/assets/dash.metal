// Dash uses Scene's skeleton and weights. The pose arrives as three rows per
// joint after the park's constants.
struct DashView { View park; float4 joints[105]; };
struct DashVertex { float4 positionU, normalV, joints, weights; };
struct DashPoint { float4 positionU, normalV; };

kernel void skinDash(uint i [[thread_position_in_grid]],
                     constant DashView& view [[buffer(0)]],
                     device DashPoint* skin [[buffer(1)]],
                     device const DashVertex* rest [[buffer(2)]]) {
  DashVertex in = rest[i];
  float4 rows[3] = {0.,0.,0.};
  for (uint j = 0; j < 4; j++) {
    uint joint = 3*uint(in.joints[j]);
    for (uint row = 0; row < 3; row++) rows[row] += in.weights[j]*view.joints[joint+row];
  }
  float4 p = float4(in.positionU.xyz,1);
  float3 n = in.normalV.xyz;
  skin[i] = {
    float4(dot(rows[0],p),dot(rows[1],p),dot(rows[2],p),in.positionU.w),
    float4(normalize(float3(dot(rows[0].xyz,n),dot(rows[1].xyz,n),dot(rows[2].xyz,n))),in.normalV.w)
  };
}

// One instance per triangle. Indices follow the vertices in the same buffer.
vertex Sprig dashSkin(uint v [[vertex_id]],uint i [[instance_id]],
                      constant View& view [[buffer(0)]],
                      device const DashPoint* skin [[buffer(1)]],
                      device const DashVertex* rest [[buffer(2)]]) {
  device const uint* indices = (device const uint*)(rest+dashVertices);
  DashPoint point = skin[indices[3*i+v]];
  float3 p = point.positionU.xyz, n = point.normalV.xyz;
  float3 eye = normalize(view.eyeTime.xyz-p);
  float sun = dot(n,normalize(float3(.79,.92,.35)));
  float lit = smoothstep(-.35,1.,sun)*mix(.74,1.,dapples(p.xz,view.eyeTime.w*tau/40.));
  // Green light from the lawn below, and shade close to the ground.
  float3 light = mix(float3(.40,.47,.36),float3(.56,.62,.72),.5+.5*n.y)
               + float3(.66,.59,.47)*lit;
  light *= .62+.38*smoothstep(.0,.2,p.y-parkGround(p.xz));
  light += float3(.20,.18,.13)*pow(1.-saturate(dot(eye,n)),3.)*saturate(sun+.4);
  return {view.vp*float4(p,1),light,float2(point.positionU.w,point.normalV.w),dashMaterial};
}

// The ground under the grass, visible where Dash has worn it away.
vertex Sprig soil(uint v [[vertex_id]],uint i [[instance_id]],constant View& view [[buffer(0)]]) {
  float2 p = float2(-4.5,-7.5)+float2(float(v/2)/128.,float(i+(v&1))/112.)*float2(9.,9.);
  float e = .02;
  float2 slope = float2(parkGround(p-float2(e,0))-parkGround(p+float2(e,0)),
                        parkGround(p-float2(0,e))-parkGround(p+float2(0,e)))/(2.*e);
  float3 n = normalize(float3(slope.x,1,slope.y));
  float sun = saturate(dot(n,normalize(float3(.79,.72,.35))));
  float3 light = float3(.45,.50,.56)+float3(1.,.90,.70)*sun*mix(.35,1.,dapples(p,view.eyeTime.w*tau/40.));
  // Two soft contact shadows would need the feet. One blob under the body,
  // shifted away from the sun, matches the one on the grass.
  float2 offset = p-view.dog.xy+float2(.07,.03);
  light *= 1.-.5*(1.-smoothstep(.05,.27,length(offset)));
  return {view.vp*float4(p.x,parkGround(p),p.y,1),light,p,soilMaterial};
}
