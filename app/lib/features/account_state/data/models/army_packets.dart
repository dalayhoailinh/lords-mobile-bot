import 'dart:typed_data';

import '../../../../core/wire/byte_reader.dart';
import '../../domain/entities/account_change.dart';
import '../../domain/entities/army.dart';

// Troops inside the castle. A grid is 4 kinds x 5 tiers on the wire:
// 16 x u32 kind-major for tiers 1..4, then 4 x u32 for tier 5.
abstract final class ArmyPackets {
  static const soldiersOpcode = 0x961;
  static const trainingOpcode = 0x962;
  static const hospitalOpcode = 0x979;
  static const wallOpcode = 0xA29;
  static const trapsOpcode = 0xA2A;
  static const trapRepairOpcode = 0xA2C;
  static const shelterOpcode = 0x15E1;

  static const _kinds = 4;
  static const _firstTiers = 4;
  static const _firstCells = _kinds * _firstTiers; // 16
  static const _trapSlots = 12;
  static const _shelterHead = 18; // u16 lord, i64 time, u32, u32 bitmask

  // 16 x u32 tiers 1..4 kind-major, then 4 x u32 tier 5
  static SoldiersLoaded soldiers(Uint8List payload) =>
      SoldiersLoaded(_grid(ByteReader(payload), 0, _firstCells * 4));

  // u8 kind, u8 rank (0 = tier 1), u32 quantity, i64 begin, u32 seconds
  static TrainingLoaded training(Uint8List payload) {
    final r = ByteReader(payload);
    final seconds = r.u32(14);
    final begin = r.i64(6);
    return TrainingLoaded(
      Training(
        kind: r.u8(0),
        tier: r.u8(1) + 1,
        quantity: r.u32(2),
        endsAt: begin == 0 ? null : _time(begin + seconds),
      ),
    );
  }

  // 16 injured, 16 healing, i64 begin + u32 seconds, 4 injured tier 5, 4 healing tier 5
  static HospitalLoaded hospital(Uint8List payload) {
    final r = ByteReader(payload);
    const timerAt = 2 * _firstCells * 4; // 128
    const tailAt = timerAt + 12; // 140
    final begin = r.i64(timerAt);
    final seconds = r.u32(timerAt + 8);
    return HospitalLoaded(
      Hospital(
        injured: _grid(r, 0, tailAt),
        healing: _grid(r, _firstCells * 4, tailAt + _kinds * 4),
        healingEndsAt: begin == 0 ? null : _time(begin + seconds),
      ),
    );
  }

  static SoldierGrid _grid(ByteReader r, int firstAt, int tailAt) {
    final grid = <(int, int), int>{};
    for (var i = 0; i < _firstCells; i++) {
      _put(grid, i >> 2, (i & 3) + 1, r.u32(firstAt + i * 4));
    }
    for (var kind = 0; kind < _kinds; kind++) {
      _put(grid, kind, 5, r.u32(tailAt + kind * 4));
    }
    return grid;
  }

  static void _put(SoldierGrid grid, int kind, int tier, int quantity) {
    if (quantity != 0) grid[(kind, tier)] = quantity;
  }

  // u32 repair max, f32 rate, u32 begin value, u32 now value
  static WallLoaded wall(Uint8List payload) {
    final r = ByteReader(payload);
    return WallLoaded(Wall(now: r.u32(12), max: r.u32(0)));
  }

  // 12 x u32; the order of kinds / tiers is unchecked (no account with traps), so only the total
  static TrapsLoaded traps(Uint8List payload) =>
      TrapsLoaded(_sum(ByteReader(payload), 0));

  // 12 damaged, 12 being repaired, i64, u32
  static TrapRepairLoaded trapRepair(Uint8List payload) {
    final r = ByteReader(payload);
    return TrapRepairLoaded(
      damaged: _sum(r, 0),
      repairing: _sum(r, _trapSlots * 4),
    );
  }

  static int _sum(ByteReader r, int at) {
    var total = 0;
    for (var i = 0; i < _trapSlots; i++) {
      total += r.u32(at + i * 4);
    }
    return total;
  }

  // Head, then one u32 per set bit of the mask; their sum is the troops hidden
  static ShelterLoaded shelter(Uint8List payload) {
    final r = ByteReader(payload);
    final mask = r.u32(14);
    var total = 0;
    var at = _shelterHead;
    for (var bit = 0; bit < 32; bit++) {
      if (mask & (1 << bit) == 0) continue;
      total += r.u32(at);
      at += 4;
    }
    return ShelterLoaded(total);
  }

  static DateTime _time(int unixSeconds) => DateTime.fromMillisecondsSinceEpoch(
    unixSeconds * Duration.millisecondsPerSecond,
  );
}
