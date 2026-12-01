import 'dart:developer' as developer;
import 'dart:io';

// A row of data/item_effects.tsv: kind 13 VIP points, 14 shield / anti-scout (effect 1 / 2, value = minutes),
// 18 / 19 chests
class ItemEffect {
  final int kind;
  final int effect;
  final int value;

  const ItemEffect(this.kind, this.effect, this.value);
}

// The game's own tables, exported to data/*.tsv (header line, then tab-separated rows)
class GameTables {
  static const _shieldKind = 14;

  final Map<int, int> vipPoints; // level -> points needed
  final Map<int, String> itemNames;
  final Map<int, int> shieldEffects; // item id -> 1 shield, 2 anti-scout
  final Map<int, String> buildingNames;
  final Map<int, int> itemKinds; // item id -> EquipKind (the bag's groups)
  final Map<(int, int), String> soldierNames; // (troop kind, tier) -> name
  final Map<int, String> researchNames;
  final Map<int, int> researchKinds; // research id -> group id
  final Map<int, int> researchMaxLevels;
  final Map<int, String> researchKindNames;
  final Map<int, String> talentNames;
  final Map<int, int> talentMaxLevels;
  final Map<int, String> heroNames;
  final Map<int, String> monsterNames;
  final Map<int, ItemEffect> itemEffects;
  final Map<int, String> noticeKinds; // notice kind names

  const GameTables({
    this.vipPoints = const {},
    this.itemNames = const {},
    this.shieldEffects = const {},
    this.buildingNames = const {},
    this.itemKinds = const {},
    this.soldierNames = const {},
    this.researchNames = const {},
    this.researchKinds = const {},
    this.researchMaxLevels = const {},
    this.researchKindNames = const {},
    this.talentNames = const {},
    this.talentMaxLevels = const {},
    this.heroNames = const {},
    this.monsterNames = const {},
    this.itemEffects = const {},
    this.noticeKinds = const {},
  });

  // A missing file or bad row leaves it out: names show as ids, VIP as "—"
  static Future<GameTables> load(Directory data) async {
    final vipPoints = <int, int>{};
    for (final row in await _rows(data, 'vip_levels.tsv')) {
      final level = int.tryParse(row[0]);
      final points = int.tryParse(row.elementAtOrNull(1) ?? '');
      if (level != null && points != null) vipPoints[level] = points;
    }

    final itemNames = <int, String>{};
    for (final row in await _rows(data, 'names_items.tsv')) {
      final id = int.tryParse(row[0]);
      final name = row.elementAtOrNull(1);
      if (id != null && name != null) itemNames[id] = name;
    }

    final shieldEffects = <int, int>{};
    final itemEffects = <int, ItemEffect>{};
    for (final row in await _rows(data, 'item_effects.tsv')) {
      final id = int.tryParse(row[0]);
      final kind = int.tryParse(row.elementAtOrNull(1) ?? '');
      final effect = int.tryParse(row.elementAtOrNull(2) ?? '');
      final value = int.tryParse(row.elementAtOrNull(3) ?? '');
      if (id == null || kind == null || effect == null) continue;
      if (value != null) itemEffects[id] = ItemEffect(kind, effect, value);
      if (kind == _shieldKind) shieldEffects[id] = effect;
    }

    final buildingNames = <int, String>{};
    for (final row in await _rows(data, 'names_buildings.tsv')) {
      final id = int.tryParse(row[0]);
      final name = row.elementAtOrNull(1);
      if (id != null && name != null) buildingNames[id] = name;
    }

    final itemKinds = <int, int>{};
    for (final row in await _rows(data, 'item_kinds.tsv')) {
      final id = int.tryParse(row[0]);
      final kind = int.tryParse(row.elementAtOrNull(1) ?? '');
      if (id != null && kind != null) itemKinds[id] = kind;
    }

    // Troops only (table kind 0); traps and the tier-5 rows are not mixed in
    final soldierNames = <(int, int), String>{};
    for (final row in await _rows(data, 'soldiers.tsv')) {
      final troopKind = int.tryParse(row.elementAtOrNull(2) ?? '');
      final tier = int.tryParse(row.elementAtOrNull(3) ?? '');
      final name = row.elementAtOrNull(4);
      if (row.elementAtOrNull(1) != '0') continue;
      if (troopKind != null && tier != null && name != null) {
        soldierNames[(troopKind, tier)] = name;
      }
    }

    final researchKinds = <int, int>{};
    final researchMaxLevels = <int, int>{};
    for (final row in await _rows(data, 'research_table.tsv')) {
      final id = int.tryParse(row[0]);
      final kind = int.tryParse(row.elementAtOrNull(1) ?? '');
      final top = int.tryParse(row.elementAtOrNull(2) ?? '');
      if (id == null || kind == null || top == null) continue;
      researchKinds[id] = kind;
      researchMaxLevels[id] = top;
    }
    final talentMaxLevels = <int, int>{};
    for (final row in await _rows(data, 'talent_table.tsv')) {
      final id = int.tryParse(row[0]);
      final top = int.tryParse(row.elementAtOrNull(1) ?? '');
      if (id != null && top != null) talentMaxLevels[id] = top;
    }

    return GameTables(
      vipPoints: vipPoints,
      itemNames: itemNames,
      shieldEffects: shieldEffects,
      buildingNames: buildingNames,
      itemKinds: itemKinds,
      soldierNames: soldierNames,
      researchNames: await _names(data, 'names_research.tsv'),
      researchKinds: researchKinds,
      researchMaxLevels: researchMaxLevels,
      researchKindNames: await _names(data, 'names_research_kinds.tsv'),
      talentNames: await _names(data, 'names_talents.tsv'),
      talentMaxLevels: talentMaxLevels,
      heroNames: await _names(data, 'names_heroes.tsv'),
      monsterNames: await _names(data, 'names_monsters.tsv'),
      itemEffects: itemEffects,
      noticeKinds: await _names(data, 'notice_kinds.tsv'),
    );
  }

  // Highest level whose points are reached; 0 below level 1
  int? vipLevel(int points) {
    if (vipPoints.isEmpty) return null;
    var level = 0;
    for (final MapEntry(key: at, value: needed) in vipPoints.entries) {
      if (points >= needed && at > level) level = at;
    }
    return level;
  }

  // id <TAB> name
  static Future<Map<int, String>> _names(Directory data, String file) async {
    final names = <int, String>{};
    for (final row in await _rows(data, file)) {
      final id = int.tryParse(row[0]);
      final name = row.elementAtOrNull(1);
      if (id != null && name != null) names[id] = name;
    }
    return names;
  }

  static Future<List<List<String>>> _rows(Directory data, String name) async {
    final file = File([data.path, name].join(Platform.pathSeparator));
    try {
      final lines = await file.readAsLines();
      return [
        for (final line in lines.skip(1))
          if (line.isNotEmpty) line.split('\t'),
      ];
    } on FileSystemException catch (e) {
      developer.log('no table $name', name: 'tables', error: e);
      return [];
    }
  }
}
