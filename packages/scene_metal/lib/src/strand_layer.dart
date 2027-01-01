part of '../scene_metal.dart';

/// Procedural triangle strips over a distant scene. The backdrop has no depth:
/// only use this for geometry entirely in front of it. Strips share a 4x MSAA
/// depth buffer. A final full-screen pass can filter the resolved coverage.
///
/// The Metal source supplies fullscreen, backdrop, shade and resolve
/// functions. Each batch starts at instance zero and uses its own vertex entry.
/// Both stages receive the same constants at buffer 0. With an overlay the
/// final fragment function is resolveOverlay, with the overlay at texture 1.
///
/// Optional preparation runs once per frame before the strips. Its kernel
/// writes one record per thread to buffer 1. The vertex stage reads those
/// records at buffer 1. Both stages read immutable data at buffer 2.
///
/// The shade function can sample an optional material at texture 1. The
/// caller keeps it alive for as long as the layer.
final class MetalStrandLayer {
  MetalStrandLayer(
    this.backend,
    this.width,
    this.height, {
    required String source,
    ({String kernel, int count, int stride, ByteData bindings})? preparation,
    Texture? material,
    required List<({String vertex, int vertices, int count})> batches,
  }) {
    for (final batch in batches) {
      RangeError.checkValueInInterval(
        batch.vertices,
        3,
        0xffffffff,
        'vertices',
      );
      RangeError.checkValueInInterval(batch.count, 1, 0xffffffff, 'count');
    }
    if (material != null &&
        (material is! _Texture ||
            !material.isValid ||
            material.context != backend._context ||
            !material.enableShaderReadUsage ||
            material.textureType != .texture2D)) {
      throw ArgumentError('Expected a readable 2D material texture');
    }
    _material = material as _Texture?;
    final device = backend._context.device;
    _library =
        device.makeLibrary(source: source) ??
        (throw StateError('Cannot compile strand shaders'));
    _background = _pipeline('fullscreen', 'backdrop');
    _strips = [
      for (final batch in batches)
        (_pipeline(batch.vertex, 'shade'), batch.vertices, batch.count),
    ];
    _depthState = device.makeDepthStencilState(
      descriptor: MTLDepthStencilDescriptor(
        isDepthWriteEnabled: true,
        depthCompareFunction: .greater,
      ),
    )!;
    final ctx = backend.context;
    if (preparation != null) {
      final spec = preparation;
      if (spec.count <= 0 ||
          spec.stride <= 0 ||
          spec.bindings.lengthInBytes == 0 ||
          spec.count > device.maxBufferLength ~/ spec.stride) {
        throw ArgumentError('Invalid strand preparation buffers');
      }
      final kernel =
          _library.makeFunction(name: spec.kernel) ??
          (throw StateError('Missing ${spec.kernel}'));
      final state =
          device.makeComputePipelineState(function: kernel) ??
          (throw StateError('Cannot create ${spec.kernel} pipeline'));
      _preparation = (
        state: state,
        count: spec.count,
        vertices:
            ctx.createDeviceBuffer(.devicePrivate, spec.count * spec.stride)
                as _Buffer,
        bindings: ctx.createDeviceBufferWithCopy(spec.bindings) as _Buffer,
      );
    }
    _depth = ctx.createTexture(
      .deviceTransient,
      width,
      height,
      format: .d32FloatS8UInt,
      sampleCount: 4,
      enableShaderReadUsage: false,
    );
    _samples = ctx.createTexture(
      .deviceTransient,
      width,
      height,
      sampleCount: 4,
      enableShaderReadUsage: false,
    );
    _resolved = ctx.createTexture(.devicePrivate, width, height) as _Texture;
  }

  final MetalBackend backend;
  final int width, height;
  late final MTLLibrary _library;
  late final MTLRenderPipelineState _background;
  late final List<(MTLRenderPipelineState, int, int)> _strips;
  late final MTLDepthStencilState _depthState;
  late final Texture _depth, _samples;
  late final _Texture _resolved;
  late final _Texture? _material;
  final _outputs = <(PixelFormat, bool), MTLRenderPipelineState>{};
  ({
    MTLComputePipelineState state,
    int count,
    _Buffer vertices,
    _Buffer bindings,
  })?
  _preparation;
  bool _busy = false;

  MTLRenderPipelineState _pipeline(
    String vertex,
    String fragment, [
    PixelFormat? output,
  ]) {
    MTLFunction function(String name) =>
        _library.makeFunction(name: name) ??
        (throw StateError('Missing $name'));
    final desc = MTLRenderPipelineDescriptor(
      vertexFunction: function(vertex),
      fragmentFunction: function(fragment),
      rasterSampleCount: output == null ? 4 : 1,
    );
    if (output == null) {
      desc.depthAttachmentPixelFormat = .depth32Float_stencil8;
      desc.stencilAttachmentPixelFormat = .depth32Float_stencil8;
    }
    desc.colorAttachments[0].pixelFormat = output?.metal.$1 ?? .rgba8Unorm;
    return backend._context.device.makeRenderPipelineState(descriptor: desc) ??
        (throw StateError('Cannot create $vertex / $fragment pipeline'));
  }

