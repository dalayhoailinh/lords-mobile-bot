import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:typed_data';

import '../../../../core/crypto/des.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/wire/frames.dart';
import '../../../role/data/models/role_info_model.dart';
import '../../domain/entities/session_event.dart';
import '../../domain/entities/session_status.dart';
import '../datasources/frame_recorder.dart';
import '../datasources/game_connection.dart';
import '../models/login_credentials.dart';
import '../models/login_packets.dart';
import '../models/session_packets.dart';

// The game's own timings
class SessionTiming {
  final Duration heartbeat;
  final Duration heartbeatReply;
  final Duration loginReply;

  const SessionTiming({
    this.heartbeat = const Duration(seconds: 15),
    this.heartbeatReply = const Duration(seconds: 10),
    this.loginReply = const Duration(seconds: 10),
  });
}

// Ends a session from inside the flow, with a reason the screen can explain
class _SessionEnd implements Exception {
  final SessionEndReason reason;

  const _SessionEnd(this.reason);
}

// LOGINTOLRESP instead of LOGINVALIDATE
class _LoginRejected implements Exception {
  final int code;

  const _LoginRejected(this.code);
}

// One login, like the game: LOGINTOL -> LOGINVALIDATE on 5999, then LOGINTOP on the game server;
// on ROLEINFO send CLIENTINITOVER, then a heartbeat every 15 s. Anything else goes out only through request().
// Every received packet is handed out as it is; other features read what they need.
class LiveSession {
  final int userId;
  final Future<LoginCredentials> Function(int userId) loadCredentials;
  final Future<Des> Function() loadDes;
  final Connect connect;
  final Future<FrameRecorder> Function() openRecorder;
  final SessionTiming timing;
  final DateTime Function() _now;

  late final _out = StreamController<SessionEvent>(
    onListen: () => unawaited(_run()),
    onCancel: _shutDown,
  );

  late LoginCredentials _credentials;
  late Des _des;
  GameConnection? _login;
  GameConnection? _game;
  FrameRecorder? _recorder;
  StreamSubscription<Frame>? _frames;
  Timer? _beatTimer;
  Timer? _replyDue;
  SessionInGame? _inGame;
  var _seq = 0;
  var _over = false;
  Future<void>? _closing;

