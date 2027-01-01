// Motion vectors are shared by the GPU and the offline bounds builder.
// The vehicles advance along Church and Liberty during the low camera pass.
const flightSeconds = 40;
const riverSeconds = 8;
const ferryStart = 127.0, ferryLane = 650.0;
const trafficMotion = [
  (-116.0, -21.5, 8.0, 20.0),
  (-104.0, -19.2, 9.0, 21.0),
  (-18.8, 75.2, 8.0, 17.4),
  (17.2, -68.8, 10.0, 20.0),
  (560.0, 0.0, -30.0, 10.0),
];
const ferryRoute = 5;

/// How far along its route a vehicle is, from 0 to 1, as in the shader below.
/// [seconds] is the clock of the city camera.
double trafficProgress(int route, double seconds) {
  final (_, _, from, to) = trafficMotion[route - 1];
  final start = route == ferryRoute ? from : -riverSeconds;
  final clock = start + (seconds - start) % flightSeconds;
  return ((clock - from) / (to - from)).clamp(0.0, 1.0);
}

final trafficSource =
    '''
constant float flightDuration = $flightSeconds.;
constant uint ferryPath = ${ferryRoute}u;
float trafficProgress(uint path,float seconds) {
  const float4 routes[]={${trafficMotion.map((r) => 'float4(${r.$1},${r.$2},${r.$3},${r.$4})').join(',')}};
  float4 route=routes[path-1];
  // Reset each route while the camera faces away from it.
  float start=path==$ferryRoute ? route.z : -$riverSeconds.;
  float clock=start+fract((seconds-start)/$flightSeconds.)*$flightSeconds.;
  return saturate((clock-route.z)/(route.w-route.z));
}
float2 ferryCenter(float seconds){
  return float2($ferryStart+${trafficMotion.last.$1}*trafficProgress($ferryRoute,seconds),$ferryLane);
}
float3 pagePosition(float3 p,uint tag,float seconds) {
#ifdef PARK_WIND
  // Only the canopy flexes. Stay inside the baked 6 cm bounds margin.
  if((tag&15u)==8u)p.xz+=.045*windAt(p.xz,seconds);
#endif
  uint path=(tag & 255u)>>4;
  if(path==0)return p;
  if(path==$ferryRoute){
    float2 local=p.xz-float2($ferryStart,$ferryLane);
    p.xz=local+ferryCenter(seconds);
    p.y+=.14*sin(seconds*2.7)+.018*local.x*sin(seconds*2.1)+.026*local.y*cos(seconds*1.6);
    return p;
  }
  const float2 deltas[]={${trafficMotion.map((r) => 'float2(${r.$1},${r.$2})').join(',')}};
  p.xz+=deltas[path-1]*trafficProgress(path,seconds);
  return p;
}
''';
