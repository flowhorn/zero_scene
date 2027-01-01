// Expose Metal's header-only constructors as native symbols. Metal defines
// MTL_INLINE only if the caller hasn't supplied it. Use this same header for
// generation and compilation so that the declarations and ABI stay in sync.
#define MTL_INLINE __attribute__((visibility("default"), used))
#import <Metal/Metal.h>
#undef MTL_INLINE
#import <QuartzCore/CAMetalLayer.h>
#import <QuartzCore/CAMetalDisplayLink.h>
