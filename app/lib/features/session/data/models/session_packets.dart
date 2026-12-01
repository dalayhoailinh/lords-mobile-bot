import 'dart:typed_data';

import '../../../../core/crypto/des.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/wire/byte_writer.dart';
import '../../../../core/wire/frames.dart';

// CLIENTINITOVER once, then a heartbeat every 15 s
abstract final class SessionPackets {
  static const clientInitOverOpcode = 0x3FC;
  static const activeOpcode = 0x400;
  static const activeReplyOpcode = 0x401;
  static const loginErrorOpcode = 0x3F2;

  // Always seq 1
  static Uint8List clientInitOver(Des des, int userId) => buildSealedFrame(
    des,
    clientInitOverOpcode,
    1,
    (ByteWriter()..i64(userId)).toBytes(),
  );

  static Uint8List heartbeat(Des des, int seq) =>
      buildSealedFrame(des, activeOpcode, seq);

  // Only the first byte is read by the game
  static int loginErrorCode(Uint8List payload) {
    if (payload.isEmpty) {
      throw const ProtocolException('LOGINERRORRESP is empty');
    }
    return payload[0];
  }
}
