import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

import 'naming.dart';
import 'swift_names.dart';

part 'adapters.dart';

typedef _Member = ({MethodDeclaration node, SwiftName swift, String selector});
typedef _Argument = ({
  String name,
  String type,
  bool positional,
  bool optional,
});

/// Generate views over the actual ffigen types. No second Objective-C binding,
/// native retain or allocation is involved in wrapping a Metal object.
class Facade {
  Facade(this.swift, String source) {
    final unit = parseString(content: source).unit;
    for (final declaration in unit.declarations) {
      switch (declaration) {
        case ExtensionTypeDeclaration d:
          final name = d.namePart.typeName.lexeme;
          // ffigen repeats inherited CALayer factories and covariant methods
          // on CAMetalLayer. Keep the non-Metal layer API on the raw view.
          if (name == 'CALayer') {
            members[name] = [...d.body.members.whereType<MethodDeclaration>()];
            continue;
          }
          if (!name.startsWith('MTL') && !name.startsWith('CAMetal')) continue;
          objects[name] = d;
          members[name] = [...d.body.members.whereType<MethodDeclaration>()];
        case ExtensionDeclaration d:
          final name = d.onClause?.extendedType.toSource();
          members[name]?.addAll(d.body.members.whereType<MethodDeclaration>());
        case EnumDeclaration d:
          final name = d.namePart.typeName.lexeme;
          if (!name.startsWith('MTL')) continue;
          enums[name] = [
            for (final c in d.body.constants) c.name.lexeme,
            ..._constants(d.body.members),
          ];
        case ClassDeclaration d:
          final name = d.namePart.typeName.lexeme;
          if (name.startsWith('MTL') && d.sealedKeyword != null) {
            options[name] = _constants(d.body.members);
          }
        case GenericTypeAlias d:
          final type = d.type.toSource();
          if (type == 'int' || type == 'double' || type == 'objc.NSString') {
            aliases[d.name.lexeme] = type;
          }
      }
    }
    if (objects.isEmpty || enums.isEmpty || options.isEmpty) {
      throw StateError('No Metal declarations');
    }
  }

  final SwiftNames swift;
  final objects = <String, ExtensionTypeDeclaration>{};
  final members = <String, List<MethodDeclaration>>{};
  final enums = <String, List<String>>{};
  final options = <String, List<String>>{};
  final aliases = <String, String>{};
  final out = StringBuffer();
  int methodCount = 0, caseCount = 0, descriptorCount = 0;
  final adapters = <String, String>{};
  final inherited = <String, String>{};
  String get report => (adapters.keys.toList()..sort())
      .map((k) => '$k\t${adapters[k]}\n')
      .join();
  final unmatched = <String>[];
  final _properties = <String, Map<String, String>>{};

  Iterable<String> _parents(String owner) => objects[owner]!
      .implementsClause!
      .interfaces
      .map((i) => i.toSource())
      .where(objects.containsKey);

  SwiftName? _inherited(String owner, String selector) {
    for (final parent in _parents(owner)) {
      final match =
          swift.lookup(parent, selector) ?? _inherited(parent, selector);
      if (match != null) return match;
    }
    return null;
  }

  Map<String, String> _descriptorFields(String owner) =>
      _properties.putIfAbsent(owner, () {
        final fields = <String, String>{
          for (final parent in _parents(owner)) ..._descriptorFields(parent),
        };
        for (final node in members[owner]!) {
          if (!node.isSetter) continue;
          final selector = _selector(node);
          if (selector == null) continue;
          final lookup = swift.lookup(owner, selector);
          if (lookup == null) {
            if (swift.sdk.hidden.contains((owner, selector)) &&
                node.parameters!.parameters.single.type!.toSource() ==
                    'NSRange') {
              fields[node.name.lexeme] = 'MTLRange';
            }
            continue;
          }
          fields[identifier(lookup.base)] = _type(
            node.parameters!.parameters.single.type!.toSource(),
            lookup.result,
          );
        }
        return fields;
      });

  String? _selector(MethodDeclaration node) {
    final doc = node.documentationComment;
    if (doc == null) return null;
    final selector = doc.tokens.first.lexeme.substring(3).trim();
    return RegExp(r'^[\w:]+$').hasMatch(selector) ? selector : null;
  }

  List<String> _constants(Iterable<ClassMember> members) => [
    for (final field in members.whereType<FieldDeclaration>())
      if (field.isStatic && field.fields.isConst)
        for (final v in field.fields.variables) v.name.lexeme,
  ];

