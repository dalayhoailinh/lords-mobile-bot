import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../../../core/crypto/des.dart';
import '../../../../core/error/exceptions.dart';

// DES key read from the local string table
class GameKeySource {
  static const _keyLiteral = 8323;

  final File strings;

  const GameKeySource(this.strings);

  Future<Des> load() async {
    if (!await strings.exists()) {
      throw const ConfigException(
        'thiếu il2cpp_out/tables/strings.tsv (khoá của game): chạy tools/build_tables.py',
      );
    }
    final lines = strings
        .openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      final tab = line.indexOf('\t');
      final isKey = tab > 0 && line.substring(0, tab) == '$_keyLiteral';
      if (isKey) return Des(_key(_unescape(line.substring(tab + 1))));
    }
    throw const ConfigException(
      'strings.tsv không có khoá của game: bản game khác?',
    );
  }

  static Uint8List _key(String text) {
    if (text.length != Des.blockSize || text.codeUnits.any((c) => c > 0x7f)) {
      throw const ConfigException(
        'khoá của game không phải 8 ký tự ASCII: bản game khác?',
      );
    }
    return ascii.encode(text);
  }

  static String _unescape(String text) => text
      .replaceAll(r'\t', '\t')
      .replaceAll(r'\n', '\n')
      .replaceAll(r'\r', '\r')
      .replaceAll(r'\\', r'\');
}
