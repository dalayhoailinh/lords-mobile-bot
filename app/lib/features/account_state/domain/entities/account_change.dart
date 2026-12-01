import 'account_state.dart';
import 'army.dart';
import 'hero.dart';
import 'research.dart';
import 'social.dart';
import 'world.dart';

// One packet's worth of news about the account
sealed class AccountChange {
  const AccountChange();
}

// RESOURCEINFO: all five at login
final class ResourcesLoaded extends AccountChange {
  final Map<ResourceKind, Resource> resources;

  const ResourcesLoaded(this.resources);
}

// UPDATE_RESOURCEINFO, PET_RESOURCEINFO
final class ResourceChanged extends AccountChange {
  final ResourceKind kind;
  final Resource resource;

  const ResourceChanged(this.kind, this.resource);
}

// LOGIN_ROLEINFO
final class RoleLoaded extends AccountChange {
  final int gems;
  final int stamina;
  final int? power;
  final int? vipLevel;
  final int? vipPoints;
  final Energy? energy;
  final int? castleZone;
  final int? castlePoint;

  const RoleLoaded({
    required this.gems,
    required this.stamina,
    this.power,
    this.vipLevel,
    this.vipPoints,
    this.energy,
    this.castleZone,
    this.castlePoint,
  });
}

// ROLE_UPDATEINFO kind 0xD
final class GemsChanged extends AccountChange {
  final int gems;

  const GemsChanged(this.gems);
}

// ROLE_UPDATEINFO kind 0
final class PowerChanged extends AccountChange {
  final int power;

  const PowerChanged(this.power);
}

// BUFFINFO: the whole list at login
final class BuffsLoaded extends AccountChange {
  final List<Buff> buffs;

  const BuffsLoaded(this.buffs);
}

// BUFFCOMPLETE
final class BuffEnded extends AccountChange {
  final int buffId;

  const BuffEnded(this.buffId);
}

// BUILDINGINFO: every building at login
final class BuildingsLoaded extends AccountChange {
  final List<Building> buildings;

  const BuildingsLoaded(this.buildings);
}

// BUILDINGEVENT: both queues; sent only while one is running
final class BuildQueuesLoaded extends AccountChange {
  final List<BuildQueue> queues;

  const BuildQueuesLoaded(this.queues);
}

// ITEMINFO: the bag in parts; the first part clears it
final class BagPartLoaded extends AccountChange {
  final bool first;
  final Map<int, int> items;

  const BagPartLoaded({required this.first, required this.items});
}

// UPDATEITEM, USEITEM: the new total of one item, not a delta
final class ItemQuantityChanged extends AccountChange {
  final int itemId;
  final int quantity;
  final int? vipPoints; // USEITEM of a VIP-points item: the new total
  final int? vipLevel;

  const ItemQuantityChanged(
    this.itemId,
    this.quantity, {
    this.vipPoints,
    this.vipLevel,
  });
}

// ARMYGROUPINFO_
final class SoldiersLoaded extends AccountChange {
  final SoldierGrid soldiers;

  const SoldiersLoaded(this.soldiers);
}

// TRAININGINFO_
final class TrainingLoaded extends AccountChange {
  final Training training;

  const TrainingLoaded(this.training);
}

// HOSPITAL_HOSPITALINFO
final class HospitalLoaded extends AccountChange {
  final Hospital hospital;

  const HospitalLoaded(this.hospital);
}

// WALLINFO
final class WallLoaded extends AccountChange {
  final Wall wall;

  const WallLoaded(this.wall);
}

// TRAPINFO: total traps
final class TrapsLoaded extends AccountChange {
  final int traps;

  const TrapsLoaded(this.traps);
}

// TRAPREPAIRINFO
final class TrapRepairLoaded extends AccountChange {
  final int damaged;
  final int repairing;

  const TrapRepairLoaded({required this.damaged, required this.repairing});
}

// SHELTER_DATA: troops hidden in the shelter
final class ShelterLoaded extends AccountChange {
  final int troops;

  const ShelterLoaded(this.troops);
}

// RESEARCHINFO
final class ResearchLoaded extends AccountChange {
  final ResearchState research;

  const ResearchLoaded(this.research);
}

// TALENTINFO
final class TalentsLoaded extends AccountChange {
  final TalentState talents;

  const TalentsLoaded(this.talents);
}

// HERO_SAVE: the heroes in parts; the first part clears the list
final class HeroesPartLoaded extends AccountChange {
  final bool first;
  final List<OwnedHero> heroes;

  const HeroesPartLoaded({required this.first, required this.heroes});
}

// DEF_HEROINFO: hero ids defending the castle
final class DefendersLoaded extends AccountChange {
  final List<int> heroIds;

  const DefendersLoaded(this.heroIds);
}

// MARCHEVENTDATA: every march at login
final class MarchesLoaded extends AccountChange {
  final List<March> marches;

