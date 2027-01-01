/// Low-level bindings to Apple's Metal framework.
library;

import 'dart:ffi';

import 'package:objective_c/objective_c.dart';

import 'generated/metal.g.dart' show MTLDevice, MTLBindingAccess;

export 'generated/exports.g.dart';

// ffigen 23 evaluates a nullable, retained C function result twice. Call
// the function once and transfer its +1 reference to the Dart wrapper.
@Native<Pointer<ObjCObjectImpl> Function()>(
  symbol: 'MTLCreateSystemDefaultDevice',
  assetId: 'package:scene_metal/src/metal/generated/metal.g.dart',
)
external Pointer<ObjCObjectImpl> _createDevice();

/// Returns the system default GPU, or null when Metal is unavailable.
// ignore: non_constant_identifier_names
MTLDevice? MTLCreateSystemDefaultDevice() {
  final pointer = _createDevice();
  return pointer == nullptr
      ? null
      : MTLDevice.fromPointer(pointer, release: true);
}

/// Legacy SDK alias folded by ffigen into the newer binding type.
@Deprecated('Use MTLBindingAccess instead.')
typedef MTLArgumentAccess = MTLBindingAccess;
