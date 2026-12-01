import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import '../../../../core/error/exceptions.dart';
import '../../../../core/wire/byte_reader.dart';
import '../../../role/data/models/role_info_model.dart';
import '../models/recorded_role.dart';

// captures/live_<time>.tsv and captures/game_<time>/recv.tsv: seconds, opcode, payload hex
class RecordingSource {
  static final _stamp = RegExp(
    r'(?:live|game)_(\d{4})(\d{2})(\d{2})_(\d{2})(\d{2})(\d{2})',
  );

  final Directory captures;

  const RecordingSource(this.captures);

  // user id -> newest ROLEINFO
  Future<Map<int, RecordedRole>> latestRoles(Set<int> wanted) async {
    final found = <int, RecordedRole>{};
    for (final (file, recordedAt) in await _recordingsNewestFirst()) {
      if (found.length == wanted.length) break;
      for (final role in await _roles(file)) {
        if (wanted.contains(role.userId)) {
          found.putIfAbsent(role.userId, () => RecordedRole(role, recordedAt));
        }
      }
    }
    return found;
  }

  Future<List<(File, DateTime)>> _recordingsNewestFirst() async {
    if (!await captures.exists()) return [];
    final out = <(File, DateTime)>[];
    await for (final entry in captures.list(recursive: true)) {
      final name = entry.uri.pathSegments.where((s) => s.isNotEmpty).toList();
      final isLive =
          name.last.startsWith('live_') && name.last.endsWith('.tsv');
      final isGame =
          name.last == 'recv.tsv' &&
          name.length > 1 &&
          name[name.length - 2].startsWith('game_');
      final stamp = _stamp.firstMatch(
        isLive ? name.last : (isGame ? name[name.length - 2] : ''),
      );
      if (entry is File && stamp != null) out.add((entry, _time(stamp)));
    }
    out.sort((a, b) => b.$2.compareTo(a.$2));
    return out;
  }

  static DateTime _time(RegExpMatch m) =>
      DateTime(_n(m, 1), _n(m, 2), _n(m, 3), _n(m, 4), _n(m, 5), _n(m, 6));

  static int _n(RegExpMatch m, int group) => int.parse(m.group(group) ?? '0');

  // Last first: a relogin later in the file is newer
  Future<List<RoleInfoModel>> _roles(File file) async {
    final roles = <RoleInfoModel>[];
    final lines = file
        .openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      final parts = line.split('\t');
      final isRole =
          int.tryParse(parts.elementAtOrNull(1) ?? '') == RoleInfoModel.opcode;
      if (parts.length < 3 || !isRole) continue;
      try {
        roles.add(RoleInfoModel.parse(hexToBytes(parts[2])));
      } on ProtocolException catch (e) {
        developer.log(
          'bad ROLEINFO in ${file.path}',
          name: 'recordings',
          error: e,
        );
      }
    }
    return roles.reversed.toList();
  }
}
