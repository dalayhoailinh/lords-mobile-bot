import '../../../core/tables/game_tables.dart';
import '../../account_state/presentation/account_state_texts.dart';
import '../domain/entities/intent.dart';

abstract final class AutopilotTexts {
  static String action(GameTables tables, AutoAction action) =>
      switch (action) {
        UseItemAction(:final itemId, :final quantity) =>
          'dùng ${AccountStateTexts.item(tables, itemId)} x$quantity',
        RecallAction(:final slot) => 'rút đạo quân ô $slot',
        AskHelpAction(:final kind) =>
          'xin bang giúp (${AccountStateTexts.helpKind(kind)})',
      };

  static String why(Why why) => switch (why) {
    ThreatComing(:final lineKind, :final left) =>
      '${_line(lineKind)} đang tới, còn ${left.inSeconds} s',
    AlwaysOnMissing() => 'đang không có (cài đặt: luôn bật)',
    EndingSoon(:final left, :final redeployMinutes) =>
      'còn ${left.inMinutes} phút (thay khi còn ~$redeployMinutes phút)',
    QueueRunning(:final helpKind) =>
      '${AccountStateTexts.helpKind(helpKind)} đang chạy',
    BagItem(:final vip) => vip ? 'điểm VIP trong túi' : 'rương trong túi',
  };

  static String blocked(Blocked blocked) => switch (blocked) {
    NoneInBag(:final cover) =>
      'túi hết ${cover == Cover.shield ? 'khiên' : 'chống do thám'}',
    HoldingPrisoners(:final count) =>
      'đang giữ $count tù binh (cài đặt: không bật khiên khi có tù binh)',
  };

  static String _line(int kind) => switch (kind) {
    5 => 'địch tấn công',
    8 => 'địch do thám',
    _ => 'tập kích',
  };
}
