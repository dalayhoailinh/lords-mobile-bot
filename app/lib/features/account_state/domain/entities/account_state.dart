import 'package:equatable/equatable.dart';

import 'account_change.dart';
import 'army.dart';
import 'hero.dart';
import 'research.dart';
import 'social.dart';
import 'world.dart';

// Same order as the game's ResourceType, then the pet resource
enum ResourceKind { food, stone, wood, ore, gold, anima }

class Resource extends Equatable {
  final int stock;
  final int perHour; // below 0 when troops eat more food than farms make

  const Resource({required this.stock, required this.perHour});

  @override
  List<Object?> get props => [stock, perHour];
}

enum BuffKind { shield, antiScout, other }

class Buff extends Equatable {
  final int buffId;
  final int itemId;
  final BuffKind kind;
  final String? name; // the item's name, null when not in the table
  final DateTime endsAt;

  const Buff({
    required this.buffId,
    required this.itemId,
    required this.kind,
    required this.endsAt,
    this.name,
  });

  @override
  List<Object?> get props => [buffId, itemId, kind, name, endsAt];
}

// Hunting energy: the points at the last
// recovery, plus one point per msPerPoint since. The cap (15000 + attribute 118) is not sent.
class Energy extends Equatable {
  final int points;
  final DateTime recoveredAt;
  final int msPerPoint;

  const Energy({
    required this.points,
    required this.recoveredAt,
    required this.msPerPoint,
  });

  int at(DateTime now) {
    final elapsed = now.difference(recoveredAt).inMilliseconds;
    return elapsed <= 0 ? points : points + elapsed ~/ msPerPoint;
  }

  @override
  List<Object?> get props => [points, recoveredAt, msPerPoint];
}

// Resources the app keeps but does not show yet: Đá Trăng, Vũ Trang Ánh Sáng, Mana
class OtherResources extends Equatable {
  final int? moonstone;
  final int? moonstonePerHour;
  final int? lunarGear;
  final int? mana;
  final int? manaPerHour;
  final int? manaCore;
  final int? manaSteel;

  const OtherResources({
    this.moonstone,
    this.moonstonePerHour,
    this.lunarGear,
    this.mana,
    this.manaPerHour,
    this.manaCore,
    this.manaSteel,
  });

  OtherResources withMoonstone(int stock, int perHour, int gear) =>
      OtherResources(
        moonstone: stock,
        moonstonePerHour: perHour,
        lunarGear: gear,
        mana: mana,
        manaPerHour: manaPerHour,
        manaCore: manaCore,
        manaSteel: manaSteel,
      );

  OtherResources withMana(int stock, int perHour, int core, int steel) =>
      OtherResources(
        moonstone: moonstone,
        moonstonePerHour: moonstonePerHour,
        lunarGear: lunarGear,
        mana: stock,
        manaPerHour: perHour,
        manaCore: core,
        manaSteel: steel,
      );

  @override
  List<Object?> get props => [
    moonstone,
    moonstonePerHour,
    lunarGear,
    mana,
    manaPerHour,
    manaCore,
    manaSteel,
  ];
}

// A row of the shield log: end 0 = still running
class ShieldLogEntry extends Equatable {
  final int itemId;
  final DateTime begin;
  final DateTime? end;

  const ShieldLogEntry({required this.itemId, required this.begin, this.end});

  @override
  List<Object?> get props => [itemId, begin, end];
}

// A building on the castle grid; x and y are signed
class Building extends Equatable {
  final int x;
  final int y;
  final int buildId;
  final int level;

  const Building({
    required this.x,
    required this.y,
    required this.buildId,
    required this.level,
  });

  @override
  List<Object?> get props => [x, y, buildId, level];
}

// EQueueBuildType
enum BuildQueueKind { none, construct, deconstruct, convert }

// One of the two build queues; level is the level being built to
class BuildQueue extends Equatable {
  final BuildQueueKind kind;
  final int x;
  final int y;
  final int buildId;
  final int level;
  final DateTime endsAt;
  final DateTime? rentedUntil; // second queue only

  const BuildQueue({
    required this.kind,
    required this.x,
    required this.y,
    required this.buildId,
    required this.level,
    required this.endsAt,
    this.rentedUntil,
  });

  bool get isBusy => kind != BuildQueueKind.none && buildId != 0;

  @override
  List<Object?> get props => [kind, x, y, buildId, level, endsAt, rentedUntil];
}

// Every number of one account, as the server last sent it
class AccountState extends Equatable {
  final Map<ResourceKind, Resource> resources;
  final int? gems;
  final int? power;
  final int? vipLevel;
  final int? vipPoints;
  final int? stamina;
  final List<Buff> buffs;
  final Energy? energy;
  final OtherResources other;
  final int? castleZone; // where the castle stands; a map scan starts there
  final int? castlePoint;
  final bool
  buffsKnown; // BUFFINFO arrived: an empty list means no buff, not "not read"
  final List<ShieldLogEntry>? shieldLog;
  final List<Building>? buildings; // null until BUILDINGINFO arrives
  final List<BuildQueue> buildQueues; // empty until BUILDINGEVENT arrives
  final Map<int, int>? bag; // item id -> quantity; null until ITEMINFO
  final ArmyState army;
  final ResearchState? research;
  final TalentState? talents;
  final List<OwnedHero>? heroes;
  final List<int>? defenders; // hero ids
  final MapState map;
  final SocialState social;

