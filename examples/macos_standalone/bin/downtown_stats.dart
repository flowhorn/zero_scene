import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:scene_metal/scene_metal.dart';
import 'package:zero_scene_gpu/gpu_backend.dart' as gpu;

// Presentation timestamps are in the display's monotonic clock domain.
// Only use differences between these timestamps to compute display cadence.
typedef DisplayFrame = ({int sceneUs, double presented, int? gpuUs, int tiles});

class DisplayStats {
  final frames = <DisplayFrame>[];
  final snapshots = <List<num>>[];
  final _gpu = <int, (int?, int)>{};
  int dropped = 0;
  double? _last;
  double? _start;
  int _intervals = 0, _samples = 0, _gpuSum = 0;
  void complete(Duration elapsed, Duration? gpuTime, int tiles) {
    _gpu[elapsed.inMicroseconds] = (gpuTime?.inMicroseconds, tiles);
  }

  void presented(Duration elapsed, double stamp) {
    final time = elapsed.inMicroseconds;
    final (gpuUs, tiles) = _gpu.remove(time)!;
    if (stamp <= 0 || !stamp.isFinite) {
      dropped++;
      return;
    }
    frames.add((sceneUs: time, presented: stamp, gpuUs: gpuUs, tiles: tiles));
    if (_last != null && stamp <= _last!) return;
    _last = stamp;
    _start ??= stamp;
    if (stamp == _start) return;
    _intervals++;
    if (gpuUs != null) {
      _gpuSum += gpuUs;
      _samples++;
    }
    final span = stamp - _start!;
    if (span < .48) return;
    snapshots.add([
      time,
      _intervals / span,
      1000 * span / _intervals,
      _samples > 0 ? _gpuSum / _samples / 1000 : -1,
      tiles,
    ]);
    _start = stamp;
    _gpuSum = _samples = _intervals = 0;
    if (snapshots.length > 128) snapshots.removeAt(0);
    if (frames.length > 30000) frames.removeRange(0, 10000);
  }

  Map<String, num> summary(int from, int to) {
    final selected =
        frames.where((f) => f.sceneUs >= from && f.sceneUs < to).toList()
          ..sort((a, b) => a.presented.compareTo(b.presented));
    if (selected.length < 2) {
      throw StateError('Insufficient drawable presentation timestamps');
    }
    final intervals = [
      for (int i = 1; i < selected.length; i++)
        (selected[i].presented - selected[i - 1].presented) * 1000,
    ]..sort();
    final gpu = selected.map((e) => e.gpuUs).whereType<int>().toList()..sort();
    final mean = intervals.reduce((a, b) => a + b) / intervals.length;
    return {
      'frames': selected.length,
      'fps': 1000 / mean,
      'frameMs': mean,
      'p95Ms': intervals[(intervals.length * .95).ceil() - 1],
      if (gpu.isNotEmpty)
        'gpuMs': gpu.reduce((a, b) => a + b) / gpu.length / 1000,
    };
  }

  void save(
    String path,
    String device,
    int width,
    int height,
    int warmup,
    int riverEnd,
    int returnStart,
    int end, {
    required bool stream,
    bool? vegetation,
    List<String> optimizations = const [],
  }) {
    final visible = frames.where((f) => f.sceneUs >= warmup && f.sceneUs < end);
    if (visible.length < 2 ||
        visible.first.sceneUs > warmup + 500000 ||
        visible.last.sceneUs < end - 500000) {
      throw StateError(
        'Incomplete flight. Keep the window visible or use --preview.',
      );
    }
    final summaryBySegment = {
      'all': summary(warmup, end),
      'water': summary(warmup, riverEnd),
      'city': summary(riverEnd, returnStart),
      'return': summary(returnStart, end),
    };
    final data = {
      'device': device,
      'width': width,
      'height': height,
      'stream': stream,
      if (vegetation != null) 'vegetation': vegetation,
      'optimizations': optimizations,
      'summary': summaryBySegment,
      'unpresented': dropped,
      'durationUs': end - warmup,
      'samples': [
        for (final s in snapshots) [s.first - warmup, ...s.skip(1)],
      ],
      'frames': [
        for (final f in frames)
          [f.sceneUs - warmup, f.presented, f.gpuUs, f.tiles],
      ],
    };
    File(path).writeAsStringSync(jsonEncode(data));
    print('$width x $height $summaryBySegment ($dropped unpresented)');
  }
}

enum FlightMode { live, replay, profile }

/// One translucent texture, redrawn only when a new sample is available.
class FlightOverlay {
  FlightOverlay(
    this.backend,
    this.width,
    this.height, {
    this.mode = FlightMode.live,
  }) : texture = backend.context.createTexture(
         .devicePrivate,
         560,
         270,
         enableRenderTargetUsage: false,
       );
  final MetalBackend backend;
  final int width, height;
  final FlightMode mode;
  final gpu.Texture texture;
  int? _previous;
  final _white = img.ColorRgba8(244, 249, 255, 255),
      _muted = img.ColorRgba8(174, 195, 211, 255),
      _mint = img.ColorRgba8(92, 235, 196, 255);

  void update(List<List<num>> samples) {
    final latest = samples.lastOrNull;
    final key = latest?.first.toInt() ?? -1;
    if (_previous == key) return;
    _previous = key;
    final panel = img.Image(width: 560, height: 270, numChannels: 4);
    img.fillRect(
      panel,
      x1: 0,
      y1: 0,
      x2: 559,
      y2: 269,
      radius: 20,
      color: img.ColorRgba8(9, 18, 28, 224),
      alphaBlend: false,
    );
    void text(
      String label,
      int x,
      int y, {
      bool big = false,
      img.Color? color,
      bool right = false,
    }) {
      img.drawString(
        panel,
        label,
        font: big ? img.arial48 : img.arial24,
        x: x,
        y: y,
        rightJustify: right,
        color: color ?? _white,
      );
    }

    String value(int index) => latest == null || latest[index] < 0
        ? '--'
        : latest[index].toStringAsFixed(1);
    img.fillCircle(panel, x: 33, y: 33, radius: 6, color: _mint);
    text('METAL  /  ${mode.name.toUpperCase()}', 52, 17, color: _mint);
    text('$width x $height', 532, 17, right: true, color: _muted);
    text('${value(1)} FPS', 25, 58, big: true);
    text('${value(2)} ms', 532, 68, right: true);
    text('FRAME', 532, 100, right: true, color: _muted);
    final history = samples.reversed.take(36).toList().reversed.toList();
    for (int i = 0; i < 36; i++) {
      final x = 30 + i * 14;
      final k = i - 36 + history.length;
      final h = k < 0 ? 2 : (history[k][1] * .57).round().clamp(2, 56);
      img.fillRect(
        panel,
        x1: x,
        y1: 194 - h,
        x2: x + 9,
        y2: 194,
        color: k < 0 ? _muted : _mint,
      );
    }
    text('GPU  ${value(3)} ms', 28, 215, color: _white);
    text('${latest?[4] ?? "--"} TILES', 532, 215, right: true, color: _muted);
    texture.overwrite(ByteData.sublistView(panel.getBytes()));
  }

  void dispose() => backend.host.releaseTexture(texture);
}
