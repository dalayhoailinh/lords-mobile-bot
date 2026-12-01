import '../entities/account_settings.dart';

abstract interface class SettingsStore {
  // Defaults when nothing is saved yet, or the file does not read
  Future<AccountSettings> load(int userId);

  Future<void> save(int userId, AccountSettings settings);
}
