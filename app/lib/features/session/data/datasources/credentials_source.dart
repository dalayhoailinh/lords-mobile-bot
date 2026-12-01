import 'dart:convert';
import 'dart:io';

import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/format.dart';
import '../models/login_credentials.dart';

// Reads the login token only when the account logs in
class CredentialsSource {
  final Directory folder;

  const CredentialsSource(this.folder);

  Future<LoginCredentials> load(int userId) async {
    final label = maskedId(userId);
    final file = File('${folder.path}${Platform.pathSeparator}$userId.json');
    if (!await file.exists()) {
      throw ConfigException(
        'không thấy tệp của tài khoản $label: chạy record_game.cmd rồi vào game một lần',
      );
    }
    final Object? json;
    try {
      json = jsonDecode(await file.readAsString());
    } on FormatException {
      throw ConfigException('tệp tài khoản $label không phải JSON');
    }
    final credentials = LoginCredentials.fromJson(json, label);
    if (credentials.userId != userId) {
      throw ConfigException(
        'tệp tài khoản $label ghi một user_id khác tên tệp',
      );
    }
    return credentials;
  }
}
