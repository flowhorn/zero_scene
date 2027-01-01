/// One version of a resource. Handles are compared by identity.
final class GraphResource {
  GraphResource._(this.name, this._imported, this._bytes);
  final String name;
  final bool _imported;
  final int? _bytes;
}

final class _Pass<F> {
  _Pass(this.name, this.reads, this.writes, this.encode);
  final String name;
  final List<GraphResource> reads, writes;
  final void Function(F frame) encode;
}

/// A single-queue render graph. Passes may be declared out of order. Give
/// each new value its own handle, even for an in-place operation.
final class RenderGraph<F> {
  final _resources = <GraphResource>{};
  final _writers = <GraphResource, _Pass<F>>{};
  final _names = <String>{};

  /// Imported values already exist at the beginning of each frame.
  GraphResource resource(String name, {bool imported = false}) {
    final handle = GraphResource._(name, imported, null);
    _resources.add(handle);
    return handle;
  }

  /// Scratch buffers with disjoint live ranges can share physical storage.
  GraphResource buffer(String name, int bytes) {
    if (bytes <= 0) throw RangeError.value(bytes, 'bytes');
    final handle = GraphResource._(name, false, bytes);
    _resources.add(handle);
    return handle;
  }

  void _check(GraphResource handle) {
    if (!_resources.contains(handle)) {
      throw ArgumentError('Foreign resource ${handle.name}');
    }
  }

  void pass(
    String name, {
    List<GraphResource> reads = const [],
    required List<GraphResource> writes,
    required void Function(F frame) encode,
  }) {
    if (_names.contains(name)) throw ArgumentError('Duplicate pass $name');
    if (writes.isEmpty || writes.toSet().length != writes.length) {
      throw ArgumentError('Expected distinct outputs for $name');
    }
    for (final input in reads) {
      _check(input);
    }
    for (final output in writes) {
      _check(output);
      if (output._imported || _writers.containsKey(output)) {
        throw StateError('Cannot overwrite ${output.name}');
      }
    }
    final pass = _Pass<F>(
      name,
      List.unmodifiable(reads),
      List.unmodifiable(writes),
      encode,
    );
    _names.add(name);
    for (final output in writes) {
      _writers[output] = pass;
    }
  }

  /// Schedule the dependency closure of [outputs]. Unused work is removed.
  RenderPlan<F> compile(List<GraphResource> outputs) {
    if (outputs.isEmpty) throw ArgumentError('Expected a graph output');
    final ordered = <_Pass<F>>[];
    final visiting = <_Pass<F>>{}, done = <_Pass<F>>{};
    void visit(GraphResource handle) {
      _check(handle);
      if (handle._imported) return;
      final pass =
          _writers[handle] ??
          (throw StateError('No producer for ${handle.name}'));
      if (done.contains(pass)) return;
      if (!visiting.add(pass)) {
        throw StateError('Render graph cycle at ${pass.name}');
      }
      pass.reads.forEach(visit);
      visiting.remove(pass);
      done.add(pass);
      ordered.add(pass);
    }

    outputs.forEach(visit);
    final last = <GraphResource, int>{};
    for (final (i, pass) in ordered.indexed) {
      for (final handle in [...pass.reads, ...pass.writes]) {
        last[handle] = i;
      }
    }
    for (final handle in outputs) {
      last[handle] = ordered.length;
    }
    final slots = <GraphResource, int>{};
    final sizes = <int>[], ends = <int>[];
    for (final (i, pass) in ordered.indexed) {
      for (final handle in pass.writes) {
        final bytes = handle._bytes;
        if (bytes == null) continue;
        // An input and output of the same pass must never alias.
        var slot = ends.indexWhere((end) => end < i);
        if (slot < 0) {
          slot = ends.length;
          ends.add(0);
          sizes.add(0);
        }
        ends[slot] = last[handle]!;
        if (bytes > sizes[slot]) sizes[slot] = bytes;
        slots[handle] = slot;
      }
    }
    return RenderPlan<F>._(ordered, slots, List.unmodifiable(sizes));
  }
}

/// Allocate [bufferSizes] once per in-flight frame and resolve logical buffers
/// with [slot]. The backend owns submission, barriers and completion.
final class RenderPlan<F> {
  RenderPlan._(this._passes, this._slots, this.bufferSizes);
  final List<_Pass<F>> _passes;
  final Map<GraphResource, int> _slots;
  final List<int> bufferSizes;
  List<String> get passes => [for (final pass in _passes) pass.name];
  int slot(GraphResource buffer) =>
      _slots[buffer] ??
      (throw ArgumentError('No live scratch buffer for ${buffer.name}'));
  void encode(F frame) {
    for (final pass in _passes) {
      pass.encode(frame);
    }
  }
}
