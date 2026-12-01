import 'dart:typed_data';
import 'dart:async';

import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:app/features/session/domain/reconnect_policy.dart';
import 'package:app/features/session/domain/repositories/session_repository.dart';
import 'package:app/features/session/presentation/cubit/session_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sessions implements SessionRepository {
  final opened = <StreamController<SessionEvent>>[];

  @override
  Stream<SessionEvent> connect(int userId) {
    final controller = StreamController<SessionEvent>();
    opened.add(controller);
    return controller.stream;
  }

  // Like LiveSession: the status, then the stream ends
  Future<void> end(SessionEnded ended) async {
    final last = opened.last;
    last.add(StatusChanged(ended));
    await last.close();
    await pumpEventQueue();
  }

  @override
  bool send(int userId, int opcode, Uint8List params) => false;
}

void main() {
  const settings = ReconnectSettings();

  Duration? wait(
    SessionEndReason reason, {
    int failures = 1,
    int relogins = 0,
    ReconnectSettings s = settings,
  }) => ReconnectPolicy.waitBefore(
    SessionEnded(reason),
    failures: failures,
    relogins: relogins,
    settings: s,
  );

  group('policy', () {
    test('kicked by another device: the other-login wait', () {
      expect(wait(SessionEndReason.kickedElsewhere), settings.otherLogin);
    });

    test('code 8: at once twice, then like code 9', () {
      expect(
        wait(SessionEndReason.reloginAsked, relogins: 1),
        settings.relogin,
      );
      expect(
        wait(SessionEndReason.reloginAsked, relogins: 2),
        settings.relogin,
      );
      expect(
        wait(SessionEndReason.reloginAsked, relogins: 3),
        settings.otherLogin,
      );
    });

    test('lost connection: doubles per failure, capped at 5 minutes', () {
      expect(wait(SessionEndReason.serverClosed), const Duration(seconds: 5));
      expect(
        wait(SessionEndReason.noHeartbeatReply, failures: 3),
        const Duration(seconds: 20),
      );
      expect(
        wait(SessionEndReason.cannotConnect, failures: 9),
        ReconnectPolicy.maxBackoff,
      );
      expect(wait(SessionEndReason.loginSilent, failures: 11), isNull);
    });

    test('a new version, a bad token, missing files: no retry', () {
      for (final reason in [
        SessionEndReason.gameUpdated,
        SessionEndReason.loginRejected,
        SessionEndReason.loginRefused,
        SessionEndReason.badSetup,
        SessionEndReason.protocol,
      ]) {
        expect(wait(reason), isNull, reason: '$reason');
      }
    });

    test('switched off: never', () {
      expect(
        wait(
          SessionEndReason.serverClosed,
          s: const ReconnectSettings(enabled: false),
        ),
        isNull,
      );
    });
  });

  group('cubit', () {
    late _Sessions sessions;
    late SessionCubit cubit;

    setUp(() {
      sessions = _Sessions();
      cubit = SessionCubit(
        1,
        sessions,
        settings: () => const ReconnectSettings(
          reconnect: Duration(milliseconds: 20),
          otherLogin: Duration(milliseconds: 20),
        ),
      );
    });

    tearDown(() => cubit.close());

    test('an end waits, then logs in again by itself', () async {
      cubit.start();
      await sessions.end(const SessionEnded(SessionEndReason.serverClosed));

      expect(cubit.state, isA<SessionWaiting>());
      expect((cubit.state as SessionWaiting).attempt, 1);
      expect(cubit.state.isRunning, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(sessions.opened, hasLength(2));
    });

    test('Stop while waiting cancels the next login', () async {
      cubit.start();
      await sessions.end(const SessionEnded(SessionEndReason.kickedElsewhere));
      expect(cubit.state, isA<SessionWaiting>());

      await cubit.stop();
      expect(cubit.state, const SessionStopped());
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(sessions.opened, hasLength(1));
    });

    test('no retry for a new game version: the end stays on screen', () async {
      cubit.start();
      await sessions.end(const SessionEnded(SessionEndReason.gameUpdated));
      expect(cubit.state, isA<SessionEnded>());
    });

    test('reaching the game resets the failure count', () async {
      cubit.start();
      await sessions.end(const SessionEnded(SessionEndReason.cannotConnect));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      sessions.opened.last.add(
        StatusChanged(SessionInGame(since: DateTime(2026))),
      );
      await pumpEventQueue();
      await sessions.end(const SessionEnded(SessionEndReason.serverClosed));

      expect((cubit.state as SessionWaiting).attempt, 1);
    });
  });
}
