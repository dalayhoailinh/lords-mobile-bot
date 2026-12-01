import '../entities/log_entry.dart';

abstract interface class LogStore {
  // Never throws: a failed write must not stop a session
  Future<void> append(int userId, LogEntry entry);
}
