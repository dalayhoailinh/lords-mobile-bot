import 'dart:async';
import 'dart:io';

import 'package:app/features/logs/data/datasources/log_file_store.dart';
import 'package:app/features/logs/domain/entities/log_entry.dart';
import 'package:app/features/logs/presentation/cubit/log_cubit.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime(2026, 12, 1, 13, 15, 46);
  late Directory folder;

  setUp(() async => folder = await Directory.systemTemp.createTemp('logs'));
  tearDown(() => folder.delete(recursive: true));

  test(
    'file store: one folder per account, one file per day, time + level + text',
    () async {
      final store = LogFileStore(folder);

      await store.append(42, LogEntry(at, LogLevel.warning, 'Đã ngắt'));
      await store.append(42, LogEntry(at, LogLevel.info, 'Đang hỏi'));

      final file = File('${folder.path}/42/2026-12-01.log');
      expect(file.readAsLinesSync(), [
        '13:15:46 [Cảnh báo] Đã ngắt',
        '13:15:46 [Thông tin] Đang hỏi',
      ]);
    },
  );

  test(
    'cubit: session changes become lines on screen and in the file, in order',
    () async {
      final sessions = StreamController<SessionStatus>();
      final store = LogFileStore(folder);
      final cubit = LogCubit(
        userId: 7,
        sessions: sessions.stream,
        current: const SessionStopped(),
        store: store,
        now: () => at,
      );

      sessions
        ..add(const SessionConnecting(LoginStep.loginServer))
        ..add(const SessionConnecting(LoginStep.gameServer))
        ..add(SessionInGame(since: at))
        ..add(SessionInGame(since: at, lastHeartbeat: at))
        ..add(const SessionEnded(SessionEndReason.serverClosed));
      await pumpEventQueue();
      await cubit.close();

      expect(cubit.state.map((e) => e.text), [
        'Đang hỏi server đăng nhập…',
        'Đang vào server game…',
        'Vào game',
        'Đã ngắt. Server đóng kết nối.',
      ]);
      expect(store.fileFor(7, at).readAsLinesSync(), hasLength(4));
    },
  );
}
