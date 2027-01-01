import 'dart:ffi';
import 'dart:typed_data';

import 'package:scene_metal/src/metal/generated/api.g.dart';
import 'package:ffi/ffi.dart';
import 'package:objective_c/objective_c.dart';

const _source = '''
#include <metal_stdlib>
using namespace metal;

vertex float4 triangle(uint id [[vertex_id]]) {
  constexpr float2 corners[] = { {-0.8, -0.8}, {0.8, -0.8}, {0, 0.8} };
  return float4(corners[id], 0, 1);
}

fragment float4 red() {
  return float4(1, 0, 0, 1);
}
''';

const side = 32;

/// Draws a red triangle over a blue background into an offscreen RGBA8 target.
Uint8List renderTriangle(MTLDevice device) {
  const format = MTLPixelFormat.rgba8Unorm;
  final descriptor = MTLTextureDescriptor(
    pixelFormat: format,
    width: side,
    height: side,
    usage: .renderTarget,
    storageMode: .shared,
  );
  final target = device.makeTexture(descriptor: descriptor)!;

  final library = device.makeLibrary(source: _source)!;
  final pipeline = MTLRenderPipelineDescriptor()
    ..vertexFunction = library.makeFunction(name: 'triangle')
    ..fragmentFunction = library.makeFunction(name: 'red');
  pipeline.colorAttachments[0].pixelFormat = format;
  final state = device.makeRenderPipelineState(descriptor: pipeline)!;

  final pass = MTLRenderPassDescriptor();
  pass.colorAttachments[0]
    ..texture = target
    ..loadAction = .clear
    ..clearColor = MTLClearColorMake(0, 0, 1, 1)
    ..storeAction = .store;

  final commands = device.makeCommandQueue()!.makeCommandBuffer()!;
  final encoder = commands.makeRenderCommandEncoder(descriptor: pass)!;
  encoder.setRenderPipelineState(state);
  encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3);
  encoder.endEncoding();
  commands.commit();
  commands.waitUntilCompleted();
  if (commands.status != MTLCommandBufferStatus.completed) {
    throw StateError(
      'Render failed: ${commands.error?.localizedDescription.toDartString()}',
    );
  }

  return using((arena) {
    const length = side * side * 4;
    final pixels = arena<Uint8>(length);
    target.getBytes(
      pixels.cast(),
      bytesPerRow: side * 4,
      from: MTLRegionMake2D(0, 0, side, side),
      mipmapLevel: 0,
    );
    return Uint8List.fromList(pixels.asTypedList(length));
  });
}

void main() {
  final device = MTLCreateSystemDefaultDevice();
  if (device == null) throw StateError('No Metal device available.');
  final rgba = renderTriangle(device);
  for (var y = 0; y < side; y += 2) {
    print(
      [
        for (var x = 0; x < side; x++)
          rgba[(y * side + x) * 4] == 255 ? '#' : '.',
      ].join(),
    );
  }
}
