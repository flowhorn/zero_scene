@TestOn('mac-os')
library;

import 'dart:ffi';
import 'dart:io';

import 'package:scene_metal/src/metal/generated/api.g.dart';
import 'package:scene_metal/src/metal/raw.dart' as raw;
import 'package:ffi/ffi.dart';
import 'package:objective_c/objective_c.dart' as objc;
import 'package:test/test.dart';

import 'fixtures/compute.dart' as compute;
import 'fixtures/triangle.dart' as triangle;

void main() {
  final macOSVersion = int.parse(
    (Process.runSync('sw_vers', ['-productVersion']).stdout as String)
        .split('.')
        .first,
  );
  test('QuartzCore drawables share the public Metal types', () {
    final device = MTLCreateSystemDefaultDevice();
    if (device == null) {
      markTestSkipped('No Metal device');
      return;
    }
    objc.autoReleasePool(() {
      final layer = CAMetalLayer()
        ..device = device
        ..pixelFormat = .bgra8Unorm
        ..framebufferOnly = true;
      final size = layer.drawableSize
        ..width = 64
        ..height = 32;
      layer.drawableSize = size;
      final drawable = layer.nextDrawable()!;
      final MTLDrawable presentable = drawable;
      final MTLTexture texture = drawable.texture;
      expect((texture.width, texture.height), (64, 32));
      expect(texture.pixelFormat, MTLPixelFormat.bgra8Unorm);
      expect(drawable.layer.ref.pointer, layer.ref.pointer);
      texture.ref.release();
      presentable.ref.release();
      if (macOSVersion >= 14) {
        final link = CAMetalDisplayLink.withMetalLayer(metalLayer: layer);
        link.preferredFrameRateRange = CAFrameRateRangeMake(30, 60, 60);
        expect(link.preferredFrameRateRange.preferred, 60);
        link.invalidate();
      }
    });
  });

  test('constructs 3D regions by value using the Metal SDK', () {
    final region = MTLRegionMake3D(1, 2, 3, 4, 5, 6);
    expect((region.origin.x, region.origin.y, region.origin.z), (1, 2, 3));
    expect(
      (region.size.width, region.size.height, region.size.depth),
      (4, 5, 6),
    );
  });

  test('uses Swift spellings and preserves the underlying resource', () {
    final usage = MTLTextureUsage.shaderRead | MTLTextureUsage.shaderWrite;
    final descriptor = MTLTextureDescriptor(
      pixelFormat: .rgba8Unorm,
      usage: usage,
    );
    expect(descriptor.pixelFormat, MTLPixelFormat.rgba8Unorm);
    expect(
      descriptor.raw.pixelFormat,
      raw.MTLPixelFormat.MTLPixelFormatRGBA8Unorm,
    );
    expect(
      descriptor.usage & MTLTextureUsage.shaderRead,
      MTLTextureUsage.shaderRead,
    );
    final original = descriptor.raw;
    original.width = 12;
    expect(descriptor.width, 12);
    expect(descriptor.height, raw.MTLTextureDescriptor().height);
  });

  test(
    'constructs descriptors with inherited properties and supports subscripts',
    () {
      final attachment = MTLRenderPassColorAttachmentDescriptor(
        loadAction: .clear,
        storeAction: .store,
        clearColor: MTLClearColorMake(1, 0, 0, 1),
      );
      final pass = MTLRenderPassDescriptor();
      pass.colorAttachments[0] = attachment;
      expect(pass.colorAttachments[0].loadAction, MTLLoadAction.clear);
      expect(pass.colorAttachments[0].clearColor.red, 1);
    },
  );

  test('constructs initialized objects and copies native sample storage', () {
    final node = MTLFunctionStitchingInputNode.withArgumentIndex(
      argumentIndex: 3,
    );
    expect(node.argumentIndex, 3);
    final layer = MTLRasterizationRateLayerDescriptor.withSamples(
      horizontal: [0.5, 1.0],
      vertical: [0.75],
    );
    expect(layer.horizontalSampleStorage, [0.5, 1.0]);
    expect(layer.verticalSampleStorage, [0.75]);
    final snapshot = layer.horizontalSampleStorage;
    layer.raw.horizontalSampleStorage[0] = 0.25;
    expect(snapshot.first, 0.5);
    expect(layer.horizontalSampleStorage.first, 0.25);
  });

  test(
    'round trips custom sample positions without borrowing native memory',
    () {
      final pass = MTLRenderPassDescriptor.renderPassDescriptor();
      const positions = [(x: 0.25, y: 0.25), (x: 0.75, y: 0.75)];
      expect(pass.getSamplePositions(), isEmpty);
      pass.setSamplePositions(positions);
      expect(pass.getSamplePositions(), positions);
    },
  );

  test('converts range properties and tensor dimensions', () {
    const levels = (start: 2, end: 5);
    const slices = (start: 1, end: 3);
    final view = MTLTextureViewDescriptor(
      levelRange: levels,
      sliceRange: slices,
    );
    expect(view.levelRange, levels);
    expect(view.raw.levelRange.length, 3);
    expect(view.sliceRange, slices);
    expect(() => view.sliceRange = (start: 3, end: 1), throwsRangeError);
    final extents = MTLTensorExtents.fromValues([3, 5])!;
    expect(extents.rank, 2);
    expect(extents.extentAtDimensionIndex(dimensionIndex: 1), 5);
    expect(MTLTensorExtents.fromValues([])!.rank, 0);
  }, skip: macOSVersion < 26 ? 'Requires macOS 26' : false);

  final device = MTLCreateSystemDefaultDevice();
  if (device == null) {
    test('Metal hardware', () {}, skip: 'No default Metal GPU on this host.');
    return;
  }

  test('converts strings and selects overloaded factories by label', () {
    expect(device.name, isNotEmpty);
    final queue = device.makeCommandQueueWithMaxCommandBufferCount(
      maxCommandBufferCount: 2,
    )!;
    queue.label = 'Metal ✨';
    expect(queue.label, 'Metal ✨');
    queue.label = null;
    expect(queue.label, isNull);
  });

  test('encodes a half-open fill and reads CPU and GPU timestamps', () {
    final before = device.sampleTimestamps();
    final buffer = device.makeBuffer(length: 16, options: .storageModeShared)!;
    addTearDown(buffer.ref.release);
    final bytes = buffer.contents().cast<Uint8>().asTypedList(16);
    bytes.fillRange(0, 16, 0);
    final commands = device.makeCommandQueue()!.makeCommandBuffer()!;
    final blit = commands.makeBlitCommandEncoder()!;
    void fill(int start, int end, int value) => blit.fill(
      buffer: buffer,
      range: (start: start, end: end),
      value: value,
    );
    expect(() => fill(-1, 4, 0), throwsRangeError);
    expect(() => fill(8, 4, 0), throwsRangeError);
    expect(() => fill(0, 17, 0), throwsRangeError);
    expect(() => fill(0, 16, 256), throwsRangeError);
    fill(4, 12, 42);
    blit.endEncoding();
    commands.commit();
    commands.waitUntilCompleted();
    expect(commands.status, MTLCommandBufferStatus.completed);
    expect(bytes, [for (var i = 0; i < 16; i++) i >= 4 && i < 12 ? 42 : 0]);
    final after = device.sampleTimestamps();
    expect(after.cpu, greaterThan(before.cpu));
    expect(after.gpu, greaterThanOrEqualTo(before.gpu));
  });

  test('validates parallel lists and accepts nullable buffer bindings', () {
    final commands = device.makeCommandQueue()!.makeCommandBuffer()!;
    final encoder = commands.makeComputeCommandEncoder()!;
    const range = (start: 1, end: 3);
    expect(
      () => encoder.setBuffers([null], offsets: [0, 0], range: range),
      throwsArgumentError,
    );
    expect(
      () => encoder.setBuffers([null, null], offsets: [0], range: range),
      throwsArgumentError,
    );
    encoder.setBuffers([null, null], offsets: [0, 0], range: range);
    encoder.endEncoding();
    commands.commit();
    commands.waitUntilCompleted();
    expect(commands.status, MTLCommandBufferStatus.completed);
  });

  test('compiles MSL, executes a kernel and reads shared memory', () {
    expect(compute.square(device), [1.0, 4.0, 9.0, 16.0]);
  });

  test('renders and reads an offscreen triangle', () {
    final rgba = triangle.renderTriangle(device);
    const center =
        (triangle.side * (triangle.side ~/ 2) + triangle.side ~/ 2) * 4;
    expect(rgba.sublist(0, 4), [0, 0, 255, 255]);
    expect(rgba.sublist(center, center + 4), [255, 0, 0, 255]);
  });

  test('round trips two slices of an R16Float 3D texture', () {
    final descriptor = MTLTextureDescriptor(
      textureType: .type3D,
      pixelFormat: .r16Float,
      width: 2,
      height: 2,
      depth: 2,
      usage: .shaderRead,
      storageMode: .shared,
    );
    final texture = device.makeTexture(descriptor: descriptor)!;
    final region = MTLRegionMake3D(0, 0, 0, 2, 2, 2);
    const bits = [
      0x0000,
      0x3800,
      0x3c00,
      0x4000,
      0x4200,
      0x4400,
      0x4500,
      0x4600,
    ];
    using((arena) {
      final source = arena<Uint16>(bits.length);
      final destination = arena<Uint16>(bits.length);
      source.asTypedList(bits.length).setAll(0, bits);
      texture.replaceWithSlice(
        region: region,
        mipmapLevel: 0,
        slice: 0,
        withBytes: source.cast(),
        bytesPerRow: 4,
        bytesPerImage: 8,
      );
      texture.getBytesWithSlice(
        destination.cast(),
        bytesPerRow: 4,
        bytesPerImage: 8,
        from: region,
        mipmapLevel: 0,
        slice: 0,
      );
      expect(destination.asTypedList(bits.length), bits);
    });
  });
}
