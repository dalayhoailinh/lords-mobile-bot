// Map scans of the real game (captures/game_*, git-ignored): every request rebuilt byte for byte,
// every reply read to its end.
import 'dart:io';

import 'package:app/core/error/exceptions.dart';
import 'package:app/core/paths/repo_paths.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/account_state/data/models/map_packets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final paths = RepoPaths.locate(Directory.current);
  List<File> named(String file) => paths != null && paths.captures.existsSync()
      ? [
          for (final dir in paths.captures.listSync().whereType<Directory>())
            if (File('${dir.path}${Platform.pathSeparator}$file').existsSync())
              File('${dir.path}${Platform.pathSeparator}$file'),
        ]
      : <File>[];
  final sent = named('sent.tsv');
  final received = named('recv.tsv');

  test('REQUEST_MAPDATA rebuilt from its zones equals the game\'s', () {
    var checked = 0;
    for (final file in sent) {
      for (final line in file.readAsLinesSync()) {
        if (line.split('\t') case [_, final op, _, final hex]
            when op == '${MapPackets.requestOpcode}') {
          final params = hexToBytes(hex);
          final r = ByteReader(params);
          final count = r.u8(0);
          final zones = [
            for (var i = 0; i < count; i++)
              (r.u16(1 + i * 2), r.i64(9 + i * 8)),
          ];
          expect(MapPackets.request(zones), params);
          checked++;
        }
      }
    }
    expect(checked, greaterThan(0));
  }, skip: sent.isEmpty ? 'no game recordings' : false);

  test('MAPINFO_PLUS replies read to the end, resource tiles look sane', () {
    var read = 0;
    var unknownKind = 0;
    var resources = 0;
    for (final file in received) {
      for (final line in file.readAsLinesSync()) {
        if (line.split('\t') case [_, final op, final hex, ...]
            when op == '${MapPackets.infoOpcode}') {
          try {
            final change = MapPackets.info(hexToBytes(hex));
            read++;
            for (final t in change.tiles) {
              if (!MapPackets.resourceKinds.contains(t.kind)) continue;
              resources++;
              expect(t.level, inInclusiveRange(1, 6));
            }
          } on ProtocolException catch (e) {
            // Kinds with no length field and no decoder (0x0d NPC blood...)
            expect(e.message, contains('not decoded'));
            unknownKind++;
          }
        }
      }
    }
    expect(read, greaterThan(0));
    expect(resources, greaterThan(0));
    // ignore: avoid_print
    print(
      'MAPINFO_PLUS: $read read, $unknownKind with an undecoded kind, $resources resource tiles',
    );
  }, skip: received.isEmpty ? 'no game recordings' : false);
}
