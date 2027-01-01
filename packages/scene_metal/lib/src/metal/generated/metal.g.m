#include <stdint.h>
#import <Foundation/Foundation.h>
#import <objc/message.h>
#import "../../../../native/metal_bindings.h"

#if !__has_feature(objc_arc)
#error "This file must be compiled with ARC enabled"
#endif

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wundeclared-selector"

typedef struct {
  int64_t version;
  void* (*newWaiter)(void);
  void (*awaitWaiter)(void*);
  void* (*currentIsolate)(void);
  void (*enterIsolate)(void*);
  void (*exitIsolate)(void);
  int64_t (*getMainPortId)(void);
  bool (*getCurrentThreadOwnsIsolate)(int64_t);
  void (*invokeListenerPortBlock)(int64_t port, void*);
  void (*invokeBlockingPortBlock)(int64_t port, void*, void*);
} DOBJC_Context;

id objc_retainBlock(id);

#define BLOCKING_BLOCK_IMPL(ctx, TYPE, SIG, INVOKE_DIRECT, INVOKE_LISTENER)    \
  assert(ctx->version >= 1);                                                   \
  void* targetIsolate = ctx->currentIsolate();                                 \
  int64_t targetPort = ctx->getMainPortId == NULL ? 0 : ctx->getMainPortId();  \
  __block __weak TYPE weakSelfBlock = nil;                                     \
  TYPE strongSelfBlock = [SIG {                                                \
    void* currentIsolate = ctx->currentIsolate();                              \
    bool mayEnterIsolate =                                                     \
        currentIsolate == NULL &&                                              \
        ctx->getCurrentThreadOwnsIsolate != NULL &&                            \
        ctx->getCurrentThreadOwnsIsolate(targetPort);                          \
    if (currentIsolate == targetIsolate || mayEnterIsolate) {                  \
      if (mayEnterIsolate) {                                                   \
        ctx->enterIsolate(targetIsolate);                                      \
      }                                                                        \
      INVOKE_DIRECT;                                                           \
      if (mayEnterIsolate) {                                                   \
        ctx->exitIsolate();                                                    \
      }                                                                        \
    } else {                                                                   \
      void* waiter = ctx->newWaiter();                                         \
      TYPE selfRetain = [weakSelfBlock copy];                                  \
      INVOKE_LISTENER;                                                         \
      ctx->awaitWaiter(waiter);                                                \
      (void)selfRetain;                                                        \
    }                                                                          \
  } copy];                                                                     \
  weakSelfBlock = strongSelfBlock;                                             \
  return strongSelfBlock;


