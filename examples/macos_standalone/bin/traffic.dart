// Motion vectors are shared by the GPU and the offline bounds builder.
// The vehicles advance along Church and Liberty during the low camera pass.
const trafficMotion = [
  (-116.0, -21.5, 8.0, 20.0),
  (-104.0, -19.2, 9.0, 21.0),
  (-18.8, 75.2, 8.0, 17.4),
  (17.2, -68.8, 10.0, 20.0),
];

final trafficSource =
    '''
float3 pagePosition(float3 p,uint tag,float seconds) {
  uint path=(tag & 255u)>>4;
  if(path==0)return p;
  const float4 routes[]={${trafficMotion.map((r) => 'float4(${r.$1},${r.$2},${r.$3},${r.$4})').join(',')}};
  float4 route=routes[path-1];
  float travel=saturate((seconds-route.z)/(route.w-route.z));
  return p+float3(route.x,0,route.y)*travel;
}
''';
