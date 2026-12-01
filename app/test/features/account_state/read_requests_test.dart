import 'dart:typed_data';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/account_state/data/models/read_requests.dart';
import 'package:app/features/account_state/data/models/social_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> le(int value, int size) => [
  for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
];

void main() {
  const repository = AccountStateRepositoryImpl(GameTables());

  AccountChange? read(int opcode, List<int> payload) =>
      repository.read(ServerPacket(opcode, Uint8List.fromList(payload)));

  test('the id list: u8 count, then each id as u32', () {
    expect(
      ReadRequests.ids([7, 0x01020304]),
      hexToBytes('02 07000000 04030201'),
    );
    expect(ReadRequests.allianceMembers(), isEmpty);
  });

  test('newest first, at most 10', () {
    expect(ReadRequests.newest([3, 9, 1, 12]), [12, 9, 3, 1]);
    expect(ReadRequests.newest(List.generate(30, (i) => i)), hasLength(10));
  });

  test('MAILINFO keeps the content after the title', () {
    final change = read(SocialPackets.mailInfoOpcode, [
      ...le(55, 4),
      0,
      ...le(1000, 8),
      2,
      ...le(0, 4),
      ...le(0, 2),
      ...le(0, 2),
      0,
      0,
      0,
      ...List.filled(13, 0),
      0,
      5,
      ...le(9, 2),
      0,
      ...'Hello'.codeUnits,
      ...'ContentXX'.codeUnits,
    ]);
    expect((change as MailReceived).mail.content, 'ContentXX');
  });

  test('NOTICEINFO head: id, read bit, time, kind', () {
    final change = read(SocialPackets.noticeInfoOpcode, [
      ...le(77, 4),
      1,
      ...le(1000, 8),
      157,
      ...le(3, 4),
      1,
      2,
      3,
    ]);
    final notice = (change as NoticeReceived).notice;
    expect((notice.id, notice.kind, notice.isRead), (77, 157, true));
  });

  test('notice kind names drop the enum prefix', () {
    const tables = GameTables(
      noticeKinds: {2: 'ENotice_JoinAlliance', 3: 'Enotice_ApplyAlliance'},
    );
    expect(AccountStateTexts.notice(tables, 2), 'JoinAlliance');
    expect(AccountStateTexts.notice(tables, 3), 'ApplyAlliance');
    expect(AccountStateTexts.notice(tables, 9), 'Loại 9');
  });
}
