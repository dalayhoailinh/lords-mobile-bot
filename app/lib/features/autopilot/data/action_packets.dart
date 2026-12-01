import 'dart:typed_data';

import '../../../core/wire/byte_writer.dart';

// The three requests the autopilot sends, in the shape the game sends them
abstract final class ActionPackets {
  static const useItemOpcode = 0x57E;
  static const troopReturnOpcode = 0x971;
  static const allianceHelpOpcode = 0xB24;
  static const maxQuantity = 0xFFFF; // a u16

  // u16 item, u16 quantity, u16 target, u16 parameter 1, u16 parameter 2, u32 parameter 3:
  // all 0 for anything but a teleport
  static Uint8List useItem(int itemId, int quantity) {
    if (quantity < 1 || quantity > maxQuantity) {
      throw RangeError.range(quantity, 1, maxQuantity, 'quantity');
    }
    return (ByteWriter()
          ..u16(itemId)
          ..u16(quantity)
          ..u16(0)
          ..u16(0)
          ..u16(0)
          ..u32(0))
        .toBytes();
  }

  // The march slot as one byte
  static Uint8List troopReturn(int slot) => (ByteWriter()..u8(slot)).toBytes();

  // Kind: 0 research, 1 building, 2 second (rented) building
  static Uint8List allianceHelp(int kind) => (ByteWriter()..u8(kind)).toBytes();

  // Ready, not used by the app yet:
  static const healOpcode = 0x97A;
  static const buildBeginOpcode = 0x7D3;
  static const scoutOpcode = 0x990;
  static const monsterOpcode = 0x9B8;
  static const cryptStartOpcode = 0x106A;

  // Soldiers to heal, as HOSPITALINFO orders them: 16 x u32 kind-major for tiers 1..4, then 4 x u32 tier 5
  static Uint8List heal(Map<(int, int), int> grid) {
    final values = List<int>.filled(20, 0);
    for (final MapEntry(key: (kind, tier), value: count) in grid.entries) {
      if (kind < 0 || kind > 3 || tier < 1 || tier > 5) {
        throw RangeError('soldier ($kind, $tier)');
      }
      values[tier < 5 ? kind * 4 + tier - 1 : 16 + kind] = count;
    }
    final w = ByteWriter();
    values.forEach(w.u32);
    return w.toBytes();
  }

  // u16 position (x high byte, y low byte, both signed), u16 BuildID, u8 operation (2 = upgrade)
  static Uint8List buildBegin(int x, int y, int buildId, int operation) =>
      (ByteWriter()
            ..u16((x & 0xFF) << 8 | (y & 0xFF))
            ..u16(buildId)
            ..u8(operation))
          .toBytes();

  // u16 zone, u8 point
  static Uint8List scout(int zone, int point) =>
      (ByteWriter()
            ..u16(zone)
            ..u8(point))
          .toBytes();

  // u16 zone, u8 point, u8 mode (1 on every real hit), 5 x u16 hero, u8 monster level, u16 monster id
  static Uint8List monster({
    required int zone,
    required int point,
    required List<int> heroes,
    required int level,
    required int monsterId,
    int mode = 1,
  }) {
    if (heroes.length != 5) throw RangeError.value(heroes.length, 'heroes');
    final w = ByteWriter()
      ..u16(zone)
      ..u8(point)
      ..u8(mode);
    heroes.forEach(w.u16);
    return (w
          ..u8(level)
          ..u16(monsterId))
        .toBytes();
  }

  // u16 gems, u8 kind (3 = 30 days): gems the account puts into the treasury
  static Uint8List cryptStart(int gems, int kind) =>
      (ByteWriter()
            ..u16(gems)
            ..u8(kind))
          .toBytes();
}
