import 'dart:typed_data';

import '../../../../core/error/exceptions.dart';
import '../../../../core/wire/byte_reader.dart';
import '../../domain/entities/account_change.dart';
import '../../domain/entities/hero.dart';
import '../../domain/entities/research.dart';

// Research, talents, heroes and castle defenders
abstract final class GrowthPackets {
  static const researchOpcode = 0xC81;
  static const talentsOpcode = 0xED9;
  static const heroesOpcode = 0x4DF;
  static const defendersOpcode = 0xA43;

  static const _researchBlockAt = 15; // u16 id, u8 level, i64, u32
  static const _researchBlock = 250; // two 4-bit levels per byte
  static const _talentBlock = 100; // one byte per talent
  static const _heroesFirst = 1;
  static const _heroHeader = 5; // u8 flags, u16 count, u16 bytes per hero
  static const _heroFixed = 20; // the part the app reads of each record
  static const _equipSlots = 6;
  static const _defenderSlots = 9;

  // u16 running id, u8 target level, i64 begin, u32 seconds, 250 B of 4-bit levels
  static ResearchLoaded research(Uint8List payload) {
    final r = ByteReader(payload);
    final begin = r.i64(3);
    final seconds = r.u32(11);
    final levels = <int, int>{};
    for (var index = 0; index < _researchBlock * 2; index++) {
      final packed = r.u8(_researchBlockAt + (index >> 1));
      final level = index.isOdd ? packed >> 4 : packed & 0xF;
      if (level != 0) levels[index + 1] = level;
    }
    return ResearchLoaded(
      ResearchState(
        levels: levels,
        runningId: r.u16(0),
        targetLevel: r.u8(2),
        endsAt: begin > 0
            ? DateTime.fromMillisecondsSinceEpoch(
                (begin + seconds) * Duration.millisecondsPerSecond,
              )
            : null,
      ),
    );
  }

  // u16 unspent points, then one level byte per talent id - 1
  static TalentsLoaded talents(Uint8List payload) {
    final r = ByteReader(payload);
    return TalentsLoaded(
      TalentState(
        unspent: r.u16(0),
        levels: {
          for (var i = 0; i < _talentBlock; i++)
            if (r.u8(2 + i) != 0) i + 1: r.u8(2 + i),
        },
      ),
    );
  }

  // u8 flags (bit 1 first part), u16 count, u16 bytes per record, then the records
  static HeroesPartLoaded heroes(Uint8List payload) {
    final r = ByteReader(payload);
    final count = r.u16(1);
    final stride = r.u16(3);
    if (stride < _heroFixed) {
      throw ProtocolException('hero record of $stride bytes');
    }
    return HeroesPartLoaded(
      first: r.u8(0) & _heroesFirst != 0,
      heroes: [
        for (var i = 0; i < count; i++) _hero(r, _heroHeader + i * stride),
      ],
    );
  }

  // u16 id, u8 level, u32 exp, u8 enhance, u8 star, u8 equip mask, 6 x enchant, 4 x skill
  static OwnedHero _hero(ByteReader r, int at) {
    final mask = r.u8(at + 9) & ((1 << _equipSlots) - 1);
    return OwnedHero(
      heroId: r.u16(at),
      level: r.u8(at + 2),
      exp: r.u32(at + 3),
      enhance: r.u8(at + 7),
      star: r.u8(at + 8),
      equipped: _bits(mask),
      skills: [for (var i = 0; i < 4; i++) r.u8(at + 16 + i)],
    );
  }

  static int _bits(int mask) {
    var count = 0;
    for (var m = mask; m != 0; m &= m - 1) {
      count++;
    }
    return count;
  }

  // 9 x u16 hero ids, read from real packets only (no decompiled handler)
  static DefendersLoaded defenders(Uint8List payload) {
    final r = ByteReader(payload);
    return DefendersLoaded([
      for (var i = 0; i < _defenderSlots; i++)
        if (r.u16(i * 2) != 0) r.u16(i * 2),
    ]);
  }
}
