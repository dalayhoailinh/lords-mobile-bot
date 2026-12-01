import 'dart:typed_data';

import '../../../../core/wire/byte_writer.dart';

// Requests that only read: the bodies of mails, notices, reports, and the guild's member list.
// They change nothing on the account (the game itself sends them when its mail box opens).
abstract final class ReadRequests {
  static const mailInfoOpcode = 0xD4D;
  static const reportInfoOpcode = 0xD58;
  static const noticeInfoOpcode = 0xD6E;
  static const allianceMembersOpcode = 0xB05;
  // The count is one byte; a few at a time like the bot
  static const maxIds = 10;

  // u8 count + count x u32 id (the same shape for all three)
  static Uint8List ids(List<int> ids) {
    final w = ByteWriter()..u8(ids.length);
    for (final id in ids) {
      w.u32(id);
    }
    return w.toBytes();
  }

  // The newest first: META lists ids in no promised order, a bigger id is a later mail
  static List<int> newest(Iterable<int> ids, [int count = maxIds]) =>
      (ids.toList()..sort((a, b) => b.compareTo(a))).take(count).toList();

  static Uint8List allianceMembers() => Uint8List(0);
}
