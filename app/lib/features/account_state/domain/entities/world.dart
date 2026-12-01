import 'package:equatable/equatable.dart';

// A march on the map
class March extends Equatable {
  final int slot;
  final int kind;
  final int troops; // all tiers
  final int zone; // target tile
  final int point;
  final DateTime endsAt;

  const March({
    required this.slot,
    required this.kind,
    required this.troops,
    required this.zone,
    required this.point,
    required this.endsAt,
  });

  March copyWith({int? kind, DateTime? endsAt}) => March(
    slot: slot,
    kind: kind ?? this.kind,
    troops: troops,
    zone: zone,
    point: point,
    endsAt: endsAt ?? this.endsAt,
  );

  @override
  List<Object?> get props => [slot, kind, troops, zone, point, endsAt];
}

// An enemy march heading for the castle, seen from the watch tower
class WatchLine extends Equatable {
  final int lineId;
  final int kind; // 8 scout, 5 attack
  final DateTime arrivesAt;

  const WatchLine({
    required this.lineId,
    required this.kind,
    required this.arrivesAt,
  });

  @override
  List<Object?> get props => [lineId, kind, arrivesAt];
}

class Prison extends Equatable {
  final int prisoners;
  final int highestLevel;

  const Prison({required this.prisoners, required this.highestLevel});

  @override
  List<Object?> get props => [prisoners, highestLevel];
}

// REPORTMETA: what the report box holds
class ReportMeta extends Equatable {
  final int id;
  final bool isRead;
  final int kind; // CombatCollectReport

  const ReportMeta({
    required this.id,
    required this.isRead,
    required this.kind,
  });

  @override
  List<Object?> get props => [id, isRead, kind];
}

enum ReportKind { scout, combat, monster }

// A report the server pushed while connected
class ReportSummary extends Equatable {
  final ReportKind kind;
  final int id;
  final DateTime at;
  final int zone;
  final int point;
  final String lord; // scouted lord / attacker; empty for a monster
  final String? defender; // combat only
  final int? result; // combat and monster result codes
  final int? monsterId;
  final int? monsterLevel;

  const ReportSummary({
    required this.kind,
    required this.id,
    required this.at,
    required this.zone,
    required this.point,
    this.lord = '',
    this.defender,
    this.result,
    this.monsterId,
    this.monsterLevel,
  });

  @override
  List<Object?> get props => [
    kind,
    id,
    at,
    zone,
    point,
    lord,
    defender,
    result,
    monsterId,
    monsterLevel,
  ];
}

// A tile seen by a map scan; resource tiles carry level, what is left and who gathers
class MapTile extends Equatable {
  final int zone;
  final int point;
  final int
  kind; // tile kind; 0 on an update (the kind comes with the snapshot)
  final int? level;
  final int? left;
  final String gatherer; // '' when nobody gathers
  final String gathererTag;

  const MapTile({
    required this.zone,
    required this.point,
    required this.kind,
    this.level,
    this.left,
    this.gatherer = '',
    this.gathererTag = '',
  });

  MapTile withGather(MapTile update) => MapTile(
    zone: zone,
    point: point,
    kind: kind,
    level: level,
    left: update.left,
    gatherer: update.gatherer,
    gathererTag: update.gathererTag,
  );

  @override
  List<Object?> get props => [
    zone,
    point,
    kind,
    level,
    left,
    gatherer,
    gathererTag,
  ];
}

// Everything under the Map and Reports tabs; null until that packet arrives
class MapState extends Equatable {
  final List<March>? marches;
  final Prison? prison;
  final DateTime? executedUntil; // the lord was executed; when he is back
  final List<WatchLine> watchLines;
  final List<ReportMeta>? reportMeta;
  final List<ReportSummary> reports; // newest first
  final int attacks; // BEINGATTACK packets this session
  final Map<(int, int), MapTile> tiles; // (zone, point) -> tile, from map scans

  const MapState({
    this.marches,
    this.prison,
    this.executedUntil,
    this.watchLines = const [],
    this.reportMeta,
    this.reports = const [],
    this.attacks = 0,
    this.tiles = const {},
  });

  MapState copyWith({
    List<March>? marches,
    Prison? prison,
    DateTime? executedUntil,
    List<WatchLine>? watchLines,
    List<ReportMeta>? reportMeta,
    List<ReportSummary>? reports,
    int? attacks,
    Map<(int, int), MapTile>? tiles,
  }) => MapState(
    marches: marches ?? this.marches,
    prison: prison ?? this.prison,
    executedUntil: executedUntil ?? this.executedUntil,
    watchLines: watchLines ?? this.watchLines,
    reportMeta: reportMeta ?? this.reportMeta,
    reports: reports ?? this.reports,
    attacks: attacks ?? this.attacks,
    tiles: tiles ?? this.tiles,
  );

  @override
  List<Object?> get props => [
    marches,
    prison,
    executedUntil,
    watchLines,
    reportMeta,
    reports,
    attacks,
    tiles,
  ];
}
