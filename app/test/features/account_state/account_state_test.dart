import 'dart:async';
import 'dart:io';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/account_state/data/models/account_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/presentation/cubit/account_state_cubit.dart';
import 'package:app/features/role/data/models/role_info_model.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/role_info_bytes.dart';

void main() {
  const tables = GameTables(
    vipPoints: {1: 10, 12: 350000, 13: 730000, 14: 1500000, 15: 1500000},
    itemNames: {1053: 'Khiên (3 ngày)', 1147: 'Chống Do thám (4 giờ)'},
    shieldEffects: {1053: 1, 1147: 2},
  );
  const repository = AccountStateRepositoryImpl(tables);

  AccountChange? read(int opcode, String hex) =>
      repository.read(ServerPacket(opcode, hexToBytes(hex)));

  group('packets', () {
    test('RESOURCEINFO: five resources in game order, per hour signed', () {
      final change = read(
        AccountPackets.resourcesOpcode,
        '01000000 0200000000000000 03000000 0400000000000000 '
        '05000000 0600000000000000 07000000 0800000000000000 '
        '09000000 f6ffffffffffffff',
      );

      expect(change, isA<ResourcesLoaded>());
      final resources = (change as ResourcesLoaded).resources;
      expect(resources.keys, [
        ResourceKind.food,
        ResourceKind.stone,
        ResourceKind.wood,
        ResourceKind.ore,
        ResourceKind.gold,
      ]);
      expect(
        resources[ResourceKind.food],
        const Resource(stock: 1, perHour: 2),
      );
      expect(
        resources[ResourceKind.gold],
        const Resource(stock: 9, perHour: -10),
      );
    });

    test('UPDATE_RESOURCEINFO: one resource; an unknown index is ignored', () {
      final change = read(
        AccountPackets.resourceUpdateOpcode,
        '02 e8030000 0a00000000000000 00 00000000',
      );
      expect(change, isA<ResourceChanged>());
      expect((change as ResourceChanged).kind, ResourceKind.wood);
      expect(change.resource, const Resource(stock: 1000, perHour: 10));

      expect(
        read(
          AccountPackets.resourceUpdateOpcode,
          '07 00000000 0000000000000000',
        ),
        isNull,
      );
    });

    test('ROLE_UPDATEINFO: kind 0 is power, 0xD gems, others unknown', () {
      expect(
        read(AccountPackets.roleUpdateOpcode, '00 15cd5b0700000000'),
        isA<PowerChanged>().having((c) => c.power, 'power', 123456789),
      );
      expect(
        read(AccountPackets.roleUpdateOpcode, '0d 6bc80900'),
        isA<GemsChanged>().having((c) => c.gems, 'gems', 641131),
      );
      expect(read(AccountPackets.roleUpdateOpcode, '2e 00000000'), isNull);
    });

    test(
      'BUFFINFO from a real login: a 3-day shield, named from the table',
      () {
        final change = read(
          AccountPackets.buffsOpcode,
          '0102001d042f850b6b0000000080f40300',
        );

        final buff = (change as BuffsLoaded).buffs.single;
        expect(buff.buffId, 2);
        expect(buff.itemId, 1053);
        expect(buff.kind, BuffKind.shield);
        expect(buff.name, 'Khiên (3 ngày)');
        expect(
          buff.endsAt,
          DateTime.fromMillisecondsSinceEpoch((0x6b0b852f + 259200) * 1000),
        );
        expect(
          read(AccountPackets.buffsOpcode, '00'),
          const TypeMatcher<BuffsLoaded>(),
        );
      },
    );

    test('ROLEINFO: gems, STA, power and the VIP level from its points', () {
      final change = read(
        RoleInfoModel.opcode,
        toHex(roleInfoBytes(userId: 1, name: 'A', stamina: 163)),
      );

      expect(change, isA<RoleLoaded>());
      final role = change as RoleLoaded;
      expect(role.gems, 1234);
      expect(role.stamina, 163);
      expect(role.power, 98765432);
      expect(role.vipPoints, 600000);
      expect(role.vipLevel, 12);
    });

    test('a short packet is dropped instead of ending the session', () {
      expect(read(AccountPackets.buffEndedOpcode, '01'), isNull);
      expect(read(0x401, ''), isNull);
    });
  });

  group('tables', () {
    test('VIP: highest level reached, 0 below level 1, null with no table', () {
      expect(tables.vipLevel(5), 0);
      expect(tables.vipLevel(730000), 13);
      expect(tables.vipLevel(2000000), 15);
      expect(const GameTables().vipLevel(5), isNull);
    });

    test('loads data/*.tsv; a missing folder gives empty tables', () async {
      final folder = await Directory.systemTemp.createTemp('tables');
      addTearDown(() => folder.delete(recursive: true));
      File('${folder.path}/vip_levels.tsv')
          .writeAsStringSync('level\tpoints\n1\t10\n12\t350000\n');
      File('${folder.path}/item_effects.tsv').writeAsStringSync(
        'item_id\tkind\teffect\tvalue\n1043\t13\t1\t100\n1147\t14\t2\t240\n',
      );

      final loaded = await GameTables.load(folder);
      expect(loaded.vipPoints, {1: 10, 12: 350000});
      expect(loaded.shieldEffects, {1147: 2});
      expect(loaded.itemNames, isEmpty);

      final none = await GameTables.load(Directory('${folder.path}/none'));
      expect(none.vipPoints, isEmpty);
    });
  });

  test('state: changes add up; a buff ending removes only that buff', () {
    final shield = Buff(
      buffId: 2,
      itemId: 1053,
      kind: BuffKind.shield,
      endsAt: DateTime(2026, 12, 2),
    );
    final other = Buff(
      buffId: 27,
      itemId: 0,
      kind: BuffKind.other,
      endsAt: DateTime(2026, 12, 2),
    );
    final state = const AccountState()
        .apply(const RoleLoaded(gems: 10, stamina: 5, power: 100))
        .apply(const GemsChanged(7))
        .apply(BuffsLoaded([shield, other]))
        .apply(const BuffEnded(27));

    expect(state.gems, 7);
    expect(state.power, 100);
    expect(state.stamina, 5);
    expect(state.buffs, [shield]);
  });

  test(
    'cubit: packets fill it, a new login empties it, a stop keeps it',
    () async {
      final statuses = StreamController<SessionStatus>();
      final packets = StreamController<ServerPacket>();
      final cubit = AccountStateCubit(
        repository: repository,
        statuses: statuses.stream,
        packets: packets.stream,
      );
      addTearDown(cubit.close);

      packets.add(
        ServerPacket(AccountPackets.roleUpdateOpcode, hexToBytes('0d05000000')),
      );
      await pumpEventQueue();
      expect(cubit.state.gems, 5);

      statuses.add(const SessionStopped());
      await pumpEventQueue();
      expect(cubit.state.gems, 5);

      statuses.add(const SessionConnecting(LoginStep.loginServer));
      await pumpEventQueue();
      expect(cubit.state.isEmpty, isTrue);
    },
  );
}
