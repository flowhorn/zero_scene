part of 'facade.dart';

// Swift extensions do not carry the original Objective-C USR. Restrict
// overlay matching to declarations marked by the SDK, and keep the raw
// signature as the authority for argument order, ownership and return type.
extension _Adapters on Facade {
  String? _ancestor(String owner, String selector) {
    for (final parent in _parents(owner)) {
      if (swift.sdk.hidden.contains((parent, selector))) return parent;
      final ancestor = _ancestor(parent, selector);
      if (ancestor != null) return ancestor;
    }
    return null;
  }

  void _adapt(
    String owner,
    MethodDeclaration node,
    String selector,
    Set<String> taken,
    Map<String, List<_Member>> methods,
  ) {
    final key = '$owner.$selector';
    final parent = _ancestor(owner, selector);
    if (parent != null && !node.isStatic) {
      inherited[key] = '$parent.$selector';
      return;
    }
    final init = selector.startsWith('initWith');
    final direct = swift.lookup(owner, selector);
    if (selector == 'init' &&
        direct?.base == 'init' &&
        objects[owner]!.body.members.whereType<ConstructorDeclaration>().any(
          (c) => c.name == null,
        )) {
      adapters[key] = 'constructor\t$owner()';
      return;
    }
    final factory =
        node.isStatic &&
        node.returnType!.toSource().startsWith('MTL') &&
        node.parameters!.parameters.isEmpty;
    const foundation = {
      'encodeWithCoder:',
      'initWithCoder:',
      'supportsSecureCoding',
      'copyWithZone:',
      'countByEnumeratingWithState:objects:count:',
    };
    final hidden = swift.sdk.hidden.contains((owner, selector));
    if (!hidden &&
        !factory &&
        !(init && direct?.base == 'init') &&
        !foundation.contains(selector) &&
        !(owner == 'MTL4CompilerTask' &&
            const {
              'compiler',
              'status',
              'waitUntilCompleted',
            }.contains(selector))) {
      unmatched.add(key);
      return;
    }
    final target = node.name.lexeme;
    void record(String kind, String name) {
      adapters[key] = '$kind\t$name';
      methodCount++;
      out.writeln('/// Objective-C `$selector`.');
    }

    if (node.isGetter || node.isSetter) {
      record('property', target);
      if (node.returnType?.toSource() == 'NSRange') {
        out.writeln('MTLRange get $target => args.dartRange(raw.$target);');
      } else if (node.isSetter &&
          node.parameters!.parameters.single.type!.toSource() == 'NSRange') {
        out.writeln(
          'set $target(MTLRange value) {pkg.using((arena){raw.$target = args.nativeRange(arena,value);});}',
        );
      } else if (node.returnType?.toSource() == 'ffi.Pointer<ffi.Float>') {
        final dimension = target.startsWith('horizontal') ? 'width' : 'height';
        out.writeln(
          '''/// Returns a snapshot. Use `raw` to modify native storage.
          List<double> get $target => args.copyFloats(raw, () => raw.$target, raw.sampleCount.$dimension);''',
        );
      } else {
        final type = _type(node.returnType!.toSource(), '');
        out.writeln('$type get $target => ${_wrap(type, "raw.$target")};');
      }
      return;
    }
    switch (selector) {
      case 'sampleTimestamps:gpuTimestamp:':
        record('output', 'sampleTimestamps');
        out.writeln(
          '''({int cpu, int gpu}) sampleTimestamps() => pkg.using((arena) {
          final cpu = arena<metalRaw.MTLTimestamp>();
          final gpu = arena<metalRaw.MTLTimestamp>();
          raw.$target(cpu, gpuTimestamp:gpu);
          return (cpu:cpu.value,gpu:gpu.value);
        });''',
        );
        return;
      case 'getSamplePositions:count:':
      case 'getDefaultSamplePositions:count:':
        final device = selector.startsWith('getDefault');
        record('output', target);
        out.writeln('''/// Copies the native positions into Dart records.
          List<({double x,double y})> $target(${device ? "{required int sampleCount}" : ""}) => pkg.using((arena) {
          ${device ? "if (sampleCount <= 0 || !raw.supportsTextureSampleCount(sampleCount)) throw ArgumentError.value(sampleCount,'sampleCount');" : "final sampleCount = raw.$target(ffi.nullptr,count:0); if(sampleCount == 0) return [];"}
          final data = arena<metalRaw.MTLSamplePosition>(sampleCount);
          ${device ? "raw.$target(data,count:sampleCount);" : "args.checkLength('sampleCount',raw.$target(data,count:sampleCount),sampleCount);"}
          return [for(var i=0;i<sampleCount;i++) (x:data[i].x,y:data[i].y)];
        });''');
        return;
      case 'setDepthTestMinBound:maxBound:':
        record('bounds', 'setDepthTestBounds');
        out.writeln('''/// Both bounds are inclusive.
          void setDepthTestBounds(({double lower,double upper}) bounds) {
            if (!(bounds.lower <= bounds.upper)) throw ArgumentError.value(bounds);
            raw.$target(bounds.lower,maxBound:bounds.upper);
          }''');
        return;
      case 'objectAtIndexedSubscript:':
      case 'getPhysicalIndexForLogicalIndex:':
        record('subscript', '[]');
        out.writeln(
          '${_type(node.returnType!.toSource(), "")} operator [](int index) => raw.$target(index);',
        );
        return;
      case 'setPhysicalIndex:forLogicalIndex:':
        record('subscript', '[]=');
        out.writeln(
          'void operator []=(int index,int value) => raw.$target(value,forLogicalIndex:index);',
        );
        return;
    }

    _adaptCall(
      owner,
      node,
      selector,
      taken,
      methods,
      direct,
      record,
      hidden: hidden,
      init: init,
      factory: factory,
    );
  }

