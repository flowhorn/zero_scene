part of '../scene_metal.dart';

/// Static patch data (bounding sphere + four material parameters) and the
/// triangle strips emitted per patch at each detail level. The material
/// supplies foliageVertex, foliageFragment and a selector. The default
/// foliageBand returns one band or a negative number to skip the patch.
/// With [multiBand], foliageMask returns a bit per draw so a visible plant
/// can emit multiple kinds of geometry from one culling decision.
final class MetalMeshletFoliage {
  MetalMeshletFoliage({
    required this.patches,
    this.multiBand = false,
    required List<({int strips, int vertices})> bands,
  }) : bands = List.unmodifiable(bands) {
    if (patches.isEmpty ||
        patches.length % 8 != 0 ||
        patches.any((x) => !x.isFinite) ||
        (multiBand && bands.length > 32) ||
        bands.isEmpty) {
      throw ArgumentError('Expected finite foliage records and detail bands');
    }
    for (var i = 3; i < patches.length; i += 8) {
      if (patches[i] <= 0) throw ArgumentError('Invalid foliage radius');
    }
    for (final band in bands) {
      RangeError.checkValueInInterval(
        band.strips,
        1,
        (0xffffffff - 2 * bands.length) ~/ count,
      );
      RangeError.checkValueInInterval(band.vertices, 3, 0xffffffff);
    }
  }

  final bool multiBand;
  final Float32List patches;
  final List<({int strips, int vertices})> bands;
  int get count => patches.length ~/ 8;

  String get _source =>
      '''
${multiBand ? '#define FOLIAGE_MASK 1' : ''}
constant uint patchCount = ${count}u, bandCount = ${bands.length}u;
constant uint stripCount[] = {${bands.map((b) => '${b.strips}u').join(',')}};
'''
      r'''
struct FoliagePatch { float4 sphere, data; };
struct StripDraw { uint vertices; atomic_uint instances; uint start, base; };
#ifdef FOLIAGE_MASK
uint foliageMask(FoliagePatch patch,float distance,bool mirror);
#else
int foliageBand(FoliagePatch patch, float distance, bool mirror);
#endif
kernel void selectFoliage(constant Frame& frame [[buffer(1)]],
    device const FoliagePatch *patches [[buffer(3)]],
    device StripDraw *args [[buffer(4)]],device uint *ids [[buffer(5)]],
#ifdef HIZ
    device const float *pyramid [[buffer(6)]],
#endif
    uint i [[thread_position_in_grid]]) {
  if(i>=patchCount)return;
  bool mirror=args[0].base!=0;
  FoliagePatch p=patches[i];
  float4 c=p.sphere;
  if(mirror)c.y=-c.y;
  float d=distance(c.xyz,frame.eyeTime.xyz);
#ifdef FOLIAGE_MASK
  uint mask=foliageMask(p,d,mirror);
  if(!mask)return;
#else
  int band=foliageBand(p,d,mirror);
  if(band<0||uint(band)>=bandCount)return;
#endif
  for(uint j=0;j<6;j++){
    if(dot(frame.planes[j],float4(c.xyz,1)) < -c.w)return;
  }
#ifdef HIZ
  if(!mirror&&!passesDepth(c,frame,pyramid))return;
#endif
#ifdef FOLIAGE_MASK
  while(mask){
    uint band=ctz(mask);
    mask&=mask-1;
    if(band>=bandCount)break;
#endif
    uint strips=stripCount[band];
    uint dst=atomic_fetch_add_explicit(&args[band].instances,strips,memory_order_relaxed);
    ids[band*patchCount+dst/strips]=i;
#ifdef FOLIAGE_MASK
  }
#endif
}
''';
}

// Counts must start at zero for each view. The mirror and main draws have
// separate host-visible arguments, but can reuse the same GPU ID storage
// because the two render passes execute in order.
final class _FoliageFrame {
  _FoliageFrame(MetalMeshletRenderer renderer, MetalMeshletFoliage field)
    : ids = _Buffer(
        renderer._device,
        .devicePrivate,
        field.count * field.bands.length * 4,
      ),
      draws = [
        for (var view = 0; view < (renderer.planarReflection ? 2 : 1); view++)
          (
            _Buffer(renderer._device, .hostVisible, field.bands.length * 16),
            ByteData.sublistView(
              Uint32List.fromList([
                for (final (i, band) in field.bands.indexed) ...[
                  band.vertices,
                  0,
                  0,
                  2 * i + view,
                ],
              ]),
            ),
          ),
      ];

  final _Buffer ids;
  final List<(_Buffer, ByteData)> draws;

  void select(_ClusterFrame frame, bool mirror) {
    final r = frame.renderer;
    final (args, initial) = draws[mirror ? 1 : 0];
    args.overwrite(initial);
    final encoder = r._begin(frame)
      ..setComputePipelineState(r._foliageState)
      ..setBuffer(r._plants.native, offset: 0, index: 3)
      ..setBuffer(args.native, offset: 0, index: 4)
      ..setBuffer(ids.native, offset: 0, index: 5);
    if (frame.pyramid case final pyramid?) {
      encoder.setBuffer(pyramid.native, offset: 0, index: 6);
    }
    encoder
      ..dispatchThreadgroups(
        MTLSizeMake((r.foliage!.count + 63) ~/ 64, 1, 1),
        threadsPerThreadgroup: MTLSizeMake(64, 1, 1),
      )
      ..endEncoding();
  }

  void render(
    _ClusterFrame frame,
    MTLRenderCommandEncoder encoder,
    PixelFormat format,
    bool mirror,
  ) {
    final r = frame.renderer;
    final pipeline = r._foliagePipelines.putIfAbsent(format, () {
      final desc = MTLRenderPipelineDescriptor(
        vertexFunction: r._function('foliageVertex'),
        fragmentFunction: r._function('foliageFragment'),
        depthAttachmentPixelFormat: .depth32Float_stencil8,
        stencilAttachmentPixelFormat: .depth32Float_stencil8,
      );
      desc.colorAttachments[0].pixelFormat = format.metal.$1;
      return r._device.makeRenderPipelineState(descriptor: desc)!;
    });
    encoder
      ..setRenderPipelineState(pipeline)
      ..setDepthStencilState(r._depthState)
      ..setVertexBuffer(r._plants.native, offset: 0, index: 2)
      ..setVertexBuffer(ids.native, offset: 0, index: 3);
    for (var i = 0; i < r.foliage!.bands.length; i++) {
      encoder.drawPrimitivesWithIndirectBuffer(
        type: .triangleStrip,
        indirectBuffer: draws[mirror ? 1 : 0].$1.native,
        indirectBufferOffset: 16 * i,
      );
    }
  }
}
