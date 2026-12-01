import 'dart:developer' as developer;

import '../../../../core/error/exceptions.dart';
import '../../../../core/tables/game_tables.dart';
import '../../../role/data/models/role_info_model.dart';
import '../../../session/domain/entities/session_event.dart';
import '../../domain/entities/account_change.dart';
import '../../domain/repositories/account_state_repository.dart';
import '../models/account_packets.dart';
import '../models/army_packets.dart';
import '../models/growth_packets.dart';
import '../models/map_packets.dart';
import '../models/social_packets.dart';
import '../models/world_packets.dart';

class AccountStateRepositoryImpl implements AccountStateRepository {
  final GameTables tables;

  const AccountStateRepositoryImpl(this.tables);

  @override
  AccountChange? read(ServerPacket packet) {
    final payload = packet.payload;
    try {
      return switch (packet.opcode) {
        AccountPackets.resourcesOpcode => AccountPackets.resources(payload),
        AccountPackets.resourceUpdateOpcode => AccountPackets.resourceUpdate(
          payload,
        ),
        AccountPackets.petResourceOpcode => AccountPackets.petResource(payload),
        RoleInfoModel.opcode => AccountPackets.role(payload, tables),
        AccountPackets.roleUpdateOpcode => AccountPackets.roleUpdate(payload),
        AccountPackets.buffsOpcode => AccountPackets.buffs(payload, tables),
        AccountPackets.buffEndedOpcode => AccountPackets.buffEnded(payload),
        AccountPackets.buildingsOpcode => AccountPackets.buildings(payload),
        AccountPackets.buildQueuesOpcode => AccountPackets.buildQueues(payload),
        AccountPackets.itemsOpcode => AccountPackets.bagPart(payload),
        AccountPackets.updateItemOpcode => AccountPackets.updateItem(payload),
        AccountPackets.useItemOpcode => AccountPackets.useItem(payload, tables),
        ArmyPackets.soldiersOpcode => ArmyPackets.soldiers(payload),
        ArmyPackets.trainingOpcode => ArmyPackets.training(payload),
        ArmyPackets.hospitalOpcode => ArmyPackets.hospital(payload),
        ArmyPackets.wallOpcode => ArmyPackets.wall(payload),
        ArmyPackets.trapsOpcode => ArmyPackets.traps(payload),
        ArmyPackets.trapRepairOpcode => ArmyPackets.trapRepair(payload),
        ArmyPackets.shelterOpcode => ArmyPackets.shelter(payload),
        GrowthPackets.researchOpcode => GrowthPackets.research(payload),
        GrowthPackets.talentsOpcode => GrowthPackets.talents(payload),
        GrowthPackets.heroesOpcode => GrowthPackets.heroes(payload),
        GrowthPackets.defendersOpcode => GrowthPackets.defenders(payload),
        WorldPackets.marchListOpcode => WorldPackets.marchList(payload),
        WorldPackets.marchReplyOpcode => WorldPackets.marchReply(payload),
        WorldPackets.marchReturnOpcode => WorldPackets.marchReturn(payload),
        WorldPackets.marchHomeOpcode => WorldPackets.marchHome(payload),
        WorldPackets.prisonersOpcode => WorldPackets.prisoners(payload),
        WorldPackets.executedOpcode => WorldPackets.executed(payload),
        WorldPackets.watchAddOpcode => WorldPackets.watchAdd(payload),
        WorldPackets.watchDelOpcode => WorldPackets.watchDel(payload),
        WorldPackets.reportMetaOpcode => WorldPackets.reportMeta(payload),
        WorldPackets.scoutReportOpcode => WorldPackets.scoutReport(payload),
        WorldPackets.combatReportOpcode => WorldPackets.combatReport(payload),
        WorldPackets.monsterReportOpcode => WorldPackets.monsterReport(payload),
        SocialPackets.mailMetaOpcode => SocialPackets.mailMeta(payload),
        SocialPackets.noticeMetaOpcode => SocialPackets.noticeMeta(payload),
        SocialPackets.mailInfoOpcode => SocialPackets.mail(payload),
        SocialPackets.noticeInfoOpcode => SocialPackets.notice(payload),
        SocialPackets.guildIdOpcode => SocialPackets.guildId(payload),
        SocialPackets.guildMainOpcode => SocialPackets.guildMain(payload),
        SocialPackets.guildMembersOpcode => SocialPackets.guildMembers(payload),
        SocialPackets.guildHelpsOpcode => SocialPackets.guildHelps(payload),
        SocialPackets.cryptOpcode => SocialPackets.crypt(payload),
        AccountPackets.shieldLogOpcode => AccountPackets.shieldLog(
          payload,
          tables,
        ),
        AccountPackets.beingAttackedOpcode => const CastleAttacked(),
        AccountPackets.huntOpcode => AccountPackets.hunted(payload),
        AccountPackets.moonstoneOpcode => AccountPackets.moonstone(payload),
        AccountPackets.manaOpcode => AccountPackets.mana(payload),
        MapPackets.infoOpcode => MapPackets.info(payload),
        _ => null,
      };
    } on ProtocolException catch (e) {
      // A packet that does not decode costs its numbers, not the session
      developer.log(
        'opcode ${packet.opcode} did not decode',
        name: 'account',
        error: e,
      );
      return null;
    }
  }
}