  void _adaptCall(
    String owner,
    MethodDeclaration node,
    String selector,
    Set<String> taken,
    Map<String, List<_Member>> methods,
    SwiftName? direct,
    void Function(String, String) record, {
    required bool hidden,
    required bool init,
    required bool factory,
  }) {
    final target = node.name.lexeme;
    final params = node.parameters!.parameters;
    final type = _type(node.returnType!.toSource(), '');
    final fallible = type.endsWith('?');
    final samples = selector == 'initWithSampleCount:horizontal:vertical:';
    final tensor = selector == 'initWithRank:values:';
    final enumeration = selector.startsWith('countByEnumerating');
    final base = selector.split(':').first;
    final name = switch (base) {
      'initWithSampleCount' when samples => 'withSamples',
      'initWithRank' when tensor => 'fromValues',
      _ when init => '${fallible ? "from" : "with"}${base.substring(8)}',
      _ when base.startsWith('barrierAfter') => 'barrier',
      'fillBuffer' => 'fill',
      'memoryBarrierWithResources' => 'memoryBarrier',
      'copyFromBuffer' || 'copyFromTexture' => 'copy',
      'copyTextureMappingsFromTexture' ||
      'copyBufferMappingsFromBuffer' => 'copyMappings',
      'updateBufferMappings' || 'updateTextureMappings' => 'updateMappings',
      'copyResourceViewsFromPool' => 'copyResourceViews',
      'executeCommandsInBuffer' when owner.startsWith('MTL4') =>
        'executeCommands',
      'resetCommandsInBuffer' when owner.startsWith('MTL4') => 'resetCommands',
      'copyIndirectCommandBuffer' when owner.startsWith('MTL4') =>
        'copyCommands',
      'optimizeIndirectCommandBuffer' when owner.startsWith('MTL4') =>
        'optimizeCommands',
      'resetWithRange' => 'reset',
      'renderCommandEncoderWithDescriptor' => 'makeRenderCommandEncoder',
      'rasterizationRateMapDescriptorWithScreenSize' => 'withScreenSize',
      _ when base.startsWith('new') =>
        base.replaceFirst('new', 'make').split('With').first,
      _ => base,
    };

    bool omit(FormalParameter p) =>
        !enumeration &&
        (const {'count', 'layerCount'}.contains(p.name!.lexeme) ||
            ((samples || tensor) && p == params.first));
    final inputs = params.where((p) => !omit(p)).toList();
    final hints = [for (final p in inputs) p.name!.lexeme];
    final overlay = hidden && !hints.contains('completionHandler')
        ? swift.sdk.match(
            owner,
            init || name == 'withScreenSize' ? 'init' : name,
            hints,
            [for (final p in inputs) p.type!.toSource()],
          )
        : null;
    final args = <_Argument>[];
    final callArgs = <String>[];
    final setup = <String>[];
    final lists = <String>[];
    String? range;
    var arena = false;
    var pointer = false;
    for (final p in params) {
      final original = p.name!.lexeme;
      final prefix = p.isNamed ? '$original: ' : '';
      if (omit(p)) {
        callArgs.add(
          '$prefix${samples ? "metalRaw.MTLSizeMake(horizontal.length,vertical.length,1)" : "@count"}',
        );
        continue;
      }
      final i = args.length;
      final source = p.type!.toSource();
      final label =
          overlay?.labels[i] ??
          direct?.labels[i] ??
          (original == 'withRange' ? 'range' : original);
      final key = identifier(label == '_' ? original : label);
      var dartType = _type(
        source,
        overlay?.types[i] ??
            (original == 'options' && source == 'DartNSUInteger'
                ? (base.startsWith('copy')
                      ? 'MTLBlitOption'
                      : 'MTLPipelineOption')
                : ''),
      );
      var value = _unwrap(dartType, key);
      if (source == 'objc.NSArray' && name == 'setInputDimensions') {
        dartType = 'List<MTLTensorExtents>';
        value = 'objc.NSArray.of($key)';
        lists.add(key);
      } else if (source == 'NSRange') {
        dartType = 'MTLRange';
        range = key;
        value = 'args.nativeRange(arena,$key)';
        arena = true;
      } else if (source.startsWith('ffi.Pointer<') &&
          !enumeration &&
          (params.any(omit) ||
              params.any((p) => p.type!.toSource() == 'NSRange')) &&
          source != 'ffi.Pointer<ffi.Void>') {
        arena = true;
        lists.add(key);
        final inner = source.substring(
          'ffi.Pointer<'.length,
          source.length - 1,
        );
        switch (inner) {
          case 'ffi.Pointer<objc.ObjCObjectImpl>':
            final element = overlay?.element(i);
            if (element == null ||
                !objects.containsKey(element.replaceFirst('?', ''))) {
              throw StateError(
                'No array element metadata for $owner.$selector ($original)',
              );
            }
            dartType = 'List<$element>';
            value = 'args.objects(arena,$key)';
          case 'MTLSamplePosition':
            dartType = 'List<({double x,double y})>';
            value = 'positionsData';
            setup.add(
              '''final positionsData = arena<metalRaw.MTLSamplePosition>(positions.isEmpty ? 1 : positions.length);
              for(var i=0;i<positions.length;i++) {positionsData[i].x=positions[i].x;positionsData[i].y=positions[i].y;}''',
            );
          case 'ffi.Float':
            dartType = 'List<double>';
            value = 'args.floats(arena,$key)';
          case 'NSUInteger':
            dartType = 'List<int>';
            value = 'args.offsets(arena,$key)';
          default:
            if (!inner.startsWith('MTL') && inner != 'NSInteger') {
              throw StateError('Unknown element $inner');
            }
            final element = 'metalRaw.$inner';
            dartType = inner == 'NSInteger' ? 'List<int>' : 'List<$element>';
            value = '${key}Data';
            setup.add(
              '''final $value = arena<$element>($key.isEmpty ? 1 : $key.length);
              for(var i=0;i<$key.length;i++) { $value[i]=$key[i]; }''',
            );
        }
      } else if (source.startsWith('ffi.Pointer<')) {
        pointer = true;
      }
      args.add((
        name: key,
        type: dartType,
        positional: label == '_' && args.every((a) => a.positional),
        optional: p.isOptional,
      ));
      callArgs.add('$prefix$value');
    }
    final signature = SwiftName(
      '$name(${args.map((a) => a.positional ? "_:" : "${a.name}:").join()})',
      [for (final a in args) a.type],
      type,
    );
    final group = methods[name] ??= [];
    final chosen = name == 'copy' && base.startsWith('copyFrom')
        ? '$base${hints.contains("options") ? "WithOptions" : ""}'
        : uniqueName(signature, [for (final m in group) m.swift], taken);
    taken.add(chosen);
    group.add((node: node, swift: signature, selector: selector));
    record(
      init
          ? 'initializer'
          : factory
          ? 'class factory'
          : lists.isNotEmpty
          ? 'array'
          : range != null
          ? 'range'
          : overlay != null
          ? 'overlay'
          : 'Objective-C',
      chosen,
    );
    if (overlay != null) {
      out.writeln('/// Swift overlay `${overlay.spelling}`.');
    }
    if (pointer) {
      out.writeln(
        '/// The caller supplies correctly sized native storage for pointer arguments.',
      );
    }
    if (lists.isNotEmpty) {
      out.writeln(
        '/// Temporary native arrays are released when the call returns.',
      );
    }
    if (range != null) {
      out.writeln('/// Ranges include the start and exclude the end.');
    }
    final checks = <String>[
      // Pin the inputs before validating lengths or allocating native arrays.
      for (final list in lists) '$list = $list.toList(growable:false);',
    ];
    if (name == 'fill') {
      checks.add(
        'args.rangeLength(range,buffer.length); RangeError.checkValueInInterval(value,0,255);',
      );
    }
    if (name == 'addDebugMarker' || name == 'didModifyRange') {
      checks.add('args.rangeLength(range,raw.length);');
    }
    if (range != null) {
      for (final list in lists) {
        checks.add(
          "args.checkLength('$list',$list.length,args.rangeLength($range));",
        );
      }
    }
    final receiver = init
        ? 'metalRaw.$owner.alloc()'
        : node.isStatic
        ? 'metalRaw.$owner'
        : 'raw';
    if (params.any(omit) && lists.isEmpty) {
      throw StateError('Missing array for $owner.$selector');
    }
    final values = callArgs
        .join(', ')
        .replaceAllMapped(RegExp('@count'), (_) => '${lists.first}.length');
    final call = _wrap(type, '$receiver.$target($values)');
    final declaration = init && !fallible
        ? 'factory $owner.$chosen'
        : '${init || node.isStatic ? "static " : ""}$type $chosen';
    final body = arena
        ? "pkg.using((arena){${checks.join()}${setup.join()}${type == 'void' ? '' : 'return '}$call;})"
        : call;
    out.writeln('$declaration(${_params(args)}) => $body;');
  }
}
