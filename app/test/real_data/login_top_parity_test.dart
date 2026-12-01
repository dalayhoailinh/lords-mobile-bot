// Checks against this computer's own recordings; skipped where there are none (git-ignored data).
import 'dart:convert';
import 'dart:io';

import 'package:app/core/paths/repo_paths.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/core/wire/frames.dart';
import 'package:app/features/session/data/models/login_credentials.dart';
import 'package:app/features/session/data/models/login_packets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

// LOGINTOPs the game sent, from captures/game_*/sent.tsv: t, opcode, seq, hex
List<Uint8List> recordedLoginTops(Directory captures) => [
  for (final dir in captures.listSync().whereType<Directory>())
    if (File('${dir.path}/sent.tsv').existsSync())
      for (final line in File('${dir.path}/sent.tsv').readAsLinesSync())
        if (line.split('\t') case [_, final op, _, final hex]
            when int.tryParse(op) == LoginPackets.loginTopOpcode)
          hexToBytes(hex),
];

void main() {
  final paths = RepoPaths.locate(Directory.current);
  final files = paths != null && paths.accounts.existsSync()
      ? paths.accounts
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList()
      : <File>[];
  final recorded = paths != null && paths.captures.existsSync()
      ? recordedLoginTops(paths.captures)
      : <Uint8List>[];

  test(
    'LOGINTOP built from each account file equals one the game really sent',
    () {
      for (final file in files) {
        final c = LoginCredentials.fromJson(
          jsonDecode(file.readAsStringSync()),
          'account',
        );
        final built = LoginPackets.loginTop(c).sublist(Frame.headerSize);
        final masked = '…${'${c.userId}'.substring('${c.userId}'.length - 4)}';

        expect(
          recorded.any((r) => listEquals(r, built)),
          isTrue,
          reason: '$masked: no recorded LOGINTOP matches',
        );
      }
    },
    skip: files.isEmpty || recorded.isEmpty
        ? 'no local accounts or recordings'
        : false,
  );
}
