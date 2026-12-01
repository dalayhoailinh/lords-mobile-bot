import 'dart:typed_data';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/data/models/growth_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List bytes(List<int> values) => Uint8List.fromList(values);

List<int> le(int value, int size) => [
  for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
];

void main() {
  const tables = GameTables(
    researchNames: {167: 'Thu Hoạch Lương X'},
    researchKinds: {167: 1},
    researchMaxLevels: {167: 10},
    researchKindNames: {1: 'Kinh tế'},
    talentNames: {2: 'Sản Xuất Đá I'},
    talentMaxLevels: {2: 15},
    heroNames: {18: 'Anh hùng A'},
  );
  const repository = AccountStateRepositoryImpl(tables);

  AccountChange? read(int opcode, List<int> payload) =>
      repository.read(ServerPacket(opcode, bytes(payload)));

  test('RESEARCHINFO: 4-bit levels, low nibble for an even index', () {
    final block = List<int>.filled(250, 0);
    block[0] = 0x53; // id 1 = 3 (low), id 2 = 5 (high)
    block[83] = 0x05; // id 167 = 5 (index 166, low)
    final change = read(GrowthPackets.researchOpcode, [
      ...le(167, 2),
      6,
      ...le(1000, 8),
      ...le(500, 4),
      ...block,
    ]);
    final research = (change as ResearchLoaded).research;

    expect(research.levels, {1: 3, 2: 5, 167: 5});
    expect((research.runningId, research.targetLevel), (167, 6));
    expect(research.endsAt, DateTime.fromMillisecondsSinceEpoch(1500 * 1000));
    expect(research.isBusy, isTrue);
  });

  test('RESEARCHINFO: nothing running when begin is 0', () {
    final change = read(GrowthPackets.researchOpcode, [
      ...le(0, 2),
      0,
      ...le(0, 8),
      ...le(0, 4),
      ...List<int>.filled(250, 0),
    ]);
    expect((change as ResearchLoaded).research.isBusy, isFalse);
  });

  test('TALENTINFO: unspent points, one byte per talent id - 1', () {
    final block = List<int>.filled(100, 0)..[1] = 7;
    final change = read(GrowthPackets.talentsOpcode, [...le(12, 2), ...block]);
    final talents = (change as TalentsLoaded).talents;

    expect(talents.unspent, 12);
    expect(talents.levels, {2: 7});
  });

  test('HERO_SAVE: records of the stride the packet declares', () {
    const stride = 39;
    List<int> hero(int id, int level) => [
      ...le(id, 2),
      level,
      ...le(1000, 4),
      2, // enhance
      5, // star
      5, // equip mask 0b000101: two slots
      ...List<int>.filled(6, 0),
      4, 3, 2, 1, // skills
      ...List<int>.filled(stride - 20, 0),
    ];
    final change = read(GrowthPackets.heroesOpcode, [
      3, // first + last
      ...le(2, 2),
      ...le(stride, 2),
      ...hero(18, 60),
      ...hero(19, 10),
    ]);
    final part = change as HeroesPartLoaded;

    expect(part.first, isTrue);
    expect(part.heroes.map((h) => (h.heroId, h.level)), [(18, 60), (19, 10)]);
    expect(part.heroes.first.equipped, 2);
    expect(part.heroes.first.star, 5);
    expect(part.heroes.first.skills, [4, 3, 2, 1]);

    var state = const AccountState().apply(part);
    state = state.apply(
      HeroesPartLoaded(first: false, heroes: [part.heroes.first]),
    );
    expect(state.heroes, hasLength(3));
    state = state.apply(part);
    expect(state.heroes, hasLength(2), reason: 'the first part clears');
  });

  test('DEF_HEROINFO: nine u16 ids, empty slots left out', () {
    final change = read(GrowthPackets.defendersOpcode, [
      ...le(18, 2),
      ...le(16, 2),
      ...List<int>.filled(14, 0),
    ]);
    expect((change as DefendersLoaded).heroIds, [18, 16]);
  });

  test('a truncated packet changes nothing', () {
    expect(read(GrowthPackets.talentsOpcode, [1, 0, 5]), isNull);
  });

  test('texts: names from the tables, ids when missing, level with max', () {
    expect(AccountStateTexts.research(tables, 167), 'Thu Hoạch Lương X');
    expect(AccountStateTexts.research(tables, 9), 'Nghiên cứu 9');
    expect(AccountStateTexts.researchGroup(tables, 1), 'Kinh tế');
    expect(AccountStateTexts.talent(tables, 2), 'Sản Xuất Đá I');
    expect(AccountStateTexts.hero(tables, 18), 'Anh hùng A');
    expect(AccountStateTexts.hero(tables, 1), 'Anh hùng 1');
    expect(AccountStateTexts.levelOf(5, 10), '5 / 10');
    expect(AccountStateTexts.levelOf(5, null), '5');
  });
}
