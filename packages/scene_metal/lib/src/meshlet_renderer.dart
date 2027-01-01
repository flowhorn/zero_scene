part of '../scene_metal.dart';

/// Camera matrix uses the same -w..w clip depth as vector_math. The backend
/// uses reversed depth for Metal after extracting the six normalized culling planes.
final class MeshletCamera {
  const MeshletCamera({
    required this.viewProjection,
    required this.eye,
    required this.seconds,
  });
  final Matrix4 viewProjection;
  final Vector3 eye;
  final double seconds;

  void _write(Float32List data, MetalMeshletRenderer renderer) {
    final matrix = Matrix4.copy(viewProjection);
    final f = Frustum.matrix(matrix);
    matrix.setRow(2, (matrix.getRow(3) - matrix.getRow(2)) * .5);
    data.setAll(0, matrix.storage);
    var at = 16;
    for (final plane in [
      f.plane0,
      f.plane1,
      f.plane2,
      f.plane3,
      f.plane4,
      f.plane5,
    ]) {
      data.setAll(at, plane.normal.storage);
      data[at + 3] = plane.constant;
      at += 4;
    }
    data.setAll(40, eye.storage);
    data[43] = seconds;
    Uint32List.view(data.buffer)
      ..[44] = renderer.instanceCount
      ..[45] = renderer.clusterCount
      ..[46] = (renderer.direct ? 1 : 0) | (renderer.planarReflection ? 2 : 0);
    data[47] = renderer.width / renderer.height;
  }
}

/// Instanced ground patches. Each selection returns packed float4 records
/// consumed by terrainVertex at buffer 0. The height atlas is borrowed at
/// vertex texture 1. Paged geometry accesses it through scene table ID 5.
final class MetalMeshletTerrain {
  const MetalMeshletTerrain({
    required this.heights,
    required this.maxPatches,
    required this.verticesPerPatch,
    required this.select,
  });
  final Texture heights;
  final int maxPatches, verticesPerPatch;
  final Float32List Function(MeshletCamera camera) select;
}

