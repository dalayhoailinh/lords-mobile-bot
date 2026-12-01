// Replays this computer's own recordings; skipped where there are none (git-ignored data).
import 'dart:io';

import 'package:app/core/paths/repo_paths.dart';
import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/account_state/data/models/account_packets.dart';
import 'package:app/features/account_state/data/models/army_packets.dart';
import 'package:app/features/account_state/data/models/growth_packets.dart';
import 'package:app/features/account_state/data/models/social_packets.dart';
import 'package:app/features/account_state/data/models/world_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/alerts/domain/alert_rules.dart';
import 'package:app/features/alerts/domain/entities/alert.dart';
import 'package:app/features/role/data/models/role_info_model.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final paths = RepoPaths.locate(Directory.current);
  final recordings = paths != null && paths.captures.existsSync()
      ? paths.captures
            .listSync()
            .whereType<File>()
            .where((f) => f.uri.pathSegments.last.startsWith('live_'))
            .toList()
      : <File>[];

  test('every live recording decodes into a full set of numbers', () async {
    final tables = await GameTables.load(paths!.data);
    final repository = AccountStateRepositoryImpl(tables);
    var withEnergy = 0;
    for (final file in recordings) {
      final lines = file.readAsLinesSync();
      final reachedGame = lines.any(
        (l) => l.split('	').elementAtOrNull(1) == '${RoleInfoModel.opcode}',
      );
      if (!reachedGame) continue; // a login that failed before ROLEINFO
      var state = const AccountState();
      final alerts = <Alert>[];
      ShieldLogLoaded? lastLog;
      for (final line in lines) {
        if (line.split('\t') case [_, final op, final hex]) {
          final change = repository.read(
            ServerPacket(int.parse(op), hexToBytes(hex)),
          );
          if (change == null) continue;
          if (change is ShieldLogLoaded) lastLog = change;
          final next = state.apply(change);
          alerts.addAll(AlertRules.onChange(state, next, DateTime(2026)));
          state = next;
        }
      }
      final name = file.uri.pathSegments.last;

      expect(state.resources.length, 6, reason: '$name: 5 + anima');
      expect(state.vipLevel, inInclusiveRange(1, 15), reason: name);
      expect(state.stamina, isNotNull, reason: name);
      expect(state.gems, isNotNull, reason: name);
      if (state.energy case final energy?) {
        withEnergy++;
        // Two real accounts: 1 215 and 1 305 ms per point
        expect(energy.msPerPoint, inInclusiveRange(500, 5000), reason: name);
        expect(energy.points, lessThan(100000), reason: name);
      }

      final opcodes = {for (final l in lines) l.split('	').elementAtOrNull(1)};
      if (opcodes.contains('${AccountPackets.buildingsOpcode}')) {
        final buildings = state.buildings!;
        expect(buildings.map((b) => b.buildId), contains(8), reason: name);
        expect(
          {for (final b in buildings) (b.x, b.y)}.length,
          buildings.length,
          reason: '$name: one building per cell',
        );
      }
      if (opcodes.contains('${ArmyPackets.soldiersOpcode}')) {
        expect(state.army.soldiers, isNotNull, reason: name);
      }
      if (opcodes.contains('${ArmyPackets.hospitalOpcode}')) {
        expect(state.army.hospital, isNotNull, reason: name);
      }
      if (opcodes.contains('${ArmyPackets.wallOpcode}')) {
        final wall = state.army.wall!;
        expect(wall.now, lessThanOrEqualTo(wall.max), reason: name);
      }
      if (opcodes.contains('${GrowthPackets.researchOpcode}')) {
        expect(state.research!.levels, isNotEmpty, reason: name);
      }
      if (opcodes.contains('${GrowthPackets.talentsOpcode}')) {
        final talents = state.talents!;
        for (final MapEntry(key: id, value: level) in talents.levels.entries) {
          final top = tables.talentMaxLevels[id];
          if (top != null) expect(level, lessThanOrEqualTo(top), reason: name);
        }
      }
      if (opcodes.contains('${GrowthPackets.heroesOpcode}')) {
        for (final hero in state.heroes!) {
          expect(tables.heroNames, contains(hero.heroId), reason: name);
        }
      }
      // A shield used mid-session (01/12 21:06): the sidebar shows it without a new BUFFINFO
      if (lastLog?.running case final shield?) {
        expect(state.buffs, contains(shield), reason: name);
      }

      // One alert per enemy line (kind 5 / 8 / rally); our own lines (22: lord back) raise none
      final enemyLines = [
        for (final l in lines)
          if (l.split('	') case [_, final op, final hex]
              when op == '${WorldPackets.watchAddOpcode}' &&
                  AlertRules.lineKind(hexToBytes(hex)[4]) != null)
            l,
      ];
      expect(
        alerts.where((a) => a.key.startsWith('line:')),
        hasLength(enemyLines.length),
        reason: name,
      );
      if (opcodes.contains('${WorldPackets.marchListOpcode}')) {
        expect(state.map.marches, isNotNull, reason: name);
      }
      if (opcodes.contains('${WorldPackets.prisonersOpcode}')) {
        expect(state.map.prison, isNotNull, reason: name);
      }
      if (opcodes.contains('${WorldPackets.reportMetaOpcode}')) {
        expect(state.map.reportMeta, isNotNull, reason: name);
      }
      if (opcodes.contains('${WorldPackets.executedOpcode}')) {
        expect(state.map.executedUntil, isNotNull, reason: name);
      }
      if (opcodes.contains('${SocialPackets.mailMetaOpcode}')) {
        expect(state.social.mails, isNotNull, reason: name);
      }
      if (opcodes.contains('${SocialPackets.guildIdOpcode}')) {
        expect(state.social.guildId, isNotNull, reason: name);
      }
      if (opcodes.contains('${SocialPackets.cryptOpcode}')) {
        expect(state.social.crypt, isNotNull, reason: name);
      }
      if (opcodes.contains('${AccountPackets.itemsOpcode}')) {
        expect(state.bag, isNotEmpty, reason: name);
      }
    }
    expect(
      withEnergy,
      greaterThan(0),
      reason: 'energy decodes on real ROLEINFO',
    );
  }, skip: recordings.isEmpty ? 'no live recordings' : false);
}
