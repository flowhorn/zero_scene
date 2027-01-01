import 'package:test/test.dart';

import '../tool/src/naming.dart';
import '../tool/src/sdk_overlays.dart';
import '../tool/src/swift_names.dart';

Json symbol(String usr, String name, {bool async = false}) => {
  'identifier': {'precise': usr},
  'pathComponents': ['MTLDevice', name],
  'declarationFragments': [
    if (async) {'kind': 'keyword', 'spelling': 'async'},
  ],
};

void main() {
  test(
    'reads active API notes and disambiguates Swift arrays and defaults',
    () {
      final sdk = SdkOverlays.parse(
        '''
Protocols:
  - Name: MTLSample
    Methods:
      - {Selector: 'bind:count:', SwiftPrivate: true}
    Properties:
      - {Name: state, SwiftName: __state}
SwiftVersions:
  - Version: 4
    Protocols:
      - Name: MTLSample
        Methods:
          - {Selector: 'old:', SwiftPrivate: true}
''',
        '''
extension Metal::MTLSample {
  public func bind(_ count: Swift::Int)
  public func bind(_ items: [(any Metal::MTLBuffer)?], options: Swift::Int = 0)
  public func bind(_ items: [(any Metal::MTLBuffer)?], options: Swift::Int = 0) async
  public func update(_ items: [Metal::MTLBuffer], bufferIndex: Swift::Int)
  public func use(_ items: [any Metal::MTLBuffer])
  public func use(_ items: [any Metal::MTLTexture])
}
''',
      );
      expect(sdk.hidden, {
        ('MTLSample', 'bind:count:'),
        ('MTLSample', 'state'),
        ('MTLSample', 'setState:'),
      });
      const pointer = 'ffi.Pointer<ffi.Pointer<objc.ObjCObjectImpl>>';
      final binding = sdk.match('MTLSample', 'bind', ['items'], [pointer])!;
      expect(binding.spelling, 'bind(_:options:)');
      expect(binding.element(0), 'MTLBuffer?');
      expect(
        sdk.match(
          'MTLSample',
          'update',
          ['items', 'withRange'],
          ['objc.NSArray', 'NSRange'],
        ),
        isNull,
      );
      expect(sdk.match('MTLSample', 'use', ['items'], [pointer]), isNull);
    },
  );

  test('matches Clang selectors, property aliases and enum constants', () {
    final names = SwiftNames.fromSymbols([
      symbol('c:objc(pl)MTLDevice(im)newCommandQueue', 'makeCommandQueue()'),
      symbol('c:objc(pl)MTLDevice(py)lowPower', 'isLowPower'),
      symbol('c:objc(cs)MTLTextureDescriptor(py)usage', 'usage'),
      symbol(
        'c:objc(cs)MTLTextureDescriptor(cm)texture2DDescriptorWithPixelFormat:width:height:mipmapped:',
        'texture2DDescriptor(pixelFormat:width:height:mipmapped:)',
      ),
      symbol('c:@E@MTLTextureType@MTLTextureType3D', 'type3D'),
    ]);
    expect(
      names.lookup('MTLDevice', 'newCommandQueue')!.base,
      'makeCommandQueue',
    );
    expect(names.lookup('MTLDevice', 'isLowPower')!.base, 'isLowPower');
    expect(names.lookup('MTLTextureDescriptor', 'setUsage:')!.base, 'usage');
    expect(
      names
          .lookup(
            'MTLTextureDescriptor',
            'texture2DDescriptorWithPixelFormat:width:height:mipmapped:',
            isStatic: true,
          )!
          .labels,
      ['pixelFormat', 'width', 'height', 'mipmapped'],
    );
    expect(names.cases['MTLTextureType3D'], 'type3D');
    expect(names.lookup('MTLDevice', 'unknown'), isNull);
  });

  test('uses the callable signature independent of Swift graph ordering', () {
    const selector = 'newLibraryWithSource:options:completionHandler:';
    const usr = 'c:objc(pl)MTLDevice(im)$selector';
    final graph = [
      symbol(usr, 'makeLibrary(source:options:completionHandler:)'),
      symbol(usr, 'makeLibrary(source:options:)', async: true),
      symbol('s:swiftOnly', 'makeLibrary(data:)'),
    ];
    for (final symbols in [graph, graph.reversed]) {
      final names = SwiftNames.fromSymbols(symbols);
      expect(names.lookup('MTLDevice', selector)!.labels, [
        'source',
        'options',
        'completionHandler',
      ]);
    }
  });

  test(
    'uses the common overload, then labels and types instead of numeric suffixes',
    () {
      final signatures = [
        SwiftName('makeLibrary(data:)', ['Data'], ''),
        SwiftName('makeLibrary(source:options:)', [
          'String',
          'MTLCompileOptions',
        ], ''),
        SwiftName('makeLibrary(data:)', ['MTLBuffer'], ''),
      ]..sort(compareSignatures);
      final used = <String>{};
      expect(
        [
          for (final (i, signature) in signatures.indexed)
            uniqueName(signature, signatures.sublist(0, i), used),
        ],
        ['makeLibrary', 'makeLibraryWithData', 'makeLibraryWithBuffer'],
      );
      final callback = SwiftName(
        'makeLibrary(source:options:completionHandler:)',
        ['String', 'MTLCompileOptions', 'MTLLibrary'],
        '',
      );
      expect(
        uniqueName(callback, signatures, used),
        'makeLibraryWithSourceOptionsCompletionHandler',
      );
      expect(identifier('default'), 'default_');
      expect(identifier('private'), 'private');
      expect(identifier('library'), 'library');
    },
  );
}