/// One resident immutable scene, one compiled plan, and a bounded pool of
/// per-submission scratch sets. Use a separate renderer per target size.
/// [direct] draws the same geometry in a single unculled instanced draw.
final class MetalMeshletRenderer {
  MetalMeshletRenderer(
    this.backend,
    MeshletScene scene, {
    required this.width,
    required this.height,
    this.direct = false,
    this.planarReflection = false,
    this.surfaceVertices = 0,
    this.terrain,
    this.foliage,
    this.hiZ = false,
    MetalMeshletPages? pages,
    // Optional Metal function float3 pagePosition(float3, uint, float).
    // Cluster bounds must enclose all positions over the full animation.
    String? pageVertexSource,
    List<Texture> materialTextures = const [],
    this.framesInFlight = 3,
    String? materialSource,
  }) : materialTextures = List.unmodifiable(materialTextures),
       instanceCount = scene.count,
       clusterCount = scene.geometry.clusters.length,
       indexCount = scene.geometry.indices.length {
    RangeError.checkValueInInterval(framesInFlight, 1, 3, 'framesInFlight');
    if (pageVertexSource != null && pages == null) {
      throw ArgumentError('Page vertex animation requires paged geometry');
    }
    if (pages != null && (direct || !identical(pages.scene, scene))) {
      throw ArgumentError(
        'Streamed geometry needs the matching indirect scene',
      );
    }
    if (hiZ && (pages == null || clusterCount != 1)) {
      throw ArgumentError('Hi-Z requires one paged triangle cluster');
    }
    if (foliage case final field?) {
      if (terrain == null ||
          materialSource == null ||
          field.count > _maxGroups * 64 ||
          field.count * field.bands.length * 4 > _device.maxBufferLength ||
          field.patches.lengthInBytes > _device.maxBufferLength) {
        throw ArgumentError('Invalid terrain foliage pipeline');
      }
    }
    if (terrain case final ground?) {
      if (ground.maxPatches < 1 ||
          ground.verticesPerPatch < 3 ||
          materialSource == null) {
        throw ArgumentError('Invalid terrain pipeline');
      }
    }
    for (final texture in [...materialTextures, ?terrain?.heights]) {
      if (texture is! _Texture ||
          texture.context != backend._context ||
          !texture.enableShaderReadUsage ||
          !texture.isValid) {
        throw ArgumentError('Expected a readable Metal texture');
      }
    }
    if (width < 1 || height < 1) {
      throw ArgumentError('Expected positive dimensions');
    }
    if (!direct && !backend.supportsIndexedMultiDraw) {
      throw UnsupportedError('Meshlet culling needs Metal ICB support');
    }
    if (instanceCount > _maxGroups * 64 ||
        clusterCount > _maxGroups ||
        scene.candidates > 0xffffffff ||
        indexCount > 0xffffffff) {
      throw ArgumentError('Meshlet workload exceeds dispatch or draw limits');
    }
    _plan = _compile(pages != null);
    if (_plan.bufferSizes.any((size) => size > _device.maxBufferLength)) {
      throw ArgumentError('Meshlet scratch allocation exceeds device limit');
    }
    final selection = pages?.lod;
    final gpu = selection?.gpu;
    final defines = StringBuffer();
    if (gpu != null) {
      defines
        ..writeln('#define GPU_LOD 1')
        ..writeln('#define LOD_COUNT ${selection!.count}u')
        ..writeln('#define LOD_THRESHOLD ${gpu.threshold}f')
        ..writeln('#define LOD_BLEND ${gpu.blend}f')
        ..writeln('#define LOD_HYSTERESIS ${gpu.hysteresis}f');
    }
    if (hiZ) {
      defines
        ..writeln('#define HIZ 1')
        ..writeln('#define HIZ_WIDTH ${width}u')
        ..writeln('#define HIZ_HEIGHT ${height}u');
    }
    _library =
        _device.makeLibrary(
          source:
              '$defines'
              '${pages == null ? "" : "#define PAGED_GEOMETRY 1\n"}'
              '${pages?.pinDetail == true ? "#define PIN_DETAIL 1\n" : ""}'
              '${pages?.lod == null ? "" : "#define SCREEN_LOD 1\n"}'
              '${terrain == null ? "" : "#define TERRAIN 1\n"}'
              '${pageVertexSource == null ? "" : "#define ANIMATE_PAGES 1\n"}'
              '$_meshletSource\n${foliage?._source ?? ""}\n${pageVertexSource ?? ""}\n${materialSource ?? _defaultMeshletMaterial}',
        ) ??
        (throw StateError('Cannot compile meshlet shaders'));
    final transform = _function('animateScene');
    _animateState = _compute(transform);
    if (!direct) {
      _resetState = _compute(_function('resetClusters'));
      _compactState = _compute(_function('compactClusters'));
    }
    _depthState = _device.makeDepthStencilState(
      descriptor: MTLDepthStencilDescriptor(
        isDepthWriteEnabled: true,
        depthCompareFunction: .greater,
      ),
    )!;
    try {
      _indices = _upload(scene.geometry.indices);
      if (foliage case final field?) {
        _plants = _upload(field.patches);
        _foliageState = _compute(_function('selectFoliage'));
      }
      if (gpu != null) {
        _selectState = _compute(_function('selectBuildingLod'));
        _spheres = _upload(gpu.spheres);
        _history = _upload(
          Float32List(selection!.count)..fillRange(0, selection.count, -1),
        );
      }
      if (hiZ) {
        _occluder = _device.makeRenderPipelineState(
          descriptor: MTLRenderPipelineDescriptor(
            vertexFunction: _function('occluderVertex'),
            depthAttachmentPixelFormat: .depth32Float_stencil8,
          ),
        )!;
        _reduceState = _compute(_function('reduceDepth'));
        _occlusionState = _compute(_function('occludeClusters'));
        _levels = _upload(Uint32List.fromList(_blocks));
      }
      if (pages != null) _pool = _PagePool(pages, this);
      if (pages?.lod case final lod?) _groups = _upload(lod.groups);
      if (materialTextures.isNotEmpty) {
        final encoder = _function(
          'meshFragment',
        ).makeArgumentEncoder(bufferIndex: 2);
        final table = _Buffer(_device, .hostVisible, encoder.encodedLength);
        _buffers.add(table);
        _textures = table;
        encoder.setArgumentBuffer(table.native, offset: 0);
        for (final (i, texture) in materialTextures.indexed) {
          encoder.setTexture((texture as _Texture).native, index: i);
        }
      }
      _table = _MetalSceneTable(this, transform, [
        scene.geometry.positions,
        scene.instances,
        scene.geometry.packBounds(),
        scene.materials,
        scene.attributes,
      ]);
    } catch (_) {
      dispose();
      rethrow;
    }
  }

  final MetalBackend backend;
  final int width,
      height,
      instanceCount,
      clusterCount,
      indexCount,
      framesInFlight;
  final bool direct;

  /// Mirror the scene at y=0 and expose the result to the background shader.
  final bool planarReflection;

