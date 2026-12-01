import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../domain/entities/session_event.dart';
import '../../domain/repositories/session_repository.dart';
import '../datasources/credentials_source.dart';
import '../datasources/frame_recorder.dart';
import '../datasources/game_connection.dart';
import '../datasources/game_key_source.dart';
import 'live_session.dart';

class SessionRepositoryImpl implements SessionRepository {
  static final _running = <int, LiveSession>{}; // one live session per account

  final CredentialsSource credentials;
  final GameKeySource gameKey;
  final Directory captures;
  final Connect dial;
  final SessionTiming timing;

  const SessionRepositoryImpl({
    required this.credentials,
    required this.gameKey,
    required this.captures,
    this.dial = GameConnection.open,
    this.timing = const SessionTiming(),
  });

  @override
  Stream<SessionEvent> connect(int userId) {
    final session = LiveSession(
      userId: userId,
      loadCredentials: credentials.load,
      loadDes: gameKey.load,
      connect: dial,
      openRecorder: () => FrameRecorder.create(captures, DateTime.now()),
      timing: timing,
    );
    _running[userId] = session;
    void forget() {
      if (identical(_running[userId], session)) _running.remove(userId);
    }

    final out = StreamController<SessionEvent>();
    late final StreamSubscription<SessionEvent> inner;
    out
      ..onListen = () {
        inner = session.events.listen(
          out.add,
          onError: out.addError,
          onDone: () {
            forget();
            unawaited(out.close());
          },
        );
      }
      ..onCancel = () async {
        forget();
        await inner.cancel();
      };
    return out.stream;
  }

  @override
  bool send(int userId, int opcode, Uint8List params) =>
      _running[userId]?.request(opcode, params) ?? false;
}
