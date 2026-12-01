import '../domain/entities/account_settings.dart';

abstract final class SettingsTexts {
  static String flag(BoolSetting s) => switch (s) {
    BoolSetting.autoReconnect => 'Tự đăng nhập lại khi phiên tự ngắt',
    BoolSetting.sendActions => 'Gửi thật (tắt: chỉ ghi vào log việc sẽ làm)',
    BoolSetting.alwaysShield => 'Luôn bật khiên',
    BoolSetting.longerShield => 'Dùng khiên dài trước',
    BoolSetting.shieldOnRally => 'Bật khiên khi có tập kích tới',
    BoolSetting.shieldOnScout => 'Bật khiên khi bị do thám',
    BoolSetting.shieldOnAttack => 'Bật khiên khi bị đánh tới',
    BoolSetting.noShieldWithPrisoner => 'Không bật khiên khi đang giữ tù binh',
    BoolSetting.alwaysAnti => 'Luôn bật chống do thám',
    BoolSetting.antiOnScout => 'Bật chống do thám khi bị do thám',
    BoolSetting.longerAnti => 'Dùng chống do thám dài trước',
    BoolSetting.recallOnAttack => 'Rút quân đang thu hoạch khi bị đánh tới',
    BoolSetting.recallOnScout => 'Rút quân đang thu hoạch khi bị do thám',
    BoolSetting.requestHelp => 'Xin bang giúp khi đang xây / nghiên cứu',
    BoolSetting.useVip => 'Dùng điểm VIP trong túi',
    BoolSetting.openChests => 'Mở rương trong túi',
  };

  static String number(IntSetting s) => switch (s) {
    IntSetting.reconnectSeconds => 'Chờ trước khi nối lại (giây)',
    IntSetting.otherLoginSeconds => 'Chờ khi bị thiết bị khác đăng nhập (giây)',
    IntSetting.shieldWarnMinutes => 'Báo khiên sắp hết trước (phút)',
    IntSetting.shieldRedeployMinutes => 'Thay khiên khi còn (phút)',
    IntSetting.shieldRandomMinutes => 'Cộng ngẫu nhiên tới (phút)',
    IntSetting.antiRedeployMinutes => 'Thay chống do thám khi còn (phút)',
    IntSetting.preferredShield => 'Khiên ưu tiên',
  };
}