  /// Borrowed textures in fragment argument buffer 2. Texture 0 holds the reflection.
  final List<Texture> materialTextures;
  _Buffer? _textures;
  _PagePool? _pool;
  _Buffer? _groups, _spheres, _history;
  late final MTLComputePipelineState _selectState;

  /// Current-view Hi-Z for opaque, static paged buildings (surface tags 0–5).
  /// The reflected view uses its original, independently valid list.
  final bool hiZ;
  static const _blocks = [4, 16, 64, 256];
  late final MTLRenderPipelineState _occluder;
  late final MTLComputePipelineState _reduceState, _occlusionState;
  late final _Buffer _levels;
  late final GraphResource _mainIDs, _mainDraw;
  int get _pyramidBytes =>
      4 *
      _blocks.fold<int>(
        0,
        (n, b) => n + ((width + b - 1) ~/ b) * ((height + b - 1) ~/ b),
      );
  final MetalMeshletTerrain? terrain;
  final MetalMeshletFoliage? foliage;
  late final _Buffer _plants;
  late final MTLComputePipelineState _foliageState;
  final _foliagePipelines = <PixelFormat, MTLRenderPipelineState>{};
  final _terrains = <PixelFormat, MTLRenderPipelineState>{};
  int get residentPages => _pool?._fixed?.length ?? _pool?._slots.length ?? 0;
  int get pageUploads => _pool?.uploads ?? 0;
  int get pageEvictions => _pool?.evictions ?? 0;
  Future<void> waitForPages() async {
    await _pool?.settle();
  }

  static const frameBytes = 192;
  MTLDevice get _device => backend._context.device;
  final _buffers = <_Buffer>[];
  final _frames = <_ClusterFrame>[];
  late final _Buffer _indices;
  late final _MetalSceneTable _table;
  late final MTLLibrary _library;
  late final MTLComputePipelineState _animateState, _resetState, _compactState;
  late final MTLDepthStencilState _depthState;
  late final _overlayDepth = _device.makeDepthStencilState(
    descriptor: MTLDepthStencilDescriptor(
      isDepthWriteEnabled: false,
      depthCompareFunction: .always,
    ),
  )!;
  final _pipelines = <(PixelFormat, bool, bool), MTLRenderPipelineState>{};
  final _overlays = <PixelFormat, MTLRenderPipelineState>{};

  /// Optional procedural surface drawn after the sky, with the frame uniform
  /// at slot 1 and the planar reflection (if enabled) at fragment texture 0.
  final int surfaceVertices;
  final _surfaces = <PixelFormat, MTLRenderPipelineState>{};
  late final GraphResource _transforms, _visible, _draws;
  late final RenderPlan<_ClusterFrame> _plan;
  bool _disposed = false;

  List<String> get passes => _plan.passes;
  int get scratchBytesPerFrame => _plan.bufferSizes.fold(0, (a, b) => a + b);

  _Buffer _upload(TypedData data) {
    final buffer =
        backend.context.createDeviceBufferWithCopy(ByteData.sublistView(data))
            as _Buffer;
    _buffers.add(buffer);
    return buffer;
  }

  MTLFunction _function(String name) =>
      _library.makeFunction(name: name) ?? (throw StateError('Missing $name'));
  MTLComputePipelineState _compute(MTLFunction function) =>
      _device.makeComputePipelineState(function: function) ??
      (throw StateError('Cannot create meshlet compute pipeline'));

  MTLRenderPipelineState _pipeline(PixelFormat format, bool sky, bool mirror) =>
      _pipelines.putIfAbsent((format, sky, mirror), () {
        final name = sky ? 'background' : 'mesh';
        final desc = MTLRenderPipelineDescriptor(
          vertexFunction: _function(
            mirror && !sky ? 'mirrorVertex' : '${name}Vertex',
          ),
          fragmentFunction: _function(
            mirror && sky ? 'mirrorFragment' : '${name}Fragment',
          ),
          supportIndirectCommandBuffers: !sky && !direct,
          depthAttachmentPixelFormat: .depth32Float_stencil8,
          stencilAttachmentPixelFormat: .depth32Float_stencil8,
        );
        desc.colorAttachments[0].pixelFormat = format.metal.$1;
        return _device.makeRenderPipelineState(descriptor: desc) ??
            (throw StateError('Cannot create $name pipeline for $format'));
      });

