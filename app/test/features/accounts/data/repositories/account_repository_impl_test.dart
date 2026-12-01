import 'dart:io';

import 'package:app/core/error/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/accounts/data/datasources/account_file_source.dart';
import 'package:app/features/accounts/data/datasources/recording_source.dart';
import 'package:app/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:app/features/accounts/domain/entities/account.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/role_info_bytes.dart';

void main() {
  late Directory root;
  late Directory accounts;
  late Directory captures;

  AccountRepositoryImpl repository() => AccountRepositoryImpl(
    AccountFileSource(accounts),
    RecordingSource(captures),
  );

  void writeAccount(int userId) =>
      File('${accounts.path}/$userId.json')
          .writeAsStringSync('{"user_id": $userId, "udid": "x"}');

  void writeRecording(String relativePath, List<String> lines) {
    final file = File('${captures.path}/$relativePath')
      ..createSync(recursive: true);
    file.writeAsStringSync('${lines.join('\n')}\n');
  }

  String roleLine(int userId, String name, {int level = 25}) =>
      '0.100\t1008\t${toHex(roleInfoBytes(userId: userId, name: name, level: level))}';

  setUp(() {
    root = Directory.systemTemp.createTempSync('accounts_test');
    accounts = Directory('${root.path}/local/accounts')
      ..createSync(recursive: true);
    captures = Directory('${root.path}/captures')..createSync();
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('each account gets the ROLEINFO of its newest recording', () async {
    writeAccount(11);
    writeAccount(22);
    writeRecording('live_20261129_085305.tsv', [
      '0.000\t1025\t00',
      roleLine(11, 'Cũ', level: 20),
    ]);
    writeRecording('game_20261130_182545/recv.tsv', [
      roleLine(11, 'Mới', level: 21),
      roleLine(22, 'Phụ'),
    ]);

    final result = await repository().loadAccounts();

    final list = (result as Ok<List<Account>>).value;
    expect([for (final a in list) a.userId], [11, 22]);
    expect(list[0].lord?.name, 'Mới');
    expect(list[0].lord?.level, 21);
    expect(list[0].recordedAt, DateTime(2026, 11, 30, 18, 25, 45));
    expect(list[1].lord?.name, 'Phụ');
  });

  test('a later relogin in the same file wins', () async {
    writeAccount(11);
    writeRecording('live_20261201_071235.tsv', [
      roleLine(11, 'A', level: 1),
      roleLine(11, 'A', level: 2),
    ]);

    final list =
        ((await repository().loadAccounts()) as Ok<List<Account>>).value;

    expect(list.single.lord?.level, 2);
  });

  test('an account never recorded has no lord', () async {
    writeAccount(33);

    final list =
        ((await repository().loadAccounts()) as Ok<List<Account>>).value;

    expect(list.single.lord, isNull);
    expect(list.single.maskedId, '33');
  });

  test(
    'broken account file: ConfigFailure naming the file, not its content',
    () async {
      File('${accounts.path}/9.json').writeAsStringSync('{"udid": "secret"}');

      final result = await repository().loadAccounts();

      final failure = (result as Err<List<Account>>).failure;
      expect(failure, isA<ConfigFailure>());
      expect(failure.message, contains('9.json'));
      expect(failure.message, isNot(contains('secret')));
    },
  );

  test('no local/accounts folder: ConfigFailure', () async {
    accounts.deleteSync(recursive: true);

    expect((await repository().loadAccounts()), isA<Err<List<Account>>>());
  });
}
