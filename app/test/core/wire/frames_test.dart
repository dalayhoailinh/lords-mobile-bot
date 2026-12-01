import 'dart:typed_data';

import 'package:app/core/crypto/des.dart';
import 'package:app/core/error/exceptions.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/core/wire/byte_writer.dart';
import 'package:app/core/wire/frames.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final des = Des(hexToBytes('133457799bbcdff1'));

  test('writer: little-endian numbers and a zero-padded string field', () {
    final writer = ByteWriter()
      ..u8(0x1ff)
      ..u16(0x0102)
      ..i32(-2)
      ..i64(5)
      ..fixedString('ab', 4);

    expect(
      writer.toBytes(),
      hexToBytes('ff 0201 feffffff 0500000000000000 61620000'),
    );
  });

  test('writer: a string longer than its field is cut', () {
    final writer = ByteWriter()..fixedString('abcdef', 3);

    expect(writer.toBytes(), hexToBytes('616263'));
  });

  test('frame: header holds the total length, then the opcode', () {
    expect(buildFrame(0x413, hexToBytes('aabb')), hexToBytes('0600 1304 aabb'));
  });

  test('frame: over 0x1000 bytes is refused', () {
    expect(
      () => buildFrame(1, Uint8List(0x1000)),
      throwsA(isA<ProtocolException>()),
    );
  });

  test('sealed frame: seq first, whole blocks sealed, tail plain', () {
    final frame = buildSealedFrame(
      des,
      0x3fc,
      1,
      hexToBytes('0102030405060708'),
    );
    final payload = frame.sublist(Frame.headerSize);

    expect(frame.sublist(0, 4), hexToBytes('1000 fc03'));
    expect(des.decrypt(payload.sublist(0, 8)), hexToBytes('01000000 01020304'));
    expect(payload.sublist(8), hexToBytes('05060708'));
  });

  test('sealed frame shorter than a block stays plain (the heartbeat)', () {
    expect(buildSealedFrame(des, 0x400, 7), hexToBytes('0800 0004 07000000'));
  });

  group('reader', () {
    test('a frame split across two reads comes out once, whole', () {
      final reader = FrameReader();

      final first = reader.feed(hexToBytes('0700 0104 aa'));
      final second = reader.feed(hexToBytes('bbcc 0400 0204'));

      expect(first, isEmpty);
      expect([for (final f in second) f.opcode], [0x401, 0x402]);
      expect(second.first.payload, hexToBytes('aabbcc'));
    });

    test('a bad length drops 4 bytes and finds the next frame', () {
      final frames = FrameReader().feed(hexToBytes('0100 0000 0500 0104 99'));

      expect(frames.single.opcode, 0x401);
      expect(frames.single.payload, hexToBytes('99'));
    });
  });
}