  RenderPlan<_ClusterFrame> _compile(bool streaming) {
    final graph = RenderGraph<_ClusterFrame>();
    final input = graph.resource('resident scene', imported: true);
    final camera = graph.resource('camera', imported: true);
    _transforms = graph.buffer('world transforms', instanceCount * 32);
    _visible = graph.buffer(
      'visible instance IDs',
      instanceCount * clusterCount * 4,
    );
    _draws = graph.buffer(
      'indexed arguments',
      clusterCount * IndexedDrawList.stride,
    );
    final commands = graph.resource('indirect command buffer');
    final color = graph.resource('color');
    graph.pass(
      !streaming ? 'transform' : 'select LOD and request tiles',
      reads: [input, camera],
      writes: [_transforms],
      encode: _animate,
    );
    graph.pass(
      'cull and compact',
      reads: [camera, input, _transforms],
      writes: [_visible, _draws],
      encode: _compact,
    );
    graph.pass(
      'encode ICB',
      reads: [input, _draws],
      writes: [commands],
      encode: (frame) => frame.batch!.prepare(frame.commands),
    );
    final inputs = [
      input,
      camera,
      _transforms,
      if (!direct) ...[_visible, commands],
    ];
    final reflection = graph.resource('reflected color');
    graph.pass(
      'planar reflection',
      reads: inputs,
      writes: [reflection],
      encode: (frame) => _render(frame, mirror: true),
    );
    if (hiZ) {
      _mainIDs = graph.buffer('unoccluded IDs', instanceCount * 4);
      _mainDraw = graph.buffer(
        'unoccluded indexed draw',
        IndexedDrawList.stride,
      );
      graph.pass(
        'opaque depth and hierarchical Z',
        reads: [...inputs, _draws, if (planarReflection) reflection],
        writes: [_mainIDs, _mainDraw],
        encode: _occlude,
      );
    }
    graph.pass(
      direct ? 'direct' : 'meshlets',
      reads: [
        ...inputs,
        if (planarReflection) reflection,
        if (hiZ) ...[_mainIDs, _mainDraw],
      ],
      writes: [color],
      encode: _render,
    );
    return graph.compile([color]);
  }

  MTLComputeCommandEncoder _begin(_ClusterFrame frame) {
    final commands = frame.commands;
    commands.endPass();
    commands._hasWork = true;
    final encoder = commands.cmd.makeComputeCommandEncoder()!;
    _table.bindCompute(encoder);
    encoder
      ..setBuffer(frame.uniform.native, offset: 0, index: 1)
      ..setBuffer(frame.buffer(_transforms).native, offset: 0, index: 2);
    return encoder;
  }

  void _animate(_ClusterFrame frame) {
    final encoder = _begin(frame);
    if (_pool != null) {
      encoder
        ..setBuffer(frame.pageTable!.native, offset: 0, index: 5)
        ..setBuffer(frame.feedback!.native, offset: 0, index: 6);
    }
    if (_spheres case final spheres?) {
      encoder
        ..setBuffer(spheres.native, offset: 0, index: 7)
        ..setBuffer(_history!.native, offset: 0, index: 8)
        ..setComputePipelineState(_selectState)
        ..dispatchThreadgroups(
          MTLSizeMake((_pool!.source.lod!.count + 63) ~/ 64, 1, 1),
          threadsPerThreadgroup: MTLSizeMake(64, 1, 1),
        );
    }
    if (_groups case final groups?) {
      encoder
        ..setBuffer(groups.native, offset: 0, index: 7)
        ..setBuffer((_history ?? frame.weights!).native, offset: 0, index: 8);
    }
    encoder
      ..setComputePipelineState(_animateState)
      ..dispatchThreadgroups(
        MTLSizeMake((instanceCount + 63) ~/ 64, 1, 1),
        threadsPerThreadgroup: MTLSizeMake(64, 1, 1),
      )
      ..endEncoding();
  }

  void _compact(_ClusterFrame frame) {
    // A serial encoder orders count initialization before the atomic scatter.
    _begin(frame)
      ..setBuffer(frame.buffer(_draws).native, offset: 0, index: 3)
      ..setBuffer(frame.buffer(_visible).native, offset: 0, index: 4)
      ..setComputePipelineState(_resetState)
      ..dispatchThreadgroups(
        MTLSizeMake((clusterCount + 63) ~/ 64, 1, 1),
        threadsPerThreadgroup: MTLSizeMake(64, 1, 1),
      )
      ..setComputePipelineState(_compactState)
      ..dispatchThreadgroups(
        MTLSizeMake((instanceCount + 63) ~/ 64, clusterCount, 1),
        threadsPerThreadgroup: MTLSizeMake(64, 1, 1),
      )
      ..endEncoding();
  }

