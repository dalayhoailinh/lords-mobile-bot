import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import '../domain/entities/account_settings.dart';
import '../domain/repositories/settings_store.dart';

// local/settings/<user id>.json, one file per account (git-ignored)
class SettingsFileStore implements SettingsStore {
  final Directory folder;

  const SettingsFileStore(this.folder);

  File _file(int userId) =>
      File([folder.path, '$userId.json'].join(Platform.pathSeparator));

  @override
  Future<AccountSettings> load(int userId) async {
    final file = _file(userId);
    try {
      if (!await file.exists()) return const AccountSettings();
      final json = jsonDecode(await file.readAsString());
      if (json is Map<String, Object?>) return AccountSettings.fromJson(json);
    } on FormatException catch (e) {
      developer.log('settings file does not read', name: 'settings', error: e);
    } on FileSystemException catch (e) {
      developer.log('settings file does not open', name: 'settings', error: e);
    }
    return const AccountSettings();
  }

  @override
  Future<void> save(int userId, AccountSettings settings) async {
    await folder.create(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    await _file(userId).writeAsString(encoder.convert(settings.toJson()));
  }
}
