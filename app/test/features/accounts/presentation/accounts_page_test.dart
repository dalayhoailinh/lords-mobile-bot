import 'dart:typed_data';
import 'dart:async';

import 'package:app/core/error/failures.dart';
import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/data/models/account_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/presentation/cubit/account_state_cubit.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/alerts/presentation/cubit/alert_cubit.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:app/features/settings/domain/repositories/settings_store.dart';
import 'package:app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:app/features/accounts/domain/entities/account.dart';
import 'package:app/features/accounts/domain/repositories/account_repository.dart';
import 'package:app/features/accounts/presentation/account_runtimes.dart';
import 'package:app/features/accounts/presentation/cubit/accounts_cubit.dart';
import 'package:app/features/logs/domain/entities/log_entry.dart';
import 'package:app/features/logs/domain/repositories/log_store.dart';
import 'package:app/features/logs/presentation/cubit/log_cubit.dart';
import 'package:app/features/accounts/presentation/pages/accounts_page.dart';
import 'package:app/features/role/data/models/role_info_model.dart';
import 'package:app/features/role/domain/entities/lord.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:app/features/session/domain/repositories/session_repository.dart';
import 'package:app/features/session/presentation/cubit/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/role_info_bytes.dart';

class _FakeRepository implements AccountRepository {
  Result<List<Account>> result;

  _FakeRepository(this.result);

  @override
  Future<Result<List<Account>>> loadAccounts() async => result;
}

// The test pushes events; cancelled counts Stop presses
class _FakeSessions implements SessionRepository {
  final controllers = <int, StreamController<SessionEvent>>{};
  var cancelled = 0;

  @override
  Stream<SessionEvent> connect(int userId) {
    final controller = StreamController<SessionEvent>(
      onCancel: () => cancelled++,
    );
    controllers[userId] = controller;
    return controller.stream;
  }

  @override
  bool send(int userId, int opcode, Uint8List params) => false;
}

class _MemorySettings implements SettingsStore {
  @override
  Future<AccountSettings> load(int userId) async => const AccountSettings();

  @override
  Future<void> save(int userId, AccountSettings settings) async {}
}

class _MemoryLogs implements LogStore {
  final lines = <LogEntry>[];

  @override
  Future<void> append(int userId, LogEntry entry) async => lines.add(entry);
}