  void _indirect(MTLRenderCommandEncoder encoder, _Buffer draw) {
    encoder.drawIndexedPrimitivesWithIndirectBuffer(
      type: .triangle,
      indexType: .uint32,
      indexBuffer: _indices.native,
      indexBufferOffset: 0,
      indirectBuffer: draw.native,
      indirectBufferOffset: 0,
    );
  }

  void _occlude(_ClusterFrame frame) {
    final commands = frame.commands..endPass();
    final depth = (frame.depth as _Texture).native;
    final pass = MTLRenderPassDescriptor();
    pass.depthAttachment
      ..texture = depth
      ..loadAction = .clear
      ..clearDepth = 0
      ..storeAction = .store;
    final render = commands.cmd.makeRenderCommandEncoder(descriptor: pass)!
      ..setRenderPipelineState(_occluder)
      ..setDepthStencilState(_depthState)
      ..setVertexBuffer(frame.uniform.native, offset: 0, index: 1)
      ..setVertexBuffer(frame.buffer(_transforms).native, offset: 0, index: 2)
      ..setVertexBuffer(frame.buffer(_visible).native, offset: 0, index: 3)
      ..setVertexBuffer(_pool!.vertices.native, offset: 0, index: 4);
    _indirect(render, frame.buffer(_draws));
    render.endEncoding();

    final pyramid = frame.pyramid!.native;
    final reduce = commands.cmd.makeComputeCommandEncoder()!
      ..setComputePipelineState(_reduceState)
      ..setTexture(depth, index: 0)
      ..setBuffer(pyramid, offset: 0, index: 0);
    for (final (i, block) in _blocks.indexed) {
      final span = block * 8;
      reduce
        ..setBuffer(_levels.native, offset: i * 4, index: 1)
        ..dispatchThreadgroups(
          MTLSizeMake(
            (width + span - 1) ~/ span,
            (height + span - 1) ~/ span,
            1,
          ),
          threadsPerThreadgroup: MTLSizeMake(8, 8, 1),
        );
    }
    reduce.endEncoding();
    _begin(frame)
      ..setBuffer(frame.buffer(_mainDraw).native, offset: 0, index: 3)
      ..setBuffer(frame.buffer(_mainIDs).native, offset: 0, index: 4)
      ..setBuffer(frame.buffer(_visible).native, offset: 0, index: 5)
      ..setBuffer(frame.buffer(_draws).native, offset: 0, index: 6)
      ..setBuffer(pyramid, offset: 0, index: 7)
      ..setComputePipelineState(_resetState)
      ..dispatchThreadgroups(
        MTLSizeMake(1, 1, 1),
        threadsPerThreadgroup: MTLSizeMake(1, 1, 1),
      )
      ..setComputePipelineState(_occlusionState)
      ..dispatchThreadgroups(
        MTLSizeMake((instanceCount + 63) ~/ 64, 1, 1),
        threadsPerThreadgroup: MTLSizeMake(64, 1, 1),
      )
      ..endEncoding();
  }

