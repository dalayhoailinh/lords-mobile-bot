import 'package:equatable/equatable.dart';

import '../../../session/domain/reconnect_policy.dart';

// On / off settings; defaults from data/settings_defaults.json where it has one
enum BoolSetting {
  autoReconnect(true),
  sendActions(false), // off = the autopilot only writes what it would send
  alwaysShield(false),
  longerShield(false),
  shieldOnRally(true),
  shieldOnScout(true),
  shieldOnAttack(true),
  noShieldWithPrisoner(true),
  alwaysAnti(false),
  antiOnScout(false),
  longerAnti(false),
  recallOnAttack(true),
  recallOnScout(false),
  requestHelp(true),
  useVip(true),
  openChests(false);

  final bool byDefault;

  const BoolSetting(this.byDefault);
}

enum IntSetting {
  reconnectSeconds(5, 1, 3600),
  otherLoginSeconds(30, 1, 86400),
  shieldWarnMinutes(10, 0, 1440),
  shieldRedeployMinutes(5, 0, 600),
  shieldRandomMinutes(5, 0, 120),
  antiRedeployMinutes(5, 0, 600),
  preferredShield(0, 0, 0xFFFF); // item id, 0 = none chosen

  final int byDefault;
  final int min;
  final int max;

  const IntSetting(this.byDefault, this.min, this.max);
}

// One account's settings; saved as {"<enum name>": value}, unknown or bad values fall back to the default
class AccountSettings extends Equatable {
  final Map<BoolSetting, bool> _flags;
  final Map<IntSetting, int> _numbers;

  const AccountSettings._(this._flags, this._numbers);

  const AccountSettings() : this._(const {}, const {});

  bool flag(BoolSetting setting) => _flags[setting] ?? setting.byDefault;

  int number(IntSetting setting) => _numbers[setting] ?? setting.byDefault;

  AccountSettings withFlag(BoolSetting setting, bool value) =>
      AccountSettings._({..._flags, setting: value}, _numbers);

  AccountSettings withNumber(IntSetting setting, int value) =>
      AccountSettings._(_flags, {
        ..._numbers,
        setting: value.clamp(setting.min, setting.max),
      });

  ReconnectSettings get reconnect => ReconnectSettings(
    enabled: flag(BoolSetting.autoReconnect),
    reconnect: Duration(seconds: number(IntSetting.reconnectSeconds)),
    otherLogin: Duration(seconds: number(IntSetting.otherLoginSeconds)),
  );

  Duration get shieldWarning =>
      Duration(minutes: number(IntSetting.shieldWarnMinutes));

  Map<String, Object> toJson() => {
    for (final s in BoolSetting.values) s.name: flag(s),
    for (final s in IntSetting.values) s.name: number(s),
  };

  factory AccountSettings.fromJson(Map<String, Object?> json) {
    var settings = const AccountSettings();
    for (final s in BoolSetting.values) {
      if (json[s.name] case final bool value) {
        settings = settings.withFlag(s, value);
      }
    }
    for (final s in IntSetting.values) {
      if (json[s.name] case final num value) {
        settings = settings.withNumber(s, value.toInt());
      }
    }
    return settings;
  }

  @override
  List<Object?> get props => [toJson()];
}