  String generate() {
    final hidden = [
      ...objects.keys,
      ...enums.keys,
      ...options.keys,
      'MTLCreateSystemDefaultDevice',
    ]..sort();
    out.writeln('''
// Generated by tool/generate.dart using Apple's Metal SDK metadata. Do not edit.
// ignore_for_file: type=lint, deprecated_member_use, deprecated_member_use_from_same_package
import 'dart:core';
import 'dart:core' as core;
import 'dart:ffi' as ffi;
import 'package:objective_c/objective_c.dart' as objc;
import '../raw.dart' as metalRaw;
import 'package:ffi/ffi.dart' as pkg;
import '../arguments.dart' as args;
import '../arguments.dart' show MTLRange;
export '../arguments.dart' show MTLRange;

export '../raw.dart' hide ${hidden.join(', ')};

/// The default GPU, or null if no device is available.
MTLDevice? MTLCreateSystemDefaultDevice() {
  final device = metalRaw.MTLCreateSystemDefaultDevice();
  return device == null ? null : MTLDevice.fromRaw(device);
}
''');
    for (final name in [...enums.keys, ...options.keys]) {
      _enum(name);
    }
    for (final entry in objects.entries) {
      _object(entry.key, entry.value);
    }
    for (final entry in inherited.entries) {
      final parent = adapters[entry.value];
      if (parent == null) {
        unmatched.add(entry.key);
      } else {
        adapters[entry.key] =
            'inherited\t${entry.value} -> ${parent.split("\t").last}';
      }
    }
    return out.toString();
  }

  void _enum(String name) {
    final flags = options.containsKey(name);
    final field = flags ? 'int rawValue' : 'metalRaw.$name raw';
    final implements = flags ? '' : 'implements metalRaw.$name';
    out.writeln('extension type const $name.fromRaw($field) $implements {');
    final used = <String>{};
    for (final value in options[name] ?? enums[name]!) {
      final original = swift.cases[value];
      if (original == null) continue;
      final key = identifier(original);
      if (!used.add(key)) continue;
      out.writeln('static const $key = $name.fromRaw(metalRaw.$name.$value);');
      caseCount++;
    }
    if (flags) {
      out.writeln('''
        $name operator |($name other) => $name.fromRaw(rawValue | other.rawValue);
        $name operator &($name other) => $name.fromRaw(rawValue & other.rawValue);
      ''');
    } else {
      out.writeln('core.int get rawValue => raw.value;');
    }
    out.writeln('}');
  }

  void _object(String owner, ExtensionTypeDeclaration declaration) {
    final parents = _parents(owner);
    final interfaces = ['metalRaw.$owner', ...parents].join(', ');
    out.writeln(
      '/// [Apple documentation for $owner](https://developer.apple.com/documentation/${owner.startsWith('CAMetal') ? 'quartzcore' : 'metal'}/${owner.toLowerCase()}).',
    );
    out.writeln(
      'extension type $owner.fromRaw(metalRaw.$owner raw) implements $interfaces {',
    );
    if (parents.isNotEmpty) {
      // The raw subclass and the generated parent both inherit ffigen's
      // representation getter. Resolve that diamond to the same reference.
      final representation =
          declaration.namePart.toSource().contains('objc.ObjCProtocol')
          ? 'objc.ObjCProtocol'
          : 'objc.ObjCObject';
      out.writeln('$representation get object\$ => raw.object\$;');
    }
    final extras = <(MethodDeclaration, String)>[];
    final methods = <String, List<_Member>>{};
    final taken = <String>{'raw', 'fromRaw'};
    for (final node in members[owner]!) {
      final selector = _selector(node);
      if (selector == null) continue;
      if (selector == 'setObject:atIndexedSubscript:') {
        methodCount++;
        final param = node.parameters!.parameters.first;
        final type = _type(param.type!.toSource(), '');
        out.writeln(
          'void operator []=(int index, $type value) => raw.${node.name.lexeme}(value, atIndexedSubscript: index);',
        );
        continue;
      }
      final lookup = swift.lookup(owner, selector, isStatic: node.isStatic);
      if (lookup == null) {
        if (const {
          'alloc',
          'allocWithZone:',
          'init',
          'new',
        }.contains(selector)) {
          continue;
        }
        if (!node.isStatic && _inherited(owner, selector) != null) continue;
        if (owner == 'CAMetalLayer' &&
            (members['CALayer']?.any((m) => _selector(m) == selector) ??
                false)) {
          continue;
        }
        extras.add((node, selector));
        continue;
      }
      final member = (node: node, swift: lookup, selector: selector);
      if (node.isGetter || node.isSetter) {
        final name = identifier(lookup.base);
        taken.add(name);
        _property(member, name);
      } else {
        if (lookup.labels.length != node.parameters!.parameters.length ||
            lookup.base == 'init') {
          extras.add((node, selector));
          continue;
        }
        (methods[lookup.base] ??= []).add(member);
      }
    }
    if (declaration.body.members.whereType<ConstructorDeclaration>().any(
      (c) => c.name == null,
    )) {
      _constructor(
        owner,
        owner.endsWith('Descriptor') ? _descriptorFields(owner) : {},
      );
    }
    for (final group in methods.values) {
      group.sort((a, b) {
        final order = compareSignatures(a.swift, b.swift);
        return order == 0 ? a.selector.compareTo(b.selector) : order;
      });
      final prior = <SwiftName>[];
      for (final entry in group) {
        final name = uniqueName(entry.swift, prior, taken);
        _method(owner, entry, name);
        prior.add(entry.swift);
      }
    }
    extras.sort((a, b) {
      final order = (a.$1.parameters?.parameters.length ?? 0).compareTo(
        b.$1.parameters?.parameters.length ?? 0,
      );
      return order == 0 ? a.$2.compareTo(b.$2) : order;
    });
    for (final (node, selector) in extras) {
      _adapt(owner, node, selector, taken, methods);
    }
    out.writeln('}');
  }

