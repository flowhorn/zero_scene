import 'dart:ffi';

import 'package:scene_metal/src/metal/generated/api.g.dart';
import 'package:objective_c/objective_c.dart';

const _source = '''
#include <metal_stdlib>
using namespace metal;

kernel void square(device float *values [[buffer(0)]],
                   uint i [[thread_position_in_grid]]) {
  values[i] *= values[i];
}
''';

List<double> square(MTLDevice device) =>
    runKernel(device, _source, 'square', const [1.0, 2.0, 3.0, 4.0]);

/// Compile Metal source, dispatch a single threadgroup and read the results.
List<double> runKernel(
  MTLDevice device,
  String source,
  String entry,
  List<double> inputs,
) {
  final library = device.makeLibrary(source: source)!;
  final function = library.makeFunction(name: entry)!;
  final pipeline = device.makeComputePipelineState(function: function)!;
  final buffer = device.makeBuffer(
    length: inputs.length * sizeOf<Float>(),
    options: .storageModeShared,
  )!;
  final values = buffer.contents().cast<Float>().asTypedList(inputs.length);
  values.setAll(0, inputs);

  final commands = device.makeCommandQueue()!.makeCommandBuffer()!;
  final encoder = commands.makeComputeCommandEncoder()!;
  encoder.setComputePipelineState(pipeline);
  encoder.setBuffers([buffer], offsets: [0], range: (start: 0, end: 1));
  final size = MTLSizeMake(inputs.length, 1, 1);
  encoder.dispatchThreads(size, threadsPerThreadgroup: size);
  encoder.endEncoding();
  commands.commit();
  commands.waitUntilCompleted();
  if (commands.status != MTLCommandBufferStatus.completed) {
    throw StateError(
      'GPU execution failed: ${commands.error?.localizedDescription.toDartString()}',
    );
  }
  // Copy while the Metal buffer still owns the shared memory.
  final result = values.toList();
  buffer.ref.release();
  return result;
}

void main() {
  final device = MTLCreateSystemDefaultDevice();
  if (device == null) throw StateError('No Metal device available.');
  print(square(device));
}
