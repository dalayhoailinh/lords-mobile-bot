import 'dart:convert';
import 'dart:typed_data';

import '../../../../core/error/exceptions.dart';
import '../../../../core/wire/byte_reader.dart';
import '../../../../core/wire/byte_writer.dart';
import '../../../../core/wire/frames.dart';
import 'login_credentials.dart';

// LOGINTOL / LOGINVALIDATE on the login server, LOGINTOP on the game server
abstract final class LoginPackets {
  static const loginPort = 5999;
  static const loginTolOpcode = 0x413;
  static const loginValidateOpcode = 0x3EB;
  static const loginTopOpcode = 0x414;
  static const loginRejectedOpcode = 0x404; // LOGINTOLRESP: i32 code

  static const _udidField = 0x200;
  static const _tolNameField = 0x32;
  static const _topInviterNameField = 0x29;
  static const _tolConstant = 9;

  static Uint8List loginTol(LoginCredentials c) {
    final udid = utf8.encode(c.udid);
    final w = ByteWriter()
      ..i64(c.userId)
      ..u8(c.version[1]) // wire order: [1], [0], [2]
      ..u8(c.version[0])
      ..u16(c.version[2])
      ..u8(_tolConstant)
      ..u8(c.language)
      ..fixedString('', _tolNameField)
      ..u16(udid.length)
      ..fixedString(c.udid, _udidField);
    return buildFrame(loginTolOpcode, w.toBytes());
  }

  static Uint8List loginTop(LoginCredentials c) {
    final udid = utf8.encode(c.udid);
    final w = ByteWriter()
      ..i64(c.userId)
      ..u32(c.versionU32)
      ..u8(0) // BattleSeqID != 0
      ..u8(0)
      ..i64(0)
      ..fixedString('', _topInviterNameField)
      ..u8(0) // Kind
      ..u16(udid.length)
      ..fixedString(c.udid, _udidField);
    return buildFrame(loginTopOpcode, w.toBytes());
  }
}

// First i32 of LOGINTOLRESP; the game reads only this
int loginRejectedCode(Uint8List payload) {
  if (payload.length < 4) {
    throw ProtocolException('LOGINTOLRESP is ${payload.length} bytes');
  }
  return ByteReader(payload).u32(0);
}

// RESP_LOGINVALIDATE 0x3EB: where the game server is
class LoginValidate {
  static const _size = 33;
  static const _ipAt = 12;
  static const _ipSize = 16;

  final int port;
  final String ip;

  const LoginValidate({required this.port, required this.ip});

  factory LoginValidate.parse(Uint8List payload) {
    if (payload.length != _size) {
      throw ProtocolException(
        'LOGINVALIDATE is ${payload.length} bytes, expected $_size',
      );
    }
    final r = ByteReader(payload);
    return LoginValidate(port: r.u32(0), ip: r.fixedString(_ipAt, _ipSize));
  }
}

// Login server host name built from its IP
String igotHostName(String prefix, String ip) {
  var name = '$prefix$ip.lo.igotgames.net';
  for (var i = 0; i < 3; i++) {
    name = name.replaceFirst('.', '-');
  }
  return name;
}

String loginHostName(String ip) => igotHostName('lm-login-', ip);

String gameHostName(String ip) => igotHostName('lm-proxy-', ip);