  Future<void> draw(
    Texture target,
    Texture background,
    Float32List constants, {
    Texture? overlay,
  }) async {
    if (_busy || !_resolved.isValid) {
      throw StateError('Strand layer unavailable');
    }
    if (target is! _Texture ||
        !target.isValid ||
        target.context != backend._context ||
        !target.enableRenderTargetUsage ||
        target.memoryless ||
        target.sampleCount != 1 ||
        target.width != width ||
        target.height != height ||
        background is! _Texture ||
        !background.isValid ||
        background.context != backend._context ||
        !background.enableShaderReadUsage ||
        background.sampleCount != 1 ||
        background.textureType != .texture2D ||
        identical(target, background) ||
        constants.isEmpty ||
        constants.lengthInBytes > 4096) {
      throw ArgumentError('Invalid strand layer inputs');
    }
    if (overlay != null &&
        (overlay is! _Texture ||
            !overlay.isValid ||
            overlay.context != backend._context ||
            !overlay.enableShaderReadUsage ||
            overlay.sampleCount != 1 ||
            overlay.textureType != .texture2D ||
            identical(overlay, target))) {
      throw ArgumentError('Expected a readable 2D overlay texture');
    }
    final output = _outputs.putIfAbsent(
      (target.format, overlay != null),
      () => _pipeline(
        'fullscreen',
        overlay == null ? 'resolve' : 'resolveOverlay',
        target.format,
      ),
    );
    final commands = _Commands(backend._context);
    using((arena) {
      final ptr = arena<Float>(constants.length);
      ptr.asTypedList(constants.length).setAll(0, constants);
      final prep = _preparation;
      if (prep != null) {
        final compute = commands.cmd.makeComputeCommandEncoder()!;
        compute
          ..setComputePipelineState(prep.state)
          ..setBytes(ptr.cast(), length: constants.lengthInBytes, index: 0)
          ..setBuffer(prep.vertices.native, offset: 0, index: 1)
          ..setBuffer(prep.bindings.native, offset: 0, index: 2)
          ..dispatchThreads(
            MTLSizeMake(prep.count, 1, 1),
            threadsPerThreadgroup: MTLSizeMake(
              prep.state.threadExecutionWidth,
              1,
              1,
            ),
          )
          ..endEncoding();
      }
      MTLRenderCommandEncoder begin(RenderTarget attachments, _Texture image) {
        final pass = commands.createRenderPass(attachments) as _Pass;
        return pass.encoder
          ..setVertexBytes(
            ptr.cast(),
            length: constants.lengthInBytes,
            index: 0,
          )
          ..setFragmentBytes(
            ptr.cast(),
            length: constants.lengthInBytes,
            index: 0,
          )
          ..setFragmentTexture(image.native, index: 0);
      }

      final encoder =
          begin(
              RenderTarget.singleColor(
                ColorAttachment(
                  texture: _samples,
                  loadAction: .dontCare,
                  storeAction: .multisampleResolve,
                  resolveTexture: _resolved,
                ),
                depthStencilAttachment: DepthStencilAttachment(
                  texture: _depth,
                  depthClearValue: 0,
                  depthStoreAction: .dontCare,
                  stencilStoreAction: .dontCare,
                ),
              ),
              background,
            )
            ..setRenderPipelineState(_background)
            ..drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            ..setDepthStencilState(_depthState);
      if (prep != null) {
        encoder
          ..setVertexBuffer(prep.vertices.native, offset: 0, index: 1)
          ..setVertexBuffer(prep.bindings.native, offset: 0, index: 2);
      }
      if (_material case final material?) {
        encoder.setFragmentTexture(material.native, index: 1);
      }
      for (final (state, vertices, count) in _strips) {
        encoder
          ..setRenderPipelineState(state)
          ..drawPrimitivesWithInstanceCount(
            type: .triangleStrip,
            vertexStart: 0,
            vertexCount: vertices,
            instanceCount: count,
          );
      }
      final finalPass = begin(
        RenderTarget.singleColor(
          ColorAttachment(texture: target, loadAction: .dontCare),
        ),
        _resolved,
      );
      if (overlay is _Texture) {
        finalPass.setFragmentTexture(overlay.native, index: 1);
      }
      finalPass
        ..setRenderPipelineState(output)
        ..drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3);
    });
    final done = Completer<CompletionStatus>();
    _busy = true;
    try {
      commands.submit(completionCallback: done.complete);
      if (await done.future != CompletionStatus.successful) {
        throw StateError('Strand rendering failed');
      }
    } finally {
      _busy = false;
    }
  }

  void dispose() {
    if (_busy) throw StateError('Drain the strand layer before disposal');
    if (_preparation case final prep?) {
      backend.host.releaseBuffer(prep.vertices);
      backend.host.releaseBuffer(prep.bindings);
      _preparation = null;
    }
    for (final texture in [_samples, _depth, _resolved]) {
      backend.host.releaseTexture(texture);
    }
  }
}
