import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/session_event.dart';
import '../../domain/entities/session_status.dart';
import '../../domain/reconnect_policy.dart';
import '../../domain/repositories/session_repository.dart';

// The status is the state; packets pass through to whoever listens.
// A session that ends by itself is started again when ReconnectPolicy says so; Stop cancels that.
class SessionCubit extends Cubit<SessionStatus> {
  final int userId;
  final SessionRepository _repository;
  // Read at each end: settings apply at once
  final ReconnectSettings Function() _settings;
  final DateTime Function() _now;
  StreamSubscription<SessionEvent>? _subscription;
  Timer? _retry;
  var _reachedGame = false;
  var _failures = 0;
  var _relogins = 0;
  var _attempt = 0;

  SessionCubit(
    this.userId,
    this._repository, {
    ReconnectSettings Function()? settings,
    DateTime Function()? now,
  }) : _settings = settings ?? (() => const ReconnectSettings()),
       _now = now ?? DateTime.now,
       super(const SessionStopped());

  final _packets = StreamController<ServerPacket>.broadcast();

  Stream<ServerPacket> get packets => _packets.stream;

  // An in-game request (the autopilot); false when the session is not in the game
  bool send(int opcode, Uint8List params) =>
      state is SessionInGame && _repository.send(userId, opcode, params);

  // The button: a fresh start, counters cleared
  void start() {
    if (state.isRunning) return;
    _failures = 0;
    _relogins = 0;
    _attempt = 0;
    _connect();
  }

  void _connect() {
    _retry = null;
    _reachedGame = false;
    _subscription = _repository
        .connect(userId)
        .listen(_onEvent, onDone: () => _subscription = null);
  }

  void _onEvent(SessionEvent event) {
    switch (event) {
      case StatusChanged(:final status):
        if (status is SessionInGame && !_reachedGame) {
          _reachedGame = true;
          _failures = 0;
          _attempt = 0;
        }
        emit(status);
        if (status is SessionEnded) _scheduleRetry(status);
      case ServerPacket():
        _packets.add(event);
    }
  }

  void _scheduleRetry(SessionEnded ended) {
    if (!_reachedGame) _failures++;
    _relogins = ended.reason == SessionEndReason.reloginAsked
        ? _relogins + 1
        : 0;
    final wait = ReconnectPolicy.waitBefore(
      ended,
      failures: _failures.clamp(1, 1 << 20),
      relogins: _relogins,
      settings: _settings(),
    );
    if (wait == null || isClosed) return;
    _attempt++;
    emit(SessionWaiting(ended, retryAt: _now().add(wait), attempt: _attempt));
    _retry = Timer(wait, () {
      if (!isClosed && state is SessionWaiting) _connect();
    });
  }

  Future<void> stop() async {
    _retry?.cancel();
    _retry = null;
    final running = _subscription;
    _subscription = null;
    await running?.cancel();
    emit(const SessionStopped());
  }

  @override
  Future<void> close() async {
    _retry?.cancel();
    await _subscription?.cancel();
    await _packets.close();
    return super.close();
  }
}