void main() {
  const lord = Lord(
    name: 'Lãnh Chúa',
    level: 25,
    gems: 1234,
    power: 98765432,
    kingdom: 1104,
  );
  const accounts = [
    Account(userId: 580681234, lord: lord),
    Account(userId: 1383725678),
  ];

  const tables = GameTables(
    vipPoints: {11: 175000, 12: 350000, 13: 730000},
    itemNames: {1053: 'Khiên (3 ngày)'},
    shieldEffects: {1053: 1},
  );

  late _FakeSessions sessions;

  setUp(() => sessions = _FakeSessions());

  Future<AccountsCubit> pump(
    WidgetTester tester,
    Result<List<Account>> result,
  ) async {
    final cubit = AccountsCubit(_FakeRepository(result));
    await tester.binding.setSurfaceSize(const Size(1600, 800));
    await tester.pumpWidget(
      // Same order as App: the provider above MaterialApp, so pushed pages see it.
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<GameTables>.value(value: tables),
          RepositoryProvider<AccountRuntimes>.value(
            value: AccountRuntimes((id) {
              final session = SessionCubit(id, sessions);
              final numbers = AccountStateCubit(
                repository: const AccountStateRepositoryImpl(tables),
                statuses: session.stream,
                packets: session.packets,
              );
              return AccountRuntime(
                session: session,
                log: LogCubit(
                  userId: id,
                  sessions: session.stream,
                  current: session.state,
                  store: _MemoryLogs(),
                ),
                numbers: numbers,
                settings: SettingsCubit(userId: id, store: _MemorySettings()),
                alerts: AlertCubit(
                  numbers: numbers.stream,
                  current: numbers.state,
                  clock: const Stream.empty(),
                  onRaised: (_) {},
                ),
              );
            }),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider.value(value: cubit, child: const AccountsPage()),
        ),
      ),
    );
    await cubit.load();
    await tester.pump();
    return cubit;
  }

  test('cubit: loading, then the accounts', () async {
    final cubit = AccountsCubit(_FakeRepository(const Ok(accounts)));

    final emitted = expectLater(
      cubit.stream,
      emitsInOrder(const [AccountsLoading(), AccountsLoaded(accounts)]),
    );
    await cubit.load();
    await emitted;
  });

  testWidgets(
    'one card per account: masked id, numbers with commas, dash when not read',
    (tester) async {
      await pump(tester, const Ok(accounts));

      expect(find.text('2 tài khoản'), findsOneWidget);
      expect(find.textContaining('IGG …1234'), findsOneWidget);
      expect(find.text('Lãnh Chúa'), findsOneWidget);
      expect(find.text('Cấp 25 · K1104'), findsOneWidget);
      expect(find.text('98,765,432'), findsOneWidget);
      expect(find.textContaining('IGG …5678'), findsOneWidget);
      expect(find.text('Chưa có dữ liệu'), findsOneWidget);
      expect(find.text('—'), findsNWidgets(2));
      expect(find.text('Đã dừng'), findsNWidgets(2));
    },
  );

  testWidgets(
    'Start: badge follows the session, live lord replaces the recorded one, Stop cancels',
    (tester) async {
      await pump(tester, const Ok(accounts));

      await tester.tap(find.text('Khởi động').last);
      await tester.pump();
      final live = sessions.controllers[1383725678];
      expect(live, isNotNull);

      live?.add(const StatusChanged(SessionConnecting(LoginStep.gameServer)));
      await tester.pump();
      expect(find.text('Đang nối'), findsOneWidget);

      live?.add(
        StatusChanged(
          SessionInGame(
            since: DateTime(2026, 12, 1, 10, 5),
            lord: const Lord(name: 'Phụ', level: 12, gems: 7, power: 1500),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Trong game'), findsOneWidget);
      expect(find.text('Phụ'), findsOneWidget);
      expect(find.text('1,500'), findsOneWidget);

      await tester.tap(find.text('Dừng'));
      // stop() awaits the stream cancel, which completes outside the test's fake clock: let real async run once.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(sessions.cancelled, 1);
      expect(find.text('Đã dừng'), findsNWidgets(2));
    },
  );

  testWidgets('an ended session says why and offers to try again', (
    tester,
  ) async {
    await pump(tester, const Ok(accounts));
    await tester.tap(find.text('Khởi động').first);
    await tester.pump();

    sessions.controllers[580681234]?.add(
      const StatusChanged(SessionEnded(SessionEndReason.gameUpdated, code: 14)),
    );
    await tester.pump();

    expect(find.text('Đã ngắt'), findsOneWidget);
    expect(
      find.text(
        'Game có bản mới: cập nhật game, chạy record_game.cmd rồi thử lại.',
      ),
      findsOneWidget,
    );
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('kicked by another device: waits to log in again, Stop cancels', (
    tester,
  ) async {
    await pump(tester, const Ok(accounts));
    await tester.tap(find.text('Khởi động').first);
    await tester.pump();

    sessions.controllers[580681234]?.add(
      const StatusChanged(
        SessionEnded(SessionEndReason.kickedElsewhere, code: 9),
      ),
    );
    await tester.pump();

    expect(find.text('Chờ nối lại'), findsOneWidget);
    expect(
      find.textContaining('Tài khoản vừa đăng nhập ở thiết bị khác.'),
      findsOneWidget,
    );
    expect(find.textContaining('(lần 1)'), findsWidgets);

    await tester.tap(find.text('Dừng'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(find.text('Chờ nối lại'), findsNothing);
    expect(find.text('Đã dừng'), findsNWidgets(2));
  });

  testWidgets('failure: the message is shown', (tester) async {
    await pump(tester, const Err(ConfigFailure('…0009.json thiếu user_id')));

    expect(find.text('…0009.json thiếu user_id'), findsOneWidget);
  });

  testWidgets('no account file yet: a hint instead of an empty page', (
    tester,
  ) async {
    await pump(tester, const Ok([]));

    expect(find.textContaining('record_game.cmd'), findsOneWidget);
  });

  testWidgets(
    'a click on a card opens its page: summary on the left, the log follows the session',
    (tester) async {
      await pump(tester, const Ok(accounts));
      await tester.tap(find.text('Lãnh Chúa'));
      await tester.pumpAndSettle();

      expect(find.text('Công trình'), findsOneWidget);
      expect(find.text('Khởi động để xem công trình.'), findsOneWidget);

      await tester.ensureVisible(find.text('Log'));
      await tester.tap(find.text('Log'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có dòng log nào: bấm Khởi động.'), findsOneWidget);

      await tester.tap(find.text('Khởi động'));
      await tester.pump();
      sessions.controllers[580681234]?.add(
        const StatusChanged(SessionConnecting(LoginStep.loginServer)),
      );
      await tester.pump();

      expect(
        find.textContaining('Đang hỏi server đăng nhập…', findRichText: true),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'pushed packets fill the sidebar; a gems update reaches the summary',
    (tester) async {
      await pump(tester, const Ok(accounts));
      await tester.tap(find.text('Lãnh Chúa'));
      await tester.pumpAndSettle();
      expect(
        find.text('Khởi động để xem tài nguyên, VIP và buff.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Khởi động'));
      await tester.pump();
      final live = sessions.controllers[580681234];
      void push(int opcode, String hex) =>
          live?.add(ServerPacket(opcode, hexToBytes(hex)));

      // food 2,000,000 at -500/h, stone 1,000 at +3,600/h
      push(
        AccountPackets.resourcesOpcode,
        '80841e00 0cfeffffffffffff e8030000 100e000000000000',
      );
      // Khiên (3 ngày) from a real BUFFINFO
      push(AccountPackets.buffsOpcode, '0102001d042f850b6b0000000080f40300');
      push(
        RoleInfoModel.opcode,
        toHex(
          roleInfoBytes(userId: 580681234, name: 'Lãnh Chúa', stamina: 185),
        ),
      );
      push(AccountPackets.roleUpdateOpcode, '0d 39300000'); // gems 12,345
      await tester.pump();

      expect(find.text('Lương thực'), findsOneWidget);
      expect(find.text('2,000,000'), findsOneWidget);
      expect(find.text('−500/giờ'), findsOneWidget);
      expect(find.text('+3,600/giờ'), findsOneWidget);
      expect(find.text('VIP 12'), findsOneWidget);
      expect(find.text('600,000 điểm'), findsOneWidget);
      expect(find.text('185'), findsOneWidget);
      expect(find.text('Khiên (3 ngày)'), findsOneWidget);
      expect(find.text('12,345'), findsOneWidget);
    },
  );
}
