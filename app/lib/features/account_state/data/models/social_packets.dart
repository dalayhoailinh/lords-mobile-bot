import 'dart:typed_data';

import '../../../../core/wire/byte_reader.dart';
import '../../domain/entities/account_change.dart';
import '../../domain/entities/social.dart';

// Mail, guild and treasury
abstract final class SocialPackets {
  static const mailMetaOpcode = 0xD49;
  static const noticeMetaOpcode = 0xD4C;
  static const mailInfoOpcode = 0xD4E;
  static const noticeInfoOpcode = 0xD6F;
  static const guildIdOpcode = 0xAF1;
  static const guildMainOpcode = 0xAF2;
  static const guildMembersOpcode = 0xB06;
  static const guildHelpsOpcode = 0xB23;
  static const cryptOpcode = 0x1069;

  static const _resultOk = 0;
  static const _metaEntry = 5; // u32 id, u8 flags (bit 1 = read)
  static const _mailFixed = 43; // up to and including the attachment count
  static const _attachmentSize = 5;
  static const _memberSize = 49;
  static const _helpSize = 26;

  // u8 count, then u32 id + u8 flags
  static List<MailMeta> _meta(Uint8List payload) {
    final r = ByteReader(payload);
    return [
      for (var i = 0; i < r.u8(0); i++)
        MailMeta(
          id: r.u32(1 + i * _metaEntry),
          isRead: r.u8(5 + i * _metaEntry) & 1 != 0,
        ),
    ];
  }

  static MailMetaLoaded mailMeta(Uint8List payload) =>
      MailMetaLoaded(_meta(payload));

  static NoticeMetaLoaded noticeMeta(Uint8List payload) =>
      NoticeMetaLoaded(_meta(payload));

  // u32 id, u8 flag, i64 time, u8 type, u32 reply, u16 head, u16 kingdom, tag 3, name 13,
  // u8 extra, u8 title length, u16 content length, u8 attachments, 5 B each, title, content
  static MailReceived mail(Uint8List payload) {
    final r = ByteReader(payload);
    final titleLength = r.u8(39);
    final contentLength = r.u16(40);
    final titleAt = _mailFixed + r.u8(42) * _attachmentSize;
    return MailReceived(
      MailSummary(
        id: r.u32(0),
        at: DateTime.fromMillisecondsSinceEpoch(
          r.i64(5) * Duration.millisecondsPerSecond,
        ),
        sender: r.fixedString(25, 13),
        title: r.fixedString(titleAt, titleLength),
        content: r.fixedString(titleAt + titleLength, contentLength),
      ),
    );
  }

  // u32 id, u8 flag (bit 1 read), i64 time, u8 kind, u32 body length, then the body
  static NoticeReceived notice(Uint8List payload) {
    final r = ByteReader(payload);
    return NoticeReceived(
      NoticeSummary(
        id: r.u32(0),
        isRead: r.u8(4) & 1 != 0,
        at: DateTime.fromMillisecondsSinceEpoch(
          r.i64(5) * Duration.millisecondsPerSecond,
        ),
        kind: r.u8(13),
      ),
    );
  }

  // u32 guild id (0 = none), u8, u8, u32 guild coins
  static GuildIdLoaded guildId(Uint8List payload) {
    final r = ByteReader(payload);
    return GuildIdLoaded(id: r.u32(0), coins: r.has(6, 4) ? r.u32(6) : null);
  }

  // u32 id, u8 language, leader 13, u64 power, tag 3, name 20, 20, notice 900, u16 emblem, u8 members
  static GuildMainLoaded guildMain(Uint8List payload) {
    final r = ByteReader(payload);
    return GuildMainLoaded(
      GuildMain(
        leader: r.fixedString(5, 13),
        power: r.u64(18),
        tag: r.fixedString(26, 3),
        name: r.fixedString(29, 20),
        memberCount: r.u8(971),
      ),
    );
  }

  // u8 result, u8 page flag, u8 count, then 49 B per member
  static AccountChange? guildMembers(Uint8List payload) {
    final r = ByteReader(payload);
    if (r.u8(0) != _resultOk) return null;
    return GuildMembersLoaded([
      for (var i = 0; i < r.u8(2); i++) _member(r, 3 + i * _memberSize),
    ]);
  }

  // i64 user id, u16 head, name 13, u8 rank, u64 power, u64 kills, i64 logout, u8 whitelist
  static GuildMember _member(ByteReader r, int at) => GuildMember(
    name: r.fixedString(at + 10, 13),
    rank: r.u8(at + 23),
    power: r.u64(at + 24),
    kills: r.u64(at + 32),
  );

  // u8 result, u8 count, then 26 B per request
  static GuildHelpsLoaded guildHelps(Uint8List payload) {
    final r = ByteReader(payload);
    return GuildHelpsLoaded([
      for (var i = 0; i < r.u8(1); i++) _help(r, 2 + i * _helpSize),
    ]);
  }

  // u32 serial, u16 head, u8 rank, name 13, u8 kind, u16 event, u8 level, u8 helped, u8 max
  static HelpRequest _help(ByteReader r, int at) => HelpRequest(
    player: r.fixedString(at + 7, 13),
    kind: r.u8(at + 20),
    eventId: r.u16(at + 21),
    level: r.u8(at + 23),
    helped: r.u8(at + 24),
    helpMax: r.u8(at + 25),
  );

  // u8, u16 gems, i64 time of deposit, u8 kind
  static CryptLoaded crypt(Uint8List payload) {
    final r = ByteReader(payload);
    final at = r.i64(3);
    return CryptLoaded(
      Crypt(
        gems: r.u16(1),
        depositedAt: at > 0
            ? DateTime.fromMillisecondsSinceEpoch(
                at * Duration.millisecondsPerSecond,
              )
            : null,
        kind: r.u8(11),
      ),
    );
  }
}
