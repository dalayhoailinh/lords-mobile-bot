import 'dart:io';

import 'package:app/features/settings/data/settings_file_store.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults from the bot template; sending is off', () {
    const s = AccountSettings();
    expect(s.flag(BoolSetting.sendActions), isFalse);
    expect(s.flag(BoolSetting.shieldOnAttack), isTrue);
    expect(s.number(IntSetting.otherLoginSeconds), 30);
    expect(s.reconnect.reconnect, const Duration(seconds: 5));
    expect(s.shieldWarning, const Duration(minutes: 10));
  });

  test('JSON: round trip, numbers clamped, unknown or wrong types ignored', () {
    final s = const AccountSettings()
        .withFlag(BoolSetting.alwaysShield, true)
        .withNumber(IntSetting.reconnectSeconds, 0);
    expect(s.number(IntSetting.reconnectSeconds), 1, reason: 'clamped');
    expect(AccountSettings.fromJson(s.toJson()), s);

    final odd = AccountSettings.fromJson({
      'alwaysShield': 'yes',
      'reconnectSeconds': 99999,
      'notASetting': true,
    });
    expect(odd.flag(BoolSetting.alwaysShield), isFalse);
    expect(odd.number(IntSetting.reconnectSeconds), 3600);
  });

  group('file store', () {
    late Directory folder;

    setUp(() async => folder = await Directory.systemTemp.createTemp('set'));
    tearDown(() => folder.delete(recursive: true));

    test('nothing saved or a broken file: defaults', () async {
      final store = SettingsFileStore(folder);
      expect(await store.load(1), const AccountSettings());
      await File('${folder.path}${Platform.pathSeparator}2.json')
          .writeAsString('{not json');
      expect(await store.load(2), const AccountSettings());
    });

    test(
      'edits stay a draft until Lưu; a new cubit reads what was saved',
      () async {
        final store = SettingsFileStore(folder);
        final first = SettingsCubit(userId: 7, store: store);
        await first.loaded;
        first.setFlag(BoolSetting.sendActions, true);
        first.setNumber(IntSetting.shieldWarnMinutes, 25);
        expect(first.state.isDirty, isTrue);
        expect(first.saved.flag(BoolSetting.sendActions), isFalse);

        first.discard();
        expect(first.state.draft, const AccountSettings());

        first.setNumber(IntSetting.shieldWarnMinutes, 25);
        await first.save();
        expect(first.state.isDirty, isFalse);
        expect(first.saved.number(IntSetting.shieldWarnMinutes), 25);
        await first.close();

        final second = SettingsCubit(userId: 7, store: store);
        await second.loaded;
        await second.close();
        expect(second.saved.number(IntSetting.shieldWarnMinutes), 25);
        expect(second.saved.flag(BoolSetting.sendActions), isFalse);
      },
    );
  });
}
