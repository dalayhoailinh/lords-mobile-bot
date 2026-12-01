import 'dart:typed_data';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/data/models/account_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> le(int value, int size) => [
  for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
];

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

void main() {
  const tables = GameTables(
    vipPoints: {12: 350000, 13: 730000},
    itemNames: {1146: 'Khiên (4 giờ)'},
    itemEffects: {1146: ItemEffect(14, 1, 240), 1043: ItemEffect(13, 1, 100)},
  );
  const repository = AccountStateRepositoryImpl(tables);

  AccountState apply(AccountState state, int opcode, List<int> payload) =>
      state.apply(
        repository.read(ServerPacket(opcode, Uint8List.fromList(payload)))!,
      );

  // The real case of 01/12 21:06: BUFFINFO empty at login, then a shield used
  test('a shield used mid-session shows from the shield log, no re-login', () {
    var state = apply(const AccountState(), AccountPackets.buffsOpcode, [0]);
    expect(state.buffs, isEmpty);

    state = apply(state, AccountPackets.shieldLogOpcode, [
      2,
      ...le(1146, 2), ...le(1000, 8), ...le(0, 8), // newest, running
      ...le(1146, 2), ...le(500, 8), ...le(700, 8),
    ]);
    final shield = state.buffs.single;
    expect(shield.kind, BuffKind.shield);
    expect(shield.name, 'Khiên (4 giờ)');
    expect(shield.endsAt, at(1000 + 240 * 60));

    // broken early: the newest row gets an end
    state = apply(state, AccountPackets.shieldLogOpcode, [
      1,
      ...le(1146, 2),
      ...le(1000, 8),
      ...le(1100, 8),
    ]);
    expect(state.buffs, isEmpty);
  });

  test('USEITEM of VIP points: the new total and level, the bag count', () {
    var state = const AccountState(bag: {1043: 5});
    state = apply(state, AccountPackets.useItemOpcode, [
      0,
      ...le(1043, 2),
      ...le(1, 2),
      0,
      0,
      ...le(730100, 4),
    ]);
    expect(state.vipPoints, 730100);
    expect(state.vipLevel, 13);
    expect(state.bag, {1043: 1});
  });

  test('USEITEM of anything else leaves VIP alone', () {
    final state = apply(
      const AccountState(vipPoints: 5, vipLevel: 1),
      AccountPackets.useItemOpcode,
      [0, ...le(1146, 2), ...le(3, 2), 0, 0, ...le(999999, 4)],
    );
    expect(state.vipPoints, 5);
    expect(state.bag, {1146: 3});
  });
}
