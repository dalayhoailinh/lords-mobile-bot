import 'package:app/features/logs/domain/entities/log_entry.dart';
import 'package:app/features/logs/presentation/session_log_lines.dart';
import 'package:app/features/role/domain/entities/lord.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime(2026, 12, 1, 13, 15);
  final inGame = SessionInGame(
    since: at,
    lord: const Lord(name: 'Lãnh Chúa', level: 60, gems: 1),
  );

  test('each login step is a line', () {
    expect(
      describeChange(
        const SessionStopped(),
        const SessionConnecting(LoginStep.loginServer),
        at,
      ),
      LogEntry(at, LogLevel.info, 'Đang hỏi server đăng nhập…'),
    );
  });

  test('entering the game names the lord once; heartbeats add nothing', () {
    expect(
      describeChange(
        const SessionConnecting(LoginStep.gameServer),
        inGame,
        at,
      )?.text,
      'Vào game: Lãnh Chúa, cấp 60',
    );
    expect(describeChange(inGame, inGame.withHeartbeat(at), at), isNull);
  });

  test('an end says why, at warning level; a broken setup is an error', () {
    final kicked = describeChange(
      inGame,
      const SessionEnded(SessionEndReason.kickedElsewhere, code: 9),
      at,
    );
    final broken = describeChange(
      null,
      const SessionEnded(SessionEndReason.badSetup, detail: 'thiếu "udid"'),
      at,
    );

    expect(kicked?.level, LogLevel.warning);
    expect(kicked?.text, 'Đã ngắt. Tài khoản vừa đăng nhập ở thiết bị khác.');
    expect(broken?.level, LogLevel.error);
  });

  test('stopping logs only when something was running', () {
    expect(describeChange(inGame, const SessionStopped(), at)?.text, 'Đã dừng');
    expect(
      describeChange(
        const SessionEnded(SessionEndReason.serverClosed),
        const SessionStopped(),
        at,
      ),
      isNull,
    );
  });

  test(
    'waiting to log in again: when and which try; Stop from waiting logs',
    () {
      final waiting = SessionWaiting(
        const SessionEnded(SessionEndReason.serverClosed),
        retryAt: DateTime(2026, 12, 1, 10, 21, 5),
        attempt: 2,
      );
      expect(
        describeChange(
          const SessionEnded(SessionEndReason.serverClosed),
          waiting,
          at,
        )?.text,
        'Đăng nhập lại lúc 10:21:05 (lần 2)',
      );
      expect(
        describeChange(waiting, const SessionStopped(), at)?.text,
        'Đã dừng',
      );
    },
  );
}
