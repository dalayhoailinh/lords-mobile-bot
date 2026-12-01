import 'dart:convert';
import 'dart:io';

import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/format.dart';

// local/accounts/<user id>.json: only the user id is read here
class AccountFileSource {
  final Directory folder;

  const AccountFileSource(this.folder);

  Future<List<int>> userIds() async {
    if (!await folder.exists()) {
      throw ConfigException(
        'không thấy thư mục ${folder.path}: chạy record_game.cmd và vào game một lần',
      );
    }
    final files = await folder
        .list()
        .where((e) => e is File && e.path.endsWith('.json'))
        .cast<File>()
        .toList();
    files.sort((a, b) => a.path.compareTo(b.path));
    return [for (final file in files) await _userId(file)];
  }

  Future<int> _userId(File file) async {
    final name = _label(file.uri.pathSegments.last);
    final Object? raw;
    try {
      raw = jsonDecode(await file.readAsString());
    } on FormatException {
      throw ConfigException('$name không phải JSON');
    }
    final userId = raw is Map<String, Object?> ? raw['user_id'] : null;
    if (userId is! int) throw ConfigException('$name thiếu user_id');
    return userId;
  }

  // File name is the user id: show 4 digits
  static String _label(String fileName) {
    final id = int.tryParse(fileName.replaceAll('.json', ''));
    return id == null ? fileName : '${maskedId(id)}.json';
  }
}