  void _render(_ClusterFrame frame, {bool mirror = false}) {
    frame.foliage?.select(frame, mirror);
    final color = mirror ? frame.reflection! : frame.color;
    final sky = _pipeline(color.format, true, mirror),
        mesh = _pipeline(color.format, false, mirror);
    final pass =
        frame.commands.createRenderPass(
              RenderTarget.singleColor(
                ColorAttachment(texture: color, loadAction: .dontCare),
                depthStencilAttachment: DepthStencilAttachment(
                  texture: frame.depth,
                  depthClearValue: 0,
                  depthStoreAction: .dontCare,
                  stencilStoreAction: .dontCare,
                ),
              ),
            )
            as _Pass;
    final encoder = pass.encoder;
    if (_textures case final table?) {
      encoder.setFragmentBuffer(table.native, offset: 0, index: 2);
      for (final texture in materialTextures) {
        encoder.useResourceWithStages(
          (texture as _Texture).native,
          usage: .read,
          stages: .fragment,
        );
      }
    }
    if (!mirror && planarReflection) {
      encoder.setFragmentTexture(
        (frame.reflection! as _Texture).native,
        index: 0,
      );
    }
    encoder
      ..setRenderPipelineState(sky)
      ..setFragmentBuffer(frame.uniform.native, offset: 0, index: 1)
      ..drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3);
    if (terrain case final ground?) {
      if (!mirror && frame.patchCount > 0) {
        encoder.setVertexTexture((ground.heights as _Texture).native, index: 1);
        final pipeline = _terrains.putIfAbsent(color.format, () {
          final desc = MTLRenderPipelineDescriptor(
            vertexFunction: _function('terrainVertex'),
            fragmentFunction: _function('terrainFragment'),
            depthAttachmentPixelFormat: .depth32Float_stencil8,
            stencilAttachmentPixelFormat: .depth32Float_stencil8,
          );
          desc.colorAttachments[0].pixelFormat = color.format.metal.$1;
          return _device.makeRenderPipelineState(descriptor: desc)!;
        });
        encoder
          ..setRenderPipelineState(pipeline)
          ..setDepthStencilState(_depthState)
          ..setVertexBuffer(frame.patches!.native, offset: 0, index: 0)
          ..setVertexBuffer(frame.uniform.native, offset: 0, index: 1)
          ..drawPrimitivesWithInstanceCount(
            type: .triangle,
            vertexStart: 0,
            vertexCount: ground.verticesPerPatch,
            instanceCount: frame.patchCount,
          );
      }
    }
    if (!mirror && surfaceVertices > 0) {
      final surface = _surfaces.putIfAbsent(color.format, () {
        final desc = MTLRenderPipelineDescriptor(
          vertexFunction: _function('surfaceVertex'),
          fragmentFunction: _function('surfaceFragment'),
          depthAttachmentPixelFormat: .depth32Float_stencil8,
          stencilAttachmentPixelFormat: .depth32Float_stencil8,
        );
        desc.colorAttachments[0].pixelFormat = color.format.metal.$1;
        return _device.makeRenderPipelineState(descriptor: desc)!;
      });
      encoder
        ..setRenderPipelineState(surface)
        ..setDepthStencilState(_depthState)
        ..setVertexBuffer(frame.uniform.native, offset: 0, index: 1)
        ..drawPrimitives(
          type: .triangle,
          vertexStart: 0,
          vertexCount: surfaceVertices,
        );
    }
    encoder
      ..setRenderPipelineState(mesh)
      ..setDepthStencilState(_depthState)
      ..setVertexBuffer(frame.uniform.native, offset: 0, index: 1)
      ..setVertexBuffer(frame.buffer(_transforms).native, offset: 0, index: 2)
      ..setVertexBuffer(
        direct
            ? _indices.native
            : frame.buffer(hiZ && !mirror ? _mainIDs : _visible).native,
        offset: 0,
        index: 3,
      );
    _table.bindVertex(encoder);
    if (_pool case final pool?) {
      encoder.setVertexBuffer(pool.vertices.native, offset: 0, index: 4);
    }
    if (direct) {
      encoder.drawIndexedPrimitivesWithInstanceCount(
        type: .triangle,
        indexCount: indexCount,
        indexType: .uint32,
        indexBuffer: _indices.native,
        indexBufferOffset: 0,
        instanceCount: instanceCount,
      );
    } else if (hiZ && !mirror) {
      _indirect(encoder, frame.buffer(_mainDraw));
    } else {
      frame.batch!._execute(pass, bindPipeline: false);
    }
    frame.foliage?.render(frame, encoder, color.format, mirror);
    if (frame.overlay case final overlay? when !mirror) {
      final pipeline = _overlays.putIfAbsent(color.format, () {
        final desc = MTLRenderPipelineDescriptor(
          vertexFunction: _function('overlayVertex'),
          fragmentFunction: _function('overlayFragment'),
          depthAttachmentPixelFormat: .depth32Float_stencil8,
          stencilAttachmentPixelFormat: .depth32Float_stencil8,
        );
        desc.colorAttachments[0]
          ..pixelFormat = color.format.metal.$1
          ..isBlendingEnabled = true
          ..sourceRGBBlendFactor = .sourceAlpha
          ..destinationRGBBlendFactor = .oneMinusSourceAlpha
          ..sourceAlphaBlendFactor = .one
          ..destinationAlphaBlendFactor = .oneMinusSourceAlpha;
        return _device.makeRenderPipelineState(descriptor: desc)!;
      });
      encoder
        ..setRenderPipelineState(pipeline)
        ..setDepthStencilState(_overlayDepth)
        ..setVertexTexture(overlay.native, index: 0)
        ..setFragmentTexture(overlay.native, index: 0)
        ..drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4);
    }
  }

  /// Optional inspection reads compacted IDs only after GPU completion.
  /// It is disabled in normal windowed and benchmark frames.
  Future<void> draw(
    Texture color,
    MeshletCamera camera, {
    void Function(List<Uint32List>)? inspect,
    Texture? overlay,
  }) async {
    if (_disposed) throw StateError('Disposed meshlet renderer');
    if (overlay != null &&
        (overlay is! _Texture ||
            overlay.context != backend._context ||
            !overlay.isValid ||
            !overlay.enableShaderReadUsage ||
            overlay.sampleCount != 1 ||
            overlay.textureType != .texture2D ||
            identical(overlay, color))) {
      throw ArgumentError('Expected a readable 2D overlay texture');
    }
    if (color is! _Texture ||
        color.context != backend._context ||
        !color.enableRenderTargetUsage ||
        color.memoryless ||
        !color.isValid ||
        color.width != width ||
        color.height != height ||
        color.sampleCount != 1) {
      throw ArgumentError(
        'Expected a live single-sample color target of the configured size',
      );
    }
    if (direct && inspect != null) {
      throw ArgumentError('Direct mode has no compacted list');
    }
    var frame = _frames.where((s) => !s.busy).firstOrNull;
    if (frame == null) {
      if (_frames.length == framesInFlight) {
        throw StateError('Wait for a meshlet frame to complete');
      }
      frame = _ClusterFrame(this);
      _frames.add(frame);
    }
    frame.busy = true;
    try {
      if (_pool?.needsPreload == true) await waitForPages();
      camera._write(frame.data, this);
      frame.uniform.overwrite(ByteData.sublistView(frame.data));
      final commands = _Commands(backend._context);
      frame.commands = commands;
      frame.color = color;
      frame.overlay = overlay as _Texture?;
      if (terrain case final ground?) {
        final patches = ground.select(camera);
        if (patches.length % 4 != 0 || patches.length > ground.maxPatches * 4) {
          throw StateError('Invalid terrain patch count');
        }
        frame.patchCount = patches.length ~/ 4;
        if (patches.isNotEmpty) {
          frame.patches!.overwrite(ByteData.sublistView(patches));
        }
      }
      if (_pool?.source.lod case final lod? when lod.gpu == null) {
        final weights = lod.coverage(camera);
        if (weights.length != lod.count) {
          throw StateError('Invalid LOD weight count');
        }
        frame.weights!.overwrite(ByteData.sublistView(weights));
      }
      _pool?.capture(frame);
      _plan.encode(frame);
      final done = Completer<CompletionStatus>();
      commands.submit(completionCallback: done.complete);
      if (await done.future != CompletionStatus.successful) {
        throw StateError('Meshlet frame failed');
      }
      if (inspect != null) inspect(frame.inspect());
      _pool?.update(frame);
    } finally {
      _pool?.release(frame);
      frame.busy = false;
    }
  }

  void dispose() {
    if (_disposed) return;
    if (_frames.any((s) => s.busy)) {
      throw StateError('Drain meshlet frames before disposal');
    }
    _disposed = true;
    for (final frame in _frames) {
      frame.dispose();
    }
    for (final buffer in _buffers) {
      backend.host.releaseBuffer(buffer);
    }
    _frames.clear();
    _buffers.clear();
    _pipelines.clear();
    _overlays.clear();
    _surfaces.clear();
    _terrains.clear();
    _foliagePipelines.clear();
  }
}

