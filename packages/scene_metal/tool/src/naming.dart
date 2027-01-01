import 'package:analyzer/dart/ast/token.dart';

import 'swift_names.dart';

String identifier(String name) =>
    Keyword.keywords[name]?.isReservedWord == true ? '${name}_' : name;

// Dart has no argument-label overloading. Pin the common entry points, then
// disambiguate other forms using distinguishing Swift labels.
const _primary = {
  'makeLibrary(source:options:)',
  'makeFunction(name:)',
  'makeBuffer(length:options:)',
  'makeComputePipelineState(function:)',
  'makeRenderPipelineState(descriptor:)',
  'drawPrimitives(type:vertexStart:vertexCount:)',
};

int compareSignatures(SwiftName a, SwiftName b) {
  int rank(SwiftName name) =>
      _primary.contains(name.spelling) ? -1 : name.labels.length;
  final order = rank(a).compareTo(rank(b));
  return order != 0 ? order : a.spelling.compareTo(b.spelling);
}

/// Prefer the shortest label added by this overload. Identical Swift
/// spellings (such as mesh and regular pipelines) need a type qualifier.
String uniqueName(SwiftName swift, List<SwiftName> prior, Set<String> taken) {
  final base = identifier(swift.base);
  if (taken.add(base)) return base;
  final labels = swift.labels.where((s) => s != '_').toList();
  // A callback's contained types describe its result, not the argument
  // distinguishing the overload. Use the actual labels for those variants.
  if (labels.contains('completionHandler')) {
    final callback = '${base}With${labels.map(capitalize).join()}';
    if (taken.add(callback)) return callback;
  }
  final added =
      labels.where((s) => prior.every((p) => !p.labels.contains(s))).toList()
        ..sort(
          (a, b) => a.length != b.length
              ? a.length.compareTo(b.length)
              : a.compareTo(b),
        );
  for (final label in added) {
    final candidate = '${base}With${capitalize(label)}';
    if (taken.add(candidate)) return candidate;
  }
  for (final (i, type) in swift.parameters.indexed) {
    if (!type.startsWith('MTL') || swift.labels[i] == 'completionHandler') {
      continue;
    }
    if (prior.any((p) => p.parameters.length > i && p.parameters[i] == type)) {
      continue;
    }
    final candidate = '${base}With${type.substring(3)}';
    if (taken.add(candidate)) return candidate;
  }
  // Common labels can be omitted from long calls such as blit copies.
  final distinct = labels.where((s) => prior.any((p) => !p.labels.contains(s)));
  for (final suffix in [distinct, labels]) {
    if (suffix.isEmpty) continue;
    final candidate = '${base}With${suffix.map(capitalize).join()}';
    if (taken.add(candidate)) return candidate;
  }
  throw StateError('Ambiguous Swift signature ${swift.spelling} for $base');
}