  LiveSession({
    required this.userId,
    required this.loadCredentials,
    required this.loadDes,
    required this.connect,
    required this.openRecorder,
    this.timing = const SessionTiming(),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  // Listen to start, cancel to stop
  Stream<SessionEvent> get events => _out.stream;

  Future<void> _run() async {
    try {
      _emit(const SessionConnecting(LoginStep.loginServer));
      _credentials = await loadCredentials(userId);
      _des = await loadDes();
      final recorder = await openRecorder();
      if (_over) {
        // Stopped while opening the file: the shut-down already ran without it.
        await recorder.close();
        return;
      }
      _recorder = recorder;
      final gameServer = await _askLoginServer();
      if (_over) return;
      _emit(const SessionConnecting(LoginStep.gameServer));
      final game = await connect(
        gameHostName(gameServer.ip),
        gameServer.ip,
        gameServer.port,
      );
      _game = game;
      if (_over) {
        // Stopped while dialing: the shut-down already ran without this connection.
        await game.close();
        return;
      }
      _frames = game.frames.listen(
        _onFrame,
        onError: _fail,
        onDone: () => _end(SessionEndReason.serverClosed),
      );
      game.send(LoginPackets.loginTop(_credentials));
    } catch (error, stackTrace) {
      _fail(error, stackTrace);
    }
  }

  Future<LoginValidate> _askLoginServer() async {
    final ip = _credentials.loginIp;
    final login = _login = await connect(
      loginHostName(ip),
      ip,
      LoginPackets.loginPort,
    );
    try {
      if (_over) {
        // Stopped while dialing: nobody listens any more, the reason is never shown.
        throw const _SessionEnd(SessionEndReason.unknown);
      }
      login.send(LoginPackets.loginTol(_credentials));
      final reply = await login.frames
          .map((frame) {
            _recorder?.record(frame.opcode, frame.payload, fromLogin: true);
            return frame;
          })
          .firstWhere(
            (f) =>
                f.opcode == LoginPackets.loginValidateOpcode ||
                f.opcode == LoginPackets.loginRejectedOpcode,
          )
          .timeout(timing.loginReply);
      if (reply.opcode == LoginPackets.loginRejectedOpcode) {
        throw _LoginRejected(loginRejectedCode(reply.payload));
      }
      return LoginValidate.parse(reply.payload);
    } on TimeoutException {
      throw const _SessionEnd(SessionEndReason.loginSilent);
    } on StateError {
      // The stream ended without a LOGINVALIDATE: the server closed before answering.
      throw const _SessionEnd(SessionEndReason.serverClosed);
    } finally {
      await login.close();
      _login = null;
    }
  }

  void _onFrame(Frame frame) {
    _recorder?.record(frame.opcode, frame.payload);
    _send(ServerPacket(frame.opcode, frame.payload));
    try {
      switch (frame.opcode) {
        case SessionPackets.loginErrorOpcode:
          final code = SessionPackets.loginErrorCode(frame.payload);
          _end(_reasonFor(code), code: code);
        case RoleInfoModel.opcode when _inGame == null:
          _enterGame(frame.payload);
        case SessionPackets.activeReplyOpcode:
          _onHeartbeatReply();
      }
    } catch (error, stackTrace) {
      _fail(error, stackTrace);
    }
  }

  void _enterGame(Uint8List roleInfo) {
    _seq = 1;
    _game?.send(SessionPackets.clientInitOver(_des, userId));
    final lord = _decode(roleInfo)?.toEntity();
    _emit(_inGame = SessionInGame(since: _now(), lord: lord));
    _beatTimer = Timer.periodic(timing.heartbeat, (_) => _sendHeartbeat());
  }

  // A ROLEINFO that does not decode costs the lord on screen, not the session
  static RoleInfoModel? _decode(Uint8List payload) {
    try {
      return RoleInfoModel.parse(payload);
    } on ProtocolException catch (e) {
      developer.log('ROLEINFO did not decode', name: 'session', error: e);
      return null;
    }
  }

  // One in-game request, sealed with the next seq like the game's AddSeqId. False before the game is reached.
  bool request(int opcode, Uint8List params) {
    final game = _game;
    if (_over || _inGame == null || game == null) return false;
    _seq++;
    game.send(buildSealedFrame(_des, opcode, _seq, params));
    return true;
  }

  void _sendHeartbeat() {
    _seq++;
    _game?.send(SessionPackets.heartbeat(_des, _seq));
    if (_replyDue?.isActive ?? false) {
      return; // the deadline counts from the oldest unanswered beat
    }
    _replyDue = Timer(
      timing.heartbeatReply,
      () => _end(SessionEndReason.noHeartbeatReply),
    );
  }

  void _onHeartbeatReply() {
    _replyDue?.cancel();
    final inGame = _inGame;
    if (inGame != null) {
      _emit(_inGame = inGame.withHeartbeat(_now()));
    }
  }

  static SessionEndReason _reasonFor(int code) => switch (code) {
    8 => SessionEndReason.reloginAsked,
    9 => SessionEndReason.kickedElsewhere,
    14 => SessionEndReason.gameUpdated,
    _ => SessionEndReason.loginRefused,
  };

  void _fail(Object error, [StackTrace? stackTrace]) {
    switch (error) {
      case _SessionEnd(:final reason):
        _end(reason);
      case _LoginRejected(:final code):
        _end(SessionEndReason.loginRejected, code: code);
      case ConfigException(:final message):
        _end(SessionEndReason.badSetup, detail: message);
      case SocketException():
        _end(SessionEndReason.cannotConnect);
      case ProtocolException(:final message):
        _end(SessionEndReason.protocol, detail: message);
      default:
        developer.log(
          'session failed',
          name: 'session',
          error: error,
          stackTrace: stackTrace,
        );
        _end(SessionEndReason.unknown);
    }
  }

  void _end(SessionEndReason reason, {int? code, String? detail}) {
    if (_over) return;
    _emit(SessionEnded(reason, code: code, detail: detail));
    unawaited(_shutDown().whenComplete(_out.close));
  }

  void _emit(SessionStatus status) => _send(StatusChanged(status));

  void _send(SessionEvent event) {
    if (_over || _out.isClosed) return;
    _out.add(event);
  }

  // Runs once: ended by itself, cancelled, or both
  Future<void> _shutDown() => _closing ??= _close();

  Future<void> _close() async {
    _over = true;
    _beatTimer?.cancel();
    _replyDue?.cancel();
    await _frames?.cancel();
    await _login?.close();
    await _game?.close();
    await _recorder?.close();
  }
}
