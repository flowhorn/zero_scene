import 'dart:io';

import 'package:yaml/yaml.dart';

/// The Swift overlay can hide a Clang symbol completely. API notes identify
/// these selectors, while the textual Swift interface supplies array element
/// types, optionality and argument labels. Ignore legacy SwiftVersions entries.
class SdkOverlays {
  final hidden = <(String, String)>{};
  final functions = <(String, String), List<OverlayFunction>>{};

  SdkOverlays.empty();

  SdkOverlays.fromSdk(String sdk)
    : this.parse(
        File(
          '$sdk/System/Library/Frameworks/Metal.framework/Headers/Metal.apinotes',
        ).readAsStringSync(),
        File(
          '$sdk/usr/lib/swift/Metal.swiftmodule/arm64e-apple-macos.swiftinterface',
        ).readAsStringSync(),
      );

  SdkOverlays.parse(String notes, String swift) {
    final yaml = loadYaml(notes) as YamlMap;
    for (final section in ['Protocols', 'Classes']) {
      for (final type in yaml[section] ?? []) {
        final owner = type['Name'] as String;
        for (final method in type['Methods'] ?? []) {
          if (method['SwiftPrivate'] == true) {
            hidden.add((owner, method['Selector'] as String));
          }
        }
        for (final property in type['Properties'] ?? []) {
          if (property['SwiftPrivate'] == true ||
              (property['SwiftName'] ?? '').startsWith('__')) {
            final key = property['Name'] as String;
            hidden.add((owner, key));
            hidden.add((
              owner,
              'set${key[0].toUpperCase()}${key.substring(1)}:',
            ));
          }
        }
      }
    }

    final extension = RegExp(r'^extension (MTL\w+)\b');
    final function = RegExp(
      r'\bpublic (?:func (\w+)|(init)\??)\((.*?)\)(?: async| throws| ->| \{|$)',
    );
    String? owner;
    for (final line
        in swift
            .replaceAll(RegExp(r'\b(?:Swift|Metal)(?:\.|::)'), '')
            .split('\n')) {
      if (line.startsWith('extension ')) owner = extension.firstMatch(line)?[1];
      if (line == '}') owner = null;
      if (owner == null) continue;
      final match = function.firstMatch(line);
      if (match == null || line.contains(') async')) continue;
      final params = match[3]!.isEmpty ? <String>[] : match[3]!.split(', ');
      final labels = [
        for (final p in params) p.split(':').first.split(' ').first,
      ];
      final types = [
        for (final p in params) p.split(': ').last.split(' = ').first,
      ];
      final name = match[1] ?? match[2]!;
      (functions[(owner, name)] ??= []).add(
        OverlayFunction(name, labels, types, [
          for (final p in params) p.contains(' = '),
        ]),
      );
    }
  }

  /// Never infer an array element type from an ambiguous overload.
  OverlayFunction? match(
    String owner,
    String base,
    List<String> hints,
    List<String> sources,
  ) {
    final candidates = <OverlayFunction>[];
    for (final f in functions[(owner, base)] ?? <OverlayFunction>[]) {
      // A trailing default (options, label, etc.) is sometimes represented
      // by a second, shorter Objective-C selector.
      if (f.labels.length < hints.length ||
          f.defaults.skip(hints.length).contains(false)) {
        continue;
      }
      var valid = true;
      for (final (i, source) in sources.indexed) {
        final t = f.types[i];
        if ((source == 'NSRange') != (t == 'Range<Int>') ||
            (source.startsWith('ffi.Pointer<') &&
                source != 'ffi.Pointer<ffi.Void>' &&
                !t.startsWith('[')) ||
            (source.startsWith('MTL') &&
                !t.contains(source.replaceFirst('?', '')))) {
          valid = false;
          break;
        }
      }
      if (valid) candidates.add(f);
    }
    if (candidates.length == 1) return candidates.single;
    final matches = candidates
        .where(
          (f) => hints.indexed.every(
            (pair) => f.labels[pair.$1] == pair.$2 || f.labels[pair.$1] == '_',
          ),
        )
        .toList();
    return matches.length == 1 ? matches.single : null;
  }
}

class OverlayFunction {
  OverlayFunction(this.name, this.labels, this.types, this.defaults);
  final String name;
  final List<String> labels;
  final List<String> types;
  final List<bool> defaults;

  String get spelling => '$name(${labels.map((s) => '$s:').join()})';
  String? element(int i) {
    final match = RegExp(
      r'^\[\(?(?:any )?(\w+)\)?(\??)\]$',
    ).firstMatch(types[i]);
    return match == null ? null : '${match[1]}${match[2]}';
  }
}