// The argument buffer stores GPU addresses. Keep all referenced allocations
// alive and explicitly declare their residency on each consuming encoder.
final class _MetalSceneTable {
  _MetalSceneTable(
    MetalMeshletRenderer renderer,
    MTLFunction function,
    List<TypedData> values,
  ) {
    final encoder = function.makeArgumentEncoder(bufferIndex: 0);
    table = _Buffer(renderer._device, .hostVisible, encoder.encodedLength);
    renderer._buffers.add(table);
    encoder.setArgumentBuffer(table.native, offset: 0);
    for (final (id, value) in values.indexed) {
      final buffer = renderer._upload(value);
      entries.add(buffer);
      encoder.setBuffer(buffer.native, offset: 0, index: id);
    }
    // Indirect draws inherit buffers. Pass the height texture through the
    // scene argument buffer so both the primary and mirror draws can use it.
    if (renderer.terrain case final ground?) {
      _heights = ground.heights as _Texture;
      encoder.setTexture(_heights!.native, index: 5);
    }
  }
  _Texture? _heights;
  late final _Buffer table;
  final entries = <_Buffer>[];
  void bindCompute(MTLComputeCommandEncoder encoder) {
    encoder.setBuffer(table.native, offset: 0, index: 0);
    if (_heights case final heights?) {
      encoder.useResource(heights.native, usage: .read);
    }
    for (final buffer in entries) {
      encoder.useResource(buffer.native, usage: .read);
    }
  }

