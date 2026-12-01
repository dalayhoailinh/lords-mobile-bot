import '../../../core/tables/game_tables.dart';
import '../../../core/utils/format.dart';
import '../domain/entities/account_state.dart';

abstract final class AccountStateTexts {
  static const allGroups = 'Tất cả';
  static const unknownGroup = 'Không rõ';

  // Own labels for item kinds
  static const _groups = {
    1: 'Nguyên liệu ghép',
    2: 'Nguyên liệu ghép',
    3: 'Sách / bản vẽ',
    4: 'Trang bị để ghép',
    5: 'Huy hiệu anh hùng',
    6: 'Vật phẩm dùng',
    7: 'Đồ để bán',
    8: 'Cổ vật',
    9: 'Mảnh cổ vật',
    10: 'Tiện ích',
    11: 'Tài nguyên',
    12: 'Tăng tốc',
    13: 'Điểm VIP',
    14: 'Khiên / chống do thám',
    15: 'Tăng cường quân',
    16: 'Tăng cường tài nguyên',
    17: 'Rương chọn',
    18: 'Rương nguyên liệu',
    19: 'Rương',
    20: 'Nguyên liệu',
    21: 'Mũ',
    22: 'Giáp',
    23: 'Quần',
    24: 'Vũ khí',
    25: 'Vũ khí phụ',
    26: 'Phụ kiện',
    27: 'Ngọc khảm',
    29: 'Đá cường hoá',
    30: 'Đồ thú cưng',
    32: 'Lễ hội',
    33: 'Lễ hội',
    35: 'Ảnh đại diện',
    37: 'Sự kiện',
    38: 'Khảo cổ',
    40: 'Mài sắc',
    41: 'Đúc lại',
  };

  static String resource(ResourceKind kind) => switch (kind) {
    ResourceKind.food => 'Lương thực',
    ResourceKind.stone => 'Đá',
    ResourceKind.wood => 'Gỗ',
    ResourceKind.ore => 'Quặng',
    ResourceKind.gold => 'Vàng',
    ResourceKind.anima => 'Hồn',
  };

  static String buff(Buff buff) =>
      buff.name ??
      switch (buff.kind) {
        BuffKind.shield => 'Khiên',
        BuffKind.antiScout => 'Chống do thám',
        BuffKind.other => 'Buff ${buff.buffId}',
      };

  static const _troopKinds = ['Bộ binh', 'Tầm xa', 'Kỵ binh', 'Công thành'];

  static String troopKind(int kind) =>
      kind < _troopKinds.length ? _troopKinds[kind] : 'Loại $kind';

  static String soldier(GameTables tables, int kind, int tier) =>
      tables.soldierNames[(kind, tier)] ?? '${troopKind(kind)} bậc $tier';

  static String research(GameTables tables, int id) =>
      tables.researchNames[id] ?? 'Nghiên cứu $id';

  static String researchGroup(GameTables tables, int group) =>
      tables.researchKindNames[group] ?? 'Nhóm $group';

  static String talent(GameTables tables, int id) =>
      tables.talentNames[id] ?? 'Thiên phú $id';

  static String hero(GameTables tables, int id) =>
      tables.heroNames[id] ?? 'Anh hùng $id';

  // "5 / 10", or just "5" when the table has no maximum
  static String levelOf(int level, int? max) =>
      max == null ? '$level' : '$level / $max';

  // Own labels for march kinds
  static const _marchKinds = {
    0: 'Chờ',
    1: 'Đóng quân',
    2: 'Đang thu hoạch',
    3: 'Đang tiếp viện',
    4: 'Chờ tập kích',
    5: 'Đi tấn công',
    6: 'Đi đóng quân',
    7: 'Đi thu hoạch',
    8: 'Đi do thám',
    9: 'Đi đánh quái',
    10: 'Đi tiếp viện',
    11: 'Đi tập kích',
    12: 'Tập kích',
    13: 'Đi giao hàng',
    14: 'Về (tấn công)',
    15: 'Về (đóng quân)',
    16: 'Về (thu hoạch)',
    17: 'Về (tập kích)',
    18: 'Về (do thám)',
    19: 'Về (đánh quái)',
    20: 'Về (tiếp viện)',
    21: 'Về (giao hàng)',
    22: 'Lãnh chúa về',
    23: 'Rút (tấn công)',
    24: 'Rút (đóng quân)',
    25: 'Rút (thu hoạch)',
    26: 'Rút (tập kích)',
  };

