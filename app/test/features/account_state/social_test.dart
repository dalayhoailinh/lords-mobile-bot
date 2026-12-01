import 'dart:typed_data';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/data/models/social_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/social.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> le(int value, int size) => [
  for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
];

List<int> text(String value, int size) {
  final bytes = value.codeUnits;
  return [...bytes, ...List<int>.filled(size - bytes.length, 0)];
}

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

void main() {
  const repository = AccountStateRepositoryImpl(GameTables());

  AccountChange? read(int opcode, List<int> payload) =>
      repository.read(ServerPacket(opcode, Uint8List.fromList(payload)));

  test('MAILMETA and NOTICEMETA: id and the read bit', () {
    final payload = [2, ...le(7, 4), 1, ...le(8, 4), 0];
    expect(
      (read(SocialPackets.mailMetaOpcode, payload) as MailMetaLoaded).mails,
      const [MailMeta(id: 7, isRead: true), MailMeta(id: 8, isRead: false)],
    );
    expect(
      (read(SocialPackets.noticeMetaOpcode, [0]) as NoticeMetaLoaded).notices,
      isEmpty,
    );
  });

  test('MAILINFO: title after the attachments, system mail has no sender', () {
    final payload = [
      ...le(55, 4), 0, ...le(1000, 8), 2, ...le(0, 4),
      ...le(0, 2), ...le(0, 2), ...text('', 3), ...text('', 13),
      0, // extra flag
      5, // title length
      ...le(9, 2), // content length
      1, // one attachment
      ...le(1000, 2), ...le(33, 2), 53,
      ...'Hello'.codeUnits,
      ...'ContentXX'.codeUnits,
    ];
    final mail =
        (read(SocialPackets.mailInfoOpcode, payload) as MailReceived).mail;

    expect(mail.id, 55);
    expect(mail.title, 'Hello');
    expect(mail.sender, '');
    expect(mail.at, at(1000));
  });

  test('ALLIANCE_INFO: guild id and coins; 0 means no guild', () {
    final change = read(SocialPackets.guildIdOpcode, [
      ...le(1234567, 4),
      0,
      0,
      ...le(5000000, 4),
    ]);
    expect((change as GuildIdLoaded).id, 1234567);
    expect(change.coins, 5000000);

    final none = read(SocialPackets.guildIdOpcode, le(0, 4));
    expect((none as GuildIdLoaded).id, 0);
    expect(none.coins, isNull);
  });

  test('guild main info, members and help requests', () {
    final main = [
      ...le(1234567, 4),
      1,
      ...text('Leader', 13),
      ...le(150000000, 8),
      ...text('TAG', 3),
      ...text('Ten bang', 20),
      ...text('', 20),
      ...List<int>.filled(900, 0),
      ...le(5, 2),
      9,
    ];
    final guild =
        (read(SocialPackets.guildMainOpcode, main) as GuildMainLoaded).guild;
    expect(
      (guild.name, guild.tag, guild.leader),
      ('Ten bang', 'TAG', 'Leader'),
    );
    expect((guild.power, guild.memberCount), (150000000, 9));

    List<int> member(String name, int rank, int power) => [
      ...le(1, 8),
      ...le(0, 2),
      ...text(name, 13),
      rank,
      ...le(power, 8),
      ...le(3, 8),
      ...le(0, 8),
      0,
    ];
    final members = read(SocialPackets.guildMembersOpcode, [
      0,
      0,
      2,
      ...member('A', 5, 100),
      ...member('B', 1, 50),
    ]) as GuildMembersLoaded;
    expect(members.members.map((m) => (m.name, m.rank, m.power)), [
      ('A', 5, 100),
      ('B', 1, 50),
    ]);
    expect(
      read(SocialPackets.guildMembersOpcode, [1, 0, 0]),
      isNull,
      reason: 'a refused page changes nothing',
    );

    final helps = read(SocialPackets.guildHelpsOpcode, [
      0,
      1,
      ...le(1, 4),
      ...le(0, 2),
      3,
      ...text('Giup', 13),
      1,
      ...le(2, 2),
      25,
      4,
      30,
    ]) as GuildHelpsLoaded;
    expect(helps.helps.single.player, 'Giup');
    expect(
      (
        helps.helps.single.kind,
        helps.helps.single.level,
        helps.helps.single.helpMax,
      ),
      (1, 25, 30),
    );
  });

  test('RESP_CRYPT: gems, deposit time, kind', () {
    final change = read(SocialPackets.cryptOpcode, [
      9,
      ...le(20000, 2),
      ...le(1000, 8),
      3,
    ]);
    final crypt = (change as CryptLoaded).crypt;
    expect(crypt.gems, 20000);
    expect(crypt.depositedAt, at(1000));
    expect(crypt.kind, 3);
  });

  test('the state keeps each part apart', () {
    var state = const AccountState();
    state = state.apply(const GuildIdLoaded(id: 5, coins: 10));
    state = state.apply(const MailMetaLoaded([MailMeta(id: 1, isRead: false)]));
    expect(state.social.guildId, 5);
    expect(state.social.guildCoins, 10);
    expect(state.social.mails, hasLength(1));
    expect(state.social.notices, isNull);
  });
}
