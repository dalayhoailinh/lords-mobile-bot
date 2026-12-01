import 'dart:typed_data';

import 'package:app/core/error/exceptions.dart';
import 'package:app/features/role/data/models/role_info_model.dart';
import 'package:app/features/role/domain/entities/lord.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/role_info_bytes.dart';

void main() {
  group('RoleInfoModel.parse', () {
    test('reads head and tail fields at their offsets', () {
      final model = RoleInfoModel.parse(
        roleInfoBytes(userId: 42, name: 'Lãnh Chúa'),
      );

      expect(model.userId, 42);
      expect(
        model.toEntity(),
        const Lord(
          name: 'Lãnh Chúa',
          level: 25,
          gems: 1234,
          power: 98765432,
          kingdom: 1104,
        ),
      );
    });

    test('FirstTimer not a registration date: tail dropped, head kept', () {
      final model = RoleInfoModel.parse(
        roleInfoBytes(userId: 1, name: 'A', firstTimer: 0),
      );

      expect(model.power, isNull);
      expect(model.kingdom, isNull);
      expect(model.gems, 1234);
    });

    test(
      'home kingdom differs from current (away on a migration): no kingdom',
      () {
        final bytes = roleInfoBytes(userId: 1, name: 'A');
        ByteData.sublistView(bytes).setUint16(364, 7, Endian.little);

        expect(RoleInfoModel.parse(bytes).kingdom, isNull);
      },
    );

    test('shorter than the 66-byte head: ProtocolException', () {
      expect(
        () => RoleInfoModel.parse(Uint8List(65)),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('head only (no tail bytes): parsed without power', () {
      final model = RoleInfoModel.parse(
        roleInfoBytes(userId: 3, name: 'B', length: 66),
      );

      expect(model.name, 'B');
      expect(model.power, isNull);
    });
  });
}
