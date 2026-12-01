import '../../session/domain/entities/session_status.dart';
import '../../session/presentation/session_texts.dart';
import '../domain/entities/log_entry.dart';

// Heartbeats are not logged: one every 15 s would bury the rest
LogEntry? describeChange(
  SessionStatus? before,
  SessionStatus now,
  DateTime at,
) {
  switch (now) {
    case SessionConnecting(:final step) when before != now:
      return LogEntry(at, LogLevel.info, _capitalised(SessionTexts.step(step)));
    case SessionInGame(:final lord) when before is! SessionInGame:
      final who = lord == null ? '' : ': ${lord.name}, cấp ${lord.level}';
      return LogEntry(at, LogLevel.info, 'Vào game$who');
    case SessionEnded():
      return LogEntry(
        at,
        _levelOf(now.reason),
        'Đã ngắt. ${SessionTexts.endReason(now)}',
      );
    case SessionWaiting() when before is! SessionWaiting:
      return LogEntry(at, LogLevel.info, SessionTexts.retry(now));
    case SessionStopped() when before != null && before.isRunning:
      return LogEntry(at, LogLevel.info, 'Đã dừng');
    default:
      return null;
  }
}

LogLevel _levelOf(SessionEndReason reason) => switch (reason) {
  SessionEndReason.badSetup ||
  SessionEndReason.protocol ||
  SessionEndReason.unknown => LogLevel.error,
  _ => LogLevel.warning,
};

String _capitalised(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
