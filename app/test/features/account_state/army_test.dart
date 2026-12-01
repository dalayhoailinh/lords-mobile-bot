import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/account_state/data/models/army_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

String le32(int n) => [
  for (var i = 0; i < 4; i++)
    ((n >> (8 * i)) & 0xFF).toRadixString(16).padLeft(2, '0'),
].join();

void main() {
  const tables = GameTables(soldierNames: {(1, 4): 'Siêu Pháo thủ'});
  const repository = AccountStateRepositoryImpl(tables);

  AccountChange? read(int opcode, String hex) =>
      repository.read(ServerPacket(opcode, hexToBytes(hex)));

  test('ARMYGROUPINFO: 16 values kind-major for tiers 1..4, then tier 5', () {
    // Ranged (kind 1) tier 3 = 2, tier 4 = 4321; kind 0 tier 5 = 7
    final values = List<int>.filled(20, 0);
    values[1 * 4 + 2] = 2;
    values[1 * 4 + 3] = 4321;
    values[16] = 7;
    final change = read(ArmyPackets.soldiersOpcode, values.map(le32).join());

    expect((change as SoldiersLoaded).soldiers, {
      (1, 3): 2,
      (1, 4): 4321,
      (0, 5): 7,
    });
  });

  test('TRAININGINFO: rank 0 is tier 1; begin 0 is idle', () {
    final busy = read(
      ArmyPackets.trainingOpcode,
      '00 02 ${le32(2500)} e803000000000000 ${le32(500)}',
    );
    final training = (busy as TrainingLoaded).training;
    expect((training.kind, training.tier, training.quantity), (0, 3, 2500));
    expect(training.endsAt, DateTime.fromMillisecondsSinceEpoch(1500 * 1000));
    expect(training.isBusy, isTrue);

    final idle = read(
      ArmyPackets.trainingOpcode,
      '00 00 ${le32(0)} 0000000000000000 ${le32(0)}',
    );
    expect((idle as TrainingLoaded).training.isBusy, isFalse);
  });

  test('HOSPITALINFO: injured and healing grids, tier 5 at the end', () {
    final injured = List<int>.filled(16, 0)..[0] = 10;
    final healing = List<int>.filled(16, 0)..[5] = 3;
    final tier5 = [1, 0, 0, 0, 0, 0, 0, 4];
    final hex =
        '${[...injured, ...healing].map(le32).join()}'
        '0000000000000000 ${le32(0)} ${tier5.map(le32).join()}';
    final change = read(ArmyPackets.hospitalOpcode, hex);
    final hospital = (change as HospitalLoaded).hospital;

    expect(hospital.injured, {(0, 1): 10, (0, 5): 1});
    expect(hospital.healing, {(1, 2): 3, (3, 5): 4});
    expect(hospital.healingEndsAt, isNull);
  });

  test('WALLINFO: now / max; TRAP packets sum their 12 slots', () {
    final wall = read(
      ArmyPackets.wallOpcode,
      '${le32(700000)} 00000000 ${le32(1)} ${le32(300000)}',
    );
    expect((wall as WallLoaded).wall.now, 300000);
    expect(wall.wall.max, 700000);

    final traps = read(
      ArmyPackets.trapsOpcode,
      List.generate(12, (i) => le32(i + 1)).join(),
    );
    expect((traps as TrapsLoaded).traps, 78);

    final repair = read(
      ArmyPackets.trapRepairOpcode,
      '${List.generate(12, (_) => le32(1)).join()}'
      '${List.generate(12, (_) => le32(2)).join()}'
      '0000000000000000 ${le32(0)}',
    );
    expect((repair as TrapRepairLoaded).damaged, 12);
    expect(repair.repairing, 24);
  });

  test('SHELTER_DATA: one u32 per set bit of the mask', () {
    final empty = read(
      ArmyPackets.shelterOpcode,
      '0000 0000000000000000 ${le32(0)} ${le32(0)}',
    );
    expect((empty as ShelterLoaded).troops, 0);

    final two = read(
      ArmyPackets.shelterOpcode,
      '0000 0000000000000000 ${le32(0)} ${le32(5)} ${le32(100)} ${le32(20)}',
    );
    expect((two as ShelterLoaded).troops, 120);
  });

  test('a short army packet changes nothing; the state keeps each part', () {
    expect(read(ArmyPackets.wallOpcode, '0100'), isNull);

    var state = const AccountState();
    state = state.apply(const TrapsLoaded(5));
    state = state.apply(const ShelterLoaded(9));
    expect(state.army.traps, 5);
    expect(state.army.sheltered, 9);
    expect(state.isEmpty, isFalse);
  });

  test('soldier names from the table, kind and tier when missing', () {
    expect(AccountStateTexts.soldier(tables, 1, 4), 'Siêu Pháo thủ');
    expect(AccountStateTexts.soldier(tables, 2, 3), 'Kỵ binh bậc 3');
  });
}
