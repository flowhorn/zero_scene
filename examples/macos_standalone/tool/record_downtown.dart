import 'dart:io';
import 'package:scene_metal/scene_metal.dart';
import 'package:zero_scene_gpu/gpu_backend.dart' as gpu;
import '../bin/downtown.dart';

// Offline capture of the same renderer, with a fixed clock for playback.
Future<void> main(List<String> args) async {
  final uhd = args.contains('--4k');
  args = args.where((arg) => arg != '--4k').toList();
  if (args.isEmpty || args.length > 3) {
    throw ArgumentError(
      'Expected [--4k] output.mp4 [frames] [seconds per frame]',
    );
  }
  final width = uhd ? 3840 : downtownWidth,
      height = uhd ? 2160 : downtownHeight;
  final count = args.length > 1 ? int.parse(args[1]) : flightSeconds * 60;
  final step = args.length > 2 ? double.parse(args[2]) : 1 / 60;
  if (count < 1 || step <= 0) {
    throw ArgumentError('Expected positive frame count and timestep');
  }
  final backend = installMetal(
    root: Directory.current,
    engine: Directory('../../packages/scene3d'),
    optimizations: MetalOptimization.values,
  );
  await gpu.initializeGpuBackend();
  final city = await Downtown.load(backend, width: width, height: height);
  final renderer = city.renderer;
  final color = backend.context.createTexture(.devicePrivate, width, height);
  try {
    final enc = await Process.start('ffmpeg', [
      '-hide_banner',
      '-loglevel',
      'error',
      '-n',
      '-f',
      'rawvideo',
      '-pix_fmt',
      'rgba',
      '-s',
      '${width}x$height',
      '-r',
      '60',
      '-i',
      'pipe:0',
      '-an',
      '-vf',
      'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p',
      '-colorspace',
      'bt709',
      '-color_trc',
      'bt709',
      '-color_primaries',
      'bt709',
      '-c:v',
      if (uhd) ...[
        'h264_videotoolbox',
        '-b:v',
        '55M',
      ] else ...[
        'libx264',
        '-preset',
        'faster',
        '-threads',
        '6',
        '-b:v',
        '6000k',
        '-maxrate',
        '6350k',
        '-bufsize',
        '7500k',
      ],
      '-g',
      '120',
      '-movflags',
      '+faststart',
      '-metadata',
      'comment=CC BY-SA 4.0. Photography by Epiphinot, Pierre Selim Huard, Mavencostseg, Beyond My Ken and Choinowski. Full credits at https://github.com/hippolabs-org/zero_scene/blob/main/examples/macos_standalone/assets/SOURCES.md',
      args.first,
    ]);
    enc.stderr.listen(stderr.add);
    try {
      await city.warmUp(color, downtownCamera(0));
      for (int i = 0; i < count; i++) {
        final camera = downtownCamera(i * step);
        if (step > .25) await city.warmUp(color, camera);
        await renderer.draw(color, camera);
        enc.stdin.add(await backend.readTextureAsync(color));
        await enc.stdin.flush();
        if (i % 120 == 0) print('Frame $i on ${backend.deviceName}');
      }
    } finally {
      await enc.stdin.close();
      final result = await enc.exitCode;
      if (result != 0) throw StateError('ffmpeg $result');
    }
    print(
      '${renderer.residentPages} tiles resident, ${renderer.pageUploads} uploads, ${renderer.pageEvictions} evictions',
    );
  } finally {
    city.dispose();
    backend.host.releaseTexture(color);
  }
}
