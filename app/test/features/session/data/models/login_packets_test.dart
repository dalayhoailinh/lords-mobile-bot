import 'dart:typed_data';

import 'package:app/core/crypto/des.dart';
import 'package:app/core/error/exceptions.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/session/data/models/login_credentials.dart';
import 'package:app/features/session/data/models/login_packets.dart';
import 'package:app/features/session/data/models/session_packets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const credentials = LoginCredentials(
    userId: 0x0102030405,
    udid: 'tok',
    version: [1, 44, 323],
    language: 30,
    loginIp: '1.2.3.4',
    versionU32: 7,
  );

  test('LOGINTOL: 582 bytes on the wire, fields at their offsets', () {
    final frame = LoginPackets.loginTol(credentials);
    final r = ByteReader(frame);

    expect(frame.length, 582);
    expect(r.u16(2), 0x413);
    expect(r.i64(4), 0x0102030405);
    expect([r.u8(12), r.u8(13), r.u16(14)], [44, 1, 323]);
    expect([r.u8(16), r.u8(17)], [9, 30]);
    expect(r.u16(68), 3);
    expect(r.fixedString(70, 512), 'tok');
  });

  test('LOGINTOP: 582 bytes on the wire, version then udid', () {
    final frame = LoginPackets.loginTop(credentials);
    final r = ByteReader(frame);

    expect(frame.length, 582);
    expect(r.u16(2), 0x414);
    expect(r.i64(4), 0x0102030405);
    expect(r.u32(12), 7);
    expect(r.u16(68), 3);
    expect(r.fixedString(70, 512), 'tok');
  });

  test('LOGINVALIDATE: gameplay port and IP', () {
    final payload = Uint8List(33);
    ByteData.sublistView(payload).setInt32(0, 11036, Endian.little);
    payload.setAll(12, '10.0.0.7'.codeUnits);

    final validate = LoginValidate.parse(payload);

    expect(validate.port, 11036);
    expect(validate.ip, '10.0.0.7');
  });

  test('LOGINVALIDATE of another size is refused', () {
    expect(
      () => LoginValidate.parse(Uint8List(32)),
      throwsA(isA<ProtocolException>()),
    );
  });

  test('host names: first 3 dots become dashes', () {
    expect(loginHostName('1.2.3.4'), 'lm-login-1-2-3-4.lo.igotgames.net');
    expect(gameHostName('1.2.3.4'), 'lm-proxy-1-2-3-4.lo.igotgames.net');
  });

  test('CLIENTINITOVER: seq 1 and the user id, sealed', () {
    final des = Des(hexToBytes('133457799bbcdff1'));

    final frame = SessionPackets.clientInitOver(des, 0x0102030405);
    final plain = des.decrypt(frame.sublist(4, 12));

    expect(frame.length, 16);
    expect(plain, hexToBytes('01000000 05040302'));
    expect(frame.sublist(12), hexToBytes('01000000'));
  });

  group('credentials file', () {
    Map<String, Object?> json() => {
      'user_id': 5,
      'udid': 'tok',
      'version': [1, 44, 323],
      'language': 30,
      'login_ip': '1.2.3.4',
    };

    test('reads every field, version_u32 defaults to 0', () {
      final c = LoginCredentials.fromJson(json(), '…0005');

      expect(
        [c.userId, c.udid, c.version, c.language, c.loginIp, c.versionU32],
        [
          5,
          'tok',
          [1, 44, 323],
          30,
          '1.2.3.4',
          0,
        ],
      );
    });

    test('a missing field names the field, not the token', () {
      expect(
        () => LoginCredentials.fromJson(json()..remove('udid'), '…0005'),
        throwsA(
          isA<ConfigException>().having(
            (e) => e.message,
            'message',
            contains('"udid"'),
          ),
        ),
      );
    });

    test('toString hides the token', () {
      expect(
        '${LoginCredentials.fromJson(json(), '…0005')}',
        isNot(contains('tok')),
      );
    });
  });
}
