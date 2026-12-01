import 'entities/session_status.dart';

class ReconnectSettings {
  final bool enabled;
  // After a lost connection; doubles on each failure in a row
  final Duration reconnect;
  final Duration otherLogin; // after another device logged in (code 9)
  final Duration relogin; // code 8: the game logs in again at once

  const ReconnectSettings({
    this.enabled = true,
    this.reconnect = const Duration(seconds: 5),
    this.otherLogin = const Duration(seconds: 30),
    this.relogin = const Duration(seconds: 1),
  });
}

// When to log in again after a session ended. Pure: no timer, no socket.
abstract final class ReconnectPolicy {
  // Code 8 again and again: someone keeps logging in, wait like code 9
  static const maxQuickRelogins = 2;
  // This many sessions in a row never reached the game: give up
  static const maxFailures = 10;
  static const maxBackoff = Duration(minutes: 5);

  // failures: sessions in a row that never got into the game, this one included;
  // relogins: code-8 ends in a row, this one included. Null = do not log in again.
  static Duration? waitBefore(
    SessionEnded ended, {
    required int failures,
    required int relogins,
    required ReconnectSettings settings,
  }) {
    if (!settings.enabled) return null;
    switch (ended.reason) {
      case SessionEndReason.reloginAsked when relogins <= maxQuickRelogins:
        return settings.relogin;
      case SessionEndReason.reloginAsked || SessionEndReason.kickedElsewhere:
        return settings.otherLogin;
      case SessionEndReason.serverClosed ||
          SessionEndReason.noHeartbeatReply ||
          SessionEndReason.cannotConnect ||
          SessionEndReason.loginSilent ||
          SessionEndReason.unknown:
        if (failures > maxFailures) return null;
        final doubled = settings.reconnect * (1 << (failures - 1).clamp(0, 16));
        return doubled > maxBackoff ? maxBackoff : doubled;
      // A new game version, a refused or rejected token, missing files, an unknown packet layout:
      // trying again gives the same answer
      case SessionEndReason.gameUpdated ||
          SessionEndReason.loginRefused ||
          SessionEndReason.loginRejected ||
          SessionEndReason.badSetup ||
          SessionEndReason.protocol:
        return null;
    }
  }
}
