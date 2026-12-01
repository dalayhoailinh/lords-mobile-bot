import 'dart:typed_data';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/wire/byte_reader.dart';
import '../../../role/data/models/role_info_model.dart';
import '../../domain/entities/account_change.dart';
import '../../domain/entities/account_state.dart';

// Packets the server pushes on its own
abstract final class AccountPackets {
  static const resourcesOpcode = 0x7DE;
  static const resourceUpdateOpcode = 0x7DF;
  static const petResourceOpcode = 0x2009;
  static const roleUpdateOpcode = 0x44D;
  static const buffsOpcode = 0x457;
  static const buffEndedOpcode = 0x458;
  static const shieldLogOpcode = 0x473;
  static const huntOpcode = 0x9B9;
  static const moonstoneOpcode = 0x7EC;
  static const manaOpcode = 0x7F5;
  static const beingAttackedOpcode = 0x983;
  static const buildingsOpcode = 0x7D1;
  static const buildQueuesOpcode = 0x7D2;
  static const itemsOpcode = 0x579;
  static const useItemOpcode = 0x57F;
  static const updateItemOpcode = 0x583;

  static const _resourceSize = 12; // u32 stock, i64 per hour
  static const _buffSize = 16; // u16 buff, u16 item, i64 start, u32 seconds
  static const _buildingSize = 5; // u16 position, u16 build id, u8 level
  static const _queueSize = 18; // u8 type, u16 pos, u16 id, u8 level, i64, u32
  static const _bagFirstPart = 1;
  static const _bagMaterialRare = 0; // rare above 0 is a material, not the bag
  static const _vipItemKind = 13;
  static const _firstPlayableUnix = 1400000000;
  static const _shieldKind = 14;
  static const _shieldBuffId = 2; // what BUFFINFO gave every shield seen
  static const _powerKind = 0x0;
  static const _gemsKind = 0xD;
  static const _shieldEffect = 1;
  static const _antiScoutEffect = 2;
  static const _gameResources = [
    ResourceKind.food,
    ResourceKind.stone,
    ResourceKind.wood,
    ResourceKind.ore,
    ResourceKind.gold,
  ];

  // u32 stock + i64 per hour, five times
  static ResourcesLoaded resources(Uint8List payload) {
    final r = ByteReader(payload);
    final count = r.length ~/ _resourceSize;
    return ResourcesLoaded({
      for (var i = 0; i < count && i < _gameResources.length; i++)
        _gameResources[i]: _resource(r, i * _resourceSize),
    });
  }

  // u8 index, u32 stock, i64 per hour, then a HUD "+X" the app ignores
  static ResourceChanged? resourceUpdate(Uint8List payload) {
    final r = ByteReader(payload);
    final index = r.u8(0);
    if (index >= _gameResources.length) return null;
    return ResourceChanged(_gameResources[index], _resource(r, 1));
  }

  static ResourceChanged petResource(Uint8List payload) =>
      ResourceChanged(ResourceKind.anima, _resource(ByteReader(payload), 0));

  static Resource _resource(ByteReader r, int at) =>
      Resource(stock: r.u32(at), perHour: r.i64(at + 4));

  static RoleLoaded role(Uint8List payload, GameTables tables) {
    final role = RoleInfoModel.parse(payload);
    final vipPoints = role.vipPoints;
    return RoleLoaded(
      gems: role.gems,
      stamina: role.stamina,
      power: role.power,
      vipPoints: vipPoints,
      vipLevel: vipPoints == null ? null : tables.vipLevel(vipPoints),
      energy: switch ((
        role.energyPoints,
        role.energyRecoveredAt,
        role.energyMsPerPoint,
      )) {
        (final points?, final at?, final ms?) => Energy(
          points: points,
          recoveredAt: _time(at),
          msPerPoint: ms,
        ),
        _ => null,
      },
      castleZone: role.castleZone,
      castlePoint: role.castlePoint,
    );
  }

  // u8 result (0 = hit), 4 B, i64 time, u32, u32 energy left
  static EnergyHunted? hunted(Uint8List payload) {
    final r = ByteReader(payload);
    if (r.u8(0) != 0) return null;
    final at = r.i64(5);
    if (at < _firstPlayableUnix) return null;
    return EnergyHunted(r.u32(17), _time(at));
  }

  // u16 craft id, u32, i64, u32, u32 Đá Trăng, i64 per hour, u32 Vũ Trang Ánh Sáng
  static MoonstoneLoaded moonstone(Uint8List payload) {
    final r = ByteReader(payload);
    return MoonstoneLoaded(
      stock: r.u32(18),
      perHour: r.i64(22),
      gear: r.u32(30),
    );
  }

  // u32 Quặng Mana, i64 per hour, u32 Lõi Mana, u16, u32 Thép Mana, ...
  static ManaLoaded mana(Uint8List payload) {
    final r = ByteReader(payload);
    return ManaLoaded(
      stock: r.u32(0),
      perHour: r.i64(4),
      core: r.u32(12),
      steel: r.u32(18),
    );
  }

  // u8 kind + that kind's fields; only power and gems are known
  static AccountChange? roleUpdate(Uint8List payload) {
    final r = ByteReader(payload);
    return switch (r.u8(0)) {
      _powerKind => PowerChanged(r.u64(1)),
      _gemsKind => GemsChanged(r.u32(1)),
      _ => null,
    };
  }

  static BuffsLoaded buffs(Uint8List payload, GameTables tables) {
    final r = ByteReader(payload);
    final count = r.u8(0);
    return BuffsLoaded([
      for (var i = 0; i < count; i++) _buff(r, 1 + i * _buffSize, tables),
    ]);
  }