  const AccountState({
    this.resources = const {},
    this.gems,
    this.power,
    this.vipLevel,
    this.vipPoints,
    this.stamina,
    this.buffs = const [],
    this.energy,
    this.other = const OtherResources(),
    this.castleZone,
    this.castlePoint,
    this.buffsKnown = false,
    this.shieldLog,
    this.buildings,
    this.buildQueues = const [],
    this.bag,
    this.army = const ArmyState(),
    this.research,
    this.talents,
    this.heroes,
    this.defenders,
    this.map = const MapState(),
    this.social = const SocialState(),
  });

  bool get isEmpty => this == const AccountState();

  AccountState apply(AccountChange change) => switch (change) {
    ResourcesLoaded(:final resources) => _copy(
      resources: {...this.resources, ...resources},
    ),
    ResourceChanged(:final kind, :final resource) => _copy(
      resources: {...resources, kind: resource},
    ),
    RoleLoaded(:final energy) => _copy(
      energy: energy,
      castleZone: change.castleZone,
      castlePoint: change.castlePoint,
      gems: change.gems,
      power: change.power,
      vipLevel: change.vipLevel,
      vipPoints: change.vipPoints,
      stamina: change.stamina,
    ),
    GemsChanged(:final gems) => _copy(gems: gems),
    EnergyHunted(:final points, :final at) => switch (energy) {
      final e? => _copy(
        energy: Energy(
          points: points,
          recoveredAt: at,
          msPerPoint: e.msPerPoint,
        ),
      ),
      null => this,
    },
    MoonstoneLoaded(:final stock, :final perHour, :final gear) => _copy(
      other: other.withMoonstone(stock, perHour, gear),
    ),
    ManaLoaded(:final stock, :final perHour, :final core, :final steel) =>
      _copy(other: other.withMana(stock, perHour, core, steel)),
    PowerChanged(:final power) => _copy(power: power),
    BuffsLoaded(:final buffs) => _copy(buffs: buffs, buffsKnown: true),
    // BUFFINFO comes only at login; after a USEITEM or a broken shield the log is what the server sends
    ShieldLogLoaded(:final entries, :final running) => _copy(
      shieldLog: entries,
      buffs: [
        for (final buff in buffs)
          if (buff.kind != BuffKind.shield) buff,
        ?running,
      ],
    ),
    MapTilesReceived(:final tiles, :final updates) => _copy(
      map: map.copyWith(
        tiles: {
          ...map.tiles,
          for (final t in tiles) (t.zone, t.point): t,
          for (final u in updates)
            if (map.tiles[(u.zone, u.point)] case final known?)
              (u.zone, u.point): known.withGather(u),
        },
      ),
    ),
    CastleAttacked() => _copy(map: map.copyWith(attacks: map.attacks + 1)),
    BuffEnded(:final buffId) => _copy(
      buffs: [
        for (final buff in buffs)
          if (buff.buffId != buffId) buff,
      ],
    ),
    BuildingsLoaded(:final buildings) => _copy(buildings: buildings),
    BuildQueuesLoaded(:final queues) => _copy(buildQueues: queues),
    BagPartLoaded(:final first, :final items) => _copy(
      bag: {...(first ? const <int, int>{} : bag ?? const {}), ...items},
    ),
    ItemQuantityChanged(:final itemId, :final quantity) => _copy(
      vipPoints: change.vipPoints,
      vipLevel: change.vipLevel,
      bag: {
        for (final MapEntry(:key, :value)
            in (bag ?? const <int, int>{}).entries)
          if (key != itemId) key: value,
        if (quantity > 0) itemId: quantity,
      },
    ),
    SoldiersLoaded(:final soldiers) => _copy(
      army: army.copyWith(soldiers: soldiers),
    ),
    TrainingLoaded(:final training) => _copy(
      army: army.copyWith(training: training),
    ),
    HospitalLoaded(:final hospital) => _copy(
      army: army.copyWith(hospital: hospital),
    ),
    WallLoaded(:final wall) => _copy(army: army.copyWith(wall: wall)),
    TrapsLoaded(:final traps) => _copy(army: army.copyWith(traps: traps)),
    TrapRepairLoaded(:final damaged, :final repairing) => _copy(
      army: army.copyWith(trapsDamaged: damaged, trapsRepairing: repairing),
    ),
    ShelterLoaded(:final troops) => _copy(
      army: army.copyWith(sheltered: troops),
    ),
    ResearchLoaded(:final research) => _copy(research: research),
    TalentsLoaded(:final talents) => _copy(talents: talents),
    HeroesPartLoaded(:final first, :final heroes) => _copy(
      heroes: [if (!first) ...this.heroes ?? const <OwnedHero>[], ...heroes],
    ),
    DefendersLoaded(:final heroIds) => _copy(defenders: heroIds),
    MarchesLoaded(:final marches) => _copy(map: map.copyWith(marches: marches)),
    MarchStarted(:final march) => _copy(
      map: map.copyWith(
        marches: [
          for (final m in map.marches ?? const <March>[])
            if (m.slot != march.slot) m,
          march,
        ],
      ),
    ),
    MarchTurned(:final slot, :final kind, :final endsAt) => _copy(
      map: map.copyWith(
        marches: [
          for (final m in map.marches ?? const <March>[])
            if (m.slot == slot) m.copyWith(kind: kind, endsAt: endsAt) else m,
        ],
      ),
    ),
    MarchHome(:final slot) => _copy(
      map: map.copyWith(
        marches: [
          for (final m in map.marches ?? const <March>[])
            if (m.slot != slot) m,
        ],
      ),
    ),
    PrisonersLoaded(:final prison) => _copy(map: map.copyWith(prison: prison)),
    LordExecuted(:final until) => _copy(
      map: map.copyWith(executedUntil: until),
    ),
    WatchLineAdded(:final line) => _copy(
      map: map.copyWith(
        watchLines: [
          for (final l in map.watchLines)
            if (l.lineId != line.lineId) l,
          line,
        ],
      ),
    ),
    WatchLineRemoved(:final lineId) => _copy(
      map: map.copyWith(
        watchLines: [
          for (final l in map.watchLines)
            if (l.lineId != lineId) l,
        ],
      ),
    ),
    ReportMetaLoaded(:final reports) => _copy(
      map: map.copyWith(reportMeta: reports),
    ),
    ReportReceived(:final report) => _copy(
      map: map.copyWith(
        reports: [
          report,
          for (final r in map.reports)
            if (r.id != report.id) r,
        ],
      ),
    ),
    MailMetaLoaded(:final mails) => _copy(
      social: social.copyWith(mails: mails),
    ),
    NoticeMetaLoaded(:final notices) => _copy(
      social: social.copyWith(notices: notices),
    ),
    MailReceived(:final mail) => _copy(
      social: social.copyWith(
        received: [
          mail,
          for (final m in social.received)
            if (m.id != mail.id) m,
        ],
      ),
    ),
    NoticeReceived(:final notice) => _copy(
      social: social.copyWith(
        noticesReceived: [
          notice,
          for (final n in social.noticesReceived)
            if (n.id != notice.id) n,
        ],
      ),
    ),
    GuildIdLoaded(:final id, :final coins) => _copy(
      social: social.copyWith(guildId: id, guildCoins: coins),
    ),
    GuildMainLoaded(:final guild) => _copy(
      social: social.copyWith(guild: guild),
    ),
    GuildMembersLoaded(:final members) => _copy(
      social: social.copyWith(members: members),
    ),
    GuildHelpsLoaded(:final helps) => _copy(
      social: social.copyWith(helps: helps),
    ),
    CryptLoaded(:final crypt) => _copy(social: social.copyWith(crypt: crypt)),
  };

