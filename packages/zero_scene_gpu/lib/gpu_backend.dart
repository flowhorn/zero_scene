/// The contracts for implementing a Scene GPU backend outside this package.
///
/// Install a [GpuBackend] with [installGpuBackend] alongside the host from
/// `package:scene_core/host.dart`, before creating any GPU resources. The
/// renderer calls [initializeGpuBackend] during startup. Backends reading
/// compiled shader bundles can use `package:zero_scene_gpu/shader_bundle.dart`.
///
/// Applications using a backend should use `package:scene_core/gpu.dart`.
library;

export 'package:scene_core/src/gpu/api/_gpu.dart'
    show
        GpuBackend,
        GpuContext,
        GpuHost,
        installGpuBackend,
        initializeGpuBackend,
        isGpuBackendInstalled,
        isGpuBackendInitialized,
        gpuContext,
        gpuHost,
        DeviceBuffer,
        HostBuffer,
        BumpHostBuffer,
        BufferView,
        HostImage,
        HostImageFormat,
        StorageMode,
        PixelFormat,
        Texture,
        TextureType,
        TextureCompressionFamily,
        TextureRegion,
        Surface,
        GpuSurface,
        GpuSurfaceFrame,
        GpuPresentStatus,
        GpuImageSurface,
        GpuImageSurfaceFrame,
        SamplerOptions,
        MinMagFilter,
        MipFilter,
        SamplerAddressMode,
        Shader,
        ShaderLibrary,
        ShaderStage,
        UniformSlot,
        VertexFormat,
        VertexStepMode,
        VertexAttribute,
        VertexBuffer,
        VertexLayout,
        IndexType,
        PrimitiveType,
        CullMode,
        WindingOrder,
        PolygonMode,
        CommandBuffer,
        CompletionCallback,
        CompletionStatus,
        RenderPipeline,
        RenderPass,
        RenderTarget,
        ColorAttachment,
        DepthStencilAttachment,
        LoadAction,
        StoreAction,
        ColorBlendEquation,
        BlendFactor,
        BlendOperation,
        DepthRange,
        Scissor,
        Viewport,
        CompareFunction,
        StencilConfig,
        StencilFace,
        StencilOperation,
        GpuComputePipeline,
        GpuComputePass,
        GpuStorageBufferSlot,
        PipelinePending,
        deferUnbuiltPipelines;
export 'package:scene_core/src/gpu/shared/encoded_image_types.dart'
    show MipContent, fitWithin;
export 'package:scene_core/src/gpu/shared/external_target.dart'
    show ExternalTargetHandleKind;
export 'package:scene_core/src/gpu/shared/gpu_capabilities.dart'
    show GpuCapabilities, GpuHostTier;
export 'package:scene_core/src/gpu/shared/gpu_compute_limits.dart'
    show GpuComputeLimits;
export 'package:scene_core/src/gpu/shared/shader_library_sources.dart'
    show
        ShaderLibrarySource,
        registerShaderLibrarySource,
        bumpShaderLibraryGeneration;
export 'package:scene_core/src/gpu/shared/texture_size_search.dart'
    show searchMaxTextureSize;
export 'multi_draw.dart';
