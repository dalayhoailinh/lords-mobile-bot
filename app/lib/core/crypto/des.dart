import 'dart:typed_data';

import 'des_tables.dart';

// DES on 8-byte blocks, ECB, no padding
class Des {
  static const blockSize = 8;
  static const _halfMask = 0xfffffff; // 28 bits
  static const _wordMask = 0xffffffff; // 32 bits

  final List<int> _subKeys;

  Des(Uint8List key) : _subKeys = _makeSubKeys(key);

  // Whole blocks only
  Uint8List encrypt(Uint8List data) => _run(data, _subKeys);

  Uint8List decrypt(Uint8List data) => _run(data, _subKeys.reversed.toList());

  Uint8List _run(Uint8List data, List<int> keys) {
    if (data.length % blockSize != 0) {
      throw ArgumentError('DES takes whole 8-byte blocks, got ${data.length}');
    }
    final out = Uint8List(data.length);
    final view = ByteData.sublistView(data);
    final outView = ByteData.sublistView(out);
    for (var at = 0; at < data.length; at += blockSize) {
      outView.setUint64(at, _block(view.getUint64(at), keys));
    }
    return out;
  }

  static int _block(int block, List<int> keys) {
    final v = _permute(block, initialPermutation, 64);
    var left = v >>> 32;
    var right = v & _wordMask;
    for (final k in keys) {
      final next = left ^ _feistel(right, k);
      left = right;
      right = next;
    }
    return _permute((right << 32) | left, finalPermutation, 64);
  }

  static int _feistel(int right, int subKey) {
    final x = _permute(right, expansion, 32) ^ subKey;
    var out = 0;
    for (var i = 0; i < 8; i++) {
      final six = (x >>> (42 - 6 * i)) & 0x3f;
      final row = ((six >>> 4) & 2) | (six & 1);
      out = (out << 4) | sBoxes[i][row * 16 + ((six >>> 1) & 0xf)];
    }
    return _permute(out, roundPermutation, 32);
  }

  static List<int> _makeSubKeys(Uint8List key) {
    if (key.length != blockSize) {
      throw ArgumentError('DES key must be 8 bytes, got ${key.length}');
    }
    final k = _permute(ByteData.sublistView(key).getUint64(0), keyChoice1, 64);
    var c = k >>> 28;
    var d = k & _halfMask;
    final subKeys = <int>[];
    for (final shift in keyShifts) {
      c = _rotate(c, shift);
      d = _rotate(d, shift);
      subKeys.add(_permute((c << 28) | d, keyChoice2, 56));
    }
    return subKeys;
  }

  static int _rotate(int half, int by) =>
      ((half << by) | (half >>> (28 - by))) & _halfMask;

  // Output bit i = input bit table[i], counted from the most significant
  static int _permute(int value, List<int> table, int width) {
    var out = 0;
    for (final position in table) {
      out = (out << 1) | ((value >>> (width - position)) & 1);
    }
    return out;
  }
}