  static String marchKind(int kind) => _marchKinds[kind] ?? 'Loại $kind';

  // An enemy march seen from the watch tower
  static String watchKind(int kind) => switch (kind) {
    8 => 'Bị do thám',
    5 => 'Bị tấn công',
    _ => 'Hành quân loại $kind',
  };

  // CombatCollectReport, the kind byte of REPORTMETA
  static const _reportKinds = {
    0: 'Trận',
    1: 'Tài nguyên',
    2: 'Thu thập',
    3: 'Do thám',
    4: 'Trinh sát',
    5: 'Quái',
    8: 'Thú cưng',
  };

  static String reportKind(int kind) => _reportKinds[kind] ?? 'Loại $kind';

  static String combatResult(int? result) => switch (result) {
    0 => 'Tấn công thắng',
    1 => 'Tấn công thua',
    2 => 'Thủ thắng',
    3 => 'Thủ thua',
    null => notRead,
    _ => 'Kết quả $result',
  };

  static String monster(GameTables tables, int? id) =>
      id == null ? 'Quái' : tables.monsterNames[id] ?? 'Quái $id';

  static const _guildRanks = {
    1: 'Cấp 1',
    2: 'Cấp 2',
    3: 'Cấp 3',
    4: 'Cấp 4',
    5: 'Trưởng bang',
  };

  static String guildRank(int rank) => _guildRanks[rank] ?? 'Hạng $rank';

  // help kind
  static String helpKind(int kind) => switch (kind) {
    0 => 'Nghiên cứu',
    1 => 'Xây dựng',
    2 => 'Xây dựng (hàng thuê)',
    _ => 'Loại $kind',
  };

  // Notice kind name without its prefix
  static String notice(GameTables tables, int kind) {
    final name = tables.noticeKinds[kind];
    if (name == null) return 'Loại $kind';
    return name.replaceFirst(RegExp('^E[Nn]otice_'), '');
  }

  // Name of a map tile kind
  static String pointKind(int kind) => switch (kind) {
    1 => 'Mỏ lương thực',
    2 => 'Mỏ đá',
    3 => 'Mỏ quặng',
    4 => 'Mỏ gỗ',
    5 => 'Mỏ vàng',
    6 => 'Mỏ ngọc',
    7 => 'Mỏ đặc biệt',
    15 => 'Mỏ Đá Trăng',
    16 => 'Mỏ vật phẩm',
    _ => 'Ô loại $kind',
  };

  static String building(GameTables tables, int buildId) =>
      tables.buildingNames[buildId] ?? 'Công trình $buildId';

  static String item(GameTables tables, int itemId) =>
      tables.itemNames[itemId] ?? 'Đồ $itemId';

  static String group(GameTables tables, int itemId) {
    final kind = tables.itemKinds[itemId];
    if (kind == null) return unknownGroup;
    return _groups[kind] ?? 'Loại $kind';
  }

  // "Đang xây lên cấp 25 · xong 02/12 10:30"
  static String queue(BuildQueue queue) {
    final what = switch (queue.kind) {
      BuildQueueKind.construct => 'Đang xây lên cấp ${queue.level}',
      BuildQueueKind.deconstruct => 'Đang phá',
      BuildQueueKind.convert => 'Đang chuyển đổi',
      BuildQueueKind.none => 'Rảnh',
    };
    return '$what · xong ${shortDateTime(queue.endsAt)}';
  }
}
