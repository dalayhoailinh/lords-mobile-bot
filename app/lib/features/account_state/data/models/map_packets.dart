import 'dart:typed_data';

import '../../../../core/error/exceptions.dart';
import '../../../../core/wire/byte_reader.dart';
import '../../../../core/wire/byte_writer.dart';
import '../../domain/entities/account_change.dart';
import '../../domain/entities/world.dart';

// Map tiles: REQUEST_MAPDATA and the RESP_UPDATE_MAPINFO_PLUS records it brings back.
// The server sends tiles only after a REQUEST_MAPDATA.
abstract final class MapPackets {
  static const requestOpcode = 0x899;
  static const infoOpcode = 0x8AC;

  static const _requestZones = 4; // sendRequestMapdataMsg always writes 4 slots
  static const _zoneSide = 16;
  static const _zoneColumns = 16;
  static const _zoneRows = 64;
  static const _pointResource = 0x03;
  static const _lineAdd = 0x0E;
  static const _lineDel = 0x0F;
  static const _lineBegin = 0x12;
  static const _zonePart = 0x16;
  static const _zoneLast = 0x17;
  static const _zoneNone = 0x18;
  static const resourceKinds = {
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    15,
    16,
  }; // kinds that are resource tiles
  static const _pointHead = 4; // u16 zone, u8 point, u8 kind
  static const _gather = 18; // name 13, tag 3, u16 kingdom
  static const _snapshotResource =
      17; // u8 level, u32 count, f32 rate, u64 time
  static const _updateResource = 16; // u32 count, f32 rate, u64 time
  // MapBasePointSize / MapLineSize come with the first zone list; the real ones are 51 / 60
  static const _defaultPointSize = 51;
  static const _defaultLineSize = 60;

  // u8 count, 4 x u16 zone, 4 x u64 version (0 = never seen)
  static Uint8List request(List<(int, int)> zones) {
    if (zones.isEmpty || zones.length > _requestZones) {
      throw RangeError.range(zones.length, 1, _requestZones, 'zones');
    }
    final padded = [
      ...zones,
      for (var i = zones.length; i < _requestZones; i++) (0, 0),
    ];
    final w = ByteWriter()..u8(zones.length);
    for (final (zone, _) in padded) {
      w.u16(zone);
    }
    for (final (_, version) in padded) {
      w.i64(version);
    }
    return w.toBytes();
  }

  // The 2 x 2 zones nearest a tile: its own and the neighbours on its side (zone = row << 4 | column)
  static List<int> zonesAround(int zone, int point) {
    final row = zone >> 4;
    final column = zone & 0xF;
    var stepColumn = (point & 0xF) >= _zoneSide ~/ 2 ? 1 : -1;
    var stepRow = (point >> 4) >= _zoneSide ~/ 2 ? 1 : -1;
    if (column + stepColumn < 0 || column + stepColumn >= _zoneColumns) {
      stepColumn = -stepColumn;
    }
    if (row + stepRow < 0 || row + stepRow >= _zoneRows) stepRow = -stepRow;
    final rows = [row, row + stepRow]..sort();
    final columns = [column, column + stepColumn]..sort();
    return [
      for (final r in rows)
        for (final c in columns) r << 4 | c,
    ];
  }

  // Records until the end or a 0: zone snapshots (tiles), resource updates, march lines (skipped)
  static MapTilesReceived info(Uint8List payload) {
    final r = ByteReader(payload);
    var at = 0;
    var pointSize = _defaultPointSize;
    var lineSize = _defaultLineSize;
    final tiles = <MapTile>[];
    final updates = <MapTile>[];
    while (at < r.length) {
      final kind = r.u8(at);
      at += 1;
      if (kind == 0) break;
      switch (kind) {
        case _zoneNone:
          at += 2;
        case _zonePart || _zoneLast:
          final head = r.u16(at);
          at += 2;
          final zones = head >> 12;
          final tileCount = (head >> 6) & 0x3F;
          final lineCount = head & 0x3F;
          at += zones * 10; // u16 zone, u64 version
          if (zones > 0) {
            final point = r.u8(at);
            final line = r.u8(at + 1);
            at += 2;
            if (point >= 41 && point <= 128) pointSize = point;
            if (line >= 50 && line <= 128) lineSize = line;
          }
          for (var i = 0; i < tileCount; i++) {
            tiles.add(_tile(r, at, pointSize));
            at += pointSize;
          }
          at += lineCount * lineSize;
        case _pointResource || _lineAdd:
          at += 8; // zone version
          final size = r.u16(at);
          at += 2;
          if (kind == _pointResource) updates.add(_update(r, at));
          r.u8(at + size - 1); // the whole record is there
          at += size;
        case _lineDel:
          at += 8 + 6;
        case _lineBegin:
          at += 8 + 6 + 16;
        default:
          throw ProtocolException('MAPINFO_PLUS record kind $kind not decoded');
      }
    }
    return MapTilesReceived(tiles: tiles, updates: updates);
  }

  static MapTile _tile(ByteReader r, int at, int size) {
    if (size < _pointHead + _gather + _snapshotResource) {
      throw ProtocolException(
        'map point size $size too small for a resource tile',
      );
    }
    r.u8(at + size - 1); // the whole record is there
    final zone = r.u16(at);
    final point = r.u8(at + 2);
    final kind = r.u8(at + 3);
    if (!resourceKinds.contains(kind)) {
      return MapTile(zone: zone, point: point, kind: kind);
    }
    final res = at + _pointHead + _gather;
    return MapTile(
      zone: zone,
      point: point,
      kind: kind,
      level: r.u8(res),
      left: r.u32(res + 1),
      gatherer: r.fixedString(at + _pointHead, 13),
      gathererTag: r.fixedString(at + _pointHead + 13, 3),
    );
  }

  // u16 zone, u8 point, the gatherer (18 B), u32 count, f32, u64: no kind, no level
  static MapTile _update(ByteReader r, int at) {
    r.u8(at + 3 + _gather + _updateResource - 1);
    return MapTile(
      zone: r.u16(at),
      point: r.u8(at + 2),
      kind: 0,
      left: r.u32(at + 3 + _gather),
      gatherer: r.fixedString(at + 3, 13),
      gathererTag: r.fixedString(at + 16, 3),
    );
  }
}