  void _constructor(String owner, Map<String, String> fields) {
    if (fields.isEmpty) {
      out.writeln('$owner() : this.fromRaw(metalRaw.$owner());');
      return;
    }
    descriptorCount++;
    out.writeln('factory $owner({');
    for (final field in fields.entries) {
      out.writeln(
        '${field.value.replaceFirst(RegExp(r'\?$'), '')}? ${field.key},',
      );
    }
    out.writeln('}) { final descriptor = $owner.fromRaw(metalRaw.$owner());');
    for (final key in fields.keys) {
      out.writeln('if ($key != null) descriptor.$key = $key;');
    }
    out.writeln('return descriptor; }');
  }

  void _property(_Member member, String name) {
    final node = member.node;
    final target = 'raw.${node.name.lexeme}';
    methodCount++;
    if (node.isGetter) {
      final type = _type(node.returnType!.toSource(), member.swift.result);
      out.writeln('$type get $name => ${_wrap(type, target)};');
      return;
    }
    final type = _type(
      node.parameters!.parameters.single.type!.toSource(),
      member.swift.result,
    );
    out.writeln(
      'set $name($type value) => $target = ${_unwrap(type, "value")};',
    );
  }

  void _method(String owner, _Member member, String name) {
    final node = member.node;
    final signature = member.swift;
    final type = _type(node.returnType!.toSource(), signature.result);
    final args = <_Argument>[];
    final callArgs = <String>[];
    final labels = signature.labels;
    final argsUsed = <String>{'raw', 'metalRaw'};
    for (final (i, p) in node.parameters!.parameters.indexed) {
      final original = p.name!.lexeme;
      final label = labels[i];
      var key = identifier(label == '_' ? original : label);
      if (!argsUsed.add(key)) key = '${key}Arg$i';
      final paramType = _type(
        p.type!.toSource(),
        i < signature.parameters.length ? signature.parameters[i] : '',
      );
      args.add((
        name: key,
        type: paramType,
        positional: label == '_' && args.every((a) => a.positional),
        optional: p.isOptional,
      ));
      callArgs.add(
        '${p.isNamed ? "$original: " : ""}${_unwrap(paramType, key)}',
      );
    }
    final params = _params(args);
    final receiver = node.isStatic ? 'metalRaw.$owner' : 'raw';
    final call = '$receiver.${node.name.lexeme}(${callArgs.join(', ')})';
    final method = name == 'subscript' ? 'operator []' : name;
    out.writeln('/// Swift: `${signature.spelling}`.');
    out.writeln(
      '${node.isStatic ? "static " : ""}$type $method($params) => ${_wrap(type, call)};',
    );
    methodCount++;
  }

  String _params(List<_Argument> args) {
    final positional = [
      for (final a in args.where((a) => a.positional)) '${a.type} ${a.name}',
    ];
    final named = [
      for (final a in args.where((a) => !a.positional))
        '${a.optional ? "" : "required "}${a.type} ${a.name}',
    ];
    return [
      ...positional,
      if (named.isNotEmpty) '{${named.join(', ')}}',
    ].join(', ');
  }

  String _type(String source, String swiftType) {
    final suffix = source.endsWith('?') ? '?' : '';
    final base = source.substring(0, source.length - suffix.length);
    final type = aliases[base] ?? base;
    if (type == 'objc.NSString') return 'String$suffix';
    if (type == 'int' && options.containsKey(swiftType)) {
      return '$swiftType$suffix';
    }
    if (objects.containsKey(type) || enums.containsKey(type)) return source;
    // Keep ABI types inside pointers and raw callback signatures unchanged.
    return type.replaceAllMapped(
          RegExp(r'(?<![.\w])(?!Function\b)([A-Z_]\w*)'),
          (m) => 'metalRaw.${m[1]}',
        ) +
        suffix;
  }

  String _wrap(String type, String expression) {
    final base = type.replaceFirst('?', '');
    if (base == 'String') {
      return '$expression${type.endsWith("?") ? "?" : ""}.toDartString()';
    }
    if (!objects.containsKey(base) &&
        !enums.containsKey(base) &&
        !options.containsKey(base)) {
      return expression;
    }
    if (type.endsWith('?')) {
      return 'switch ($expression) { null => null, final value => $base.fromRaw(value) }';
    }
    return '$base.fromRaw($expression)';
  }

  String _unwrap(String type, String variable) {
    final base = type.replaceFirst('?', '');
    final access = type.endsWith('?') ? '?.' : '.';
    if (base == 'String') return '$variable${access}toNSString()';
    if (options.containsKey(base)) return '$variable${access}rawValue';
    return variable;
  }
}
