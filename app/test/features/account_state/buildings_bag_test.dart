import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/account_state/data/models/account_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tables = GameTables(
    buildingNames: {8: 'Lâu Đài', 2: 'Mỏ đá'},
    itemNames: {1009: 'Hộp lương thực'},
    itemKinds: {1009: 11, 1146: 12},
  );
  const repository = AccountStateRepositoryImpl(tables);

  AccountChange? read(int opcode, String hex) =>
      repository.read(ServerPacket(opcode, hexToBytes(hex)));

  AccountState apply(AccountState state, int opcode, String hex) =>
      state.apply(read(opcode, hex)!);

  group('buildings', () {
    test('BUILDINGINFO: position is two signed bytes, x high and y low', () {
      final change = read(
        AccountPackets.buildingsOpcode,
        '02 f1fd 0800 19  0201 0200 18',
      );
      expect((change as BuildingsLoaded).buildings, const [
        Building(x: -3, y: -15, buildId: 8, level: 25),
        Building(x: 1, y: 2, buildId: 2, level: 24),
      ]);
    });

    test('BUILDINGEVENT: queue level is the target, second queue idle', () {
      final change = read(
        AccountPackets.buildQueuesOpcode,
        '01 caf9 0200 19 e803000000000000 f4010000 '
        '00 0000 0000 00 0000000000000000 00000000 0000000000000000',
      );
      final queues = (change as BuildQueuesLoaded).queues;

      expect(queues, hasLength(2));
      expect(queues[0].isBusy, isTrue);
      expect(queues[0].kind, BuildQueueKind.construct);
      expect((queues[0].x, queues[0].y), (-7, -54));
      expect((queues[0].buildId, queues[0].level), (2, 25));
      expect(
        queues[0].endsAt,
        DateTime.fromMillisecondsSinceEpoch(1500 * 1000),
      );
      expect(queues[1].isBusy, isFalse);
    });

    test('a short BUILDINGEVENT does not decode and changes nothing', () {
      expect(read(AccountPackets.buildQueuesOpcode, '01 caf9'), isNull);
    });
  });

  group('bag', () {
    const part =
        '03 0200 f103 0500 7a04 7603'; // first + last: 1009 x5, 1146 x886

    test('ITEMINFO: the first part clears the bag, later parts add', () {
      var state = apply(
        const AccountState(bag: {1: 1}),
        AccountPackets.itemsOpcode,
        part,
      );
      expect(state.bag, {1009: 5, 1146: 886});

      state = apply(state, AccountPackets.itemsOpcode, '02 0100 f203 0700');
      expect(state.bag, {1009: 5, 1146: 886, 1010: 7});
    });

    test('UPDATEITEM sets the total; a material (rare > 0) is ignored', () {
      var state = apply(const AccountState(), AccountPackets.itemsOpcode, part);
      state = apply(
        state,
        AccountPackets.updateItemOpcode,
        'f103 e11f 00 0000000000000000 00',
      );
      expect(state.bag![1009], 8161);

      expect(
        read(
          AccountPackets.updateItemOpcode,
          'f803 0100 01 0000000000000000 00',
        ),
        isNull,
      );
    });

    test('USEITEM sets the new total, 0 removes it, a refusal is ignored', () {
      var state = apply(const AccountState(), AccountPackets.itemsOpcode, part);
      state = apply(state, AccountPackets.useItemOpcode, '00 7a04 7503');
      expect(state.bag![1146], 885);

      state = apply(state, AccountPackets.useItemOpcode, '00 7a04 0000');
      expect(state.bag!.containsKey(1146), isFalse);

      expect(read(AccountPackets.useItemOpcode, '01 7a04 7503'), isNull);
    });
  });

  group('texts', () {
    test('names and groups come from the tables, ids when missing', () {
      expect(AccountStateTexts.building(tables, 8), 'Lâu Đài');
      expect(AccountStateTexts.building(tables, 99), 'Công trình 99');
      expect(AccountStateTexts.group(tables, 1009), 'Tài nguyên');
      expect(AccountStateTexts.group(tables, 1146), 'Tăng tốc');
      expect(AccountStateTexts.group(tables, 5), 'Không rõ');
      expect(AccountStateTexts.item(tables, 7), 'Đồ 7');
    });
  });
}