  // Null keeps the current value
  AccountState _copy({
    Map<ResourceKind, Resource>? resources,
    int? gems,
    int? power,
    int? vipLevel,
    int? vipPoints,
    int? stamina,
    List<Buff>? buffs,
    Energy? energy,
    OtherResources? other,
    int? castleZone,
    int? castlePoint,
    bool? buffsKnown,
    List<ShieldLogEntry>? shieldLog,
    List<Building>? buildings,
    List<BuildQueue>? buildQueues,
    Map<int, int>? bag,
    ArmyState? army,
    ResearchState? research,
    TalentState? talents,
    List<OwnedHero>? heroes,
    List<int>? defenders,
    MapState? map,
    SocialState? social,
  }) => AccountState(
    resources: resources ?? this.resources,
    gems: gems ?? this.gems,
    power: power ?? this.power,
    vipLevel: vipLevel ?? this.vipLevel,
    vipPoints: vipPoints ?? this.vipPoints,
    stamina: stamina ?? this.stamina,
    buffs: buffs ?? this.buffs,
    energy: energy ?? this.energy,
    other: other ?? this.other,
    castleZone: castleZone ?? this.castleZone,
    castlePoint: castlePoint ?? this.castlePoint,
    buffsKnown: buffsKnown ?? this.buffsKnown,
    shieldLog: shieldLog ?? this.shieldLog,
    buildings: buildings ?? this.buildings,
    buildQueues: buildQueues ?? this.buildQueues,
    bag: bag ?? this.bag,
    army: army ?? this.army,
    research: research ?? this.research,
    talents: talents ?? this.talents,
    heroes: heroes ?? this.heroes,
    defenders: defenders ?? this.defenders,
    map: map ?? this.map,
    social: social ?? this.social,
  );

  @override
  List<Object?> get props => [
    resources,
    gems,
    power,
    vipLevel,
    vipPoints,
    stamina,
    buffs,
    buffsKnown,
    energy,
    other,
    castleZone,
    castlePoint,
    shieldLog,
    buildings,
    buildQueues,
    bag,
    army,
    research,
    talents,
    heroes,
    defenders,
    map,
    social,
  ];
}
