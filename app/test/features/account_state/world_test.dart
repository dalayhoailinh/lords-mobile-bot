import 'dart:typed_data';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/utils/coordinates.dart';
import 'package:app/features/account_state/data/models/world_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> le(int value, int size) => [
  for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
];

List<int> text(String value, int size) {
  final bytes = value.codeUnits;
  return [...bytes, ...List<int>.filled(size - bytes.length, 0)];
}

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

void main() {
  const repository = AccountStateRepositoryImpl(GameTables());

  AccountChange? read(int opcode, List<int> payload) =>
      repository.read(ServerPacket(opcode, Uint8List.fromList(payload)));

  AccountState apply(AccountState state, int opcode, List<int> payload) =>
      state.apply(read(opcode, payload)!);

  test('tile coordinates: zone 33 point 53 is X 43 Y 35', () {
    expect(tileXY(33, 53), (43, 35));
    expect(tileText(33, 53), 'X:43 Y:35');
  });

  test('MARCHEVENTDATA: 5 slots, no march is the real sample', () {
    final change = read(WorldPackets.marchListOpcode, [5, 0]);
    expect((change as MarchesLoaded).marches, isEmpty);
  });

  test('MARCHEVENTDATA: a 150 B march', () {
    final troops = List<int>.filled(64, 0)..setRange(0, 4, le(4321, 4));
    final entry = [
      0, 7, // slot, kind
      ...List<int>.filled(10, 0),
      ...troops,
      ...le(33, 2), 53, // zone, point
      ...List<int>.filled(20 + 8 + 1 + 6, 0),
      ...text('Ten', 13),
      ...le(1000, 8), ...le(500, 4),
      0,
      ...List<int>.filled(10, 0),
    ];
    expect(entry, hasLength(150));
    final change = read(WorldPackets.marchListOpcode, [5, 1, ...entry]);
    final march = (change as MarchesLoaded).marches.single;

    expect((march.slot, march.kind, march.troops), (0, 7, 4321));
    expect((march.zone, march.point), (33, 53));
    expect(march.endsAt, at(1500));
  });

  test('TROOPMARCH, TROOPRETURN, TROOPHOME follow one slot', () {
    final reply = [
      0, // accepted
      0, 7, // slot, kind
      ...List<int>.filled(10, 0),
      ...le(4321, 4), ...List<int>.filled(60, 0),
      ...le(33, 2), 53,
      ...le(1000, 8), ...le(44, 4),
      ...List<int>.filled(140 - 92, 0),
    ];
    expect(reply, hasLength(140));
    var state = apply(
      const AccountState(),
      WorldPackets.marchReplyOpcode,
      reply,
    );
    expect(state.map.marches!.single.kind, 7);
    expect(state.map.marches!.single.troops, 4321);

    state = apply(state, WorldPackets.marchReturnOpcode, [
      0, 16,
      ...le(2000, 8), ...le(44, 4),
      0, // result
      ...le(0, 4), ...le(0, 4),
    ]);
    expect(state.map.marches!.single.kind, 16);
    expect(state.map.marches!.single.endsAt, at(2044));

    state = apply(state, WorldPackets.marchHomeOpcode, [0, 1, 2]);
    expect(state.map.marches, isEmpty);
  });

  test('a refused march changes nothing', () {
    expect(
      read(WorldPackets.marchReplyOpcode, [1, ...List<int>.filled(139, 0)]),
      isNull,
    );
  });

  test('prison: count and level; execution gives the time he is back', () {
    final prison = read(WorldPackets.prisonersOpcode, [3, 7]);
    expect(
      (prison as PrisonersLoaded).prison,
      const Prison(prisoners: 3, highestLevel: 7),
    );

    final executed = read(WorldPackets.executedOpcode, [
      ...le(1000, 8),
      ...le(604800, 4),
      1,
    ]);
    expect((executed as LordExecuted).until, at(1000 + 604800));
  });

  test('watch tower: a line comes and goes by its id', () {
    var state = apply(const AccountState(), WorldPackets.watchAddOpcode, [
      ...le(9, 4),
      8,
      255,
      ...le(1000, 8),
      ...le(44, 4),
      ...List<int>.filled(6, 0),
    ]);
    expect(
      state.map.watchLines.single,
      WatchLine(lineId: 9, kind: 8, arrivesAt: at(1044)),
    );

    state = apply(state, WorldPackets.watchDelOpcode, le(9, 4));
    expect(state.map.watchLines, isEmpty);
  });

  test('REPORTMETA: id, read flag, kind', () {
    final change = read(WorldPackets.reportMetaOpcode, [
      2,
      ...le(100, 4),
      1,
      3,
      ...le(101, 4),
      0,
      0,
    ]);
    expect((change as ReportMetaLoaded).reports, [
      const ReportMeta(id: 100, isRead: true, kind: 3),
      const ReportMeta(id: 101, isRead: false, kind: 0),
    ]);
  });

  test('reports: scout, combat and monster bodies', () {
    List<int> head(int id) => [
      ...le(id, 4),
      0,
      ...le(1000, 8),
      ...le(1000, 2),
      ...le(33, 2),
      53,
    ];
    final scout = read(WorldPackets.scoutReportOpcode, [
      ...head(1), 8, // point kind
      ...le(1000, 2), ...text('ab', 3), ...text('Muc', 13),
      0, 0, ...le(0, 2),
    ]);
    expect((scout as ReportReceived).report.kind, ReportKind.scout);
    expect(scout.report.lord, 'Muc');
    expect(scout.report.at, at(1000));
    expect((scout.report.zone, scout.report.point), (33, 53));

    final combat = read(WorldPackets.combatReportOpcode, [
      ...head(2),
      8,
      1,
      ...le(1000, 2),
      ...text('', 3),
      ...text('Cong', 13),
      ...le(1000, 2),
      ...text('', 3),
      ...text('Thu', 13),
      2,
    ]);
    final report = (combat as ReportReceived).report;
    expect((report.lord, report.defender, report.result), ('Cong', 'Thu', 2));

    final monster = read(WorldPackets.monsterReportOpcode, [
      ...head(3),
      0,
      ...le(0, 2),
      ...le(20, 2),
      5,
    ]);
    final fight = (monster as ReportReceived).report;
    expect((fight.monsterId, fight.monsterLevel, fight.result), (20, 5, 0));

    final noFight = read(WorldPackets.monsterReportOpcode, [...head(4), 3]);
    expect((noFight as ReportReceived).report.monsterId, isNull);
  });

  test('a report pushed twice replaces itself, newest first', () {
    ReportSummary report(int id) => ReportSummary(
      kind: ReportKind.scout,
      id: id,
      at: at(id),
      zone: 1,
      point: 1,
    );
    var state = const AccountState();
    state = state.apply(ReportReceived(report(1)));
    state = state.apply(ReportReceived(report(2)));
    state = state.apply(ReportReceived(report(1)));
    expect(state.map.reports.map((r) => r.id), [1, 2]);
  });
}