  const MarchesLoaded(this.marches);
}

// TROOPMARCH: a new march of this account
final class MarchStarted extends AccountChange {
  final March march;

  const MarchStarted(this.march);
}

// TROOPRETURN: a march turned (heading home, gathering...)
final class MarchTurned extends AccountChange {
  final int slot;
  final int kind;
  final DateTime endsAt;

  const MarchTurned({
    required this.slot,
    required this.kind,
    required this.endsAt,
  });
}

// TROOPHOME: the march of this slot is back
final class MarchHome extends AccountChange {
  final int slot;

  const MarchHome(this.slot);
}

// PRISONER_NUM_AND_HIGHESTLEVEL
final class PrisonersLoaded extends AccountChange {
  final Prison prison;

  const PrisonersLoaded(this.prison);
}

// LORD_BEINGEXECUTED: when the lord is back
final class LordExecuted extends AccountChange {
  final DateTime until;

  const LordExecuted(this.until);
}

// UPDATEWATCHTOWER_ADDLINE
final class WatchLineAdded extends AccountChange {
  final WatchLine line;

  const WatchLineAdded(this.line);
}

// UPDATEWATCHTOWER_DELLINE
final class WatchLineRemoved extends AccountChange {
  final int lineId;

  const WatchLineRemoved(this.lineId);
}

// REPORTMETA
final class ReportMetaLoaded extends AccountChange {
  final List<ReportMeta> reports;

  const ReportMetaLoaded(this.reports);
}

// SCOUT / COMBAT / MONSTER report pushed by the server
final class ReportReceived extends AccountChange {
  final ReportSummary report;

  const ReportReceived(this.report);
}

// MAILMETA
final class MailMetaLoaded extends AccountChange {
  final List<MailMeta> mails;

  const MailMetaLoaded(this.mails);
}

// NOTICEMETA
final class NoticeMetaLoaded extends AccountChange {
  final List<MailMeta> notices;

  const NoticeMetaLoaded(this.notices);
}

// MAILINFO: a mail body the server pushed
final class MailReceived extends AccountChange {
  final MailSummary mail;

  const MailReceived(this.mail);
}

// ALLIANCE_INFO: guild id (0 = none) and guild coins
final class GuildIdLoaded extends AccountChange {
  final int id;
  final int? coins;

  const GuildIdLoaded({required this.id, this.coins});
}

// ALLIANCE_RESP_MAININFO
final class GuildMainLoaded extends AccountChange {
  final GuildMain guild;

  const GuildMainLoaded(this.guild);
}

// RESP_ALLIANCE_MEMBERINFO
final class GuildMembersLoaded extends AccountChange {
  final List<GuildMember> members;

  const GuildMembersLoaded(this.members);
}

// RESP_ALLIANCE_NEEDHELP_INFO
final class GuildHelpsLoaded extends AccountChange {
  final List<HelpRequest> helps;

  const GuildHelpsLoaded(this.helps);
}

// RESP_CRYPT
final class CryptLoaded extends AccountChange {
  final Crypt crypt;

  const CryptLoaded(this.crypt);
}

// UPDATE_SHIELD_LOG_LIST: the shield log, newest row last or first
final class ShieldLogLoaded extends AccountChange {
  final List<ShieldLogEntry> entries;
  final Buff?
  running; // the newest row as a shield buff; null = no shield runs now

  const ShieldLogLoaded(this.entries, {this.running});
}

// BEINGATTACK: the castle was just attacked (state after the battle)
final class CastleAttacked extends AccountChange {
  const CastleAttacked();
}

// RESP_SENDMONSTER: the energy left after a hunt
final class EnergyHunted extends AccountChange {
  final int points;
  final DateTime at;

  const EnergyHunted(this.points, this.at);
}

// MOONSTONEINFO: Đá Trăng and Vũ Trang Ánh Sáng
final class MoonstoneLoaded extends AccountChange {
  final int stock;
  final int perHour;
  final int gear;

  const MoonstoneLoaded({
    required this.stock,
    required this.perHour,
    required this.gear,
  });
}

// MAGIC_POWER_INFO: Quặng, Lõi, Thép Mana
final class ManaLoaded extends AccountChange {
  final int stock;
  final int perHour;
  final int core;
  final int steel;

  const ManaLoaded({
    required this.stock,
    required this.perHour,
    required this.core,
    required this.steel,
  });
}

// NOTICEINFO: the head of one notice
final class NoticeReceived extends AccountChange {
  final NoticeSummary notice;

  const NoticeReceived(this.notice);
}

// RESP_UPDATE_MAPINFO_PLUS: tiles of a scan, and changes to tiles already seen
final class MapTilesReceived extends AccountChange {
  final List<MapTile> tiles;
  final List<MapTile> updates;

  const MapTilesReceived({required this.tiles, required this.updates});
}
