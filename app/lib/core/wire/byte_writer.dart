import 'dart:convert';
import 'dart:typed_data';

// Little-endian writes
class ByteWriter {
  final _out = BytesBuilder(); // copies: _scratch is reused
  final _scratch = ByteData(8);

  int get length => _out.length;

  void u8(int value) => _out.addByte(value & 0xff);

  void u16(int value) =>
      _put(2, () => _scratch.setUint16(0, value, Endian.little));

  void u32(int value) =>
      _put(4, () => _scratch.setUint32(0, value, Endian.little));

  void i32(int value) =>
      _put(4, () => _scratch.setInt32(0, value, Endian.little));

  void i64(int value) =>
      _put(8, () => _scratch.setInt64(0, value, Endian.little));

  void bytes(List<int> value) => _out.add(value);

  // UTF-8, cut at the first NUL and at size, zero-padded to size
  void fixedString(String text, int size) {
    final raw = utf8.encode(text.split('\u0000').first);
    final field = Uint8List(size)..setRange(0, raw.length.clamp(0, size), raw);
    _out.add(field);
  }

  Uint8List toBytes() => _out.toBytes();

  void _put(int size, void Function() write) {
    write();
    _out.add(Uint8List.sublistView(_scratch, 0, size));
  }
}