  void bindVertex(MTLRenderCommandEncoder encoder) {
    encoder.setVertexBuffer(table.native, offset: 0, index: 0);
    if (_heights case final heights?) {
      encoder.useResourceWithStages(
        heights.native,
        usage: .read,
        stages: .vertex,
      );
    }
    for (final buffer in entries) {
      encoder.useResourceWithStages(
        buffer.native,
        usage: .read,
        stages: .vertex,
      );
    }
  }
}

final class _ClusterFrame {
  _ClusterFrame(this.renderer) {
    final context = renderer.backend.context;
    if (renderer._pool case final pool?) {
      pageTable = _Buffer(renderer._device, .hostVisible, pool.count * 4);
      feedback = _Buffer(renderer._device, .hostVisible, pool.count * 4);
    }
    if (renderer.foliage case final field?) {
      foliage = _FoliageFrame(renderer, field);
    }
    if (renderer.terrain case final ground?) {
      patches = _Buffer(renderer._device, .hostVisible, ground.maxPatches * 16);
    }
    if (renderer._pool?.source.lod case final lod? when lod.gpu == null) {
      weights = _Buffer(renderer._device, .hostVisible, lod.count * 4);
    }
    if (renderer.planarReflection) {
      reflection = context.createTexture(
        .devicePrivate,
        renderer.width,
        renderer.height,
      );
    }
    if (renderer.hiZ) {
      pyramid = _Buffer(
        renderer._device,
        .devicePrivate,
        renderer._pyramidBytes,
      );
    }
    depth = context.createTexture(
      renderer.hiZ ? .devicePrivate : .deviceTransient,
      renderer.width,
      renderer.height,
      format: .d32FloatS8UInt,
      enableShaderReadUsage: renderer.hiZ,
    );
    uniform =
        context.createDeviceBuffer(
              .hostVisible,
              MetalMeshletRenderer.frameBytes,
            )
            as _Buffer;
    for (final bytes in renderer._plan.bufferSizes) {
      scratch.add(context.createDeviceBuffer(.devicePrivate, bytes) as _Buffer);
    }
    if (!renderer.direct) {
      BufferView view(_Buffer b) =>
          BufferView(b, offsetInBytes: 0, lengthInBytes: b.sizeInBytes);
      batch =
          renderer.backend.createIndexedMultiDraw(
                IndexedDrawList(
                  indices: view(renderer._indices),
                  arguments: view(buffer(renderer._draws)),
                ),
              )
              as _MultiDraw;
    }
  }
  final MetalMeshletRenderer renderer;
  bool busy = false;
  _Buffer? pageTable, feedback, patches, weights, pyramid;
  _FoliageFrame? foliage;
  int patchCount = 0;
  int serial = 0;
  final pinned = <int>[];
  late final Texture depth;
  Texture? reflection;
  late final _Buffer uniform;
  final data = Float32List(MetalMeshletRenderer.frameBytes ~/ 4);
  final scratch = <_Buffer>[];
  _MultiDraw? batch;
  late _Commands commands;
  late Texture color;
  _Texture? overlay;
  _Buffer buffer(GraphResource handle) => scratch[renderer._plan.slot(handle)];

  List<Uint32List> inspect() {
    final words = Uint32List.sublistView(
      buffer(renderer.hiZ ? renderer._mainDraw : renderer._draws)._map(),
    );
    final ids = Uint32List.sublistView(
      buffer(renderer.hiZ ? renderer._mainIDs : renderer._visible)._map(),
    );
    return [
      for (var i = 0; i < renderer.clusterCount; i++)
        ids.sublist(
          i * renderer.instanceCount,
          i * renderer.instanceCount + words[i * 5 + 1],
        ),
    ];
  }

  void dispose() {
    final host = renderer.backend.host;
    batch?.dispose();
    if (foliage case final plants?) {
      host.releaseBuffer(plants.ids);
      for (final (draw, _) in plants.draws) {
        host.releaseBuffer(draw);
      }
    }
    if (patches != null) host.releaseBuffer(patches!);
    if (weights != null) host.releaseBuffer(weights!);
    if (pyramid != null) host.releaseBuffer(pyramid!);
    if (pageTable != null) host.releaseBuffer(pageTable!);
    if (feedback != null) host.releaseBuffer(feedback!);
    host.releaseTexture(depth);
    if (reflection case final texture?) host.releaseTexture(texture);
    host.releaseBuffer(uniform);
    scratch.forEach(host.releaseBuffer);
  }
}
