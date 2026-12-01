import 'dart:typed_data';

import '../../../../core/error/exceptions.dart';
import '../../../../core/wire/byte_reader.dart';
import '../../domain/entities/lord.dart';

// LOGIN_ROLEINFO 0x3F0
class RoleInfoModel {
  static const opcode = 0x3F0;

  static const _userIdAt = 4;
  static const _nameAt = 12;
  static const _nameSize = 13;
  static const _levelAt = 27;
  static const _staminaAt = 32;
  static const _serverTimeAt = 42;
  static const _gemsAt = 62;
  static const _headSize = 66;
  static const _powerAt = 190;
  static const _castleZoneAt =
      175; // after the u64 BattleID at 167: u16 zone, u8 point
  static const _vipPointsAt = 206;
  static const _firstTimerAt = 210;
  static const _powerBlockEnd = 218;
  static const _kingdomAt = 362;
  static const _energyAt =
      366; // u32 points, i64 last recovery, u16 ms per point
  static const _firstPlayableUnix = 1400000000;
  static const _maxKingdomId = 5000;

  final int userId;
  final String name;
  final int level;
  final int stamina;
  final int serverTime;
  final int gems;
  final int? power;
  final int? vipPoints;
  final int? kingdom;
  final int? energyPoints;
  final int? energyRecoveredAt; // server Unix seconds
  final int? energyMsPerPoint;
  final int? castleZone;
  final int? castlePoint;

  const RoleInfoModel({
    required this.userId,
    required this.name,
    required this.level,
    required this.stamina,
    required this.serverTime,
    required this.gems,
    this.power,
    this.vipPoints,
    this.kingdom,
    this.energyPoints,
    this.energyRecoveredAt,
    this.energyMsPerPoint,
    this.castleZone,
    this.castlePoint,
  });

  factory RoleInfoModel.parse(Uint8List payload) {
    final r = ByteReader(payload);
    if (r.length < _headSize) {
      throw ProtocolException(
        'ROLEINFO is ${r.length} bytes, shorter than the $_headSize-byte head',
      );
    }
    final serverTime = r.i64(_serverTimeAt);
    final hasTail =
        r.has(_powerAt, _powerBlockEnd - _powerAt) &&
        _isRegistrationDate(r.i64(_firstTimerAt), serverTime);
    final kingdom = hasTail ? _kingdom(r) : null;
    // Only where the kingdom pair checked out: the offset depends on the same two block sizes
    final energy = kingdom != null && r.has(_energyAt, 14)
        ? _energy(r, serverTime)
        : null;
    return RoleInfoModel(
      userId: r.i64(_userIdAt),
      name: r.fixedString(_nameAt, _nameSize),
      level: r.u8(_levelAt),
      stamina: r.u16(_staminaAt),
      serverTime: serverTime,
      gems: r.u32(_gemsAt),
      power: hasTail ? r.u64(_powerAt) : null,
      vipPoints: hasTail ? r.u32(_vipPointsAt) : null,
      kingdom: kingdom,
      energyPoints: energy?.$1,
      energyRecoveredAt: energy?.$2,
      energyMsPerPoint: energy?.$3,
      castleZone: hasTail ? r.u16(_castleZoneAt) : null,
      castlePoint: hasTail ? r.u8(_castleZoneAt + 2) : null,
    );
  }

  // A date between the game's launch and now, else the tail moved
  static bool _isRegistrationDate(int firstTimer, int serverTime) =>
      firstTimer >= _firstPlayableUnix && firstTimer <= serverTime;

  static (int, int, int)? _energy(ByteReader r, int serverTime) {
    final ms = r.u16(_energyAt + 12);
    final recovered = r.i64(_energyAt + 4);
    if (ms == 0 || recovered > serverTime) return null;
    return (r.u32(_energyAt), recovered, ms);
  }

  static int? _kingdom(ByteReader r) {
    if (!r.has(_kingdomAt, 4)) return null;
    final home = r.u16(_kingdomAt);
    final current = r.u16(_kingdomAt + 2);
    return home == current && home > 0 && home <= _maxKingdomId ? home : null;
  }

  Lord toEntity() => Lord(
    name: name,
    level: level,
    gems: gems,
    power: power,
    kingdom: kingdom,
  );
}