__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_CAAction(void) { return @protocol(CAAction); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_CALayerDelegate(void) { return @protocol(CALayerDelegate); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_CALayoutManager(void) { return @protocol(CALayoutManager); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_CAMediaTiming(void) { return @protocol(CAMediaTiming); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_CAMetalDisplayLinkDelegate(void) { return @protocol(CAMetalDisplayLinkDelegate); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_CAMetalDrawable(void) { return @protocol(CAMetalDrawable); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4Archive(void) { return @protocol(MTL4Archive); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4ArgumentTable(void) { return @protocol(MTL4ArgumentTable); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4BinaryFunction(void) { return @protocol(MTL4BinaryFunction); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4CommandAllocator(void) { return @protocol(MTL4CommandAllocator); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4CommandBuffer(void) { return @protocol(MTL4CommandBuffer); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4CommandEncoder(void) { return @protocol(MTL4CommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4CommandQueue(void) { return @protocol(MTL4CommandQueue); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4CommitFeedback(void) { return @protocol(MTL4CommitFeedback); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4Compiler(void) { return @protocol(MTL4Compiler); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4CompilerTask(void) { return @protocol(MTL4CompilerTask); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4ComputeCommandEncoder(void) { return @protocol(MTL4ComputeCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4CounterHeap(void) { return @protocol(MTL4CounterHeap); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4MachineLearningCommandEncoder(void) { return @protocol(MTL4MachineLearningCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4MachineLearningPipelineState(void) { return @protocol(MTL4MachineLearningPipelineState); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4PipelineDataSetSerializer(void) { return @protocol(MTL4PipelineDataSetSerializer); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTL4RenderCommandEncoder(void) { return @protocol(MTL4RenderCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLAccelerationStructure(void) { return @protocol(MTLAccelerationStructure); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLAccelerationStructureCommandEncoder(void) { return @protocol(MTLAccelerationStructureCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLAllocation(void) { return @protocol(MTLAllocation); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLArgumentEncoder(void) { return @protocol(MTLArgumentEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLBinaryArchive(void) { return @protocol(MTLBinaryArchive); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLBinding(void) { return @protocol(MTLBinding); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLBlitCommandEncoder(void) { return @protocol(MTLBlitCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLBuffer(void) { return @protocol(MTLBuffer); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLBufferBinding(void) { return @protocol(MTLBufferBinding); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLCaptureScope(void) { return @protocol(MTLCaptureScope); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLCommandBuffer(void) { return @protocol(MTLCommandBuffer); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLCommandBufferEncoderInfo(void) { return @protocol(MTLCommandBufferEncoderInfo); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLCommandEncoder(void) { return @protocol(MTLCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLCommandQueue(void) { return @protocol(MTLCommandQueue); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLComputeCommandEncoder(void) { return @protocol(MTLComputeCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLComputePipelineState(void) { return @protocol(MTLComputePipelineState); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLCounter(void) { return @protocol(MTLCounter); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLCounterSampleBuffer(void) { return @protocol(MTLCounterSampleBuffer); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLCounterSet(void) { return @protocol(MTLCounterSet); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLDepthStencilState(void) { return @protocol(MTLDepthStencilState); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLDevice(void) { return @protocol(MTLDevice); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLDrawable(void) { return @protocol(MTLDrawable); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLDynamicLibrary(void) { return @protocol(MTLDynamicLibrary); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLEvent(void) { return @protocol(MTLEvent); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLFence(void) { return @protocol(MTLFence); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLFunction(void) { return @protocol(MTLFunction); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLFunctionHandle(void) { return @protocol(MTLFunctionHandle); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLFunctionLog(void) { return @protocol(MTLFunctionLog); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLFunctionLogDebugLocation(void) { return @protocol(MTLFunctionLogDebugLocation); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLFunctionStitchingAttribute(void) { return @protocol(MTLFunctionStitchingAttribute); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLFunctionStitchingNode(void) { return @protocol(MTLFunctionStitchingNode); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLHeap(void) { return @protocol(MTLHeap); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLIOCommandBuffer(void) { return @protocol(MTLIOCommandBuffer); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLIOCommandQueue(void) { return @protocol(MTLIOCommandQueue); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLIOFileHandle(void) { return @protocol(MTLIOFileHandle); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLIOScratchBuffer(void) { return @protocol(MTLIOScratchBuffer); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLIOScratchBufferAllocator(void) { return @protocol(MTLIOScratchBufferAllocator); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLIndirectCommandBuffer(void) { return @protocol(MTLIndirectCommandBuffer); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLIndirectComputeCommand(void) { return @protocol(MTLIndirectComputeCommand); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLIndirectRenderCommand(void) { return @protocol(MTLIndirectRenderCommand); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLIntersectionFunctionTable(void) { return @protocol(MTLIntersectionFunctionTable); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLLibrary(void) { return @protocol(MTLLibrary); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLLogContainer(void) { return @protocol(MTLLogContainer); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLLogState(void) { return @protocol(MTLLogState); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLObjectPayloadBinding(void) { return @protocol(MTLObjectPayloadBinding); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLParallelRenderCommandEncoder(void) { return @protocol(MTLParallelRenderCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLRasterizationRateMap(void) { return @protocol(MTLRasterizationRateMap); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLRenderCommandEncoder(void) { return @protocol(MTLRenderCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLRenderPipelineState(void) { return @protocol(MTLRenderPipelineState); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLResidencySet(void) { return @protocol(MTLResidencySet); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLResource(void) { return @protocol(MTLResource); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLResourceStateCommandEncoder(void) { return @protocol(MTLResourceStateCommandEncoder); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLResourceViewPool(void) { return @protocol(MTLResourceViewPool); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLSamplerState(void) { return @protocol(MTLSamplerState); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLSharedEvent(void) { return @protocol(MTLSharedEvent); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLTensor(void) { return @protocol(MTLTensor); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLTensorAuxiliaryPlane(void) { return @protocol(MTLTensorAuxiliaryPlane); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLTensorBinding(void) { return @protocol(MTLTensorBinding); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLTexture(void) { return @protocol(MTLTexture); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLTextureBinding(void) { return @protocol(MTLTextureBinding); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLTextureViewPool(void) { return @protocol(MTLTextureViewPool); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLThreadgroupBinding(void) { return @protocol(MTLThreadgroupBinding); }

__attribute__((visibility("default"))) __attribute__((used))
Protocol* _pq6yzx_MTLVisibleFunctionTable(void) { return @protocol(MTLVisibleFunctionTable); }

typedef id  (^_ProtocolTrampoline)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1mbt9g9(id target, void * sel) {
  return ((_ProtocolTrampoline)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef double  (^_ProtocolTrampoline_1)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
double  _pq6yzx_protocolTrampoline_tfvuzk(id target, void * sel) {
  return ((_ProtocolTrampoline_1)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef struct CGSize  (^_ProtocolTrampoline_2)(void * sel, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
struct CGSize  _pq6yzx_protocolTrampoline_xmxmuf(id target, void * sel, id arg1) {
  return ((_ProtocolTrampoline_2)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef struct __IOSurface *  (^_ProtocolTrampoline_3)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
struct __IOSurface *  _pq6yzx_protocolTrampoline_tg5r79(id target, void * sel) {
  return ((_ProtocolTrampoline_3)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTL4CompilerTaskStatus  (^_ProtocolTrampoline_4)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTL4CompilerTaskStatus  _pq6yzx_protocolTrampoline_4p1a36(id target, void * sel) {
  return ((_ProtocolTrampoline_4)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTL4CounterHeapType  (^_ProtocolTrampoline_5)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTL4CounterHeapType  _pq6yzx_protocolTrampoline_5mxbou(id target, void * sel) {
  return ((_ProtocolTrampoline_5)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLAccelerationStructureSizes  (^_ProtocolTrampoline_6)(void * sel, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
MTLAccelerationStructureSizes  _pq6yzx_protocolTrampoline_2e8w9h(id target, void * sel, id arg1) {
  return ((_ProtocolTrampoline_6)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef MTLArgumentBuffersTier  (^_ProtocolTrampoline_7)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLArgumentBuffersTier  _pq6yzx_protocolTrampoline_1cth5re(id target, void * sel) {
  return ((_ProtocolTrampoline_7)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLBindingAccess  (^_ProtocolTrampoline_8)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLBindingAccess  _pq6yzx_protocolTrampoline_vbnp4d(id target, void * sel) {
  return ((_ProtocolTrampoline_8)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLBindingType  (^_ProtocolTrampoline_9)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLBindingType  _pq6yzx_protocolTrampoline_o0wqtj(id target, void * sel) {
  return ((_ProtocolTrampoline_9)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLBufferSparseTier  (^_ProtocolTrampoline_10)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLBufferSparseTier  _pq6yzx_protocolTrampoline_16gg0xq(id target, void * sel) {
  return ((_ProtocolTrampoline_10)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLCPUCacheMode  (^_ProtocolTrampoline_11)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLCPUCacheMode  _pq6yzx_protocolTrampoline_zgv4ld(id target, void * sel) {
  return ((_ProtocolTrampoline_11)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLCommandBufferErrorOption  (^_ProtocolTrampoline_12)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLCommandBufferErrorOption  _pq6yzx_protocolTrampoline_1uxsnii(id target, void * sel) {
  return ((_ProtocolTrampoline_12)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLCommandBufferStatus  (^_ProtocolTrampoline_13)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLCommandBufferStatus  _pq6yzx_protocolTrampoline_ori513(id target, void * sel) {
  return ((_ProtocolTrampoline_13)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLCommandEncoderErrorState  (^_ProtocolTrampoline_14)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLCommandEncoderErrorState  _pq6yzx_protocolTrampoline_e57rzo(id target, void * sel) {
  return ((_ProtocolTrampoline_14)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLSamplePosition  (^_ProtocolTrampoline_15)(void * sel, MTLSamplePosition arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
MTLSamplePosition  _pq6yzx_protocolTrampoline_1wv7urk(id target, void * sel, MTLSamplePosition arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_15)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef MTLDataType  (^_ProtocolTrampoline_16)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLDataType  _pq6yzx_protocolTrampoline_1yat1y8(id target, void * sel) {
  return ((_ProtocolTrampoline_16)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLDeviceLocation  (^_ProtocolTrampoline_17)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLDeviceLocation  _pq6yzx_protocolTrampoline_6ss3hz(id target, void * sel) {
  return ((_ProtocolTrampoline_17)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLDispatchType  (^_ProtocolTrampoline_18)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLDispatchType  _pq6yzx_protocolTrampoline_1n4cnoy(id target, void * sel) {
  return ((_ProtocolTrampoline_18)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLForwardProgressUsage  (^_ProtocolTrampoline_19)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLForwardProgressUsage  _pq6yzx_protocolTrampoline_tztnbr(id target, void * sel) {
  return ((_ProtocolTrampoline_19)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLFunctionLogType  (^_ProtocolTrampoline_20)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLFunctionLogType  _pq6yzx_protocolTrampoline_6uqkey(id target, void * sel) {
  return ((_ProtocolTrampoline_20)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLFunctionOptions  (^_ProtocolTrampoline_21)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLFunctionOptions  _pq6yzx_protocolTrampoline_1m1xpni(id target, void * sel) {
  return ((_ProtocolTrampoline_21)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef id  (^_ProtocolTrampoline_22)(void * sel, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_xr62hr(id target, void * sel, id arg1) {
  return ((_ProtocolTrampoline_22)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef MTLFunctionType  (^_ProtocolTrampoline_23)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLFunctionType  _pq6yzx_protocolTrampoline_srgf34(id target, void * sel) {
  return ((_ProtocolTrampoline_23)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLHazardTrackingMode  (^_ProtocolTrampoline_24)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLHazardTrackingMode  _pq6yzx_protocolTrampoline_1g8njem(id target, void * sel) {
  return ((_ProtocolTrampoline_24)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLHeapType  (^_ProtocolTrampoline_25)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLHeapType  _pq6yzx_protocolTrampoline_4lks1a(id target, void * sel) {
  return ((_ProtocolTrampoline_25)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLIOStatus  (^_ProtocolTrampoline_26)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLIOStatus  _pq6yzx_protocolTrampoline_1hwx3bi(id target, void * sel) {
  return ((_ProtocolTrampoline_26)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLLibraryType  (^_ProtocolTrampoline_27)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLLibraryType  _pq6yzx_protocolTrampoline_s1qd2h(id target, void * sel) {
  return ((_ProtocolTrampoline_27)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLPatchType  (^_ProtocolTrampoline_28)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLPatchType  _pq6yzx_protocolTrampoline_1xstr86(id target, void * sel) {
  return ((_ProtocolTrampoline_28)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLPixelFormat  (^_ProtocolTrampoline_29)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLPixelFormat  _pq6yzx_protocolTrampoline_1utgvu9(id target, void * sel) {
  return ((_ProtocolTrampoline_29)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLPurgeableState  (^_ProtocolTrampoline_30)(void * sel, MTLPurgeableState arg1);
__attribute__((visibility("default"))) __attribute__((used))
MTLPurgeableState  _pq6yzx_protocolTrampoline_eqqb4h(id target, void * sel, MTLPurgeableState arg1) {
  return ((_ProtocolTrampoline_30)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef MTLReadWriteTextureTier  (^_ProtocolTrampoline_31)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLReadWriteTextureTier  _pq6yzx_protocolTrampoline_wmhw8a(id target, void * sel) {
  return ((_ProtocolTrampoline_31)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef struct MTLResourceID  (^_ProtocolTrampoline_32)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
struct MTLResourceID  _pq6yzx_protocolTrampoline_14kff1y(id target, void * sel) {
  return ((_ProtocolTrampoline_32)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef struct MTLResourceID  (^_ProtocolTrampoline_33)(void * sel, id arg1, id arg2, unsigned long arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
struct MTLResourceID  _pq6yzx_protocolTrampoline_1bog1kl(id target, void * sel, id arg1, id arg2, unsigned long arg3, unsigned long arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_33)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

typedef struct MTLResourceID  (^_ProtocolTrampoline_34)(void * sel, id arg1, struct _NSRange arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
struct MTLResourceID  _pq6yzx_protocolTrampoline_x5pck9(id target, void * sel, id arg1, struct _NSRange arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_34)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef struct MTLResourceID  (^_ProtocolTrampoline_35)(void * sel, id arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
struct MTLResourceID  _pq6yzx_protocolTrampoline_vd56fb(id target, void * sel, id arg1, id arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_35)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef struct MTLResourceID  (^_ProtocolTrampoline_36)(void * sel, id arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
struct MTLResourceID  _pq6yzx_protocolTrampoline_y6v36x(id target, void * sel, id arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_36)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef MTLResourceOptions  (^_ProtocolTrampoline_37)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLResourceOptions  _pq6yzx_protocolTrampoline_18p282y(id target, void * sel) {
  return ((_ProtocolTrampoline_37)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLShaderValidation  (^_ProtocolTrampoline_38)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLShaderValidation  _pq6yzx_protocolTrampoline_toica6(id target, void * sel) {
  return ((_ProtocolTrampoline_38)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLSizeAndAlign  (^_ProtocolTrampoline_39)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLSizeAndAlign  _pq6yzx_protocolTrampoline_nplw35(id target, void * sel) {
  return ((_ProtocolTrampoline_39)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLSizeAndAlign  (^_ProtocolTrampoline_40)(void * sel, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
MTLSizeAndAlign  _pq6yzx_protocolTrampoline_1jrpy3r(id target, void * sel, id arg1) {
  return ((_ProtocolTrampoline_40)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef MTLSizeAndAlign  (^_ProtocolTrampoline_41)(void * sel, unsigned long arg1);
__attribute__((visibility("default"))) __attribute__((used))
MTLSizeAndAlign  _pq6yzx_protocolTrampoline_3kzaei(id target, void * sel, unsigned long arg1) {
  return ((_ProtocolTrampoline_41)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef MTLSizeAndAlign  (^_ProtocolTrampoline_42)(void * sel, unsigned long arg1, MTLResourceOptions arg2);
__attribute__((visibility("default"))) __attribute__((used))
MTLSizeAndAlign  _pq6yzx_protocolTrampoline_1x5wkbj(id target, void * sel, unsigned long arg1, MTLResourceOptions arg2) {
  return ((_ProtocolTrampoline_42)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef MTLSize  (^_ProtocolTrampoline_43)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLSize  _pq6yzx_protocolTrampoline_8c4zsv(id target, void * sel) {
  return ((_ProtocolTrampoline_43)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLSize  (^_ProtocolTrampoline_44)(void * sel, MTLTextureType arg1, MTLPixelFormat arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
MTLSize  _pq6yzx_protocolTrampoline_1oj3nt4(id target, void * sel, MTLTextureType arg1, MTLPixelFormat arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_44)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef MTLSize  (^_ProtocolTrampoline_45)(void * sel, MTLTextureType arg1, MTLPixelFormat arg2, unsigned long arg3, MTLSparsePageSize arg4);
__attribute__((visibility("default"))) __attribute__((used))
MTLSize  _pq6yzx_protocolTrampoline_mzj6v3(id target, void * sel, MTLTextureType arg1, MTLPixelFormat arg2, unsigned long arg3, MTLSparsePageSize arg4) {
  return ((_ProtocolTrampoline_45)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef MTLSize  (^_ProtocolTrampoline_46)(void * sel, unsigned long arg1);
__attribute__((visibility("default"))) __attribute__((used))
MTLSize  _pq6yzx_protocolTrampoline_1phsu60(id target, void * sel, unsigned long arg1) {
  return ((_ProtocolTrampoline_46)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef MTLStages  (^_ProtocolTrampoline_47)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLStages  _pq6yzx_protocolTrampoline_1ajuob9(id target, void * sel) {
  return ((_ProtocolTrampoline_47)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLStorageMode  (^_ProtocolTrampoline_48)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLStorageMode  _pq6yzx_protocolTrampoline_1r5fu12(id target, void * sel) {
  return ((_ProtocolTrampoline_48)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLTensorDataType  (^_ProtocolTrampoline_49)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLTensorDataType  _pq6yzx_protocolTrampoline_teygxb(id target, void * sel) {
  return ((_ProtocolTrampoline_49)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLTensorPlaneType  (^_ProtocolTrampoline_50)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLTensorPlaneType  _pq6yzx_protocolTrampoline_1263hsf(id target, void * sel) {
  return ((_ProtocolTrampoline_50)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLTensorUsage  (^_ProtocolTrampoline_51)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLTensorUsage  _pq6yzx_protocolTrampoline_defsxw(id target, void * sel) {
  return ((_ProtocolTrampoline_51)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLTextureCompressionType  (^_ProtocolTrampoline_52)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLTextureCompressionType  _pq6yzx_protocolTrampoline_1nbnwnd(id target, void * sel) {
  return ((_ProtocolTrampoline_52)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLTextureSparseTier  (^_ProtocolTrampoline_53)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLTextureSparseTier  _pq6yzx_protocolTrampoline_4n7ln9(id target, void * sel) {
  return ((_ProtocolTrampoline_53)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLTextureSwizzleChannels  (^_ProtocolTrampoline_54)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLTextureSwizzleChannels  _pq6yzx_protocolTrampoline_7y1w3d(id target, void * sel) {
  return ((_ProtocolTrampoline_54)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLTextureType  (^_ProtocolTrampoline_55)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLTextureType  _pq6yzx_protocolTrampoline_11q778p(id target, void * sel) {
  return ((_ProtocolTrampoline_55)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef MTLTextureUsage  (^_ProtocolTrampoline_56)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
MTLTextureUsage  _pq6yzx_protocolTrampoline_1o3k4e2(id target, void * sel) {
  return ((_ProtocolTrampoline_56)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef id  (^_ProtocolTrampoline_57)(void * sel, id * arg1);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_361moc(id target, void * sel, id * arg1) {
  return ((_ProtocolTrampoline_57)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef id  (^_ProtocolTrampoline_58)(void * sel, struct _NSRange arg1);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_xzy3cf(id target, void * sel, struct _NSRange arg1) {
  return ((_ProtocolTrampoline_58)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef long  (^_ProtocolTrampoline_59)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
long  _pq6yzx_protocolTrampoline_fai2e9(id target, void * sel) {
  return ((_ProtocolTrampoline_59)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef unsigned long  (^_ProtocolTrampoline_60)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
unsigned long  _pq6yzx_protocolTrampoline_1ckyi24(id target, void * sel) {
  return ((_ProtocolTrampoline_60)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef unsigned long  (^_ProtocolTrampoline_61)(void * sel, MTL4CounterHeapType arg1);
__attribute__((visibility("default"))) __attribute__((used))
unsigned long  _pq6yzx_protocolTrampoline_1iy72o3(id target, void * sel, MTL4CounterHeapType arg1) {
  return ((_ProtocolTrampoline_61)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef unsigned long  (^_ProtocolTrampoline_62)(void * sel, MTLPixelFormat arg1);
__attribute__((visibility("default"))) __attribute__((used))
unsigned long  _pq6yzx_protocolTrampoline_10cl8qu(id target, void * sel, MTLPixelFormat arg1) {
  return ((_ProtocolTrampoline_62)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef unsigned long  (^_ProtocolTrampoline_63)(void * sel, MTLSize arg1);
__attribute__((visibility("default"))) __attribute__((used))
unsigned long  _pq6yzx_protocolTrampoline_jof8uq(id target, void * sel, MTLSize arg1) {
  return ((_ProtocolTrampoline_63)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef unsigned long  (^_ProtocolTrampoline_64)(void * sel, MTLSparsePageSize arg1);
__attribute__((visibility("default"))) __attribute__((used))
unsigned long  _pq6yzx_protocolTrampoline_p2u2t7(id target, void * sel, MTLSparsePageSize arg1) {
  return ((_ProtocolTrampoline_64)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef unsigned long  (^_ProtocolTrampoline_65)(void * sel, NSFastEnumerationState * arg1, id * arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
unsigned long  _pq6yzx_protocolTrampoline_17ap02x(id target, void * sel, NSFastEnumerationState * arg1, id * arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_65)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef unsigned long  (^_ProtocolTrampoline_66)(void * sel, unsigned long arg1);
__attribute__((visibility("default"))) __attribute__((used))
unsigned long  _pq6yzx_protocolTrampoline_c19g8h(id target, void * sel, unsigned long arg1) {
  return ((_ProtocolTrampoline_66)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef uint32_t  (^_ProtocolTrampoline_67)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
uint32_t  _pq6yzx_protocolTrampoline_1ayzm4d(id target, void * sel) {
  return ((_ProtocolTrampoline_67)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef uint64_t  (^_ProtocolTrampoline_68)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
uint64_t  _pq6yzx_protocolTrampoline_k3xjiw(id target, void * sel) {
  return ((_ProtocolTrampoline_68)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef BOOL  (^_ProtocolTrampoline_69)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
BOOL  _pq6yzx_protocolTrampoline_e3qsqz(id target, void * sel) {
  return ((_ProtocolTrampoline_69)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

typedef BOOL  (^_ProtocolTrampoline_70)(void * sel, id arg1, id * arg2);
__attribute__((visibility("default"))) __attribute__((used))
BOOL  _pq6yzx_protocolTrampoline_joosg4(id target, void * sel, id arg1, id * arg2) {
  return ((_ProtocolTrampoline_70)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef BOOL  (^_ProtocolTrampoline_71)(void * sel, MTLCounterSamplingPoint arg1);
__attribute__((visibility("default"))) __attribute__((used))
BOOL  _pq6yzx_protocolTrampoline_1tv8jr(id target, void * sel, MTLCounterSamplingPoint arg1) {
  return ((_ProtocolTrampoline_71)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef BOOL  (^_ProtocolTrampoline_72)(void * sel, MTLFeatureSet arg1);
__attribute__((visibility("default"))) __attribute__((used))
BOOL  _pq6yzx_protocolTrampoline_9bgrl6(id target, void * sel, MTLFeatureSet arg1) {
  return ((_ProtocolTrampoline_72)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef BOOL  (^_ProtocolTrampoline_73)(void * sel, id arg1, id arg2, id * arg3);
__attribute__((visibility("default"))) __attribute__((used))
BOOL  _pq6yzx_protocolTrampoline_oqebfq(id target, void * sel, id arg1, id arg2, id * arg3) {
  return ((_ProtocolTrampoline_73)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef BOOL  (^_ProtocolTrampoline_74)(void * sel, MTLGPUFamily arg1);
__attribute__((visibility("default"))) __attribute__((used))
BOOL  _pq6yzx_protocolTrampoline_o3i15y(id target, void * sel, MTLGPUFamily arg1) {
  return ((_ProtocolTrampoline_74)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef BOOL  (^_ProtocolTrampoline_75)(void * sel, unsigned long arg1);
__attribute__((visibility("default"))) __attribute__((used))
BOOL  _pq6yzx_protocolTrampoline_15ssoz8(id target, void * sel, unsigned long arg1) {
  return ((_ProtocolTrampoline_75)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef BOOL  (^_ProtocolTrampoline_76)(void * sel, uint64_t arg1, uint64_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
BOOL  _pq6yzx_protocolTrampoline_19jrxa7(id target, void * sel, uint64_t arg1, uint64_t arg2) {
  return ((_ProtocolTrampoline_76)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef BOOL  (^_ProtocolTrampoline_77)(void * sel, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
BOOL  _pq6yzx_protocolTrampoline_3su7tt(id target, void * sel, id arg1) {
  return ((_ProtocolTrampoline_77)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef float  (^_ProtocolTrampoline_78)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
float  _pq6yzx_protocolTrampoline_66c10j(id target, void * sel) {
  return ((_ProtocolTrampoline_78)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_xbkiks : NSObject
@property (copy) id block;
@property (strong) id arg0;
@property (strong) id arg1;
@property MTLLogLevel arg2;
@property (strong) id arg3;
@end
@implementation _pq6yzx_BlockArgs_xbkiks
@end

typedef void  (^_ListenerTrampoline)(id arg0, id arg1, MTLLogLevel arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline _pq6yzx_wrapListenerBlock_xbkiks(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline weakSelfBlock = nil;
  _ListenerTrampoline strongSelfBlock = [^void(id arg0, id arg1, MTLLogLevel arg2, id arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xbkiks* args = [[_pq6yzx_BlockArgs_xbkiks alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline)(void * waiter, id arg0, id arg1, MTLLogLevel arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline _pq6yzx_wrapBlockingBlock_xbkiks(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline, ^void(id arg0, id arg1, MTLLogLevel arg2, id arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xbkiks* args = [[_pq6yzx_BlockArgs_xbkiks alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xbkiks* args = [[_pq6yzx_BlockArgs_xbkiks alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void *  (^_ProtocolTrampoline_79)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
void *  _pq6yzx_protocolTrampoline_3fl8pv(id target, void * sel) {
  return ((_ProtocolTrampoline_79)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_ovsamd : NSObject
@property (copy) id block;
@property void * arg0;
@end
@implementation _pq6yzx_BlockArgs_ovsamd
@end

typedef void  (^_ListenerTrampoline_1)(void * arg0);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_1 _pq6yzx_wrapListenerBlock_ovsamd(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_1 weakSelfBlock = nil;
  _ListenerTrampoline_1 strongSelfBlock = [^void(void * arg0) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ovsamd* args = [[_pq6yzx_BlockArgs_ovsamd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_1)(void * waiter, void * arg0);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_1 _pq6yzx_wrapBlockingBlock_ovsamd(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_1, ^void(void * arg0), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ovsamd* args = [[_pq6yzx_BlockArgs_ovsamd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ovsamd* args = [[_pq6yzx_BlockArgs_ovsamd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_80)(void * sel);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_ovsamd(id target, void * sel) {
  return ((_ProtocolTrampoline_80)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_18v1jvf : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@end
@implementation _pq6yzx_BlockArgs_18v1jvf
@end

typedef void  (^_ListenerTrampoline_2)(void * arg0, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_2 _pq6yzx_wrapListenerBlock_18v1jvf(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_2 weakSelfBlock = nil;
  _ListenerTrampoline_2 strongSelfBlock = [^void(void * arg0, id arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_18v1jvf* args = [[_pq6yzx_BlockArgs_18v1jvf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_2)(void * waiter, void * arg0, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_2 _pq6yzx_wrapBlockingBlock_18v1jvf(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_2, ^void(void * arg0, id arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_18v1jvf* args = [[_pq6yzx_BlockArgs_18v1jvf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_18v1jvf* args = [[_pq6yzx_BlockArgs_18v1jvf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_81)(void * sel, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_18v1jvf(id target, void * sel, id arg1) {
  return ((_ProtocolTrampoline_81)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_qvcerx : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property struct CGContext * arg2;
@end
@implementation _pq6yzx_BlockArgs_qvcerx
@end

typedef void  (^_ListenerTrampoline_3)(void * arg0, id arg1, struct CGContext * arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_3 _pq6yzx_wrapListenerBlock_qvcerx(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_3 weakSelfBlock = nil;
  _ListenerTrampoline_3 strongSelfBlock = [^void(void * arg0, id arg1, struct CGContext * arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_qvcerx* args = [[_pq6yzx_BlockArgs_qvcerx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_3)(void * waiter, void * arg0, id arg1, struct CGContext * arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_3 _pq6yzx_wrapBlockingBlock_qvcerx(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_3, ^void(void * arg0, id arg1, struct CGContext * arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_qvcerx* args = [[_pq6yzx_BlockArgs_qvcerx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_qvcerx* args = [[_pq6yzx_BlockArgs_qvcerx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_82)(void * sel, id arg1, struct CGContext * arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_qvcerx(id target, void * sel, id arg1, struct CGContext * arg2) {
  return ((_ProtocolTrampoline_82)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_fjrv01 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@end
@implementation _pq6yzx_BlockArgs_fjrv01
@end

typedef void  (^_ListenerTrampoline_4)(void * arg0, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_4 _pq6yzx_wrapListenerBlock_fjrv01(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_4 weakSelfBlock = nil;
  _ListenerTrampoline_4 strongSelfBlock = [^void(void * arg0, id arg1, id arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_fjrv01* args = [[_pq6yzx_BlockArgs_fjrv01 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_4)(void * waiter, void * arg0, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_4 _pq6yzx_wrapBlockingBlock_fjrv01(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_4, ^void(void * arg0, id arg1, id arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_fjrv01* args = [[_pq6yzx_BlockArgs_fjrv01 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_fjrv01* args = [[_pq6yzx_BlockArgs_fjrv01 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_83)(void * sel, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_fjrv01(id target, void * sel, id arg1, id arg2) {
  return ((_ProtocolTrampoline_83)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_18sfmo2 : NSObject
@property (copy) id block;
@property void * arg0;
@property double arg1;
@end
@implementation _pq6yzx_BlockArgs_18sfmo2
@end

typedef void  (^_ListenerTrampoline_5)(void * arg0, double arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_5 _pq6yzx_wrapListenerBlock_18sfmo2(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_5 weakSelfBlock = nil;
  _ListenerTrampoline_5 strongSelfBlock = [^void(void * arg0, double arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_18sfmo2* args = [[_pq6yzx_BlockArgs_18sfmo2 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_5)(void * waiter, void * arg0, double arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_5 _pq6yzx_wrapBlockingBlock_18sfmo2(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_5, ^void(void * arg0, double arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_18sfmo2* args = [[_pq6yzx_BlockArgs_18sfmo2 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_18sfmo2* args = [[_pq6yzx_BlockArgs_18sfmo2 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_84)(void * sel, double arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_18sfmo2(id target, void * sel, double arg1) {
  return ((_ProtocolTrampoline_84)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_5ltbyd : NSObject
@property (copy) id block;
@property void * arg0;
@property MTL4TimestampGranularity arg1;
@property MTLRenderStages arg2;
@property (strong) id arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_5ltbyd
@end

typedef void  (^_ListenerTrampoline_6)(void * arg0, MTL4TimestampGranularity arg1, MTLRenderStages arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_6 _pq6yzx_wrapListenerBlock_5ltbyd(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_6 weakSelfBlock = nil;
  _ListenerTrampoline_6 strongSelfBlock = [^void(void * arg0, MTL4TimestampGranularity arg1, MTLRenderStages arg2, id arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_5ltbyd* args = [[_pq6yzx_BlockArgs_5ltbyd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_6)(void * waiter, void * arg0, MTL4TimestampGranularity arg1, MTLRenderStages arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_6 _pq6yzx_wrapBlockingBlock_5ltbyd(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_6, ^void(void * arg0, MTL4TimestampGranularity arg1, MTLRenderStages arg2, id arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_5ltbyd* args = [[_pq6yzx_BlockArgs_5ltbyd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_5ltbyd* args = [[_pq6yzx_BlockArgs_5ltbyd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_85)(void * sel, MTL4TimestampGranularity arg1, MTLRenderStages arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_5ltbyd(id target, void * sel, MTL4TimestampGranularity arg1, MTLRenderStages arg2, id arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_85)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1iqd6xl : NSObject
@property (copy) id block;
@property void * arg0;
@property MTL4TimestampGranularity arg1;
@property (strong) id arg2;
@property unsigned long arg3;
@end
@implementation _pq6yzx_BlockArgs_1iqd6xl
@end

typedef void  (^_ListenerTrampoline_7)(void * arg0, MTL4TimestampGranularity arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_7 _pq6yzx_wrapListenerBlock_1iqd6xl(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_7 weakSelfBlock = nil;
  _ListenerTrampoline_7 strongSelfBlock = [^void(void * arg0, MTL4TimestampGranularity arg1, id arg2, unsigned long arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1iqd6xl* args = [[_pq6yzx_BlockArgs_1iqd6xl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_7)(void * waiter, void * arg0, MTL4TimestampGranularity arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_7 _pq6yzx_wrapBlockingBlock_1iqd6xl(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_7, ^void(void * arg0, MTL4TimestampGranularity arg1, id arg2, unsigned long arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1iqd6xl* args = [[_pq6yzx_BlockArgs_1iqd6xl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1iqd6xl* args = [[_pq6yzx_BlockArgs_1iqd6xl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_86)(void * sel, MTL4TimestampGranularity arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1iqd6xl(id target, void * sel, MTL4TimestampGranularity arg1, id arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_86)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_uhmkct : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLBarrierScope arg1;
@end
@implementation _pq6yzx_BlockArgs_uhmkct
@end

typedef void  (^_ListenerTrampoline_8)(void * arg0, MTLBarrierScope arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_8 _pq6yzx_wrapListenerBlock_uhmkct(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_8 weakSelfBlock = nil;
  _ListenerTrampoline_8 strongSelfBlock = [^void(void * arg0, MTLBarrierScope arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_uhmkct* args = [[_pq6yzx_BlockArgs_uhmkct alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_8)(void * waiter, void * arg0, MTLBarrierScope arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_8 _pq6yzx_wrapBlockingBlock_uhmkct(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_8, ^void(void * arg0, MTLBarrierScope arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_uhmkct* args = [[_pq6yzx_BlockArgs_uhmkct alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_uhmkct* args = [[_pq6yzx_BlockArgs_uhmkct alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_87)(void * sel, MTLBarrierScope arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_uhmkct(id target, void * sel, MTLBarrierScope arg1) {
  return ((_ProtocolTrampoline_87)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1dwjah9 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLBarrierScope arg1;
@property MTLRenderStages arg2;
@property MTLRenderStages arg3;
@end
@implementation _pq6yzx_BlockArgs_1dwjah9
@end

typedef void  (^_ListenerTrampoline_9)(void * arg0, MTLBarrierScope arg1, MTLRenderStages arg2, MTLRenderStages arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_9 _pq6yzx_wrapListenerBlock_1dwjah9(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_9 weakSelfBlock = nil;
  _ListenerTrampoline_9 strongSelfBlock = [^void(void * arg0, MTLBarrierScope arg1, MTLRenderStages arg2, MTLRenderStages arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1dwjah9* args = [[_pq6yzx_BlockArgs_1dwjah9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_9)(void * waiter, void * arg0, MTLBarrierScope arg1, MTLRenderStages arg2, MTLRenderStages arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_9 _pq6yzx_wrapBlockingBlock_1dwjah9(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_9, ^void(void * arg0, MTLBarrierScope arg1, MTLRenderStages arg2, MTLRenderStages arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1dwjah9* args = [[_pq6yzx_BlockArgs_1dwjah9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1dwjah9* args = [[_pq6yzx_BlockArgs_1dwjah9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_88)(void * sel, MTLBarrierScope arg1, MTLRenderStages arg2, MTLRenderStages arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1dwjah9(id target, void * sel, MTLBarrierScope arg1, MTLRenderStages arg2, MTLRenderStages arg3) {
  return ((_ProtocolTrampoline_88)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1l4hxwm : NSObject
@property (copy) id block;
@property void * arg0;
@property (copy) id arg1;
@end
@implementation _pq6yzx_BlockArgs_1l4hxwm
@end

typedef void  (^_ListenerTrampoline_10)(void * arg0, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_10 _pq6yzx_wrapListenerBlock_1l4hxwm(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_10 weakSelfBlock = nil;
  _ListenerTrampoline_10 strongSelfBlock = [^void(void * arg0, id arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1l4hxwm* args = [[_pq6yzx_BlockArgs_1l4hxwm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_10)(void * waiter, void * arg0, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_10 _pq6yzx_wrapBlockingBlock_1l4hxwm(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_10, ^void(void * arg0, id arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1l4hxwm* args = [[_pq6yzx_BlockArgs_1l4hxwm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1l4hxwm* args = [[_pq6yzx_BlockArgs_1l4hxwm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_89)(void * sel, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1l4hxwm(id target, void * sel, id arg1) {
  return ((_ProtocolTrampoline_89)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1vpepiy : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property MTLPipelineOption arg2;
@property (copy) id arg3;
@end
@implementation _pq6yzx_BlockArgs_1vpepiy
@end

typedef void  (^_ListenerTrampoline_11)(void * arg0, id arg1, MTLPipelineOption arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_11 _pq6yzx_wrapListenerBlock_1vpepiy(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_11 weakSelfBlock = nil;
  _ListenerTrampoline_11 strongSelfBlock = [^void(void * arg0, id arg1, MTLPipelineOption arg2, id arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1vpepiy* args = [[_pq6yzx_BlockArgs_1vpepiy alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_11)(void * waiter, void * arg0, id arg1, MTLPipelineOption arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_11 _pq6yzx_wrapBlockingBlock_1vpepiy(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_11, ^void(void * arg0, id arg1, MTLPipelineOption arg2, id arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1vpepiy* args = [[_pq6yzx_BlockArgs_1vpepiy alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1vpepiy* args = [[_pq6yzx_BlockArgs_1vpepiy alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_90)(void * sel, id arg1, MTLPipelineOption arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1vpepiy(id target, void * sel, id arg1, MTLPipelineOption arg2, id arg3) {
  return ((_ProtocolTrampoline_90)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1vmf5v7 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLCullMode arg1;
@end
@implementation _pq6yzx_BlockArgs_1vmf5v7
@end

typedef void  (^_ListenerTrampoline_12)(void * arg0, MTLCullMode arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_12 _pq6yzx_wrapListenerBlock_1vmf5v7(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_12 weakSelfBlock = nil;
  _ListenerTrampoline_12 strongSelfBlock = [^void(void * arg0, MTLCullMode arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1vmf5v7* args = [[_pq6yzx_BlockArgs_1vmf5v7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_12)(void * waiter, void * arg0, MTLCullMode arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_12 _pq6yzx_wrapBlockingBlock_1vmf5v7(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_12, ^void(void * arg0, MTLCullMode arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1vmf5v7* args = [[_pq6yzx_BlockArgs_1vmf5v7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1vmf5v7* args = [[_pq6yzx_BlockArgs_1vmf5v7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_91)(void * sel, MTLCullMode arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1vmf5v7(id target, void * sel, MTLCullMode arg1) {
  return ((_ProtocolTrampoline_91)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_145pifa : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLDepthClipMode arg1;
@end
@implementation _pq6yzx_BlockArgs_145pifa
@end

typedef void  (^_ListenerTrampoline_13)(void * arg0, MTLDepthClipMode arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_13 _pq6yzx_wrapListenerBlock_145pifa(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_13 weakSelfBlock = nil;
  _ListenerTrampoline_13 strongSelfBlock = [^void(void * arg0, MTLDepthClipMode arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_145pifa* args = [[_pq6yzx_BlockArgs_145pifa alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_13)(void * waiter, void * arg0, MTLDepthClipMode arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_13 _pq6yzx_wrapBlockingBlock_145pifa(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_13, ^void(void * arg0, MTLDepthClipMode arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_145pifa* args = [[_pq6yzx_BlockArgs_145pifa alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_145pifa* args = [[_pq6yzx_BlockArgs_145pifa alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_92)(void * sel, MTLDepthClipMode arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_145pifa(id target, void * sel, MTLDepthClipMode arg1) {
  return ((_ProtocolTrampoline_92)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_jk1ljc : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (copy) id arg2;
@end
@implementation _pq6yzx_BlockArgs_jk1ljc
@end

typedef void  (^_ListenerTrampoline_14)(void * arg0, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_14 _pq6yzx_wrapListenerBlock_jk1ljc(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_14 weakSelfBlock = nil;
  _ListenerTrampoline_14 strongSelfBlock = [^void(void * arg0, id arg1, id arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_jk1ljc* args = [[_pq6yzx_BlockArgs_jk1ljc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_14)(void * waiter, void * arg0, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_14 _pq6yzx_wrapBlockingBlock_jk1ljc(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_14, ^void(void * arg0, id arg1, id arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_jk1ljc* args = [[_pq6yzx_BlockArgs_jk1ljc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_jk1ljc* args = [[_pq6yzx_BlockArgs_jk1ljc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_93)(void * sel, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_jk1ljc(id target, void * sel, id arg1, id arg2) {
  return ((_ProtocolTrampoline_93)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1ke3xjs : NSObject
@property (copy) id block;
@property void * arg0;
@property uint64_t arg1;
@property MTLSize arg2;
@end
@implementation _pq6yzx_BlockArgs_1ke3xjs
@end

typedef void  (^_ListenerTrampoline_15)(void * arg0, uint64_t arg1, MTLSize arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_15 _pq6yzx_wrapListenerBlock_1ke3xjs(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_15 weakSelfBlock = nil;
  _ListenerTrampoline_15 strongSelfBlock = [^void(void * arg0, uint64_t arg1, MTLSize arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1ke3xjs* args = [[_pq6yzx_BlockArgs_1ke3xjs alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_15)(void * waiter, void * arg0, uint64_t arg1, MTLSize arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_15 _pq6yzx_wrapBlockingBlock_1ke3xjs(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_15, ^void(void * arg0, uint64_t arg1, MTLSize arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1ke3xjs* args = [[_pq6yzx_BlockArgs_1ke3xjs alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1ke3xjs* args = [[_pq6yzx_BlockArgs_1ke3xjs alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_94)(void * sel, uint64_t arg1, MTLSize arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1ke3xjs(id target, void * sel, uint64_t arg1, MTLSize arg2) {
  return ((_ProtocolTrampoline_94)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1pkuipa : NSObject
@property (copy) id block;
@property void * arg0;
@property uint64_t arg1;
@property MTLSize arg2;
@property MTLSize arg3;
@end
@implementation _pq6yzx_BlockArgs_1pkuipa
@end

typedef void  (^_ListenerTrampoline_16)(void * arg0, uint64_t arg1, MTLSize arg2, MTLSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_16 _pq6yzx_wrapListenerBlock_1pkuipa(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_16 weakSelfBlock = nil;
  _ListenerTrampoline_16 strongSelfBlock = [^void(void * arg0, uint64_t arg1, MTLSize arg2, MTLSize arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1pkuipa* args = [[_pq6yzx_BlockArgs_1pkuipa alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_16)(void * waiter, void * arg0, uint64_t arg1, MTLSize arg2, MTLSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_16 _pq6yzx_wrapBlockingBlock_1pkuipa(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_16, ^void(void * arg0, uint64_t arg1, MTLSize arg2, MTLSize arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1pkuipa* args = [[_pq6yzx_BlockArgs_1pkuipa alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1pkuipa* args = [[_pq6yzx_BlockArgs_1pkuipa alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_95)(void * sel, uint64_t arg1, MTLSize arg2, MTLSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1pkuipa(id target, void * sel, uint64_t arg1, MTLSize arg2, MTLSize arg3) {
  return ((_ProtocolTrampoline_95)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1opdcvf : NSObject
@property (copy) id block;
@property void * arg0;
@property uint64_t arg1;
@property unsigned long arg2;
@end
@implementation _pq6yzx_BlockArgs_1opdcvf
@end

typedef void  (^_ListenerTrampoline_17)(void * arg0, uint64_t arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_17 _pq6yzx_wrapListenerBlock_1opdcvf(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_17 weakSelfBlock = nil;
  _ListenerTrampoline_17 strongSelfBlock = [^void(void * arg0, uint64_t arg1, unsigned long arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1opdcvf* args = [[_pq6yzx_BlockArgs_1opdcvf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_17)(void * waiter, void * arg0, uint64_t arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_17 _pq6yzx_wrapBlockingBlock_1opdcvf(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_17, ^void(void * arg0, uint64_t arg1, unsigned long arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1opdcvf* args = [[_pq6yzx_BlockArgs_1opdcvf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1opdcvf* args = [[_pq6yzx_BlockArgs_1opdcvf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_96)(void * sel, uint64_t arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1opdcvf(id target, void * sel, uint64_t arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_96)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_xvu66s : NSObject
@property (copy) id block;
@property void * arg0;
@property uint64_t arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@end
@implementation _pq6yzx_BlockArgs_xvu66s
@end

typedef void  (^_ListenerTrampoline_18)(void * arg0, uint64_t arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_18 _pq6yzx_wrapListenerBlock_xvu66s(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_18 weakSelfBlock = nil;
  _ListenerTrampoline_18 strongSelfBlock = [^void(void * arg0, uint64_t arg1, unsigned long arg2, unsigned long arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xvu66s* args = [[_pq6yzx_BlockArgs_xvu66s alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_18)(void * waiter, void * arg0, uint64_t arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_18 _pq6yzx_wrapBlockingBlock_xvu66s(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_18, ^void(void * arg0, uint64_t arg1, unsigned long arg2, unsigned long arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xvu66s* args = [[_pq6yzx_BlockArgs_xvu66s alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xvu66s* args = [[_pq6yzx_BlockArgs_xvu66s alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_97)(void * sel, uint64_t arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_xvu66s(id target, void * sel, uint64_t arg1, unsigned long arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_97)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_10r47xz : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLIntersectionFunctionSignature arg1;
@property struct _NSRange arg2;
@end
@implementation _pq6yzx_BlockArgs_10r47xz
@end

typedef void  (^_ListenerTrampoline_19)(void * arg0, MTLIntersectionFunctionSignature arg1, struct _NSRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_19 _pq6yzx_wrapListenerBlock_10r47xz(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_19 weakSelfBlock = nil;
  _ListenerTrampoline_19 strongSelfBlock = [^void(void * arg0, MTLIntersectionFunctionSignature arg1, struct _NSRange arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10r47xz* args = [[_pq6yzx_BlockArgs_10r47xz alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_19)(void * waiter, void * arg0, MTLIntersectionFunctionSignature arg1, struct _NSRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_19 _pq6yzx_wrapBlockingBlock_10r47xz(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_19, ^void(void * arg0, MTLIntersectionFunctionSignature arg1, struct _NSRange arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10r47xz* args = [[_pq6yzx_BlockArgs_10r47xz alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10r47xz* args = [[_pq6yzx_BlockArgs_10r47xz alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_98)(void * sel, MTLIntersectionFunctionSignature arg1, struct _NSRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_10r47xz(id target, void * sel, MTLIntersectionFunctionSignature arg1, struct _NSRange arg2) {
  return ((_ProtocolTrampoline_98)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_10n0yx6 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLIntersectionFunctionSignature arg1;
@property unsigned long arg2;
@end
@implementation _pq6yzx_BlockArgs_10n0yx6
@end

typedef void  (^_ListenerTrampoline_20)(void * arg0, MTLIntersectionFunctionSignature arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_20 _pq6yzx_wrapListenerBlock_10n0yx6(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_20 weakSelfBlock = nil;
  _ListenerTrampoline_20 strongSelfBlock = [^void(void * arg0, MTLIntersectionFunctionSignature arg1, unsigned long arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10n0yx6* args = [[_pq6yzx_BlockArgs_10n0yx6 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_20)(void * waiter, void * arg0, MTLIntersectionFunctionSignature arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_20 _pq6yzx_wrapBlockingBlock_10n0yx6(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_20, ^void(void * arg0, MTLIntersectionFunctionSignature arg1, unsigned long arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10n0yx6* args = [[_pq6yzx_BlockArgs_10n0yx6 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10n0yx6* args = [[_pq6yzx_BlockArgs_10n0yx6 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_99)(void * sel, MTLIntersectionFunctionSignature arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_10n0yx6(id target, void * sel, MTLIntersectionFunctionSignature arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_99)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_122s9k6 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property uint64_t arg2;
@end
@implementation _pq6yzx_BlockArgs_122s9k6
@end

typedef void  (^_ListenerTrampoline_21)(void * arg0, MTLPrimitiveType arg1, uint64_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_21 _pq6yzx_wrapListenerBlock_122s9k6(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_21 weakSelfBlock = nil;
  _ListenerTrampoline_21 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, uint64_t arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_122s9k6* args = [[_pq6yzx_BlockArgs_122s9k6 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_21)(void * waiter, void * arg0, MTLPrimitiveType arg1, uint64_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_21 _pq6yzx_wrapBlockingBlock_122s9k6(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_21, ^void(void * arg0, MTLPrimitiveType arg1, uint64_t arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_122s9k6* args = [[_pq6yzx_BlockArgs_122s9k6 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_122s9k6* args = [[_pq6yzx_BlockArgs_122s9k6 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_100)(void * sel, MTLPrimitiveType arg1, uint64_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_122s9k6(id target, void * sel, MTLPrimitiveType arg1, uint64_t arg2) {
  return ((_ProtocolTrampoline_100)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_s3t3e9 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property MTLIndexType arg2;
@property uint64_t arg3;
@property unsigned long arg4;
@property uint64_t arg5;
@end
@implementation _pq6yzx_BlockArgs_s3t3e9
@end

typedef void  (^_ListenerTrampoline_22)(void * arg0, MTLPrimitiveType arg1, MTLIndexType arg2, uint64_t arg3, unsigned long arg4, uint64_t arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_22 _pq6yzx_wrapListenerBlock_s3t3e9(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_22 weakSelfBlock = nil;
  _ListenerTrampoline_22 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, MTLIndexType arg2, uint64_t arg3, unsigned long arg4, uint64_t arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_s3t3e9* args = [[_pq6yzx_BlockArgs_s3t3e9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_22)(void * waiter, void * arg0, MTLPrimitiveType arg1, MTLIndexType arg2, uint64_t arg3, unsigned long arg4, uint64_t arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_22 _pq6yzx_wrapBlockingBlock_s3t3e9(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_22, ^void(void * arg0, MTLPrimitiveType arg1, MTLIndexType arg2, uint64_t arg3, unsigned long arg4, uint64_t arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_s3t3e9* args = [[_pq6yzx_BlockArgs_s3t3e9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_s3t3e9* args = [[_pq6yzx_BlockArgs_s3t3e9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_101)(void * sel, MTLPrimitiveType arg1, MTLIndexType arg2, uint64_t arg3, unsigned long arg4, uint64_t arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_s3t3e9(id target, void * sel, MTLPrimitiveType arg1, MTLIndexType arg2, uint64_t arg3, unsigned long arg4, uint64_t arg5) {
  return ((_ProtocolTrampoline_101)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_8o2638 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property MTLIndexType arg2;
@property (strong) id arg3;
@property unsigned long arg4;
@property (strong) id arg5;
@property unsigned long arg6;
@end
@implementation _pq6yzx_BlockArgs_8o2638
@end

typedef void  (^_ListenerTrampoline_23)(void * arg0, MTLPrimitiveType arg1, MTLIndexType arg2, id arg3, unsigned long arg4, id arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_23 _pq6yzx_wrapListenerBlock_8o2638(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_23 weakSelfBlock = nil;
  _ListenerTrampoline_23 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, MTLIndexType arg2, id arg3, unsigned long arg4, id arg5, unsigned long arg6) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_8o2638* args = [[_pq6yzx_BlockArgs_8o2638 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_23)(void * waiter, void * arg0, MTLPrimitiveType arg1, MTLIndexType arg2, id arg3, unsigned long arg4, id arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_23 _pq6yzx_wrapBlockingBlock_8o2638(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_23, ^void(void * arg0, MTLPrimitiveType arg1, MTLIndexType arg2, id arg3, unsigned long arg4, id arg5, unsigned long arg6), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_8o2638* args = [[_pq6yzx_BlockArgs_8o2638 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_8o2638* args = [[_pq6yzx_BlockArgs_8o2638 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_102)(void * sel, MTLPrimitiveType arg1, MTLIndexType arg2, id arg3, unsigned long arg4, id arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_8o2638(id target, void * sel, MTLPrimitiveType arg1, MTLIndexType arg2, id arg3, unsigned long arg4, id arg5, unsigned long arg6) {
  return ((_ProtocolTrampoline_102)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_ynr88j : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property unsigned long arg2;
@property MTLIndexType arg3;
@property uint64_t arg4;
@property unsigned long arg5;
@end
@implementation _pq6yzx_BlockArgs_ynr88j
@end

typedef void  (^_ListenerTrampoline_24)(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_24 _pq6yzx_wrapListenerBlock_ynr88j(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_24 weakSelfBlock = nil;
  _ListenerTrampoline_24 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ynr88j* args = [[_pq6yzx_BlockArgs_ynr88j alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_24)(void * waiter, void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_24 _pq6yzx_wrapBlockingBlock_ynr88j(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_24, ^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ynr88j* args = [[_pq6yzx_BlockArgs_ynr88j alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ynr88j* args = [[_pq6yzx_BlockArgs_ynr88j alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_103)(void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_ynr88j(id target, void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_103)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1sn5gfw : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property unsigned long arg2;
@property MTLIndexType arg3;
@property uint64_t arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@end
@implementation _pq6yzx_BlockArgs_1sn5gfw
@end

typedef void  (^_ListenerTrampoline_25)(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_25 _pq6yzx_wrapListenerBlock_1sn5gfw(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_25 weakSelfBlock = nil;
  _ListenerTrampoline_25 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1sn5gfw* args = [[_pq6yzx_BlockArgs_1sn5gfw alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_25)(void * waiter, void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_25 _pq6yzx_wrapBlockingBlock_1sn5gfw(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_25, ^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1sn5gfw* args = [[_pq6yzx_BlockArgs_1sn5gfw alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1sn5gfw* args = [[_pq6yzx_BlockArgs_1sn5gfw alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_104)(void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1sn5gfw(id target, void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6) {
  return ((_ProtocolTrampoline_104)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_y3p12v : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property unsigned long arg2;
@property MTLIndexType arg3;
@property uint64_t arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@property long arg7;
@property unsigned long arg8;
@end
@implementation _pq6yzx_BlockArgs_y3p12v
@end

typedef void  (^_ListenerTrampoline_26)(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_26 _pq6yzx_wrapListenerBlock_y3p12v(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_26 weakSelfBlock = nil;
  _ListenerTrampoline_26 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_y3p12v* args = [[_pq6yzx_BlockArgs_y3p12v alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_26)(void * waiter, void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_26 _pq6yzx_wrapBlockingBlock_y3p12v(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_26, ^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_y3p12v* args = [[_pq6yzx_BlockArgs_y3p12v alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_y3p12v* args = [[_pq6yzx_BlockArgs_y3p12v alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_105)(void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_y3p12v(id target, void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, uint64_t arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8) {
  return ((_ProtocolTrampoline_105)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_iw3rgc : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property unsigned long arg2;
@property MTLIndexType arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@end
@implementation _pq6yzx_BlockArgs_iw3rgc
@end

typedef void  (^_ListenerTrampoline_27)(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_27 _pq6yzx_wrapListenerBlock_iw3rgc(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_27 weakSelfBlock = nil;
  _ListenerTrampoline_27 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_iw3rgc* args = [[_pq6yzx_BlockArgs_iw3rgc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_27)(void * waiter, void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_27 _pq6yzx_wrapBlockingBlock_iw3rgc(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_27, ^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_iw3rgc* args = [[_pq6yzx_BlockArgs_iw3rgc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_iw3rgc* args = [[_pq6yzx_BlockArgs_iw3rgc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_106)(void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_iw3rgc(id target, void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_106)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_17ahrkx : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property unsigned long arg2;
@property MTLIndexType arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@end
@implementation _pq6yzx_BlockArgs_17ahrkx
@end

typedef void  (^_ListenerTrampoline_28)(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_28 _pq6yzx_wrapListenerBlock_17ahrkx(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_28 weakSelfBlock = nil;
  _ListenerTrampoline_28 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_17ahrkx* args = [[_pq6yzx_BlockArgs_17ahrkx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_28)(void * waiter, void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_28 _pq6yzx_wrapBlockingBlock_17ahrkx(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_28, ^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_17ahrkx* args = [[_pq6yzx_BlockArgs_17ahrkx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_17ahrkx* args = [[_pq6yzx_BlockArgs_17ahrkx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_107)(void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_17ahrkx(id target, void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6) {
  return ((_ProtocolTrampoline_107)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_5qa770 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property unsigned long arg2;
@property MTLIndexType arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@property long arg7;
@property unsigned long arg8;
@end
@implementation _pq6yzx_BlockArgs_5qa770
@end

typedef void  (^_ListenerTrampoline_29)(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_29 _pq6yzx_wrapListenerBlock_5qa770(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_29 weakSelfBlock = nil;
  _ListenerTrampoline_29 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_5qa770* args = [[_pq6yzx_BlockArgs_5qa770 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_29)(void * waiter, void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_29 _pq6yzx_wrapBlockingBlock_5qa770(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_29, ^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_5qa770* args = [[_pq6yzx_BlockArgs_5qa770 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_5qa770* args = [[_pq6yzx_BlockArgs_5qa770 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_108)(void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_5qa770(id target, void * sel, MTLPrimitiveType arg1, unsigned long arg2, MTLIndexType arg3, id arg4, unsigned long arg5, unsigned long arg6, long arg7, unsigned long arg8) {
  return ((_ProtocolTrampoline_108)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_eyddsj : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@end
@implementation _pq6yzx_BlockArgs_eyddsj
@end

typedef void  (^_ListenerTrampoline_30)(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_30 _pq6yzx_wrapListenerBlock_eyddsj(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_30 weakSelfBlock = nil;
  _ListenerTrampoline_30 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_eyddsj* args = [[_pq6yzx_BlockArgs_eyddsj alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_30)(void * waiter, void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_30 _pq6yzx_wrapBlockingBlock_eyddsj(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_30, ^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_eyddsj* args = [[_pq6yzx_BlockArgs_eyddsj alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_eyddsj* args = [[_pq6yzx_BlockArgs_eyddsj alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_109)(void * sel, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_eyddsj(id target, void * sel, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_109)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1n7kxlo : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_1n7kxlo
@end

typedef void  (^_ListenerTrampoline_31)(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_31 _pq6yzx_wrapListenerBlock_1n7kxlo(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_31 weakSelfBlock = nil;
  _ListenerTrampoline_31 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1n7kxlo* args = [[_pq6yzx_BlockArgs_1n7kxlo alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_31)(void * waiter, void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_31 _pq6yzx_wrapBlockingBlock_1n7kxlo(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_31, ^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1n7kxlo* args = [[_pq6yzx_BlockArgs_1n7kxlo alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1n7kxlo* args = [[_pq6yzx_BlockArgs_1n7kxlo alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_110)(void * sel, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1n7kxlo(id target, void * sel, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_110)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_qtki81 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property unsigned long arg4;
@property unsigned long arg5;
@end
@implementation _pq6yzx_BlockArgs_qtki81
@end

typedef void  (^_ListenerTrampoline_32)(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_32 _pq6yzx_wrapListenerBlock_qtki81(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_32 weakSelfBlock = nil;
  _ListenerTrampoline_32 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, unsigned long arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_qtki81* args = [[_pq6yzx_BlockArgs_qtki81 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_32)(void * waiter, void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_32 _pq6yzx_wrapBlockingBlock_qtki81(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_32, ^void(void * arg0, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, unsigned long arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_qtki81* args = [[_pq6yzx_BlockArgs_qtki81 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_qtki81* args = [[_pq6yzx_BlockArgs_qtki81 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_111)(void * sel, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_qtki81(id target, void * sel, MTLPrimitiveType arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_111)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_ib7igs : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLPrimitiveType arg1;
@property (strong) id arg2;
@property unsigned long arg3;
@end
@implementation _pq6yzx_BlockArgs_ib7igs
@end

typedef void  (^_ListenerTrampoline_33)(void * arg0, MTLPrimitiveType arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_33 _pq6yzx_wrapListenerBlock_ib7igs(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_33 weakSelfBlock = nil;
  _ListenerTrampoline_33 strongSelfBlock = [^void(void * arg0, MTLPrimitiveType arg1, id arg2, unsigned long arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ib7igs* args = [[_pq6yzx_BlockArgs_ib7igs alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_33)(void * waiter, void * arg0, MTLPrimitiveType arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_33 _pq6yzx_wrapBlockingBlock_ib7igs(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_33, ^void(void * arg0, MTLPrimitiveType arg1, id arg2, unsigned long arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ib7igs* args = [[_pq6yzx_BlockArgs_ib7igs alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ib7igs* args = [[_pq6yzx_BlockArgs_ib7igs alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_112)(void * sel, MTLPrimitiveType arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_ib7igs(id target, void * sel, MTLPrimitiveType arg1, id arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_112)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1tph48i : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLRegion arg1;
@end
@implementation _pq6yzx_BlockArgs_1tph48i
@end

typedef void  (^_ListenerTrampoline_34)(void * arg0, MTLRegion arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_34 _pq6yzx_wrapListenerBlock_1tph48i(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_34 weakSelfBlock = nil;
  _ListenerTrampoline_34 strongSelfBlock = [^void(void * arg0, MTLRegion arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1tph48i* args = [[_pq6yzx_BlockArgs_1tph48i alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_34)(void * waiter, void * arg0, MTLRegion arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_34 _pq6yzx_wrapBlockingBlock_1tph48i(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_34, ^void(void * arg0, MTLRegion arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1tph48i* args = [[_pq6yzx_BlockArgs_1tph48i alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1tph48i* args = [[_pq6yzx_BlockArgs_1tph48i alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_113)(void * sel, MTLRegion arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1tph48i(id target, void * sel, MTLRegion arg1) {
  return ((_ProtocolTrampoline_113)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef void  (^_ProtocolTrampoline_114)(void * sel, MTLRegion * arg1, MTLRegion * arg2, MTLSize arg3, MTLSparseTextureRegionAlignmentMode arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_2b3bq6(id target, void * sel, MTLRegion * arg1, MTLRegion * arg2, MTLSize arg3, MTLSparseTextureRegionAlignmentMode arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_114)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

typedef void  (^_ProtocolTrampoline_115)(void * sel, MTLRegion * arg1, MTLRegion * arg2, MTLSize arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_mtqqh0(id target, void * sel, MTLRegion * arg1, MTLRegion * arg2, MTLSize arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_115)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_117cvpq : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLRegion arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property void * arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@end
@implementation _pq6yzx_BlockArgs_117cvpq
@end

typedef void  (^_ListenerTrampoline_35)(void * arg0, MTLRegion arg1, unsigned long arg2, unsigned long arg3, void * arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_35 _pq6yzx_wrapListenerBlock_117cvpq(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_35 weakSelfBlock = nil;
  _ListenerTrampoline_35 strongSelfBlock = [^void(void * arg0, MTLRegion arg1, unsigned long arg2, unsigned long arg3, void * arg4, unsigned long arg5, unsigned long arg6) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_117cvpq* args = [[_pq6yzx_BlockArgs_117cvpq alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_35)(void * waiter, void * arg0, MTLRegion arg1, unsigned long arg2, unsigned long arg3, void * arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_35 _pq6yzx_wrapBlockingBlock_117cvpq(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_35, ^void(void * arg0, MTLRegion arg1, unsigned long arg2, unsigned long arg3, void * arg4, unsigned long arg5, unsigned long arg6), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_117cvpq* args = [[_pq6yzx_BlockArgs_117cvpq alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_117cvpq* args = [[_pq6yzx_BlockArgs_117cvpq alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_116)(void * sel, MTLRegion arg1, unsigned long arg2, unsigned long arg3, void * arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_117cvpq(id target, void * sel, MTLRegion arg1, unsigned long arg2, unsigned long arg3, void * arg4, unsigned long arg5, unsigned long arg6) {
  return ((_ProtocolTrampoline_116)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_dku27g : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLRegion arg1;
@property unsigned long arg2;
@property void * arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_dku27g
@end

typedef void  (^_ListenerTrampoline_36)(void * arg0, MTLRegion arg1, unsigned long arg2, void * arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_36 _pq6yzx_wrapListenerBlock_dku27g(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_36 weakSelfBlock = nil;
  _ListenerTrampoline_36 strongSelfBlock = [^void(void * arg0, MTLRegion arg1, unsigned long arg2, void * arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_dku27g* args = [[_pq6yzx_BlockArgs_dku27g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_36)(void * waiter, void * arg0, MTLRegion arg1, unsigned long arg2, void * arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_36 _pq6yzx_wrapBlockingBlock_dku27g(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_36, ^void(void * arg0, MTLRegion arg1, unsigned long arg2, void * arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_dku27g* args = [[_pq6yzx_BlockArgs_dku27g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_dku27g* args = [[_pq6yzx_BlockArgs_dku27g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_117)(void * sel, MTLRegion arg1, unsigned long arg2, void * arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_dku27g(id target, void * sel, MTLRegion arg1, unsigned long arg2, void * arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_117)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_h8cvd : NSObject
@property (copy) id block;
@property void * arg0;
@property struct MTLResourceID arg1;
@property unsigned long arg2;
@end
@implementation _pq6yzx_BlockArgs_h8cvd
@end

typedef void  (^_ListenerTrampoline_37)(void * arg0, struct MTLResourceID arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_37 _pq6yzx_wrapListenerBlock_h8cvd(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_37 weakSelfBlock = nil;
  _ListenerTrampoline_37 strongSelfBlock = [^void(void * arg0, struct MTLResourceID arg1, unsigned long arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_h8cvd* args = [[_pq6yzx_BlockArgs_h8cvd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_37)(void * waiter, void * arg0, struct MTLResourceID arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_37 _pq6yzx_wrapBlockingBlock_h8cvd(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_37, ^void(void * arg0, struct MTLResourceID arg1, unsigned long arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_h8cvd* args = [[_pq6yzx_BlockArgs_h8cvd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_h8cvd* args = [[_pq6yzx_BlockArgs_h8cvd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_118)(void * sel, struct MTLResourceID arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_h8cvd(id target, void * sel, struct MTLResourceID arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_118)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_2klnj8 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLSamplePosition * arg1;
@property unsigned long arg2;
@end
@implementation _pq6yzx_BlockArgs_2klnj8
@end

typedef void  (^_ListenerTrampoline_38)(void * arg0, MTLSamplePosition * arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_38 _pq6yzx_wrapListenerBlock_2klnj8(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_38 weakSelfBlock = nil;
  _ListenerTrampoline_38 strongSelfBlock = [^void(void * arg0, MTLSamplePosition * arg1, unsigned long arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2klnj8* args = [[_pq6yzx_BlockArgs_2klnj8 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_38)(void * waiter, void * arg0, MTLSamplePosition * arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_38 _pq6yzx_wrapBlockingBlock_2klnj8(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_38, ^void(void * arg0, MTLSamplePosition * arg1, unsigned long arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2klnj8* args = [[_pq6yzx_BlockArgs_2klnj8 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2klnj8* args = [[_pq6yzx_BlockArgs_2klnj8 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_119)(void * sel, MTLSamplePosition * arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_2klnj8(id target, void * sel, MTLSamplePosition * arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_119)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1udoslm : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLScissorRect arg1;
@end
@implementation _pq6yzx_BlockArgs_1udoslm
@end

typedef void  (^_ListenerTrampoline_39)(void * arg0, MTLScissorRect arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_39 _pq6yzx_wrapListenerBlock_1udoslm(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_39 weakSelfBlock = nil;
  _ListenerTrampoline_39 strongSelfBlock = [^void(void * arg0, MTLScissorRect arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1udoslm* args = [[_pq6yzx_BlockArgs_1udoslm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_39)(void * waiter, void * arg0, MTLScissorRect arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_39 _pq6yzx_wrapBlockingBlock_1udoslm(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_39, ^void(void * arg0, MTLScissorRect arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1udoslm* args = [[_pq6yzx_BlockArgs_1udoslm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1udoslm* args = [[_pq6yzx_BlockArgs_1udoslm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_120)(void * sel, MTLScissorRect arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1udoslm(id target, void * sel, MTLScissorRect arg1) {
  return ((_ProtocolTrampoline_120)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef void  (^_ProtocolTrampoline_121)(void * sel, MTLScissorRect * arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1onpil1(id target, void * sel, MTLScissorRect * arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_121)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_10udern : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property uint64_t arg2;
@property (copy) id arg3;
@end
@implementation _pq6yzx_BlockArgs_10udern
@end

typedef void  (^_ListenerTrampoline_40)(void * arg0, id arg1, uint64_t arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_40 _pq6yzx_wrapListenerBlock_10udern(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_40 weakSelfBlock = nil;
  _ListenerTrampoline_40 strongSelfBlock = [^void(void * arg0, id arg1, uint64_t arg2, id arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10udern* args = [[_pq6yzx_BlockArgs_10udern alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_40)(void * waiter, void * arg0, id arg1, uint64_t arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_40 _pq6yzx_wrapBlockingBlock_10udern(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_40, ^void(void * arg0, id arg1, uint64_t arg2, id arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10udern* args = [[_pq6yzx_BlockArgs_10udern alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10udern* args = [[_pq6yzx_BlockArgs_10udern alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_122)(void * sel, id arg1, uint64_t arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_10udern(id target, void * sel, id arg1, uint64_t arg2, id arg3) {
  return ((_ProtocolTrampoline_122)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_q1bpy1 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLSize arg1;
@end
@implementation _pq6yzx_BlockArgs_q1bpy1
@end

typedef void  (^_ListenerTrampoline_41)(void * arg0, MTLSize arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_41 _pq6yzx_wrapListenerBlock_q1bpy1(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_41 weakSelfBlock = nil;
  _ListenerTrampoline_41 strongSelfBlock = [^void(void * arg0, MTLSize arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_q1bpy1* args = [[_pq6yzx_BlockArgs_q1bpy1 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_41)(void * waiter, void * arg0, MTLSize arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_41 _pq6yzx_wrapBlockingBlock_q1bpy1(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_41, ^void(void * arg0, MTLSize arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_q1bpy1* args = [[_pq6yzx_BlockArgs_q1bpy1 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_q1bpy1* args = [[_pq6yzx_BlockArgs_q1bpy1 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_123)(void * sel, MTLSize arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_q1bpy1(id target, void * sel, MTLSize arg1) {
  return ((_ProtocolTrampoline_123)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_c7d6f1 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLSize arg1;
@property MTLSize arg2;
@end
@implementation _pq6yzx_BlockArgs_c7d6f1
@end

typedef void  (^_ListenerTrampoline_42)(void * arg0, MTLSize arg1, MTLSize arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_42 _pq6yzx_wrapListenerBlock_c7d6f1(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_42 weakSelfBlock = nil;
  _ListenerTrampoline_42 strongSelfBlock = [^void(void * arg0, MTLSize arg1, MTLSize arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_c7d6f1* args = [[_pq6yzx_BlockArgs_c7d6f1 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_42)(void * waiter, void * arg0, MTLSize arg1, MTLSize arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_42 _pq6yzx_wrapBlockingBlock_c7d6f1(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_42, ^void(void * arg0, MTLSize arg1, MTLSize arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_c7d6f1* args = [[_pq6yzx_BlockArgs_c7d6f1 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_c7d6f1* args = [[_pq6yzx_BlockArgs_c7d6f1 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_124)(void * sel, MTLSize arg1, MTLSize arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_c7d6f1(id target, void * sel, MTLSize arg1, MTLSize arg2) {
  return ((_ProtocolTrampoline_124)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_105lrwx : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLSize arg1;
@property MTLSize arg2;
@property MTLSize arg3;
@end
@implementation _pq6yzx_BlockArgs_105lrwx
@end

typedef void  (^_ListenerTrampoline_43)(void * arg0, MTLSize arg1, MTLSize arg2, MTLSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_43 _pq6yzx_wrapListenerBlock_105lrwx(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_43 weakSelfBlock = nil;
  _ListenerTrampoline_43 strongSelfBlock = [^void(void * arg0, MTLSize arg1, MTLSize arg2, MTLSize arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_105lrwx* args = [[_pq6yzx_BlockArgs_105lrwx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_43)(void * waiter, void * arg0, MTLSize arg1, MTLSize arg2, MTLSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_43 _pq6yzx_wrapBlockingBlock_105lrwx(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_43, ^void(void * arg0, MTLSize arg1, MTLSize arg2, MTLSize arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_105lrwx* args = [[_pq6yzx_BlockArgs_105lrwx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_105lrwx* args = [[_pq6yzx_BlockArgs_105lrwx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_125)(void * sel, MTLSize arg1, MTLSize arg2, MTLSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_105lrwx(id target, void * sel, MTLSize arg1, MTLSize arg2, MTLSize arg3) {
  return ((_ProtocolTrampoline_125)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1k7xa0x : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLStages arg1;
@property MTLStages arg2;
@end
@implementation _pq6yzx_BlockArgs_1k7xa0x
@end

typedef void  (^_ListenerTrampoline_44)(void * arg0, MTLStages arg1, MTLStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_44 _pq6yzx_wrapListenerBlock_1k7xa0x(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_44 weakSelfBlock = nil;
  _ListenerTrampoline_44 strongSelfBlock = [^void(void * arg0, MTLStages arg1, MTLStages arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1k7xa0x* args = [[_pq6yzx_BlockArgs_1k7xa0x alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_44)(void * waiter, void * arg0, MTLStages arg1, MTLStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_44 _pq6yzx_wrapBlockingBlock_1k7xa0x(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_44, ^void(void * arg0, MTLStages arg1, MTLStages arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1k7xa0x* args = [[_pq6yzx_BlockArgs_1k7xa0x alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1k7xa0x* args = [[_pq6yzx_BlockArgs_1k7xa0x alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_126)(void * sel, MTLStages arg1, MTLStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1k7xa0x(id target, void * sel, MTLStages arg1, MTLStages arg2) {
  return ((_ProtocolTrampoline_126)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_q11jco : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLStages arg1;
@property MTLStages arg2;
@property MTL4VisibilityOptions arg3;
@end
@implementation _pq6yzx_BlockArgs_q11jco
@end

typedef void  (^_ListenerTrampoline_45)(void * arg0, MTLStages arg1, MTLStages arg2, MTL4VisibilityOptions arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_45 _pq6yzx_wrapListenerBlock_q11jco(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_45 weakSelfBlock = nil;
  _ListenerTrampoline_45 strongSelfBlock = [^void(void * arg0, MTLStages arg1, MTLStages arg2, MTL4VisibilityOptions arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_q11jco* args = [[_pq6yzx_BlockArgs_q11jco alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_45)(void * waiter, void * arg0, MTLStages arg1, MTLStages arg2, MTL4VisibilityOptions arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_45 _pq6yzx_wrapBlockingBlock_q11jco(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_45, ^void(void * arg0, MTLStages arg1, MTLStages arg2, MTL4VisibilityOptions arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_q11jco* args = [[_pq6yzx_BlockArgs_q11jco alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_q11jco* args = [[_pq6yzx_BlockArgs_q11jco alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_127)(void * sel, MTLStages arg1, MTLStages arg2, MTL4VisibilityOptions arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_q11jco(id target, void * sel, MTLStages arg1, MTLStages arg2, MTL4VisibilityOptions arg3) {
  return ((_ProtocolTrampoline_127)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_p2yddn : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLStoreAction arg1;
@end
@implementation _pq6yzx_BlockArgs_p2yddn
@end

typedef void  (^_ListenerTrampoline_46)(void * arg0, MTLStoreAction arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_46 _pq6yzx_wrapListenerBlock_p2yddn(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_46 weakSelfBlock = nil;
  _ListenerTrampoline_46 strongSelfBlock = [^void(void * arg0, MTLStoreAction arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_p2yddn* args = [[_pq6yzx_BlockArgs_p2yddn alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_46)(void * waiter, void * arg0, MTLStoreAction arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_46 _pq6yzx_wrapBlockingBlock_p2yddn(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_46, ^void(void * arg0, MTLStoreAction arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_p2yddn* args = [[_pq6yzx_BlockArgs_p2yddn alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_p2yddn* args = [[_pq6yzx_BlockArgs_p2yddn alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_128)(void * sel, MTLStoreAction arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_p2yddn(id target, void * sel, MTLStoreAction arg1) {
  return ((_ProtocolTrampoline_128)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_19ca9v7 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLStoreActionOptions arg1;
@end
@implementation _pq6yzx_BlockArgs_19ca9v7
@end

typedef void  (^_ListenerTrampoline_47)(void * arg0, MTLStoreActionOptions arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_47 _pq6yzx_wrapListenerBlock_19ca9v7(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_47 weakSelfBlock = nil;
  _ListenerTrampoline_47 strongSelfBlock = [^void(void * arg0, MTLStoreActionOptions arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_19ca9v7* args = [[_pq6yzx_BlockArgs_19ca9v7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_47)(void * waiter, void * arg0, MTLStoreActionOptions arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_47 _pq6yzx_wrapBlockingBlock_19ca9v7(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_47, ^void(void * arg0, MTLStoreActionOptions arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_19ca9v7* args = [[_pq6yzx_BlockArgs_19ca9v7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_19ca9v7* args = [[_pq6yzx_BlockArgs_19ca9v7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_129)(void * sel, MTLStoreActionOptions arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_19ca9v7(id target, void * sel, MTLStoreActionOptions arg1) {
  return ((_ProtocolTrampoline_129)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_c89s3g : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLStoreActionOptions arg1;
@property unsigned long arg2;
@end
@implementation _pq6yzx_BlockArgs_c89s3g
@end

typedef void  (^_ListenerTrampoline_48)(void * arg0, MTLStoreActionOptions arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_48 _pq6yzx_wrapListenerBlock_c89s3g(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_48 weakSelfBlock = nil;
  _ListenerTrampoline_48 strongSelfBlock = [^void(void * arg0, MTLStoreActionOptions arg1, unsigned long arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_c89s3g* args = [[_pq6yzx_BlockArgs_c89s3g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_48)(void * waiter, void * arg0, MTLStoreActionOptions arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_48 _pq6yzx_wrapBlockingBlock_c89s3g(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_48, ^void(void * arg0, MTLStoreActionOptions arg1, unsigned long arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_c89s3g* args = [[_pq6yzx_BlockArgs_c89s3g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_c89s3g* args = [[_pq6yzx_BlockArgs_c89s3g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_130)(void * sel, MTLStoreActionOptions arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_c89s3g(id target, void * sel, MTLStoreActionOptions arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_130)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_15fd6bo : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLStoreAction arg1;
@property unsigned long arg2;
@end
@implementation _pq6yzx_BlockArgs_15fd6bo
@end

typedef void  (^_ListenerTrampoline_49)(void * arg0, MTLStoreAction arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_49 _pq6yzx_wrapListenerBlock_15fd6bo(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_49 weakSelfBlock = nil;
  _ListenerTrampoline_49 strongSelfBlock = [^void(void * arg0, MTLStoreAction arg1, unsigned long arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_15fd6bo* args = [[_pq6yzx_BlockArgs_15fd6bo alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_49)(void * waiter, void * arg0, MTLStoreAction arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_49 _pq6yzx_wrapBlockingBlock_15fd6bo(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_49, ^void(void * arg0, MTLStoreAction arg1, unsigned long arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_15fd6bo* args = [[_pq6yzx_BlockArgs_15fd6bo alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_15fd6bo* args = [[_pq6yzx_BlockArgs_15fd6bo alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_131)(void * sel, MTLStoreAction arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_15fd6bo(id target, void * sel, MTLStoreAction arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_131)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1cwyxnv : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property MTLTensorPlaneType arg3;
@property void * arg4;
@property (strong) id arg5;
@end
@implementation _pq6yzx_BlockArgs_1cwyxnv
@end

typedef void  (^_ListenerTrampoline_50)(void * arg0, id arg1, id arg2, MTLTensorPlaneType arg3, void * arg4, id arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_50 _pq6yzx_wrapListenerBlock_1cwyxnv(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_50 weakSelfBlock = nil;
  _ListenerTrampoline_50 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, MTLTensorPlaneType arg3, void * arg4, id arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1cwyxnv* args = [[_pq6yzx_BlockArgs_1cwyxnv alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_50)(void * waiter, void * arg0, id arg1, id arg2, MTLTensorPlaneType arg3, void * arg4, id arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_50 _pq6yzx_wrapBlockingBlock_1cwyxnv(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_50, ^void(void * arg0, id arg1, id arg2, MTLTensorPlaneType arg3, void * arg4, id arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1cwyxnv* args = [[_pq6yzx_BlockArgs_1cwyxnv alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1cwyxnv* args = [[_pq6yzx_BlockArgs_1cwyxnv alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_132)(void * sel, id arg1, id arg2, MTLTensorPlaneType arg3, void * arg4, id arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1cwyxnv(id target, void * sel, id arg1, id arg2, MTLTensorPlaneType arg3, void * arg4, id arg5) {
  return ((_ProtocolTrampoline_132)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_w066jz : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property void * arg3;
@property (strong) id arg4;
@end
@implementation _pq6yzx_BlockArgs_w066jz
@end

typedef void  (^_ListenerTrampoline_51)(void * arg0, id arg1, id arg2, void * arg3, id arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_51 _pq6yzx_wrapListenerBlock_w066jz(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_51 weakSelfBlock = nil;
  _ListenerTrampoline_51 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, void * arg3, id arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_w066jz* args = [[_pq6yzx_BlockArgs_w066jz alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_51)(void * waiter, void * arg0, id arg1, id arg2, void * arg3, id arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_51 _pq6yzx_wrapBlockingBlock_w066jz(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_51, ^void(void * arg0, id arg1, id arg2, void * arg3, id arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_w066jz* args = [[_pq6yzx_BlockArgs_w066jz alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_w066jz* args = [[_pq6yzx_BlockArgs_w066jz alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_133)(void * sel, id arg1, id arg2, void * arg3, id arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_w066jz(id target, void * sel, id arg1, id arg2, void * arg3, id arg4) {
  return ((_ProtocolTrampoline_133)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_oyxpvl : NSObject
@property (copy) id block;
@property void * arg0;
@property uint64_t * arg1;
@property uint64_t * arg2;
@end
@implementation _pq6yzx_BlockArgs_oyxpvl
@end

typedef void  (^_ListenerTrampoline_52)(void * arg0, uint64_t * arg1, uint64_t * arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_52 _pq6yzx_wrapListenerBlock_oyxpvl(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_52 weakSelfBlock = nil;
  _ListenerTrampoline_52 strongSelfBlock = [^void(void * arg0, uint64_t * arg1, uint64_t * arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_oyxpvl* args = [[_pq6yzx_BlockArgs_oyxpvl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_52)(void * waiter, void * arg0, uint64_t * arg1, uint64_t * arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_52 _pq6yzx_wrapBlockingBlock_oyxpvl(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_52, ^void(void * arg0, uint64_t * arg1, uint64_t * arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_oyxpvl* args = [[_pq6yzx_BlockArgs_oyxpvl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_oyxpvl* args = [[_pq6yzx_BlockArgs_oyxpvl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_134)(void * sel, uint64_t * arg1, uint64_t * arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_oyxpvl(id target, void * sel, uint64_t * arg1, uint64_t * arg2) {
  return ((_ProtocolTrampoline_134)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_2ds1co : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLTriangleFillMode arg1;
@end
@implementation _pq6yzx_BlockArgs_2ds1co
@end

typedef void  (^_ListenerTrampoline_53)(void * arg0, MTLTriangleFillMode arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_53 _pq6yzx_wrapListenerBlock_2ds1co(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_53 weakSelfBlock = nil;
  _ListenerTrampoline_53 strongSelfBlock = [^void(void * arg0, MTLTriangleFillMode arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2ds1co* args = [[_pq6yzx_BlockArgs_2ds1co alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_53)(void * waiter, void * arg0, MTLTriangleFillMode arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_53 _pq6yzx_wrapBlockingBlock_2ds1co(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_53, ^void(void * arg0, MTLTriangleFillMode arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2ds1co* args = [[_pq6yzx_BlockArgs_2ds1co alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2ds1co* args = [[_pq6yzx_BlockArgs_2ds1co alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_135)(void * sel, MTLTriangleFillMode arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_2ds1co(id target, void * sel, MTLTriangleFillMode arg1) {
  return ((_ProtocolTrampoline_135)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_u4fi78 : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLViewport arg1;
@end
@implementation _pq6yzx_BlockArgs_u4fi78
@end

typedef void  (^_ListenerTrampoline_54)(void * arg0, MTLViewport arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_54 _pq6yzx_wrapListenerBlock_u4fi78(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_54 weakSelfBlock = nil;
  _ListenerTrampoline_54 strongSelfBlock = [^void(void * arg0, MTLViewport arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_u4fi78* args = [[_pq6yzx_BlockArgs_u4fi78 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_54)(void * waiter, void * arg0, MTLViewport arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_54 _pq6yzx_wrapBlockingBlock_u4fi78(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_54, ^void(void * arg0, MTLViewport arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_u4fi78* args = [[_pq6yzx_BlockArgs_u4fi78 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_u4fi78* args = [[_pq6yzx_BlockArgs_u4fi78 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_136)(void * sel, MTLViewport arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_u4fi78(id target, void * sel, MTLViewport arg1) {
  return ((_ProtocolTrampoline_136)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef void  (^_ProtocolTrampoline_137)(void * sel, MTLViewport * arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_14nbhij(id target, void * sel, MTLViewport * arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_137)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1qjbcfl : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLVisibilityResultMode arg1;
@property unsigned long arg2;
@end
@implementation _pq6yzx_BlockArgs_1qjbcfl
@end

typedef void  (^_ListenerTrampoline_55)(void * arg0, MTLVisibilityResultMode arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_55 _pq6yzx_wrapListenerBlock_1qjbcfl(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_55 weakSelfBlock = nil;
  _ListenerTrampoline_55 strongSelfBlock = [^void(void * arg0, MTLVisibilityResultMode arg1, unsigned long arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1qjbcfl* args = [[_pq6yzx_BlockArgs_1qjbcfl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_55)(void * waiter, void * arg0, MTLVisibilityResultMode arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_55 _pq6yzx_wrapBlockingBlock_1qjbcfl(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_55, ^void(void * arg0, MTLVisibilityResultMode arg1, unsigned long arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1qjbcfl* args = [[_pq6yzx_BlockArgs_1qjbcfl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1qjbcfl* args = [[_pq6yzx_BlockArgs_1qjbcfl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_138)(void * sel, MTLVisibilityResultMode arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1qjbcfl(id target, void * sel, MTLVisibilityResultMode arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_138)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_2mr18g : NSObject
@property (copy) id block;
@property void * arg0;
@property MTLWinding arg1;
@end
@implementation _pq6yzx_BlockArgs_2mr18g
@end

typedef void  (^_ListenerTrampoline_56)(void * arg0, MTLWinding arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_56 _pq6yzx_wrapListenerBlock_2mr18g(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_56 weakSelfBlock = nil;
  _ListenerTrampoline_56 strongSelfBlock = [^void(void * arg0, MTLWinding arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2mr18g* args = [[_pq6yzx_BlockArgs_2mr18g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_56)(void * waiter, void * arg0, MTLWinding arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_56 _pq6yzx_wrapBlockingBlock_2mr18g(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_56, ^void(void * arg0, MTLWinding arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2mr18g* args = [[_pq6yzx_BlockArgs_2mr18g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2mr18g* args = [[_pq6yzx_BlockArgs_2mr18g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_139)(void * sel, MTLWinding arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_2mr18g(id target, void * sel, MTLWinding arg1) {
  return ((_ProtocolTrampoline_139)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_xpqfd7 : NSObject
@property (copy) id block;
@property void * arg0;
@property struct _NSRange arg1;
@end
@implementation _pq6yzx_BlockArgs_xpqfd7
@end

typedef void  (^_ListenerTrampoline_57)(void * arg0, struct _NSRange arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_57 _pq6yzx_wrapListenerBlock_xpqfd7(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_57 weakSelfBlock = nil;
  _ListenerTrampoline_57 strongSelfBlock = [^void(void * arg0, struct _NSRange arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xpqfd7* args = [[_pq6yzx_BlockArgs_xpqfd7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_57)(void * waiter, void * arg0, struct _NSRange arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_57 _pq6yzx_wrapBlockingBlock_xpqfd7(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_57, ^void(void * arg0, struct _NSRange arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xpqfd7* args = [[_pq6yzx_BlockArgs_xpqfd7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xpqfd7* args = [[_pq6yzx_BlockArgs_xpqfd7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_140)(void * sel, struct _NSRange arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_xpqfd7(id target, void * sel, struct _NSRange arg1) {
  return ((_ProtocolTrampoline_140)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_bklti2 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property (copy) id arg3;
@end
@implementation _pq6yzx_BlockArgs_bklti2
@end

typedef void  (^_ListenerTrampoline_58)(void * arg0, id arg1, id arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_58 _pq6yzx_wrapListenerBlock_bklti2(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_58 weakSelfBlock = nil;
  _ListenerTrampoline_58 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, id arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_bklti2* args = [[_pq6yzx_BlockArgs_bklti2 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_58)(void * waiter, void * arg0, id arg1, id arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_58 _pq6yzx_wrapBlockingBlock_bklti2(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_58, ^void(void * arg0, id arg1, id arg2, id arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_bklti2* args = [[_pq6yzx_BlockArgs_bklti2 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_bklti2* args = [[_pq6yzx_BlockArgs_bklti2 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_141)(void * sel, id arg1, id arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_bklti2(id target, void * sel, id arg1, id arg2, id arg3) {
  return ((_ProtocolTrampoline_141)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_ayxzy9 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property struct _NSRange arg2;
@end
@implementation _pq6yzx_BlockArgs_ayxzy9
@end

typedef void  (^_ListenerTrampoline_59)(void * arg0, id arg1, struct _NSRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_59 _pq6yzx_wrapListenerBlock_ayxzy9(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_59 weakSelfBlock = nil;
  _ListenerTrampoline_59 strongSelfBlock = [^void(void * arg0, id arg1, struct _NSRange arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ayxzy9* args = [[_pq6yzx_BlockArgs_ayxzy9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_59)(void * waiter, void * arg0, id arg1, struct _NSRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_59 _pq6yzx_wrapBlockingBlock_ayxzy9(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_59, ^void(void * arg0, id arg1, struct _NSRange arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ayxzy9* args = [[_pq6yzx_BlockArgs_ayxzy9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ayxzy9* args = [[_pq6yzx_BlockArgs_ayxzy9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_142)(void * sel, id arg1, struct _NSRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_ayxzy9(id target, void * sel, id arg1, struct _NSRange arg2) {
  return ((_ProtocolTrampoline_142)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1tz5yf : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@end
@implementation _pq6yzx_BlockArgs_1tz5yf
@end

typedef void  (^_ListenerTrampoline_60)(void * arg0, id arg1, id arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_60 _pq6yzx_wrapListenerBlock_1tz5yf(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_60 weakSelfBlock = nil;
  _ListenerTrampoline_60 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, id arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1tz5yf* args = [[_pq6yzx_BlockArgs_1tz5yf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_60)(void * waiter, void * arg0, id arg1, id arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_60 _pq6yzx_wrapBlockingBlock_1tz5yf(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_60, ^void(void * arg0, id arg1, id arg2, id arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1tz5yf* args = [[_pq6yzx_BlockArgs_1tz5yf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1tz5yf* args = [[_pq6yzx_BlockArgs_1tz5yf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_143)(void * sel, id arg1, id arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1tz5yf(id target, void * sel, id arg1, id arg2, id arg3) {
  return ((_ProtocolTrampoline_143)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef void *  (^_ProtocolTrampoline_144)(void * sel, unsigned long arg1);
__attribute__((visibility("default"))) __attribute__((used))
void *  _pq6yzx_protocolTrampoline_1ot4dqk(id target, void * sel, unsigned long arg1) {
  return ((_ProtocolTrampoline_144)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_zuf90e : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@end
@implementation _pq6yzx_BlockArgs_zuf90e
@end

typedef void  (^_ListenerTrampoline_61)(void * arg0, unsigned long arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_61 _pq6yzx_wrapListenerBlock_zuf90e(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_61 weakSelfBlock = nil;
  _ListenerTrampoline_61 strongSelfBlock = [^void(void * arg0, unsigned long arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_zuf90e* args = [[_pq6yzx_BlockArgs_zuf90e alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_61)(void * waiter, void * arg0, unsigned long arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_61 _pq6yzx_wrapBlockingBlock_zuf90e(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_61, ^void(void * arg0, unsigned long arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_zuf90e* args = [[_pq6yzx_BlockArgs_zuf90e alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_zuf90e* args = [[_pq6yzx_BlockArgs_zuf90e alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_10qn0pm : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@property MTLVertexAmplificationViewMapping * arg2;
@end
@implementation _pq6yzx_BlockArgs_10qn0pm
@end

typedef void  (^_ListenerTrampoline_62)(void * arg0, unsigned long arg1, MTLVertexAmplificationViewMapping * arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_62 _pq6yzx_wrapListenerBlock_10qn0pm(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_62 weakSelfBlock = nil;
  _ListenerTrampoline_62 strongSelfBlock = [^void(void * arg0, unsigned long arg1, MTLVertexAmplificationViewMapping * arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10qn0pm* args = [[_pq6yzx_BlockArgs_10qn0pm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_62)(void * waiter, void * arg0, unsigned long arg1, MTLVertexAmplificationViewMapping * arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_62 _pq6yzx_wrapBlockingBlock_10qn0pm(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_62, ^void(void * arg0, unsigned long arg1, MTLVertexAmplificationViewMapping * arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10qn0pm* args = [[_pq6yzx_BlockArgs_10qn0pm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10qn0pm* args = [[_pq6yzx_BlockArgs_10qn0pm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_145)(void * sel, unsigned long arg1, MTLVertexAmplificationViewMapping * arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_10qn0pm(id target, void * sel, unsigned long arg1, MTLVertexAmplificationViewMapping * arg2) {
  return ((_ProtocolTrampoline_145)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_199s8vf : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@property unsigned long arg2;
@end
@implementation _pq6yzx_BlockArgs_199s8vf
@end

typedef void  (^_ListenerTrampoline_63)(void * arg0, unsigned long arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_63 _pq6yzx_wrapListenerBlock_199s8vf(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_63 weakSelfBlock = nil;
  _ListenerTrampoline_63 strongSelfBlock = [^void(void * arg0, unsigned long arg1, unsigned long arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_199s8vf* args = [[_pq6yzx_BlockArgs_199s8vf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_63)(void * waiter, void * arg0, unsigned long arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_63 _pq6yzx_wrapBlockingBlock_199s8vf(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_63, ^void(void * arg0, unsigned long arg1, unsigned long arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_199s8vf* args = [[_pq6yzx_BlockArgs_199s8vf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_199s8vf* args = [[_pq6yzx_BlockArgs_199s8vf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_146)(void * sel, unsigned long arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_199s8vf(id target, void * sel, unsigned long arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_146)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1oog5zo : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@end
@implementation _pq6yzx_BlockArgs_1oog5zo
@end

typedef void  (^_ListenerTrampoline_64)(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_64 _pq6yzx_wrapListenerBlock_1oog5zo(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_64 weakSelfBlock = nil;
  _ListenerTrampoline_64 strongSelfBlock = [^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1oog5zo* args = [[_pq6yzx_BlockArgs_1oog5zo alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_64)(void * waiter, void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_64 _pq6yzx_wrapBlockingBlock_1oog5zo(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_64, ^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1oog5zo* args = [[_pq6yzx_BlockArgs_1oog5zo alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1oog5zo* args = [[_pq6yzx_BlockArgs_1oog5zo alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_147)(void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1oog5zo(id target, void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_147)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_mbxyo5 : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@property unsigned long arg7;
@end
@implementation _pq6yzx_BlockArgs_mbxyo5
@end

typedef void  (^_ListenerTrampoline_65)(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_65 _pq6yzx_wrapListenerBlock_mbxyo5(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_65 weakSelfBlock = nil;
  _ListenerTrampoline_65 strongSelfBlock = [^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_mbxyo5* args = [[_pq6yzx_BlockArgs_mbxyo5 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_65)(void * waiter, void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_65 _pq6yzx_wrapBlockingBlock_mbxyo5(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_65, ^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_mbxyo5* args = [[_pq6yzx_BlockArgs_mbxyo5 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_mbxyo5* args = [[_pq6yzx_BlockArgs_mbxyo5 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_148)(void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_mbxyo5(id target, void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7) {
  return ((_ProtocolTrampoline_148)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1uu7jhl : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@property unsigned long arg7;
@property (strong) id arg8;
@property unsigned long arg9;
@property unsigned long arg10;
@end
@implementation _pq6yzx_BlockArgs_1uu7jhl
@end

typedef void  (^_ListenerTrampoline_66)(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, id arg8, unsigned long arg9, unsigned long arg10);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_66 _pq6yzx_wrapListenerBlock_1uu7jhl(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_66 weakSelfBlock = nil;
  _ListenerTrampoline_66 strongSelfBlock = [^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, id arg8, unsigned long arg9, unsigned long arg10) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1uu7jhl* args = [[_pq6yzx_BlockArgs_1uu7jhl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_66)(void * waiter, void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, id arg8, unsigned long arg9, unsigned long arg10);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_66 _pq6yzx_wrapBlockingBlock_1uu7jhl(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_66, ^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, id arg8, unsigned long arg9, unsigned long arg10), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1uu7jhl* args = [[_pq6yzx_BlockArgs_1uu7jhl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1uu7jhl* args = [[_pq6yzx_BlockArgs_1uu7jhl alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_149)(void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, id arg8, unsigned long arg9, unsigned long arg10);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1uu7jhl(id target, void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, id arg8, unsigned long arg9, unsigned long arg10) {
  return ((_ProtocolTrampoline_149)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1dmhn7g : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@property (strong) id arg6;
@property unsigned long arg7;
@property unsigned long arg8;
@property unsigned long arg9;
@end
@implementation _pq6yzx_BlockArgs_1dmhn7g
@end

typedef void  (^_ListenerTrampoline_67)(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_67 _pq6yzx_wrapListenerBlock_1dmhn7g(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_67 weakSelfBlock = nil;
  _ListenerTrampoline_67 strongSelfBlock = [^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1dmhn7g* args = [[_pq6yzx_BlockArgs_1dmhn7g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_67)(void * waiter, void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_67 _pq6yzx_wrapBlockingBlock_1dmhn7g(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_67, ^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1dmhn7g* args = [[_pq6yzx_BlockArgs_1dmhn7g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1dmhn7g* args = [[_pq6yzx_BlockArgs_1dmhn7g alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_150)(void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1dmhn7g(id target, void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9) {
  return ((_ProtocolTrampoline_150)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_zat2vc : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@property (strong) id arg6;
@property unsigned long arg7;
@property unsigned long arg8;
@property unsigned long arg9;
@property (strong) id arg10;
@property unsigned long arg11;
@property unsigned long arg12;
@end
@implementation _pq6yzx_BlockArgs_zat2vc
@end

typedef void  (^_ListenerTrampoline_68)(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, id arg10, unsigned long arg11, unsigned long arg12);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_68 _pq6yzx_wrapListenerBlock_zat2vc(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_68 weakSelfBlock = nil;
  _ListenerTrampoline_68 strongSelfBlock = [^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, id arg10, unsigned long arg11, unsigned long arg12) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_zat2vc* args = [[_pq6yzx_BlockArgs_zat2vc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      args.arg11 = arg11;
      args.arg12 = arg12;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_68)(void * waiter, void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, id arg10, unsigned long arg11, unsigned long arg12);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_68 _pq6yzx_wrapBlockingBlock_zat2vc(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_68, ^void(void * arg0, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, id arg10, unsigned long arg11, unsigned long arg12), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_zat2vc* args = [[_pq6yzx_BlockArgs_zat2vc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      args.arg11 = arg11;
      args.arg12 = arg12;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_zat2vc* args = [[_pq6yzx_BlockArgs_zat2vc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      args.arg11 = arg11;
      args.arg12 = arg12;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_151)(void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, id arg10, unsigned long arg11, unsigned long arg12);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_zat2vc(id target, void * sel, unsigned long arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, id arg10, unsigned long arg11, unsigned long arg12) {
  return ((_ProtocolTrampoline_151)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11, arg12);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1dwhg9c : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@property (strong) id arg2;
@property unsigned long arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@end
@implementation _pq6yzx_BlockArgs_1dwhg9c
@end

typedef void  (^_ListenerTrampoline_69)(void * arg0, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_69 _pq6yzx_wrapListenerBlock_1dwhg9c(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_69 weakSelfBlock = nil;
  _ListenerTrampoline_69 strongSelfBlock = [^void(void * arg0, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1dwhg9c* args = [[_pq6yzx_BlockArgs_1dwhg9c alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_69)(void * waiter, void * arg0, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_69 _pq6yzx_wrapBlockingBlock_1dwhg9c(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_69, ^void(void * arg0, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1dwhg9c* args = [[_pq6yzx_BlockArgs_1dwhg9c alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1dwhg9c* args = [[_pq6yzx_BlockArgs_1dwhg9c alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_152)(void * sel, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1dwhg9c(id target, void * sel, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_152)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_14lphdv : NSObject
@property (copy) id block;
@property void * arg0;
@property unsigned long arg1;
@property (strong) id arg2;
@property unsigned long arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@property (strong) id arg6;
@property unsigned long arg7;
@end
@implementation _pq6yzx_BlockArgs_14lphdv
@end

typedef void  (^_ListenerTrampoline_70)(void * arg0, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_70 _pq6yzx_wrapListenerBlock_14lphdv(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_70 weakSelfBlock = nil;
  _ListenerTrampoline_70 strongSelfBlock = [^void(void * arg0, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_14lphdv* args = [[_pq6yzx_BlockArgs_14lphdv alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_70)(void * waiter, void * arg0, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_70 _pq6yzx_wrapBlockingBlock_14lphdv(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_70, ^void(void * arg0, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_14lphdv* args = [[_pq6yzx_BlockArgs_14lphdv alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_14lphdv* args = [[_pq6yzx_BlockArgs_14lphdv alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_153)(void * sel, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_14lphdv(id target, void * sel, unsigned long arg1, id arg2, unsigned long arg3, id arg4, unsigned long arg5, id arg6, unsigned long arg7) {
  return ((_ProtocolTrampoline_153)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_wjoxwn : NSObject
@property (copy) id block;
@property void * arg0;
@property uint32_t arg1;
@end
@implementation _pq6yzx_BlockArgs_wjoxwn
@end

typedef void  (^_ListenerTrampoline_71)(void * arg0, uint32_t arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_71 _pq6yzx_wrapListenerBlock_wjoxwn(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_71 weakSelfBlock = nil;
  _ListenerTrampoline_71 strongSelfBlock = [^void(void * arg0, uint32_t arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_wjoxwn* args = [[_pq6yzx_BlockArgs_wjoxwn alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_71)(void * waiter, void * arg0, uint32_t arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_71 _pq6yzx_wrapBlockingBlock_wjoxwn(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_71, ^void(void * arg0, uint32_t arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_wjoxwn* args = [[_pq6yzx_BlockArgs_wjoxwn alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_wjoxwn* args = [[_pq6yzx_BlockArgs_wjoxwn alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_154)(void * sel, uint32_t arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_wjoxwn(id target, void * sel, uint32_t arg1) {
  return ((_ProtocolTrampoline_154)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1og8d8h : NSObject
@property (copy) id block;
@property void * arg0;
@property uint32_t arg1;
@property uint32_t arg2;
@end
@implementation _pq6yzx_BlockArgs_1og8d8h
@end

typedef void  (^_ListenerTrampoline_72)(void * arg0, uint32_t arg1, uint32_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_72 _pq6yzx_wrapListenerBlock_1og8d8h(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_72 weakSelfBlock = nil;
  _ListenerTrampoline_72 strongSelfBlock = [^void(void * arg0, uint32_t arg1, uint32_t arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1og8d8h* args = [[_pq6yzx_BlockArgs_1og8d8h alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_72)(void * waiter, void * arg0, uint32_t arg1, uint32_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_72 _pq6yzx_wrapBlockingBlock_1og8d8h(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_72, ^void(void * arg0, uint32_t arg1, uint32_t arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1og8d8h* args = [[_pq6yzx_BlockArgs_1og8d8h alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1og8d8h* args = [[_pq6yzx_BlockArgs_1og8d8h alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_155)(void * sel, uint32_t arg1, uint32_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1og8d8h(id target, void * sel, uint32_t arg1, uint32_t arg2) {
  return ((_ProtocolTrampoline_155)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1d4g4wu : NSObject
@property (copy) id block;
@property void * arg0;
@property uint64_t arg1;
@end
@implementation _pq6yzx_BlockArgs_1d4g4wu
@end

typedef void  (^_ListenerTrampoline_73)(void * arg0, uint64_t arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_73 _pq6yzx_wrapListenerBlock_1d4g4wu(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_73 weakSelfBlock = nil;
  _ListenerTrampoline_73 strongSelfBlock = [^void(void * arg0, uint64_t arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1d4g4wu* args = [[_pq6yzx_BlockArgs_1d4g4wu alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_73)(void * waiter, void * arg0, uint64_t arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_73 _pq6yzx_wrapBlockingBlock_1d4g4wu(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_73, ^void(void * arg0, uint64_t arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1d4g4wu* args = [[_pq6yzx_BlockArgs_1d4g4wu alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1d4g4wu* args = [[_pq6yzx_BlockArgs_1d4g4wu alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_156)(void * sel, uint64_t arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1d4g4wu(id target, void * sel, uint64_t arg1) {
  return ((_ProtocolTrampoline_156)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_10lndml : NSObject
@property (copy) id block;
@property void * arg0;
@property BOOL arg1;
@end
@implementation _pq6yzx_BlockArgs_10lndml
@end

typedef void  (^_ListenerTrampoline_74)(void * arg0, BOOL arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_74 _pq6yzx_wrapListenerBlock_10lndml(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_74 weakSelfBlock = nil;
  _ListenerTrampoline_74 strongSelfBlock = [^void(void * arg0, BOOL arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10lndml* args = [[_pq6yzx_BlockArgs_10lndml alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_74)(void * waiter, void * arg0, BOOL arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_74 _pq6yzx_wrapBlockingBlock_10lndml(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_74, ^void(void * arg0, BOOL arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10lndml* args = [[_pq6yzx_BlockArgs_10lndml alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10lndml* args = [[_pq6yzx_BlockArgs_10lndml alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_157)(void * sel, BOOL arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_10lndml(id target, void * sel, BOOL arg1) {
  return ((_ProtocolTrampoline_157)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1fcaigd : NSObject
@property (copy) id block;
@property void * arg0;
@property float arg1;
@end
@implementation _pq6yzx_BlockArgs_1fcaigd
@end

typedef void  (^_ListenerTrampoline_75)(void * arg0, float arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_75 _pq6yzx_wrapListenerBlock_1fcaigd(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_75 weakSelfBlock = nil;
  _ListenerTrampoline_75 strongSelfBlock = [^void(void * arg0, float arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1fcaigd* args = [[_pq6yzx_BlockArgs_1fcaigd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_75)(void * waiter, void * arg0, float arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_75 _pq6yzx_wrapBlockingBlock_1fcaigd(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_75, ^void(void * arg0, float arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1fcaigd* args = [[_pq6yzx_BlockArgs_1fcaigd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1fcaigd* args = [[_pq6yzx_BlockArgs_1fcaigd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_158)(void * sel, float arg1);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1fcaigd(id target, void * sel, float arg1) {
  return ((_ProtocolTrampoline_158)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_bei7p : NSObject
@property (copy) id block;
@property void * arg0;
@property float arg1;
@property float arg2;
@end
@implementation _pq6yzx_BlockArgs_bei7p
@end

typedef void  (^_ListenerTrampoline_76)(void * arg0, float arg1, float arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_76 _pq6yzx_wrapListenerBlock_bei7p(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_76 weakSelfBlock = nil;
  _ListenerTrampoline_76 strongSelfBlock = [^void(void * arg0, float arg1, float arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_bei7p* args = [[_pq6yzx_BlockArgs_bei7p alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_76)(void * waiter, void * arg0, float arg1, float arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_76 _pq6yzx_wrapBlockingBlock_bei7p(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_76, ^void(void * arg0, float arg1, float arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_bei7p* args = [[_pq6yzx_BlockArgs_bei7p alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_bei7p* args = [[_pq6yzx_BlockArgs_bei7p alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_159)(void * sel, float arg1, float arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_bei7p(id target, void * sel, float arg1, float arg2) {
  return ((_ProtocolTrampoline_159)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_hb35y5 : NSObject
@property (copy) id block;
@property void * arg0;
@property float arg1;
@property float arg2;
@property float arg3;
@end
@implementation _pq6yzx_BlockArgs_hb35y5
@end

typedef void  (^_ListenerTrampoline_77)(void * arg0, float arg1, float arg2, float arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_77 _pq6yzx_wrapListenerBlock_hb35y5(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_77 weakSelfBlock = nil;
  _ListenerTrampoline_77 strongSelfBlock = [^void(void * arg0, float arg1, float arg2, float arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_hb35y5* args = [[_pq6yzx_BlockArgs_hb35y5 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_77)(void * waiter, void * arg0, float arg1, float arg2, float arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_77 _pq6yzx_wrapBlockingBlock_hb35y5(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_77, ^void(void * arg0, float arg1, float arg2, float arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_hb35y5* args = [[_pq6yzx_BlockArgs_hb35y5 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_hb35y5* args = [[_pq6yzx_BlockArgs_hb35y5 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_160)(void * sel, float arg1, float arg2, float arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_hb35y5(id target, void * sel, float arg1, float arg2, float arg3) {
  return ((_ProtocolTrampoline_160)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_i67yw5 : NSObject
@property (copy) id block;
@property void * arg0;
@property float arg1;
@property float arg2;
@property float arg3;
@property float arg4;
@end
@implementation _pq6yzx_BlockArgs_i67yw5
@end

typedef void  (^_ListenerTrampoline_78)(void * arg0, float arg1, float arg2, float arg3, float arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_78 _pq6yzx_wrapListenerBlock_i67yw5(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_78 weakSelfBlock = nil;
  _ListenerTrampoline_78 strongSelfBlock = [^void(void * arg0, float arg1, float arg2, float arg3, float arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_i67yw5* args = [[_pq6yzx_BlockArgs_i67yw5 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_78)(void * waiter, void * arg0, float arg1, float arg2, float arg3, float arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_78 _pq6yzx_wrapBlockingBlock_i67yw5(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_78, ^void(void * arg0, float arg1, float arg2, float arg3, float arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_i67yw5* args = [[_pq6yzx_BlockArgs_i67yw5 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_i67yw5* args = [[_pq6yzx_BlockArgs_i67yw5 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_161)(void * sel, float arg1, float arg2, float arg3, float arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_i67yw5(id target, void * sel, float arg1, float arg2, float arg3, float arg4) {
  return ((_ProtocolTrampoline_161)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_143qaz3 : NSObject
@property (copy) id block;
@property void * arg0;
@property void * arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@property (strong) id arg4;
@end
@implementation _pq6yzx_BlockArgs_143qaz3
@end

typedef void  (^_ListenerTrampoline_79)(void * arg0, void * arg1, id arg2, id arg3, id arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_79 _pq6yzx_wrapListenerBlock_143qaz3(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_79 weakSelfBlock = nil;
  _ListenerTrampoline_79 strongSelfBlock = [^void(void * arg0, void * arg1, id arg2, id arg3, id arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_143qaz3* args = [[_pq6yzx_BlockArgs_143qaz3 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_79)(void * waiter, void * arg0, void * arg1, id arg2, id arg3, id arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_79 _pq6yzx_wrapBlockingBlock_143qaz3(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_79, ^void(void * arg0, void * arg1, id arg2, id arg3, id arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_143qaz3* args = [[_pq6yzx_BlockArgs_143qaz3 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_143qaz3* args = [[_pq6yzx_BlockArgs_143qaz3 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_162)(void * sel, void * arg1, id arg2, id arg3, id arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_143qaz3(id target, void * sel, void * arg1, id arg2, id arg3, id arg4) {
  return ((_ProtocolTrampoline_162)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_ggvx87 : NSObject
@property (copy) id block;
@property void * arg0;
@property void * arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@property (strong) id arg4;
@property MTLTensorPlaneType arg5;
@end
@implementation _pq6yzx_BlockArgs_ggvx87
@end

typedef void  (^_ListenerTrampoline_80)(void * arg0, void * arg1, id arg2, id arg3, id arg4, MTLTensorPlaneType arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_80 _pq6yzx_wrapListenerBlock_ggvx87(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_80 weakSelfBlock = nil;
  _ListenerTrampoline_80 strongSelfBlock = [^void(void * arg0, void * arg1, id arg2, id arg3, id arg4, MTLTensorPlaneType arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ggvx87* args = [[_pq6yzx_BlockArgs_ggvx87 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_80)(void * waiter, void * arg0, void * arg1, id arg2, id arg3, id arg4, MTLTensorPlaneType arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_80 _pq6yzx_wrapBlockingBlock_ggvx87(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_80, ^void(void * arg0, void * arg1, id arg2, id arg3, id arg4, MTLTensorPlaneType arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ggvx87* args = [[_pq6yzx_BlockArgs_ggvx87 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ggvx87* args = [[_pq6yzx_BlockArgs_ggvx87 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_163)(void * sel, void * arg1, id arg2, id arg3, id arg4, MTLTensorPlaneType arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_ggvx87(id target, void * sel, void * arg1, id arg2, id arg3, id arg4, MTLTensorPlaneType arg5) {
  return ((_ProtocolTrampoline_163)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1rw9p8k : NSObject
@property (copy) id block;
@property void * arg0;
@property void * arg1;
@property unsigned long arg2;
@property MTLRegion arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_1rw9p8k
@end

typedef void  (^_ListenerTrampoline_81)(void * arg0, void * arg1, unsigned long arg2, MTLRegion arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_81 _pq6yzx_wrapListenerBlock_1rw9p8k(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_81 weakSelfBlock = nil;
  _ListenerTrampoline_81 strongSelfBlock = [^void(void * arg0, void * arg1, unsigned long arg2, MTLRegion arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1rw9p8k* args = [[_pq6yzx_BlockArgs_1rw9p8k alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_81)(void * waiter, void * arg0, void * arg1, unsigned long arg2, MTLRegion arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_81 _pq6yzx_wrapBlockingBlock_1rw9p8k(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_81, ^void(void * arg0, void * arg1, unsigned long arg2, MTLRegion arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1rw9p8k* args = [[_pq6yzx_BlockArgs_1rw9p8k alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1rw9p8k* args = [[_pq6yzx_BlockArgs_1rw9p8k alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_164)(void * sel, void * arg1, unsigned long arg2, MTLRegion arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1rw9p8k(id target, void * sel, void * arg1, unsigned long arg2, MTLRegion arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_164)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_e4uq9v : NSObject
@property (copy) id block;
@property void * arg0;
@property void * arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@end
@implementation _pq6yzx_BlockArgs_e4uq9v
@end

typedef void  (^_ListenerTrampoline_82)(void * arg0, void * arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_82 _pq6yzx_wrapListenerBlock_e4uq9v(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_82 weakSelfBlock = nil;
  _ListenerTrampoline_82 strongSelfBlock = [^void(void * arg0, void * arg1, unsigned long arg2, unsigned long arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_e4uq9v* args = [[_pq6yzx_BlockArgs_e4uq9v alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_82)(void * waiter, void * arg0, void * arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_82 _pq6yzx_wrapBlockingBlock_e4uq9v(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_82, ^void(void * arg0, void * arg1, unsigned long arg2, unsigned long arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_e4uq9v* args = [[_pq6yzx_BlockArgs_e4uq9v alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_e4uq9v* args = [[_pq6yzx_BlockArgs_e4uq9v alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_165)(void * sel, void * arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_e4uq9v(id target, void * sel, void * arg1, unsigned long arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_165)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_q8n2i : NSObject
@property (copy) id block;
@property void * arg0;
@property void * arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property MTLRegion arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@end
@implementation _pq6yzx_BlockArgs_q8n2i
@end

typedef void  (^_ListenerTrampoline_83)(void * arg0, void * arg1, unsigned long arg2, unsigned long arg3, MTLRegion arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_83 _pq6yzx_wrapListenerBlock_q8n2i(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_83 weakSelfBlock = nil;
  _ListenerTrampoline_83 strongSelfBlock = [^void(void * arg0, void * arg1, unsigned long arg2, unsigned long arg3, MTLRegion arg4, unsigned long arg5, unsigned long arg6) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_q8n2i* args = [[_pq6yzx_BlockArgs_q8n2i alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_83)(void * waiter, void * arg0, void * arg1, unsigned long arg2, unsigned long arg3, MTLRegion arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_83 _pq6yzx_wrapBlockingBlock_q8n2i(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_83, ^void(void * arg0, void * arg1, unsigned long arg2, unsigned long arg3, MTLRegion arg4, unsigned long arg5, unsigned long arg6), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_q8n2i* args = [[_pq6yzx_BlockArgs_q8n2i alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_q8n2i* args = [[_pq6yzx_BlockArgs_q8n2i alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_166)(void * sel, void * arg1, unsigned long arg2, unsigned long arg3, MTLRegion arg4, unsigned long arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_q8n2i(id target, void * sel, void * arg1, unsigned long arg2, unsigned long arg3, MTLRegion arg4, unsigned long arg5, unsigned long arg6) {
  return ((_ProtocolTrampoline_166)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_jnydkc : NSObject
@property (copy) id block;
@property void * arg0;
@property void * arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_jnydkc
@end

typedef void  (^_ListenerTrampoline_84)(void * arg0, void * arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_84 _pq6yzx_wrapListenerBlock_jnydkc(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_84 weakSelfBlock = nil;
  _ListenerTrampoline_84 strongSelfBlock = [^void(void * arg0, void * arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_jnydkc* args = [[_pq6yzx_BlockArgs_jnydkc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_84)(void * waiter, void * arg0, void * arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_84 _pq6yzx_wrapBlockingBlock_jnydkc(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_84, ^void(void * arg0, void * arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_jnydkc* args = [[_pq6yzx_BlockArgs_jnydkc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_jnydkc* args = [[_pq6yzx_BlockArgs_jnydkc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_167)(void * sel, void * arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_jnydkc(id target, void * sel, void * arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_167)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_jpad1l : NSObject
@property (copy) id block;
@property void * arg0;
@property void * arg1;
@property unsigned long arg2;
@property (strong) id arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_jpad1l
@end

typedef void  (^_ListenerTrampoline_85)(void * arg0, void * arg1, unsigned long arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_85 _pq6yzx_wrapListenerBlock_jpad1l(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_85 weakSelfBlock = nil;
  _ListenerTrampoline_85 strongSelfBlock = [^void(void * arg0, void * arg1, unsigned long arg2, id arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_jpad1l* args = [[_pq6yzx_BlockArgs_jpad1l alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_85)(void * waiter, void * arg0, void * arg1, unsigned long arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_85 _pq6yzx_wrapBlockingBlock_jpad1l(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_85, ^void(void * arg0, void * arg1, unsigned long arg2, id arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_jpad1l* args = [[_pq6yzx_BlockArgs_jpad1l alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_jpad1l* args = [[_pq6yzx_BlockArgs_jpad1l alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_168)(void * sel, void * arg1, unsigned long arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_jpad1l(id target, void * sel, void * arg1, unsigned long arg2, id arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_168)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1baco99 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property MTLRenderStages arg2;
@end
@implementation _pq6yzx_BlockArgs_1baco99
@end

typedef void  (^_ListenerTrampoline_86)(void * arg0, id arg1, MTLRenderStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_86 _pq6yzx_wrapListenerBlock_1baco99(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_86 weakSelfBlock = nil;
  _ListenerTrampoline_86 strongSelfBlock = [^void(void * arg0, id arg1, MTLRenderStages arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1baco99* args = [[_pq6yzx_BlockArgs_1baco99 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_86)(void * waiter, void * arg0, id arg1, MTLRenderStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_86 _pq6yzx_wrapBlockingBlock_1baco99(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_86, ^void(void * arg0, id arg1, MTLRenderStages arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1baco99* args = [[_pq6yzx_BlockArgs_1baco99 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1baco99* args = [[_pq6yzx_BlockArgs_1baco99 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_169)(void * sel, id arg1, MTLRenderStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1baco99(id target, void * sel, id arg1, MTLRenderStages arg2) {
  return ((_ProtocolTrampoline_169)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef void  (^_ProtocolTrampoline_170)(void * sel, id * arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1050wct(id target, void * sel, id * arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_170)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef void  (^_ProtocolTrampoline_171)(void * sel, id * arg1, unsigned long arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_l5u0sz(id target, void * sel, id * arg1, unsigned long arg2, id arg3) {
  return ((_ProtocolTrampoline_171)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1ilpgxi : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property struct _NSRange arg2;
@property struct MTL4BufferRange arg3;
@property (strong) id arg4;
@property (strong) id arg5;
@end
@implementation _pq6yzx_BlockArgs_1ilpgxi
@end

typedef void  (^_ListenerTrampoline_87)(void * arg0, id arg1, struct _NSRange arg2, struct MTL4BufferRange arg3, id arg4, id arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_87 _pq6yzx_wrapListenerBlock_1ilpgxi(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_87 weakSelfBlock = nil;
  _ListenerTrampoline_87 strongSelfBlock = [^void(void * arg0, id arg1, struct _NSRange arg2, struct MTL4BufferRange arg3, id arg4, id arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1ilpgxi* args = [[_pq6yzx_BlockArgs_1ilpgxi alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_87)(void * waiter, void * arg0, id arg1, struct _NSRange arg2, struct MTL4BufferRange arg3, id arg4, id arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_87 _pq6yzx_wrapBlockingBlock_1ilpgxi(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_87, ^void(void * arg0, id arg1, struct _NSRange arg2, struct MTL4BufferRange arg3, id arg4, id arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1ilpgxi* args = [[_pq6yzx_BlockArgs_1ilpgxi alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1ilpgxi* args = [[_pq6yzx_BlockArgs_1ilpgxi alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_172)(void * sel, id arg1, struct _NSRange arg2, struct MTL4BufferRange arg3, id arg4, id arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1ilpgxi(id target, void * sel, id arg1, struct _NSRange arg2, struct MTL4BufferRange arg3, id arg4, id arg5) {
  return ((_ProtocolTrampoline_172)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_wy9lus : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@end
@implementation _pq6yzx_BlockArgs_wy9lus
@end

typedef void  (^_ListenerTrampoline_88)(void * arg0, id arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_88 _pq6yzx_wrapListenerBlock_wy9lus(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_88 weakSelfBlock = nil;
  _ListenerTrampoline_88 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_wy9lus* args = [[_pq6yzx_BlockArgs_wy9lus alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_88)(void * waiter, void * arg0, id arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_88 _pq6yzx_wrapBlockingBlock_wy9lus(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_88, ^void(void * arg0, id arg1, unsigned long arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_wy9lus* args = [[_pq6yzx_BlockArgs_wy9lus alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_wy9lus* args = [[_pq6yzx_BlockArgs_wy9lus alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_173)(void * sel, id arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_wy9lus(id target, void * sel, id arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_173)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_60qsiq : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property struct MTL4BufferRange arg3;
@end
@implementation _pq6yzx_BlockArgs_60qsiq
@end

typedef void  (^_ListenerTrampoline_89)(void * arg0, id arg1, id arg2, struct MTL4BufferRange arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_89 _pq6yzx_wrapListenerBlock_60qsiq(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_89 weakSelfBlock = nil;
  _ListenerTrampoline_89 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, struct MTL4BufferRange arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_60qsiq* args = [[_pq6yzx_BlockArgs_60qsiq alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_89)(void * waiter, void * arg0, id arg1, id arg2, struct MTL4BufferRange arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_89 _pq6yzx_wrapBlockingBlock_60qsiq(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_89, ^void(void * arg0, id arg1, id arg2, struct MTL4BufferRange arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_60qsiq* args = [[_pq6yzx_BlockArgs_60qsiq alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_60qsiq* args = [[_pq6yzx_BlockArgs_60qsiq alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_174)(void * sel, id arg1, id arg2, struct MTL4BufferRange arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_60qsiq(id target, void * sel, id arg1, id arg2, struct MTL4BufferRange arg3) {
  return ((_ProtocolTrampoline_174)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_a9vel4 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@property struct MTL4BufferRange arg4;
@end
@implementation _pq6yzx_BlockArgs_a9vel4
@end

typedef void  (^_ListenerTrampoline_90)(void * arg0, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_90 _pq6yzx_wrapListenerBlock_a9vel4(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_90 weakSelfBlock = nil;
  _ListenerTrampoline_90 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_a9vel4* args = [[_pq6yzx_BlockArgs_a9vel4 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_90)(void * waiter, void * arg0, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_90 _pq6yzx_wrapBlockingBlock_a9vel4(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_90, ^void(void * arg0, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_a9vel4* args = [[_pq6yzx_BlockArgs_a9vel4 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_a9vel4* args = [[_pq6yzx_BlockArgs_a9vel4 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_175)(void * sel, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_a9vel4(id target, void * sel, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4) {
  return ((_ProtocolTrampoline_175)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1jkyn8u : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@property struct MTL4BufferRange arg4;
@property MTLAccelerationStructureRefitOptions arg5;
@end
@implementation _pq6yzx_BlockArgs_1jkyn8u
@end

typedef void  (^_ListenerTrampoline_91)(void * arg0, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4, MTLAccelerationStructureRefitOptions arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_91 _pq6yzx_wrapListenerBlock_1jkyn8u(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_91 weakSelfBlock = nil;
  _ListenerTrampoline_91 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4, MTLAccelerationStructureRefitOptions arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1jkyn8u* args = [[_pq6yzx_BlockArgs_1jkyn8u alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_91)(void * waiter, void * arg0, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4, MTLAccelerationStructureRefitOptions arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_91 _pq6yzx_wrapBlockingBlock_1jkyn8u(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_91, ^void(void * arg0, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4, MTLAccelerationStructureRefitOptions arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1jkyn8u* args = [[_pq6yzx_BlockArgs_1jkyn8u alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1jkyn8u* args = [[_pq6yzx_BlockArgs_1jkyn8u alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_176)(void * sel, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4, MTLAccelerationStructureRefitOptions arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1jkyn8u(id target, void * sel, id arg1, id arg2, id arg3, struct MTL4BufferRange arg4, MTLAccelerationStructureRefitOptions arg5) {
  return ((_ProtocolTrampoline_176)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1filmyc : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property struct MTL4BufferRange arg2;
@end
@implementation _pq6yzx_BlockArgs_1filmyc
@end

typedef void  (^_ListenerTrampoline_92)(void * arg0, id arg1, struct MTL4BufferRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_92 _pq6yzx_wrapListenerBlock_1filmyc(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_92 weakSelfBlock = nil;
  _ListenerTrampoline_92 strongSelfBlock = [^void(void * arg0, id arg1, struct MTL4BufferRange arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1filmyc* args = [[_pq6yzx_BlockArgs_1filmyc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_92)(void * waiter, void * arg0, id arg1, struct MTL4BufferRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_92 _pq6yzx_wrapBlockingBlock_1filmyc(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_92, ^void(void * arg0, id arg1, struct MTL4BufferRange arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1filmyc* args = [[_pq6yzx_BlockArgs_1filmyc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1filmyc* args = [[_pq6yzx_BlockArgs_1filmyc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_177)(void * sel, id arg1, struct MTL4BufferRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1filmyc(id target, void * sel, id arg1, struct MTL4BufferRange arg2) {
  return ((_ProtocolTrampoline_177)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_7j0gnq : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@end
@implementation _pq6yzx_BlockArgs_7j0gnq
@end

typedef void  (^_ListenerTrampoline_93)(void * arg0, id arg1, id arg2, id arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_93 _pq6yzx_wrapListenerBlock_7j0gnq(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_93 weakSelfBlock = nil;
  _ListenerTrampoline_93 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, id arg3, id arg4, unsigned long arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_7j0gnq* args = [[_pq6yzx_BlockArgs_7j0gnq alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_93)(void * waiter, void * arg0, id arg1, id arg2, id arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_93 _pq6yzx_wrapBlockingBlock_7j0gnq(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_93, ^void(void * arg0, id arg1, id arg2, id arg3, id arg4, unsigned long arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_7j0gnq* args = [[_pq6yzx_BlockArgs_7j0gnq alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_7j0gnq* args = [[_pq6yzx_BlockArgs_7j0gnq alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_178)(void * sel, id arg1, id arg2, id arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_7j0gnq(id target, void * sel, id arg1, id arg2, id arg3, id arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_178)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1xwbdv4 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@property MTLAccelerationStructureRefitOptions arg6;
@end
@implementation _pq6yzx_BlockArgs_1xwbdv4
@end

typedef void  (^_ListenerTrampoline_94)(void * arg0, id arg1, id arg2, id arg3, id arg4, unsigned long arg5, MTLAccelerationStructureRefitOptions arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_94 _pq6yzx_wrapListenerBlock_1xwbdv4(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_94 weakSelfBlock = nil;
  _ListenerTrampoline_94 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, id arg3, id arg4, unsigned long arg5, MTLAccelerationStructureRefitOptions arg6) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1xwbdv4* args = [[_pq6yzx_BlockArgs_1xwbdv4 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_94)(void * waiter, void * arg0, id arg1, id arg2, id arg3, id arg4, unsigned long arg5, MTLAccelerationStructureRefitOptions arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_94 _pq6yzx_wrapBlockingBlock_1xwbdv4(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_94, ^void(void * arg0, id arg1, id arg2, id arg3, id arg4, unsigned long arg5, MTLAccelerationStructureRefitOptions arg6), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1xwbdv4* args = [[_pq6yzx_BlockArgs_1xwbdv4 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1xwbdv4* args = [[_pq6yzx_BlockArgs_1xwbdv4 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_179)(void * sel, id arg1, id arg2, id arg3, id arg4, unsigned long arg5, MTLAccelerationStructureRefitOptions arg6);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1xwbdv4(id target, void * sel, id arg1, id arg2, id arg3, id arg4, unsigned long arg5, MTLAccelerationStructureRefitOptions arg6) {
  return ((_ProtocolTrampoline_179)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1oxtwsg : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_1oxtwsg
@end

typedef void  (^_ListenerTrampoline_95)(void * arg0, id arg1, id arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_95 _pq6yzx_wrapListenerBlock_1oxtwsg(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_95 weakSelfBlock = nil;
  _ListenerTrampoline_95 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, id arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1oxtwsg* args = [[_pq6yzx_BlockArgs_1oxtwsg alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_95)(void * waiter, void * arg0, id arg1, id arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_95 _pq6yzx_wrapBlockingBlock_1oxtwsg(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_95, ^void(void * arg0, id arg1, id arg2, id arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1oxtwsg* args = [[_pq6yzx_BlockArgs_1oxtwsg alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1oxtwsg* args = [[_pq6yzx_BlockArgs_1oxtwsg alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_180)(void * sel, id arg1, id arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1oxtwsg(id target, void * sel, id arg1, id arg2, id arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_180)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_2xx4dm : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property unsigned long arg3;
@end
@implementation _pq6yzx_BlockArgs_2xx4dm
@end

typedef void  (^_ListenerTrampoline_96)(void * arg0, id arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_96 _pq6yzx_wrapListenerBlock_2xx4dm(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_96 weakSelfBlock = nil;
  _ListenerTrampoline_96 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, unsigned long arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2xx4dm* args = [[_pq6yzx_BlockArgs_2xx4dm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_96)(void * waiter, void * arg0, id arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_96 _pq6yzx_wrapBlockingBlock_2xx4dm(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_96, ^void(void * arg0, id arg1, id arg2, unsigned long arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2xx4dm* args = [[_pq6yzx_BlockArgs_2xx4dm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2xx4dm* args = [[_pq6yzx_BlockArgs_2xx4dm alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_181)(void * sel, id arg1, id arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_2xx4dm(id target, void * sel, id arg1, id arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_181)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_qoprjb : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property unsigned long arg3;
@property MTLDataType arg4;
@end
@implementation _pq6yzx_BlockArgs_qoprjb
@end

typedef void  (^_ListenerTrampoline_97)(void * arg0, id arg1, id arg2, unsigned long arg3, MTLDataType arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_97 _pq6yzx_wrapListenerBlock_qoprjb(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_97 weakSelfBlock = nil;
  _ListenerTrampoline_97 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, unsigned long arg3, MTLDataType arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_qoprjb* args = [[_pq6yzx_BlockArgs_qoprjb alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_97)(void * waiter, void * arg0, id arg1, id arg2, unsigned long arg3, MTLDataType arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_97 _pq6yzx_wrapBlockingBlock_qoprjb(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_97, ^void(void * arg0, id arg1, id arg2, unsigned long arg3, MTLDataType arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_qoprjb* args = [[_pq6yzx_BlockArgs_qoprjb alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_qoprjb* args = [[_pq6yzx_BlockArgs_qoprjb alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_182)(void * sel, id arg1, id arg2, unsigned long arg3, MTLDataType arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_qoprjb(id target, void * sel, id arg1, id arg2, unsigned long arg3, MTLDataType arg4) {
  return ((_ProtocolTrampoline_182)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_gne7ki : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property struct _NSRange arg2;
@property uint8_t arg3;
@end
@implementation _pq6yzx_BlockArgs_gne7ki
@end

typedef void  (^_ListenerTrampoline_98)(void * arg0, id arg1, struct _NSRange arg2, uint8_t arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_98 _pq6yzx_wrapListenerBlock_gne7ki(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_98 weakSelfBlock = nil;
  _ListenerTrampoline_98 strongSelfBlock = [^void(void * arg0, id arg1, struct _NSRange arg2, uint8_t arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_gne7ki* args = [[_pq6yzx_BlockArgs_gne7ki alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_98)(void * waiter, void * arg0, id arg1, struct _NSRange arg2, uint8_t arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_98 _pq6yzx_wrapBlockingBlock_gne7ki(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_98, ^void(void * arg0, id arg1, struct _NSRange arg2, uint8_t arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_gne7ki* args = [[_pq6yzx_BlockArgs_gne7ki alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_gne7ki* args = [[_pq6yzx_BlockArgs_gne7ki alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_183)(void * sel, id arg1, struct _NSRange arg2, uint8_t arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_gne7ki(id target, void * sel, id arg1, struct _NSRange arg2, uint8_t arg3) {
  return ((_ProtocolTrampoline_183)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_pvhrnu : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property MTLSize arg3;
@end
@implementation _pq6yzx_BlockArgs_pvhrnu
@end

typedef void  (^_ListenerTrampoline_99)(void * arg0, id arg1, unsigned long arg2, MTLSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_99 _pq6yzx_wrapListenerBlock_pvhrnu(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_99 weakSelfBlock = nil;
  _ListenerTrampoline_99 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, MTLSize arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_pvhrnu* args = [[_pq6yzx_BlockArgs_pvhrnu alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_99)(void * waiter, void * arg0, id arg1, unsigned long arg2, MTLSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_99 _pq6yzx_wrapBlockingBlock_pvhrnu(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_99, ^void(void * arg0, id arg1, unsigned long arg2, MTLSize arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_pvhrnu* args = [[_pq6yzx_BlockArgs_pvhrnu alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_pvhrnu* args = [[_pq6yzx_BlockArgs_pvhrnu alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_184)(void * sel, id arg1, unsigned long arg2, MTLSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_pvhrnu(id target, void * sel, id arg1, unsigned long arg2, MTLSize arg3) {
  return ((_ProtocolTrampoline_184)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_mdjwdg : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property MTLSize arg3;
@property MTLSize arg4;
@end
@implementation _pq6yzx_BlockArgs_mdjwdg
@end

typedef void  (^_ListenerTrampoline_100)(void * arg0, id arg1, unsigned long arg2, MTLSize arg3, MTLSize arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_100 _pq6yzx_wrapListenerBlock_mdjwdg(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_100 weakSelfBlock = nil;
  _ListenerTrampoline_100 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, MTLSize arg3, MTLSize arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_mdjwdg* args = [[_pq6yzx_BlockArgs_mdjwdg alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_100)(void * waiter, void * arg0, id arg1, unsigned long arg2, MTLSize arg3, MTLSize arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_100 _pq6yzx_wrapBlockingBlock_mdjwdg(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_100, ^void(void * arg0, id arg1, unsigned long arg2, MTLSize arg3, MTLSize arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_mdjwdg* args = [[_pq6yzx_BlockArgs_mdjwdg alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_mdjwdg* args = [[_pq6yzx_BlockArgs_mdjwdg alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_185)(void * sel, id arg1, unsigned long arg2, MTLSize arg3, MTLSize arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_mdjwdg(id target, void * sel, id arg1, unsigned long arg2, MTLSize arg3, MTLSize arg4) {
  return ((_ProtocolTrampoline_185)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef void  (^_ProtocolTrampoline_186)(void * sel, id * arg1, unsigned long * arg2, struct _NSRange arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1h1icfp(id target, void * sel, id * arg1, unsigned long * arg2, struct _NSRange arg3) {
  return ((_ProtocolTrampoline_186)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_c2yeeh : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@end
@implementation _pq6yzx_BlockArgs_c2yeeh
@end

typedef void  (^_ListenerTrampoline_101)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_101 _pq6yzx_wrapListenerBlock_c2yeeh(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_101 weakSelfBlock = nil;
  _ListenerTrampoline_101 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_c2yeeh* args = [[_pq6yzx_BlockArgs_c2yeeh alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_101)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_101 _pq6yzx_wrapBlockingBlock_c2yeeh(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_101, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_c2yeeh* args = [[_pq6yzx_BlockArgs_c2yeeh alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_c2yeeh* args = [[_pq6yzx_BlockArgs_c2yeeh alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_187)(void * sel, id arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_c2yeeh(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_187)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef void  (^_ProtocolTrampoline_188)(void * sel, id * arg1, unsigned long * arg2, unsigned long * arg3, struct _NSRange arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1ed8s3e(id target, void * sel, id * arg1, unsigned long * arg2, unsigned long * arg3, struct _NSRange arg4) {
  return ((_ProtocolTrampoline_188)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_hnwr7m : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_hnwr7m
@end

typedef void  (^_ListenerTrampoline_102)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_102 _pq6yzx_wrapListenerBlock_hnwr7m(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_102 weakSelfBlock = nil;
  _ListenerTrampoline_102 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_hnwr7m* args = [[_pq6yzx_BlockArgs_hnwr7m alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_102)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_102 _pq6yzx_wrapBlockingBlock_hnwr7m(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_102, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_hnwr7m* args = [[_pq6yzx_BlockArgs_hnwr7m alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_hnwr7m* args = [[_pq6yzx_BlockArgs_hnwr7m alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_189)(void * sel, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_hnwr7m(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_189)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1s77zcf : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property unsigned long arg4;
@property MTLSize arg5;
@property (strong) id arg6;
@property unsigned long arg7;
@property unsigned long arg8;
@property MTLOrigin arg9;
@end
@implementation _pq6yzx_BlockArgs_1s77zcf
@end

typedef void  (^_ListenerTrampoline_103)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_103 _pq6yzx_wrapListenerBlock_1s77zcf(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_103 weakSelfBlock = nil;
  _ListenerTrampoline_103 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1s77zcf* args = [[_pq6yzx_BlockArgs_1s77zcf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_103)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_103 _pq6yzx_wrapBlockingBlock_1s77zcf(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_103, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1s77zcf* args = [[_pq6yzx_BlockArgs_1s77zcf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1s77zcf* args = [[_pq6yzx_BlockArgs_1s77zcf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_190)(void * sel, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1s77zcf(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9) {
  return ((_ProtocolTrampoline_190)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1r81b3y : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property unsigned long arg4;
@property MTLSize arg5;
@property (strong) id arg6;
@property unsigned long arg7;
@property unsigned long arg8;
@property MTLOrigin arg9;
@property MTLBlitOption arg10;
@end
@implementation _pq6yzx_BlockArgs_1r81b3y
@end

typedef void  (^_ListenerTrampoline_104)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9, MTLBlitOption arg10);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_104 _pq6yzx_wrapListenerBlock_1r81b3y(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_104 weakSelfBlock = nil;
  _ListenerTrampoline_104 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9, MTLBlitOption arg10) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1r81b3y* args = [[_pq6yzx_BlockArgs_1r81b3y alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_104)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9, MTLBlitOption arg10);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_104 _pq6yzx_wrapBlockingBlock_1r81b3y(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_104, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9, MTLBlitOption arg10), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1r81b3y* args = [[_pq6yzx_BlockArgs_1r81b3y alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1r81b3y* args = [[_pq6yzx_BlockArgs_1r81b3y alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_191)(void * sel, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9, MTLBlitOption arg10);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1r81b3y(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3, unsigned long arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9, MTLBlitOption arg10) {
  return ((_ProtocolTrampoline_191)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1klfs94 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@end
@implementation _pq6yzx_BlockArgs_1klfs94
@end

typedef void  (^_ListenerTrampoline_105)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_105 _pq6yzx_wrapListenerBlock_1klfs94(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_105 weakSelfBlock = nil;
  _ListenerTrampoline_105 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1klfs94* args = [[_pq6yzx_BlockArgs_1klfs94 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_105)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_105 _pq6yzx_wrapBlockingBlock_1klfs94(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_105, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1klfs94* args = [[_pq6yzx_BlockArgs_1klfs94 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1klfs94* args = [[_pq6yzx_BlockArgs_1klfs94 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_192)(void * sel, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1klfs94(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_192)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_ld7540 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property (strong) id arg3;
@property unsigned long arg4;
@property unsigned long arg5;
@end
@implementation _pq6yzx_BlockArgs_ld7540
@end

typedef void  (^_ListenerTrampoline_106)(void * arg0, id arg1, unsigned long arg2, id arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_106 _pq6yzx_wrapListenerBlock_ld7540(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_106 weakSelfBlock = nil;
  _ListenerTrampoline_106 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, id arg3, unsigned long arg4, unsigned long arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ld7540* args = [[_pq6yzx_BlockArgs_ld7540 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_106)(void * waiter, void * arg0, id arg1, unsigned long arg2, id arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_106 _pq6yzx_wrapBlockingBlock_ld7540(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_106, ^void(void * arg0, id arg1, unsigned long arg2, id arg3, unsigned long arg4, unsigned long arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ld7540* args = [[_pq6yzx_BlockArgs_ld7540 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ld7540* args = [[_pq6yzx_BlockArgs_ld7540 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_193)(void * sel, id arg1, unsigned long arg2, id arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_ld7540(id target, void * sel, id arg1, unsigned long arg2, id arg3, unsigned long arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_193)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

typedef void  (^_ProtocolTrampoline_194)(void * sel, id arg1, id arg2, MTL4CopySparseBufferMappingOperation * arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_r2gq11(id target, void * sel, id arg1, id arg2, MTL4CopySparseBufferMappingOperation * arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_194)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef void  (^_ProtocolTrampoline_195)(void * sel, id arg1, id arg2, MTL4UpdateSparseBufferMappingOperation * arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_113gjd5(id target, void * sel, id arg1, id arg2, MTL4UpdateSparseBufferMappingOperation * arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_195)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef void  (^_ProtocolTrampoline_196)(void * sel, id * arg1, struct _NSRange arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1shg59k(id target, void * sel, id * arg1, struct _NSRange arg2) {
  return ((_ProtocolTrampoline_196)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_si2isw : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property struct _NSRange arg2;
@property (strong) id arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_si2isw
@end

typedef void  (^_ListenerTrampoline_107)(void * arg0, id arg1, struct _NSRange arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_107 _pq6yzx_wrapListenerBlock_si2isw(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_107 weakSelfBlock = nil;
  _ListenerTrampoline_107 strongSelfBlock = [^void(void * arg0, id arg1, struct _NSRange arg2, id arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_si2isw* args = [[_pq6yzx_BlockArgs_si2isw alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_107)(void * waiter, void * arg0, id arg1, struct _NSRange arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_107 _pq6yzx_wrapBlockingBlock_si2isw(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_107, ^void(void * arg0, id arg1, struct _NSRange arg2, id arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_si2isw* args = [[_pq6yzx_BlockArgs_si2isw alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_si2isw* args = [[_pq6yzx_BlockArgs_si2isw alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_197)(void * sel, id arg1, struct _NSRange arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_si2isw(id target, void * sel, id arg1, struct _NSRange arg2, id arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_197)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1nyrrbs : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property BOOL arg3;
@end
@implementation _pq6yzx_BlockArgs_1nyrrbs
@end

typedef void  (^_ListenerTrampoline_108)(void * arg0, id arg1, unsigned long arg2, BOOL arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_108 _pq6yzx_wrapListenerBlock_1nyrrbs(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_108 weakSelfBlock = nil;
  _ListenerTrampoline_108 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, BOOL arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1nyrrbs* args = [[_pq6yzx_BlockArgs_1nyrrbs alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_108)(void * waiter, void * arg0, id arg1, unsigned long arg2, BOOL arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_108 _pq6yzx_wrapBlockingBlock_1nyrrbs(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_108, ^void(void * arg0, id arg1, unsigned long arg2, BOOL arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1nyrrbs* args = [[_pq6yzx_BlockArgs_1nyrrbs alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1nyrrbs* args = [[_pq6yzx_BlockArgs_1nyrrbs alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_198)(void * sel, id arg1, unsigned long arg2, BOOL arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1nyrrbs(id target, void * sel, id arg1, unsigned long arg2, BOOL arg3) {
  return ((_ProtocolTrampoline_198)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_ve6f9k : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property double arg2;
@end
@implementation _pq6yzx_BlockArgs_ve6f9k
@end

typedef void  (^_ListenerTrampoline_109)(void * arg0, id arg1, double arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_109 _pq6yzx_wrapListenerBlock_ve6f9k(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_109 weakSelfBlock = nil;
  _ListenerTrampoline_109 strongSelfBlock = [^void(void * arg0, id arg1, double arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ve6f9k* args = [[_pq6yzx_BlockArgs_ve6f9k alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_109)(void * waiter, void * arg0, id arg1, double arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_109 _pq6yzx_wrapBlockingBlock_ve6f9k(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_109, ^void(void * arg0, id arg1, double arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ve6f9k* args = [[_pq6yzx_BlockArgs_ve6f9k alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_ve6f9k* args = [[_pq6yzx_BlockArgs_ve6f9k alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_199)(void * sel, id arg1, double arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_ve6f9k(id target, void * sel, id arg1, double arg2) {
  return ((_ProtocolTrampoline_199)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_10o24io : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property uint64_t arg2;
@end
@implementation _pq6yzx_BlockArgs_10o24io
@end

typedef void  (^_ListenerTrampoline_110)(void * arg0, id arg1, uint64_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_110 _pq6yzx_wrapListenerBlock_10o24io(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_110 weakSelfBlock = nil;
  _ListenerTrampoline_110 strongSelfBlock = [^void(void * arg0, id arg1, uint64_t arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10o24io* args = [[_pq6yzx_BlockArgs_10o24io alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_110)(void * waiter, void * arg0, id arg1, uint64_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_110 _pq6yzx_wrapBlockingBlock_10o24io(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_110, ^void(void * arg0, id arg1, uint64_t arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10o24io* args = [[_pq6yzx_BlockArgs_10o24io alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_10o24io* args = [[_pq6yzx_BlockArgs_10o24io alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_200)(void * sel, id arg1, uint64_t arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_10o24io(id target, void * sel, id arg1, uint64_t arg2) {
  return ((_ProtocolTrampoline_200)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_mxqk4t : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property MTLStages arg2;
@end
@implementation _pq6yzx_BlockArgs_mxqk4t
@end

typedef void  (^_ListenerTrampoline_111)(void * arg0, id arg1, MTLStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_111 _pq6yzx_wrapListenerBlock_mxqk4t(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_111 weakSelfBlock = nil;
  _ListenerTrampoline_111 strongSelfBlock = [^void(void * arg0, id arg1, MTLStages arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_mxqk4t* args = [[_pq6yzx_BlockArgs_mxqk4t alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_111)(void * waiter, void * arg0, id arg1, MTLStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_111 _pq6yzx_wrapBlockingBlock_mxqk4t(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_111, ^void(void * arg0, id arg1, MTLStages arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_mxqk4t* args = [[_pq6yzx_BlockArgs_mxqk4t alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_mxqk4t* args = [[_pq6yzx_BlockArgs_mxqk4t alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_201)(void * sel, id arg1, MTLStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_mxqk4t(id target, void * sel, id arg1, MTLStages arg2) {
  return ((_ProtocolTrampoline_201)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef void  (^_ProtocolTrampoline_202)(void * sel, id * arg1, unsigned long arg2, MTLRenderStages arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1vnvqqj(id target, void * sel, id * arg1, unsigned long arg2, MTLRenderStages arg3) {
  return ((_ProtocolTrampoline_202)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_2ehcc9 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property MTLResourceUsage arg2;
@end
@implementation _pq6yzx_BlockArgs_2ehcc9
@end

typedef void  (^_ListenerTrampoline_112)(void * arg0, id arg1, MTLResourceUsage arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_112 _pq6yzx_wrapListenerBlock_2ehcc9(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_112 weakSelfBlock = nil;
  _ListenerTrampoline_112 strongSelfBlock = [^void(void * arg0, id arg1, MTLResourceUsage arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2ehcc9* args = [[_pq6yzx_BlockArgs_2ehcc9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_112)(void * waiter, void * arg0, id arg1, MTLResourceUsage arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_112 _pq6yzx_wrapBlockingBlock_2ehcc9(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_112, ^void(void * arg0, id arg1, MTLResourceUsage arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2ehcc9* args = [[_pq6yzx_BlockArgs_2ehcc9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_2ehcc9* args = [[_pq6yzx_BlockArgs_2ehcc9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_203)(void * sel, id arg1, MTLResourceUsage arg2);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_2ehcc9(id target, void * sel, id arg1, MTLResourceUsage arg2) {
  return ((_ProtocolTrampoline_203)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_48hp1z : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property MTLResourceUsage arg2;
@property MTLRenderStages arg3;
@end
@implementation _pq6yzx_BlockArgs_48hp1z
@end

typedef void  (^_ListenerTrampoline_113)(void * arg0, id arg1, MTLResourceUsage arg2, MTLRenderStages arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_113 _pq6yzx_wrapListenerBlock_48hp1z(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_113 weakSelfBlock = nil;
  _ListenerTrampoline_113 strongSelfBlock = [^void(void * arg0, id arg1, MTLResourceUsage arg2, MTLRenderStages arg3) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_48hp1z* args = [[_pq6yzx_BlockArgs_48hp1z alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_113)(void * waiter, void * arg0, id arg1, MTLResourceUsage arg2, MTLRenderStages arg3);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_113 _pq6yzx_wrapBlockingBlock_48hp1z(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_113, ^void(void * arg0, id arg1, MTLResourceUsage arg2, MTLRenderStages arg3), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_48hp1z* args = [[_pq6yzx_BlockArgs_48hp1z alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_48hp1z* args = [[_pq6yzx_BlockArgs_48hp1z alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_204)(void * sel, id arg1, MTLResourceUsage arg2, MTLRenderStages arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_48hp1z(id target, void * sel, id arg1, MTLResourceUsage arg2, MTLRenderStages arg3) {
  return ((_ProtocolTrampoline_204)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef void  (^_ProtocolTrampoline_205)(void * sel, id * arg1, unsigned long arg2, MTLRenderStages arg3, MTLRenderStages arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1pzwcgd(id target, void * sel, id * arg1, unsigned long arg2, MTLRenderStages arg3, MTLRenderStages arg4) {
  return ((_ProtocolTrampoline_205)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef void  (^_ProtocolTrampoline_206)(void * sel, id * arg1, unsigned long arg2, MTLResourceUsage arg3);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_13hogjj(id target, void * sel, id * arg1, unsigned long arg2, MTLResourceUsage arg3) {
  return ((_ProtocolTrampoline_206)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef void  (^_ProtocolTrampoline_207)(void * sel, id * arg1, unsigned long arg2, MTLResourceUsage arg3, MTLRenderStages arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_k165m9(id target, void * sel, id * arg1, unsigned long arg2, MTLResourceUsage arg3, MTLRenderStages arg4) {
  return ((_ProtocolTrampoline_207)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef void  (^_ProtocolTrampoline_208)(void * sel, id * arg1, float * arg2, float * arg3, struct _NSRange arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_tx2gfc(id target, void * sel, id * arg1, float * arg2, float * arg3, struct _NSRange arg4) {
  return ((_ProtocolTrampoline_208)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_17z3y9o : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property float arg2;
@property float arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_17z3y9o
@end

typedef void  (^_ListenerTrampoline_114)(void * arg0, id arg1, float arg2, float arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_114 _pq6yzx_wrapListenerBlock_17z3y9o(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_114 weakSelfBlock = nil;
  _ListenerTrampoline_114 strongSelfBlock = [^void(void * arg0, id arg1, float arg2, float arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_17z3y9o* args = [[_pq6yzx_BlockArgs_17z3y9o alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_114)(void * waiter, void * arg0, id arg1, float arg2, float arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_114 _pq6yzx_wrapBlockingBlock_17z3y9o(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_114, ^void(void * arg0, id arg1, float arg2, float arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_17z3y9o* args = [[_pq6yzx_BlockArgs_17z3y9o alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_17z3y9o* args = [[_pq6yzx_BlockArgs_17z3y9o alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_209)(void * sel, id arg1, float arg2, float arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_17z3y9o(id target, void * sel, id arg1, float arg2, float arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_209)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_11ybgct : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@property MTLTensorPlaneType arg4;
@property (strong) id arg5;
@property (strong) id arg6;
@property (strong) id arg7;
@property MTLTensorPlaneType arg8;
@end
@implementation _pq6yzx_BlockArgs_11ybgct
@end

typedef void  (^_ListenerTrampoline_115)(void * arg0, id arg1, id arg2, id arg3, MTLTensorPlaneType arg4, id arg5, id arg6, id arg7, MTLTensorPlaneType arg8);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_115 _pq6yzx_wrapListenerBlock_11ybgct(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_115 weakSelfBlock = nil;
  _ListenerTrampoline_115 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, id arg3, MTLTensorPlaneType arg4, id arg5, id arg6, id arg7, MTLTensorPlaneType arg8) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_11ybgct* args = [[_pq6yzx_BlockArgs_11ybgct alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_115)(void * waiter, void * arg0, id arg1, id arg2, id arg3, MTLTensorPlaneType arg4, id arg5, id arg6, id arg7, MTLTensorPlaneType arg8);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_115 _pq6yzx_wrapBlockingBlock_11ybgct(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_115, ^void(void * arg0, id arg1, id arg2, id arg3, MTLTensorPlaneType arg4, id arg5, id arg6, id arg7, MTLTensorPlaneType arg8), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_11ybgct* args = [[_pq6yzx_BlockArgs_11ybgct alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_11ybgct* args = [[_pq6yzx_BlockArgs_11ybgct alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_210)(void * sel, id arg1, id arg2, id arg3, MTLTensorPlaneType arg4, id arg5, id arg6, id arg7, MTLTensorPlaneType arg8);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_11ybgct(id target, void * sel, id arg1, id arg2, id arg3, MTLTensorPlaneType arg4, id arg5, id arg6, id arg7, MTLTensorPlaneType arg8) {
  return ((_ProtocolTrampoline_210)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1cj193d : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@property (strong) id arg3;
@property (strong) id arg4;
@property (strong) id arg5;
@property (strong) id arg6;
@end
@implementation _pq6yzx_BlockArgs_1cj193d
@end

typedef void  (^_ListenerTrampoline_116)(void * arg0, id arg1, id arg2, id arg3, id arg4, id arg5, id arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_116 _pq6yzx_wrapListenerBlock_1cj193d(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_116 weakSelfBlock = nil;
  _ListenerTrampoline_116 strongSelfBlock = [^void(void * arg0, id arg1, id arg2, id arg3, id arg4, id arg5, id arg6) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1cj193d* args = [[_pq6yzx_BlockArgs_1cj193d alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_116)(void * waiter, void * arg0, id arg1, id arg2, id arg3, id arg4, id arg5, id arg6);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_116 _pq6yzx_wrapBlockingBlock_1cj193d(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_116, ^void(void * arg0, id arg1, id arg2, id arg3, id arg4, id arg5, id arg6), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1cj193d* args = [[_pq6yzx_BlockArgs_1cj193d alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1cj193d* args = [[_pq6yzx_BlockArgs_1cj193d alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_211)(void * sel, id arg1, id arg2, id arg3, id arg4, id arg5, id arg6);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1cj193d(id target, void * sel, id arg1, id arg2, id arg3, id arg4, id arg5, id arg6) {
  return ((_ProtocolTrampoline_211)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_149ux9u : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property MTLRegion arg2;
@property unsigned long arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_149ux9u
@end

typedef void  (^_ListenerTrampoline_117)(void * arg0, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_117 _pq6yzx_wrapListenerBlock_149ux9u(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_117 weakSelfBlock = nil;
  _ListenerTrampoline_117 strongSelfBlock = [^void(void * arg0, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_149ux9u* args = [[_pq6yzx_BlockArgs_149ux9u alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_117)(void * waiter, void * arg0, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_117 _pq6yzx_wrapBlockingBlock_149ux9u(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_117, ^void(void * arg0, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_149ux9u* args = [[_pq6yzx_BlockArgs_149ux9u alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_149ux9u* args = [[_pq6yzx_BlockArgs_149ux9u alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_212)(void * sel, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_149ux9u(id target, void * sel, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_212)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_16t0ff9 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property MTLRegion arg2;
@property unsigned long arg3;
@property unsigned long arg4;
@property BOOL arg5;
@property (strong) id arg6;
@property unsigned long arg7;
@end
@implementation _pq6yzx_BlockArgs_16t0ff9
@end

typedef void  (^_ListenerTrampoline_118)(void * arg0, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4, BOOL arg5, id arg6, unsigned long arg7);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_118 _pq6yzx_wrapListenerBlock_16t0ff9(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_118 weakSelfBlock = nil;
  _ListenerTrampoline_118 strongSelfBlock = [^void(void * arg0, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4, BOOL arg5, id arg6, unsigned long arg7) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_16t0ff9* args = [[_pq6yzx_BlockArgs_16t0ff9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_118)(void * waiter, void * arg0, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4, BOOL arg5, id arg6, unsigned long arg7);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_118 _pq6yzx_wrapBlockingBlock_16t0ff9(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_118, ^void(void * arg0, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4, BOOL arg5, id arg6, unsigned long arg7), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_16t0ff9* args = [[_pq6yzx_BlockArgs_16t0ff9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_16t0ff9* args = [[_pq6yzx_BlockArgs_16t0ff9 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_213)(void * sel, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4, BOOL arg5, id arg6, unsigned long arg7);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_16t0ff9(id target, void * sel, id arg1, MTLRegion arg2, unsigned long arg3, unsigned long arg4, BOOL arg5, id arg6, unsigned long arg7) {
  return ((_ProtocolTrampoline_213)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_kfbtuv : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property MTLSparseTextureMappingMode arg2;
@property MTLRegion arg3;
@property unsigned long arg4;
@property unsigned long arg5;
@end
@implementation _pq6yzx_BlockArgs_kfbtuv
@end

typedef void  (^_ListenerTrampoline_119)(void * arg0, id arg1, MTLSparseTextureMappingMode arg2, MTLRegion arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_119 _pq6yzx_wrapListenerBlock_kfbtuv(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_119 weakSelfBlock = nil;
  _ListenerTrampoline_119 strongSelfBlock = [^void(void * arg0, id arg1, MTLSparseTextureMappingMode arg2, MTLRegion arg3, unsigned long arg4, unsigned long arg5) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_kfbtuv* args = [[_pq6yzx_BlockArgs_kfbtuv alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_119)(void * waiter, void * arg0, id arg1, MTLSparseTextureMappingMode arg2, MTLRegion arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_119 _pq6yzx_wrapBlockingBlock_kfbtuv(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_119, ^void(void * arg0, id arg1, MTLSparseTextureMappingMode arg2, MTLRegion arg3, unsigned long arg4, unsigned long arg5), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_kfbtuv* args = [[_pq6yzx_BlockArgs_kfbtuv alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_kfbtuv* args = [[_pq6yzx_BlockArgs_kfbtuv alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_214)(void * sel, id arg1, MTLSparseTextureMappingMode arg2, MTLRegion arg3, unsigned long arg4, unsigned long arg5);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_kfbtuv(id target, void * sel, id arg1, MTLSparseTextureMappingMode arg2, MTLRegion arg3, unsigned long arg4, unsigned long arg5) {
  return ((_ProtocolTrampoline_214)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

typedef void  (^_ProtocolTrampoline_215)(void * sel, id arg1, MTLSparseTextureMappingMode arg2, MTLRegion * arg3, unsigned long * arg4, unsigned long * arg5, unsigned long arg6);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1oqxone(id target, void * sel, id arg1, MTLSparseTextureMappingMode arg2, MTLRegion * arg3, unsigned long * arg4, unsigned long * arg5, unsigned long arg6) {
  return ((_ProtocolTrampoline_215)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1owq0hf : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property MTLSparseTextureMappingMode arg2;
@property (strong) id arg3;
@property unsigned long arg4;
@end
@implementation _pq6yzx_BlockArgs_1owq0hf
@end

typedef void  (^_ListenerTrampoline_120)(void * arg0, id arg1, MTLSparseTextureMappingMode arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_120 _pq6yzx_wrapListenerBlock_1owq0hf(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_120 weakSelfBlock = nil;
  _ListenerTrampoline_120 strongSelfBlock = [^void(void * arg0, id arg1, MTLSparseTextureMappingMode arg2, id arg3, unsigned long arg4) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1owq0hf* args = [[_pq6yzx_BlockArgs_1owq0hf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_120)(void * waiter, void * arg0, id arg1, MTLSparseTextureMappingMode arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_120 _pq6yzx_wrapBlockingBlock_1owq0hf(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_120, ^void(void * arg0, id arg1, MTLSparseTextureMappingMode arg2, id arg3, unsigned long arg4), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1owq0hf* args = [[_pq6yzx_BlockArgs_1owq0hf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1owq0hf* args = [[_pq6yzx_BlockArgs_1owq0hf alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_216)(void * sel, id arg1, MTLSparseTextureMappingMode arg2, id arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1owq0hf(id target, void * sel, id arg1, MTLSparseTextureMappingMode arg2, id arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_216)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_7p6m9j : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property MTLOrigin arg4;
@property MTLSize arg5;
@property (strong) id arg6;
@property unsigned long arg7;
@property unsigned long arg8;
@property unsigned long arg9;
@end
@implementation _pq6yzx_BlockArgs_7p6m9j
@end

typedef void  (^_ListenerTrampoline_121)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_121 _pq6yzx_wrapListenerBlock_7p6m9j(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_121 weakSelfBlock = nil;
  _ListenerTrampoline_121 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_7p6m9j* args = [[_pq6yzx_BlockArgs_7p6m9j alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_121)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_121 _pq6yzx_wrapBlockingBlock_7p6m9j(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_121, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_7p6m9j* args = [[_pq6yzx_BlockArgs_7p6m9j alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_7p6m9j* args = [[_pq6yzx_BlockArgs_7p6m9j alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_217)(void * sel, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_7p6m9j(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9) {
  return ((_ProtocolTrampoline_217)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1i8704m : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property MTLOrigin arg4;
@property MTLSize arg5;
@property (strong) id arg6;
@property unsigned long arg7;
@property unsigned long arg8;
@property unsigned long arg9;
@property MTLBlitOption arg10;
@end
@implementation _pq6yzx_BlockArgs_1i8704m
@end

typedef void  (^_ListenerTrampoline_122)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, MTLBlitOption arg10);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_122 _pq6yzx_wrapListenerBlock_1i8704m(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_122 weakSelfBlock = nil;
  _ListenerTrampoline_122 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, MTLBlitOption arg10) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1i8704m* args = [[_pq6yzx_BlockArgs_1i8704m alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_122)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, MTLBlitOption arg10);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_122 _pq6yzx_wrapBlockingBlock_1i8704m(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_122, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, MTLBlitOption arg10), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1i8704m* args = [[_pq6yzx_BlockArgs_1i8704m alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1i8704m* args = [[_pq6yzx_BlockArgs_1i8704m alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      args.arg10 = arg10;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_218)(void * sel, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, MTLBlitOption arg10);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1i8704m(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, unsigned long arg9, MTLBlitOption arg10) {
  return ((_ProtocolTrampoline_218)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1f5kuzx : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property MTLOrigin arg4;
@property MTLSize arg5;
@property (strong) id arg6;
@property unsigned long arg7;
@property unsigned long arg8;
@property MTLOrigin arg9;
@end
@implementation _pq6yzx_BlockArgs_1f5kuzx
@end

typedef void  (^_ListenerTrampoline_123)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_123 _pq6yzx_wrapListenerBlock_1f5kuzx(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_123 weakSelfBlock = nil;
  _ListenerTrampoline_123 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1f5kuzx* args = [[_pq6yzx_BlockArgs_1f5kuzx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_123)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_123 _pq6yzx_wrapBlockingBlock_1f5kuzx(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_123, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1f5kuzx* args = [[_pq6yzx_BlockArgs_1f5kuzx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1f5kuzx* args = [[_pq6yzx_BlockArgs_1f5kuzx alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_219)(void * sel, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1f5kuzx(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3, MTLOrigin arg4, MTLSize arg5, id arg6, unsigned long arg7, unsigned long arg8, MTLOrigin arg9) {
  return ((_ProtocolTrampoline_219)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_psk36x : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property MTLSize arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@property MTLOrigin arg7;
@property (strong) id arg8;
@property unsigned long arg9;
@end
@implementation _pq6yzx_BlockArgs_psk36x
@end

typedef void  (^_ListenerTrampoline_124)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLSize arg4, unsigned long arg5, unsigned long arg6, MTLOrigin arg7, id arg8, unsigned long arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_124 _pq6yzx_wrapListenerBlock_psk36x(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_124 weakSelfBlock = nil;
  _ListenerTrampoline_124 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLSize arg4, unsigned long arg5, unsigned long arg6, MTLOrigin arg7, id arg8, unsigned long arg9) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_psk36x* args = [[_pq6yzx_BlockArgs_psk36x alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_124)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLSize arg4, unsigned long arg5, unsigned long arg6, MTLOrigin arg7, id arg8, unsigned long arg9);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_124 _pq6yzx_wrapBlockingBlock_psk36x(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_124, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, MTLSize arg4, unsigned long arg5, unsigned long arg6, MTLOrigin arg7, id arg8, unsigned long arg9), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_psk36x* args = [[_pq6yzx_BlockArgs_psk36x alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_psk36x* args = [[_pq6yzx_BlockArgs_psk36x alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      args.arg9 = arg9;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_220)(void * sel, id arg1, unsigned long arg2, unsigned long arg3, MTLSize arg4, unsigned long arg5, unsigned long arg6, MTLOrigin arg7, id arg8, unsigned long arg9);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_psk36x(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3, MTLSize arg4, unsigned long arg5, unsigned long arg6, MTLOrigin arg7, id arg8, unsigned long arg9) {
  return ((_ProtocolTrampoline_220)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_1pfumo3 : NSObject
@property (copy) id block;
@property void * arg0;
@property (strong) id arg1;
@property unsigned long arg2;
@property unsigned long arg3;
@property (strong) id arg4;
@property unsigned long arg5;
@property unsigned long arg6;
@property unsigned long arg7;
@property unsigned long arg8;
@end
@implementation _pq6yzx_BlockArgs_1pfumo3
@end

typedef void  (^_ListenerTrampoline_125)(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, unsigned long arg8);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_125 _pq6yzx_wrapListenerBlock_1pfumo3(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_125 weakSelfBlock = nil;
  _ListenerTrampoline_125 strongSelfBlock = [^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, unsigned long arg8) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1pfumo3* args = [[_pq6yzx_BlockArgs_1pfumo3 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_125)(void * waiter, void * arg0, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, unsigned long arg8);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_125 _pq6yzx_wrapBlockingBlock_1pfumo3(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_125, ^void(void * arg0, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, unsigned long arg8), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1pfumo3* args = [[_pq6yzx_BlockArgs_1pfumo3 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_1pfumo3* args = [[_pq6yzx_BlockArgs_1pfumo3 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      args.arg3 = arg3;
      args.arg4 = arg4;
      args.arg5 = arg5;
      args.arg6 = arg6;
      args.arg7 = arg7;
      args.arg8 = arg8;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef void  (^_ProtocolTrampoline_221)(void * sel, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, unsigned long arg8);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1pfumo3(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3, id arg4, unsigned long arg5, unsigned long arg6, unsigned long arg7, unsigned long arg8) {
  return ((_ProtocolTrampoline_221)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8);
}

typedef void  (^_ProtocolTrampoline_222)(void * sel, id arg1, id arg2, MTL4UpdateSparseTextureMappingOperation * arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_1fsb5f2(id target, void * sel, id arg1, id arg2, MTL4UpdateSparseTextureMappingOperation * arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_222)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef void  (^_ProtocolTrampoline_223)(void * sel, id arg1, id arg2, MTL4CopySparseTextureMappingOperation * arg3, unsigned long arg4);
__attribute__((visibility("default"))) __attribute__((used))
void  _pq6yzx_protocolTrampoline_vng1vu(id target, void * sel, id arg1, id arg2, MTL4CopySparseTextureMappingOperation * arg3, unsigned long arg4) {
  return ((_ProtocolTrampoline_223)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_pfv6jd : NSObject
@property (copy) id block;
@property (strong) id arg0;
@property (strong) id arg1;
@end
@implementation _pq6yzx_BlockArgs_pfv6jd
@end

typedef void  (^_ListenerTrampoline_126)(id arg0, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_126 _pq6yzx_wrapListenerBlock_pfv6jd(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_126 weakSelfBlock = nil;
  _ListenerTrampoline_126 strongSelfBlock = [^void(id arg0, id arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_pfv6jd* args = [[_pq6yzx_BlockArgs_pfv6jd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_126)(void * waiter, id arg0, id arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_126 _pq6yzx_wrapBlockingBlock_pfv6jd(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_126, ^void(id arg0, id arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_pfv6jd* args = [[_pq6yzx_BlockArgs_pfv6jd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_pfv6jd* args = [[_pq6yzx_BlockArgs_pfv6jd alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_xtuoz7 : NSObject
@property (copy) id block;
@property (strong) id arg0;
@end
@implementation _pq6yzx_BlockArgs_xtuoz7
@end

typedef void  (^_ListenerTrampoline_127)(id arg0);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_127 _pq6yzx_wrapListenerBlock_xtuoz7(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_127 weakSelfBlock = nil;
  _ListenerTrampoline_127 strongSelfBlock = [^void(id arg0) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xtuoz7* args = [[_pq6yzx_BlockArgs_xtuoz7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_127)(void * waiter, id arg0);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_127 _pq6yzx_wrapBlockingBlock_xtuoz7(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_127, ^void(id arg0), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xtuoz7* args = [[_pq6yzx_BlockArgs_xtuoz7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_xtuoz7* args = [[_pq6yzx_BlockArgs_xtuoz7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_r8gdi7 : NSObject
@property (copy) id block;
@property (strong) id arg0;
@property (strong) id arg1;
@property (strong) id arg2;
@end
@implementation _pq6yzx_BlockArgs_r8gdi7
@end

typedef void  (^_ListenerTrampoline_128)(id arg0, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_128 _pq6yzx_wrapListenerBlock_r8gdi7(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_128 weakSelfBlock = nil;
  _ListenerTrampoline_128 strongSelfBlock = [^void(id arg0, id arg1, id arg2) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_r8gdi7* args = [[_pq6yzx_BlockArgs_r8gdi7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_128)(void * waiter, id arg0, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_128 _pq6yzx_wrapBlockingBlock_r8gdi7(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_128, ^void(id arg0, id arg1, id arg2), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_r8gdi7* args = [[_pq6yzx_BlockArgs_r8gdi7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_r8gdi7* args = [[_pq6yzx_BlockArgs_r8gdi7 alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      args.arg2 = arg2;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

__attribute__((visibility("default")))
@interface _pq6yzx_BlockArgs_dzdejc : NSObject
@property (copy) id block;
@property (strong) id arg0;
@property uint64_t arg1;
@end
@implementation _pq6yzx_BlockArgs_dzdejc
@end

typedef void  (^_ListenerTrampoline_129)(id arg0, uint64_t arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_129 _pq6yzx_wrapListenerBlock_dzdejc(
    int64_t port, DOBJC_Context* ctx) NS_RETURNS_RETAINED {
  __block __weak _ListenerTrampoline_129 weakSelfBlock = nil;
  _ListenerTrampoline_129 strongSelfBlock = [^void(id arg0, uint64_t arg1) {
    @autoreleasepool {
      _pq6yzx_BlockArgs_dzdejc* args = [[_pq6yzx_BlockArgs_dzdejc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeListenerPortBlock(port, (__bridge_retained void*)args);
    }
  } copy];
  weakSelfBlock = strongSelfBlock;
  return strongSelfBlock;
}

typedef void  (^_BlockingTrampoline_129)(void * waiter, id arg0, uint64_t arg1);
__attribute__((visibility("default"))) __attribute__((used))
_ListenerTrampoline_129 _pq6yzx_wrapBlockingBlock_dzdejc(int64_t port, DOBJC_Context* ctx,
    void (*directInvoke)(void*)) NS_RETURNS_RETAINED {
  BLOCKING_BLOCK_IMPL(ctx, _ListenerTrampoline_129, ^void(id arg0, uint64_t arg1), {
    @autoreleasepool {
      _pq6yzx_BlockArgs_dzdejc* args = [[_pq6yzx_BlockArgs_dzdejc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      directInvoke((__bridge_retained void*)args);
    }
  }, {
    @autoreleasepool {
      _pq6yzx_BlockArgs_dzdejc* args = [[_pq6yzx_BlockArgs_dzdejc alloc] init];
      args.block = weakSelfBlock;
      args.arg0 = arg0;
      args.arg1 = arg1;
      ctx->invokeBlockingPortBlock(port, (__bridge_retained void*)args, waiter);
    }
  });
}

typedef id  (^_ProtocolTrampoline_224)(void * sel, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_zi5eed(id target, void * sel, id arg1, id arg2) {
  return ((_ProtocolTrampoline_224)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef id  (^_ProtocolTrampoline_225)(void * sel, id arg1, id * arg2);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_10s6poe(id target, void * sel, id arg1, id * arg2) {
  return ((_ProtocolTrampoline_225)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef id  (^_ProtocolTrampoline_226)(void * sel, id arg1, id arg2, id * arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_10z9f5k(id target, void * sel, id arg1, id arg2, id * arg3) {
  return ((_ProtocolTrampoline_226)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef id  (^_ProtocolTrampoline_227)(void * sel, id arg1, id arg2, id arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_7m0j0m(id target, void * sel, id arg1, id arg2, id arg3) {
  return ((_ProtocolTrampoline_227)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef id  (^_ProtocolTrampoline_228)(void * sel, id arg1, id arg2, id arg3, id arg4);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1ezi0a0(id target, void * sel, id arg1, id arg2, id arg3, id arg4) {
  return ((_ProtocolTrampoline_228)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef id  (^_ProtocolTrampoline_229)(void * sel, id arg1, id arg2);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1q0i84(id target, void * sel, id arg1, id arg2) {
  return ((_ProtocolTrampoline_229)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef id  (^_ProtocolTrampoline_230)(void * sel, id arg1, MTL4RenderEncoderOptions arg2);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_102ra16(id target, void * sel, id arg1, MTL4RenderEncoderOptions arg2) {
  return ((_ProtocolTrampoline_230)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef id  (^_ProtocolTrampoline_231)(void * sel, id arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_skjqxk(id target, void * sel, id arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_231)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef id  (^_ProtocolTrampoline_232)(void * sel, unsigned long arg1);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_3nbx5e(id target, void * sel, unsigned long arg1) {
  return ((_ProtocolTrampoline_232)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef id  (^_ProtocolTrampoline_233)(void * sel, unsigned long arg1, unsigned long arg2);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_9b3h4v(id target, void * sel, unsigned long arg1, unsigned long arg2) {
  return ((_ProtocolTrampoline_233)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef id  (^_ProtocolTrampoline_234)(void * sel, unsigned long arg1, id * arg2);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_zxdjzr(id target, void * sel, unsigned long arg1, id * arg2) {
  return ((_ProtocolTrampoline_234)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef id  (^_ProtocolTrampoline_235)(void * sel, unsigned long arg1, MTLResourceOptions arg2);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_e344kn(id target, void * sel, unsigned long arg1, MTLResourceOptions arg2) {
  return ((_ProtocolTrampoline_235)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef id  (^_ProtocolTrampoline_236)(void * sel, unsigned long arg1, MTLResourceOptions arg2, MTLSparsePageSize arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_19k9lgq(id target, void * sel, unsigned long arg1, MTLResourceOptions arg2, MTLSparsePageSize arg3) {
  return ((_ProtocolTrampoline_236)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef id  (^_ProtocolTrampoline_237)(void * sel, unsigned long arg1, MTLResourceOptions arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1n9czk0(id target, void * sel, unsigned long arg1, MTLResourceOptions arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_237)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef id  (^_ProtocolTrampoline_238)(void * sel, void * arg1, unsigned long arg2, MTLResourceOptions arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1wsspof(id target, void * sel, void * arg1, unsigned long arg2, MTLResourceOptions arg3) {
  return ((_ProtocolTrampoline_238)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef id  (^_ProtocolTrampoline_239)(void * sel, void * arg1, unsigned long arg2, MTLResourceOptions arg3, id arg4);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_qvsazo(id target, void * sel, void * arg1, unsigned long arg2, MTLResourceOptions arg3, id arg4) {
  return ((_ProtocolTrampoline_239)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef id  (^_ProtocolTrampoline_240)(void * sel, MTLDispatchType arg1);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1vuldgw(id target, void * sel, MTLDispatchType arg1) {
  return ((_ProtocolTrampoline_240)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef id  (^_ProtocolTrampoline_241)(void * sel, id arg1, id arg2, id arg3, id * arg4);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_s3ociy(id target, void * sel, id arg1, id arg2, id arg3, id * arg4) {
  return ((_ProtocolTrampoline_241)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef id  (^_ProtocolTrampoline_242)(void * sel, id arg1, MTLPipelineOption arg2, id * arg3, id * arg4);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_s8j3g9(id target, void * sel, id arg1, MTLPipelineOption arg2, id * arg3, id * arg4) {
  return ((_ProtocolTrampoline_242)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef id  (^_ProtocolTrampoline_243)(void * sel, id arg1, MTLRenderStages arg2);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_mo5hqp(id target, void * sel, id arg1, MTLRenderStages arg2) {
  return ((_ProtocolTrampoline_243)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2);
}

typedef id  (^_ProtocolTrampoline_244)(void * sel, id arg1, MTLIOCompressionMethod arg2, id * arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_ttdcgo(id target, void * sel, id arg1, MTLIOCompressionMethod arg2, id * arg3) {
  return ((_ProtocolTrampoline_244)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef id  (^_ProtocolTrampoline_245)(void * sel, id arg1, unsigned long arg2, MTLResourceOptions arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1pwmu1(id target, void * sel, id arg1, unsigned long arg2, MTLResourceOptions arg3) {
  return ((_ProtocolTrampoline_245)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef id  (^_ProtocolTrampoline_246)(void * sel, id arg1, unsigned long arg2, id * arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1ogfjip(id target, void * sel, id arg1, unsigned long arg2, id * arg3) {
  return ((_ProtocolTrampoline_246)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef id  (^_ProtocolTrampoline_247)(void * sel, MTLPixelFormat arg1);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_12woq8r(id target, void * sel, MTLPixelFormat arg1) {
  return ((_ProtocolTrampoline_247)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef id  (^_ProtocolTrampoline_248)(void * sel, MTLPixelFormat arg1, MTLTextureType arg2, struct _NSRange arg3, struct _NSRange arg4);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1aoqdpp(id target, void * sel, MTLPixelFormat arg1, MTLTextureType arg2, struct _NSRange arg3, struct _NSRange arg4) {
  return ((_ProtocolTrampoline_248)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4);
}

typedef id  (^_ProtocolTrampoline_249)(void * sel, MTLPixelFormat arg1, MTLTextureType arg2, struct _NSRange arg3, struct _NSRange arg4, MTLTextureSwizzleChannels arg5);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_jipc5v(id target, void * sel, MTLPixelFormat arg1, MTLTextureType arg2, struct _NSRange arg3, struct _NSRange arg4, MTLTextureSwizzleChannels arg5) {
  return ((_ProtocolTrampoline_249)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3, arg4, arg5);
}

typedef id  (^_ProtocolTrampoline_250)(void * sel, id arg1, struct __IOSurface * arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_1ynlvay(id target, void * sel, id arg1, struct __IOSurface * arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_250)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef id  (^_ProtocolTrampoline_251)(void * sel, id arg1, unsigned long arg2, unsigned long arg3);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_17gec3x(id target, void * sel, id arg1, unsigned long arg2, unsigned long arg3) {
  return ((_ProtocolTrampoline_251)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1, arg2, arg3);
}

typedef int  (^_ProtocolTrampoline_252)(void * sel, unsigned arg1);
__attribute__((visibility("default"))) __attribute__((used))
int  _pq6yzx_protocolTrampoline_4tbi0v(id target, void * sel, unsigned arg1) {
  return ((_ProtocolTrampoline_252)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}

typedef id  (^_ProtocolTrampoline_253)(void * sel, struct _NSZone * arg1);
__attribute__((visibility("default"))) __attribute__((used))
id  _pq6yzx_protocolTrampoline_18nsem0(id target, void * sel, struct _NSZone * arg1) {
  return ((_ProtocolTrampoline_253)((id (*)(id, SEL, SEL))objc_msgSend)(target, @selector(getDOBJCDartProtocolMethodForSelector:), sel))(sel, arg1);
}
#undef BLOCKING_BLOCK_IMPL

#pragma clang diagnostic pop
