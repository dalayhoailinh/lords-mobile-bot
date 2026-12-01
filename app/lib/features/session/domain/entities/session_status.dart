import 'package:equatable/equatable.dart';

import '../../../role/domain/entities/lord.dart';

sealed class SessionStatus extends Equatable {
  const SessionStatus();

  // Waiting to log in again counts: Stop cancels it, Start does nothing meanwhile
  bool get isRunning =>
      this is SessionConnecting ||
      this is SessionInGame ||
      this is SessionWaiting;

  @override
  List<Object?> get props => [];
}

final class SessionStopped extends SessionStatus {
  const SessionStopped();
}

enum LoginStep {
  loginServer, // port 5999
  gameServer,
}

final class SessionConnecting extends SessionStatus {
  final LoginStep step;

  const SessionConnecting(this.step);

  @override
  List<Object?> get props => [step];
}

final class SessionInGame extends SessionStatus {
  final DateTime since;
  final Lord? lord; // null when ROLEINFO did not decode
  final DateTime? lastHeartbeat;

  const SessionInGame({required this.since, this.lord, this.lastHeartbeat});

  SessionInGame withHeartbeat(DateTime at) =>
      SessionInGame(since: since, lord: lord, lastHeartbeat: at);

  @override
  List<Object?> get props => [since, lord, lastHeartbeat];
}

enum SessionEndReason {
  kickedElsewhere, // LOGINERRORRESP 9
  reloginAsked, // 8
  gameUpdated, // 14
  loginRefused,
  loginSilent,
  loginRejected, // LOGINTOLRESP, code in SessionEnded.code
  serverClosed,
  noHeartbeatReply,
  cannotConnect,
  badSetup,
  protocol,
  unknown,
}

final class SessionEnded extends SessionStatus {
  final SessionEndReason reason;
  final int? code;
  final String? detail; // safe to show: never a token or a full id

  const SessionEnded(this.reason, {this.code, this.detail});

  @override
  List<Object?> get props => [reason, code, detail];
}

// The session ended by itself; the next login starts at retryAt (ReconnectPolicy)
final class SessionWaiting extends SessionStatus {
  final SessionEnded ended;
  final DateTime retryAt;
  final int attempt; // 1 = first try since the game was last reached

  const SessionWaiting(
    this.ended, {
    required this.retryAt,
    required this.attempt,
  });

  @override
  List<Object?> get props => [ended, retryAt, attempt];
}
