import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:objective_c/objective_c.dart' as objc;

/// A half-open interval. The first index is included and the end is excluded.
typedef MTLRange = ({int start, int end});

int rangeLength(MTLRange range, [int? limit]) {
  if (range.start < 0 ||
      range.end < range.start ||
      (limit != null && range.end > limit)) {
    throw RangeError(
      'Invalid Metal range $range${limit == null ? "" : " for length $limit"}',
    );
  }
  return range.end - range.start;
}

objc.NSRange nativeRange(Arena arena, MTLRange range) {
  final length = rangeLength(range);
  return objc.NSRange.$allocate(
    arena,
    location: range.start,
    length: length,
  ).ref;
}

MTLRange dartRange(objc.NSRange range) =>
    (start: range.location, end: range.location + range.length);

void checkLength(String name, int actual, int expected) {
  if (actual != expected) {
    throw ArgumentError.value(actual, name, 'Expected $expected elements');
  }
}

// The list can be lazy or mutable. Retain the objects actually written to the
// native array until the native call returns, including on exceptional exits.
Pointer<Pointer<objc.ObjCObjectImpl>> objects(
  Arena arena,
  List<objc.ObjCObject?> values,
) {
  final length = values.length;
  final result = arena<Pointer<objc.ObjCObjectImpl>>(length == 0 ? 1 : length);
  for (var i = 0; i < length; i++) {
    final ptr = values[i]?.ref.retainAndReturnPointer() ?? nullptr;
    if (ptr != nullptr) arena.onReleaseAll(() => objc.objectRelease(ptr));
    result[i] = ptr;
  }
  return result;
}

Pointer<Float> floats(Arena arena, List<double> values) {
  final result = arena<Float>(values.isEmpty ? 1 : values.length);
  result.asTypedList(values.length).setAll(0, values);
  return result;
}

Pointer<UnsignedLong> offsets(Arena arena, List<int> values) {
  final result = arena<UnsignedLong>(values.isEmpty ? 1 : values.length);
  for (var i = 0; i < values.length; i++) {
    result[i] = values[i];
  }
  return result;
}

List<double> copyFloats(
  objc.ObjCObject owner,
  Pointer<Float> Function() storage,
  int count,
) {
  final ptr = owner.ref.retainAndReturnPointer();
  try {
    return List<double>.of(storage().asTypedList(count));
  } finally {
    objc.objectRelease(ptr);
  }
}