  static Buff _buff(ByteReader r, int at, GameTables tables) {
    final itemId = r.u16(at + 2);
    final startedAt = r.i64(at + 4);
    final seconds = r.u32(at + 12);
    return Buff(
      buffId: r.u16(at),
      itemId: itemId,
      kind: switch (tables.shieldEffects[itemId]) {
        _shieldEffect => BuffKind.shield,
        _antiScoutEffect => BuffKind.antiScout,
        _ => BuffKind.other,
      },
      name: tables.itemNames[itemId],
      endsAt: DateTime.fromMillisecondsSinceEpoch(
        (startedAt + seconds) * Duration.millisecondsPerSecond,
      ),
    );
  }

  static BuffEnded buffEnded(Uint8List payload) =>
      BuffEnded(ByteReader(payload).u16(0));

  // u8 count, then u16 position (x high byte, y low byte, signed), u16 id, u8 level
  static BuildingsLoaded buildings(Uint8List payload) {
    final r = ByteReader(payload);
    final count = r.u8(0);
    return BuildingsLoaded([
      for (var i = 0; i < count; i++) _building(r, 1 + i * _buildingSize),
    ]);
  }

  static Building _building(ByteReader r, int at) {
    final (x, y) = _position(r.u16(at));
    return Building(x: x, y: y, buildId: r.u16(at + 2), level: r.u8(at + 4));
  }

  static (int, int) _position(int raw) =>
      (_signed(raw >> 8), _signed(raw & 0xFF));

  static int _signed(int byte) => byte >= 0x80 ? byte - 0x100 : byte;

  // Permanent queue (18 B), rented queue (18 B), then i64 rented until
  static BuildQueuesLoaded buildQueues(Uint8List payload) {
    final r = ByteReader(payload);
    return BuildQueuesLoaded([
      _queue(r, 0),
      _queue(r, _queueSize, rentedUntil: r.i64(2 * _queueSize)),
    ]);
  }

  static BuildQueue _queue(ByteReader r, int at, {int? rentedUntil}) {
    final (x, y) = _position(r.u16(at + 1));
    final begin = r.i64(at + 6);
    final seconds = r.u32(at + 14);
    return BuildQueue(
      kind: switch (r.u8(at)) {
        1 => BuildQueueKind.construct,
        2 => BuildQueueKind.deconstruct,
        3 => BuildQueueKind.convert,
        _ => BuildQueueKind.none,
      },
      x: x,
      y: y,
      buildId: r.u16(at + 3),
      level: r.u8(at + 5),
      endsAt: _time(begin + seconds),
      rentedUntil: rentedUntil == null ? null : _time(rentedUntil),
    );
  }

  static DateTime _time(int unixSeconds) => DateTime.fromMillisecondsSinceEpoch(
    unixSeconds * Duration.millisecondsPerSecond,
  );

  // u8 state (bit 1 = first part), i16 count, then u16 id, u16 quantity
  static BagPartLoaded bagPart(Uint8List payload) {
    final r = ByteReader(payload);
    final count = r.u8(1) | (r.u8(2) << 8);
    return BagPartLoaded(
      first: r.u8(0) & _bagFirstPart != 0,
      items: {
        for (var i = 0; i < count; i++) r.u16(3 + i * 4): r.u16(5 + i * 4),
      },
    );
  }

  // u16 id, u16 new quantity, u8 rare, i64 time, u8 notify
  static ItemQuantityChanged? updateItem(Uint8List payload) {
    final r = ByteReader(payload);
    if (r.u8(4) != _bagMaterialRare) return null;
    return ItemQuantityChanged(r.u16(0), r.u16(2));
  }

  // u8 result (0 = used), u16 id, u16 new quantity; a VIP-points item then has the new VIP total
  // at byte 7 (real use 01/12: 612 150 + 4 x 100 = 612 550)
  static ItemQuantityChanged? useItem(Uint8List payload, GameTables tables) {
    final r = ByteReader(payload);
    if (r.u8(0) != 0) return null;
    final itemId = r.u16(1);
    final vip = tables.itemEffects[itemId]?.kind == _vipItemKind && r.has(7, 4);
    final points = vip ? r.u32(7) : null;
    return ItemQuantityChanged(
      itemId,
      r.u16(3),
      vipPoints: points,
      vipLevel: points == null ? null : tables.vipLevel(points),
    );
  }

  // u8 count, then u16 item, i64 begin, i64 end (0 = running); rows with item 0 are empty.
  // The newest row with end 0 runs until begin + the item's minutes.
  static ShieldLogLoaded shieldLog(Uint8List payload, GameTables tables) {
    final r = ByteReader(payload);
    final entries = [
      for (var i = 0; i < r.u8(0); i++)
        if (r.u16(1 + i * 18) != 0)
          ShieldLogEntry(
            itemId: r.u16(1 + i * 18),
            begin: _time(r.i64(3 + i * 18)),
            end: r.i64(11 + i * 18) == 0 ? null : _time(r.i64(11 + i * 18)),
          ),
    ];
    if (entries.isEmpty) return ShieldLogLoaded(entries);
    final newest = entries.reduce((a, b) => b.begin.isAfter(a.begin) ? b : a);
    final minutes = tables.itemEffects[newest.itemId];
    final running =
        newest.end == null &&
            minutes != null &&
            minutes.kind == _shieldKind &&
            minutes.effect == _shieldEffect
        ? Buff(
            buffId: _shieldBuffId,
            itemId: newest.itemId,
            kind: BuffKind.shield,
            name: tables.itemNames[newest.itemId],
            endsAt: newest.begin.add(Duration(minutes: minutes.value)),
          )
        : null;
    return ShieldLogLoaded(entries, running: running);
  }
}
