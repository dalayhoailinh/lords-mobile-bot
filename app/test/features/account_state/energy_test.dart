import 'dart:typed_data';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/data/models/account_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> le(int value, int size) => [
  for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
];

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

void main() {
  const repository = AccountStateRepositoryImpl(GameTables());

  AccountChange? read(int opcode, List<int> payload) =>
      repository.read(ServerPacket(opcode, Uint8List.fromList(payload)));

  test('energy counts one point per ms-per-point since the last recovery', () {
    final energy = Energy(
      points: 46178,
      recoveredAt: at(1000),
      msPerPoint: 1215,
    );
    expect(energy.at(at(1000)), 46178);
    expect(energy.at(at(1000 + 12)), 46178 + 12000 ~/ 1215);
    expect(energy.at(at(900)), 46178, reason: 'a clock behind the server');
  });

  test('a hunt replaces the points, keeps the recovery speed', () {
    var state = const AccountState().apply(
      RoleLoaded(
        gems: 0,
        stamina: 0,
        energy: Energy(points: 50000, recoveredAt: at(100), msPerPoint: 1215),
      ),
    );
    state = state.apply(
      read(AccountPackets.huntOpcode, [
        0,
        ...le(0, 4),
        ...le(1795000000, 8),
        ...le(0, 4),
        ...le(46178, 4),
      ])!,
    );
    expect(state.energy!.points, 46178);
    expect(state.energy!.msPerPoint, 1215);
    expect(state.energy!.recoveredAt, at(1795000000));

    expect(
      read(AccountPackets.huntOpcode, [1, ...List.filled(20, 0)]),
      isNull,
      reason: 'a refused hunt',
    );
  });

  test('moonstone and mana are kept, not shown', () {
    var state = const AccountState();
    state = state.apply(
      read(AccountPackets.moonstoneOpcode, [
        ...le(0, 2),
        ...le(0, 4),
        ...le(0, 8),
        ...le(0, 4),
        ...le(120, 4),
        ...le(5, 8),
        ...le(7, 4),
      ])!,
    );
    state = state.apply(
      read(AccountPackets.manaOpcode, [
        ...le(10000, 4),
        ...le(1000, 8),
        ...le(242, 4),
        ...le(0, 2),
        ...le(3, 4),
        ...le(0, 2),
        ...le(0, 2),
        ...le(0, 8),
      ])!,
    );
    expect(
      (state.other.moonstone, state.other.lunarGear, state.other.mana),
      (120, 7, 10000),
    );
    expect((state.other.manaCore, state.other.manaSteel), (242, 3));
    expect(state.resources, isEmpty, reason: 'not in the sidebar list');
  });
}
