#import "metal_bindings.h"

// The macOS SDK declares this enum with NSUInteger as its underlying type.
// ffigen emits a protocol trampoline with this signature even on iOS, where
// MTLDevice.location is unavailable. Supply only the missing ABI type.
#if TARGET_OS_IOS
typedef NSUInteger MTLDeviceLocation;
#endif

#import "../lib/src/metal/generated/metal.g.m"
