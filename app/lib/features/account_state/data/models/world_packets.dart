import 'dart:typed_data';

import '../../../../core/wire/byte_reader.dart';
import '../../domain/entities/account_change.dart';
import '../../domain/entities/world.dart';

// Marches, prison, watch tower and reports
abstract final class WorldPackets {
  static const marchListOpcode = 0x96E;
  static const marchReplyOpcode = 0x970;
  static const marchReturnOpcode = 0x972;
  static const marchHomeOpcode = 0x973;
  static const prisonersOpcode = 0x113C;
  static const executedOpcode = 0x1138;
  static const watchAddOpcode = 0x988;
  static const watchDelOpcode = 0x989;
  static const reportMetaOpcode = 0xD4A;
  static const scoutReportOpcode = 0xD59;
  static const combatReportOpcode = 0xD5A;
  static const monsterReportOpcode = 0xD5E;

  static const _marchEntrySize = 150;
  static const _marchOk = 0;
  static const _maxSlot = 7;
  static const _tier5Troops = 4;

  // u8 slots, u8 count, then 150 B per march (no non-empty real sample yet)
  static MarchesLoaded marchList(Uint8List payload) {
    final r = ByteReader(payload);
    final count = r.u8(1);
    return MarchesLoaded([
      for (var i = 0; i < count; i++) _listMarch(r, 2 + i * _marchEntrySize),
    ]);
  }

  static March _listMarch(ByteReader r, int at) => March(
    slot: r.u8(at),
    kind: r.u8(at + 1),
    troops: _troops(r, at + 12),
    zone: r.u16(at + 76),
    point: r.u8(at + 78),
    endsAt: _time(r.i64(at + 127) + r.u32(at + 135)),
  );

  // u8 result (0 = accepted), then the head, then i64 begin + u32 seconds
  static AccountChange? marchReply(Uint8List payload) {
    final r = ByteReader(payload);
    if (r.u8(0) != _marchOk) return null;
    final tier5 = _sum(r, 117, _tier5Troops);
    return MarchStarted(
      March(
        slot: r.u8(1),
        kind: r.u8(2),
        troops: _troops(r, 13) + tier5,
        zone: r.u16(77),
        point: r.u8(79),
        endsAt: _time(r.i64(80) + r.u32(88)),
      ),
    );
  }

  // u8 slot, u8 new kind, i64 begin, u32 seconds, u8 result, 2 x u32
  static AccountChange? marchReturn(Uint8List payload) {
    final r = ByteReader(payload);
    if (r.u8(14) != _marchOk || r.u8(0) > _maxSlot) return null;
    return MarchTurned(
      slot: r.u8(0),
      kind: r.u8(1),
      endsAt: _time(r.i64(2) + r.u32(10)),
    );
  }

  // The first byte is the slot whose march is back in the castle
  static AccountChange? marchHome(Uint8List payload) {
    final slot = ByteReader(payload).u8(0);
    return slot > _maxSlot ? null : MarchHome(slot);
  }

  static int _troops(ByteReader r, int at) => _sum(r, at, 16);

  static int _sum(ByteReader r, int at, int count) {
    var total = 0;
    for (var i = 0; i < count; i++) {
      total += r.u32(at + i * 4);
    }
    return total;
  }

  // u8 prisoners, u8 highest prisoner level
  static PrisonersLoaded prisoners(Uint8List payload) {
    final r = ByteReader(payload);
    return PrisonersLoaded(Prison(prisoners: r.u8(0), highestLevel: r.u8(1)));
  }

  // i64 time of execution, u32 seconds the lord stays dead
  static LordExecuted executed(Uint8List payload) {
    final r = ByteReader(payload);
    return LordExecuted(_time(r.i64(0) + r.u32(8)));
  }

  // u32 line id, u8 kind, u8 index, i64 begin, u32 seconds, 6 more bytes
  static WatchLineAdded watchAdd(Uint8List payload) {
    final r = ByteReader(payload);
    return WatchLineAdded(
      WatchLine(
        lineId: r.u32(0),
        kind: r.u8(4),
        arrivesAt: _time(r.i64(6) + r.u32(14)),
      ),
    );
  }

  static WatchLineRemoved watchDel(Uint8List payload) =>
      WatchLineRemoved(ByteReader(payload).u32(0));

  // u8 count, then u32 id, u8 flags (bit 1 = read), u8 kind
  static ReportMetaLoaded reportMeta(Uint8List payload) {
    final r = ByteReader(payload);
    return ReportMetaLoaded([
      for (var i = 0; i < r.u8(0); i++)
        ReportMeta(
          id: r.u32(1 + i * 6),
          isRead: r.u8(5 + i * 6) & 1 != 0,
          kind: r.u8(6 + i * 6),
        ),
    ]);
  }

  // Head 18 B: u32 id, u8 flag, i64 time, u16 kingdom, u16 zone, u8 point.
  // Scout: u8 point kind, then the target lord (u16 kingdom, tag 3, name 13).
  static ReportReceived scoutReport(Uint8List payload) {
    final r = ByteReader(payload);
    return ReportReceived(
      ReportSummary(
        kind: ReportKind.scout,
        id: r.u32(0),
        at: _time(r.i64(5)),
        zone: r.u16(15),
        point: r.u8(17),
        lord: r.fixedString(24, 13),
      ),
    );
  }

  // After the head: u8 point kind, u8 side, attacker (18 B), defender (18 B), u8 result
  static ReportReceived combatReport(Uint8List payload) {
    final r = ByteReader(payload);
    return ReportReceived(
      ReportSummary(
        kind: ReportKind.combat,
        id: r.u32(0),
        at: _time(r.i64(5)),
        zone: r.u16(15),
        point: r.u8(17),
        lord: r.fixedString(25, 13),
        defender: r.fixedString(43, 13),
        result: r.u8(56),
      ),
    );
  }

  // After the head: u8 result; below 2 a fight block follows (u16 head, u16 monster, u8 level)
  static ReportReceived monsterReport(Uint8List payload) {
    final r = ByteReader(payload);
    final result = r.u8(18);
    final fought = result < 2;
    return ReportReceived(
      ReportSummary(
        kind: ReportKind.monster,
        id: r.u32(0),
        at: _time(r.i64(5)),
        zone: r.u16(15),
        point: r.u8(17),
        result: result,
        monsterId: fought ? r.u16(21) : null,
        monsterLevel: fought ? r.u8(23) : null,
      ),
    );
  }

  static DateTime _time(int unixSeconds) => DateTime.fromMillisecondsSinceEpoch(
    unixSeconds * Duration.millisecondsPerSecond,
  );
}
