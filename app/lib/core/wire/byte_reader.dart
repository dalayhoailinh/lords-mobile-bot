import 'dart:convert';
import 'dart:typed_data';

import '../error/exceptions.dart';

// Little-endian reads at fixed offsets
class ByteReader {
  final Uint8List _bytes;
  final ByteData _data;

  ByteReader(Uint8List bytes)
    : _bytes = bytes,
      _data = ByteData.sublistView(bytes);

  int get length => _bytes.length;

  bool has(int offset, int size) => offset >= 0 && offset + size <= length;

  int u8(int offset) => _check(offset, 1, () => _data.getUint8(offset));
  int u16(int offset) =>
      _check(offset, 2, () => _data.getUint16(offset, Endian.little));
  int u32(int offset) =>
      _check(offset, 4, () => _data.getUint32(offset, Endian.little));
  int i64(int offset) =>
      _check(offset, 8, () => _data.getInt64(offset, Endian.little));

  // Above 2^63 it would turn negative; game counters stay far below
  int u64(int offset) =>
      _check(offset, 8, () => _data.getUint64(offset, Endian.little));

  // Zero-padded UTF-8, cut at the first 0
  String fixedString(int offset, int size) {
    final raw = _check(
      offset,
      size,
      () => _bytes.sublist(offset, offset + size),
    );
    final end = raw.indexOf(0);
    return utf8.decode(
      end < 0 ? raw : raw.sublist(0, end),
      allowMalformed: true,
    );
  }

  T _check<T>(int offset, int size, T Function() read) {
    if (!has(offset, size)) {
      throw ProtocolException(
        'read $size bytes at $offset, payload has $length',
      );
    }
    return read();
  }
}

// Spaces are skipped: '0600 1304 aabb'
Uint8List hexToBytes(String text) {
  final hex = text.replaceAll(' ', '');
  if (hex.length.isOdd) {
    throw ProtocolException('hex of odd length ${hex.length}');
  }
  return Uint8List.fromList([
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ]);
}
