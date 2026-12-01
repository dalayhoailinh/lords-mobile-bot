import 'dart:typed_data';

import '../crypto/des.dart';
import '../error/exceptions.dart';
import 'byte_writer.dart';

// u16 total length (header included), u16 opcode, payload
class Frame {
  static const headerSize = 4;
  static const maxSize = 0x1000;

  final int opcode;
  final Uint8List payload;

  const Frame(this.opcode, this.payload);
}

Uint8List buildFrame(int opcode, Uint8List payload) {
  final total = Frame.headerSize + payload.length;
  if (total > Frame.maxSize) {
    throw ProtocolException('frame of $total bytes is over ${Frame.maxSize}');
  }
  return (ByteWriter()
        ..u16(total)
        ..u16(opcode)
        ..bytes(payload))
      .toBytes();
}

// i32 seq + params; whole 8-byte blocks sealed, the tail stays plain
Uint8List buildSealedFrame(Des des, int opcode, int seq, [Uint8List? params]) {
  final plain =
      (ByteWriter()
            ..i32(seq)
            ..bytes(params ?? Uint8List(0)))
          .toBytes();
  final covered = plain.length - plain.length % Des.blockSize;
  final sealed = Uint8List.fromList(plain)
    ..setRange(
      0,
      covered,
      des.encrypt(Uint8List.sublistView(plain, 0, covered)),
    );
  return buildFrame(opcode, sealed);
}

// Bad length: drop 4 bytes and retry, like the game's CheckBuffer
class FrameReader {
  var _pending = Uint8List(0);

  List<Frame> feed(Uint8List data) {
    final buffer = Uint8List(_pending.length + data.length)
      ..setAll(0, _pending)
      ..setAll(_pending.length, data);
    final view = ByteData.sublistView(buffer);
    final frames = <Frame>[];
    var at = 0;
    while (buffer.length - at >= Frame.headerSize) {
      final total = view.getUint16(at, Endian.little);
      if (total < Frame.headerSize || total > Frame.maxSize) {
        at += Frame.headerSize;
        continue;
      }
      if (buffer.length - at < total) break;
      final opcode = view.getUint16(at + 2, Endian.little);
      frames.add(
        Frame(
          opcode,
          Uint8List.fromList(buffer.sublist(at + Frame.headerSize, at + total)),
        ),
      );
      at += total;
    }
    _pending = Uint8List.fromList(buffer.sublist(at));
    return frames;
  }
}
