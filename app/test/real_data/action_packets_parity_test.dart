// The autopilot's requests against what the game itself sent (captures/game_*/sent.tsv, git-ignored).
import 'dart:io';

import 'package:app/core/paths/repo_paths.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/account_state/data/models/read_requests.dart';
import 'package:app/features/autopilot/data/action_packets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final paths = RepoPaths.locate(Directory.current);
  final files = paths != null && paths.captures.existsSync()
      ? [
          for (final dir in paths.captures.listSync().whereType<Directory>())
            if (File('${dir.path}${Platform.pathSeparator}sent.tsv')
                .existsSync())
              File('${dir.path}${Platform.pathSeparator}sent.tsv'),
        ]
      : <File>[];

  test('USEITEM, TROOPRETURN, ALLIANCE_HELP equal the game\'s own bytes', () {
    var checked = 0;
    for (final file in files) {
      for (final line in file.readAsLinesSync()) {
        if (line.split('\t') case [_, final op, _, final hex]) {
          final params = hexToBytes(hex);
          final opcode = int.parse(op);
          if (opcode == ActionPackets.useItemOpcode &&
              params.length == 14 &&
              params.sublist(4).every((b) => b == 0)) {
            final r = ByteReader(params);
            expect(ActionPackets.useItem(r.u16(0), r.u16(2)), params);
            checked++;
          } else if (opcode == ActionPackets.troopReturnOpcode &&
              params.length == 1) {
            expect(ActionPackets.troopReturn(params[0]), params);
            checked++;
          } else if (opcode == ReadRequests.mailInfoOpcode ||
              opcode == ReadRequests.noticeInfoOpcode ||
              opcode == ReadRequests.reportInfoOpcode) {
            final r = ByteReader(params);
            final ids = [for (var i = 0; i < r.u8(0); i++) r.u32(1 + i * 4)];
            expect(ReadRequests.ids(ids), params);
            checked++;
          } else if (opcode == ActionPackets.healOpcode) {
            final r = ByteReader(params);
            final grid = <(int, int), int>{
              for (var i = 0; i < 20; i++)
                if (r.u32(i * 4) != 0)
                  (i < 16 ? (i >> 2, (i & 3) + 1) : (i - 16, 5)): r.u32(i * 4),
            };
            expect(ActionPackets.heal(grid), params);
            checked++;
          } else if (opcode == ActionPackets.buildBeginOpcode) {
            final r = ByteReader(params);
            int signed(int b) => b >= 0x80 ? b - 0x100 : b;
            final pos = r.u16(0);
            expect(
              ActionPackets.buildBegin(
                signed(pos >> 8),
                signed(pos & 0xFF),
                r.u16(2),
                r.u8(4),
              ),
              params,
            );
            checked++;
          } else if (opcode == ActionPackets.scoutOpcode) {
            final r = ByteReader(params);
            expect(ActionPackets.scout(r.u16(0), r.u8(2)), params);
            checked++;
          } else if (opcode == ActionPackets.monsterOpcode) {
            final r = ByteReader(params);
            expect(
              ActionPackets.monster(
                zone: r.u16(0),
                point: r.u8(2),
                mode: r.u8(3),
                heroes: [for (var i = 0; i < 5; i++) r.u16(4 + i * 2)],
                level: r.u8(14),
                monsterId: r.u16(15),
              ),
              params,
            );
            checked++;
          } else if (opcode == ActionPackets.cryptStartOpcode) {
            final r = ByteReader(params);
            expect(ActionPackets.cryptStart(r.u16(0), r.u8(2)), params);
            checked++;
          } else if (opcode == ReadRequests.allianceMembersOpcode) {
            expect(ReadRequests.allianceMembers(), params);
            checked++;
          } else if (opcode == ActionPackets.allianceHelpOpcode) {
            expect(ActionPackets.allianceHelp(params[0]), params);
            checked++;
          }
        }
      }
    }
    expect(checked, greaterThan(0));
  }, skip: files.isEmpty ? 'no game recordings' : false);
}
