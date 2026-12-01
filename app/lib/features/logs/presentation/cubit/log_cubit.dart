import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../session/domain/entities/session_status.dart';
import '../../domain/entities/log_entry.dart';
import '../../domain/repositories/log_store.dart';
import '../session_log_lines.dart';

class LogCubit extends Cubit<List<LogEntry>> {
  static const maxShown = 1000; // the file keeps everything

  final int userId;
  final LogStore store;
  final DateTime Function() _now;
  late final StreamSubscription<SessionStatus> _subscription;
  SessionStatus _last;
  Future<void> _writing = Future.value(); // one write after another, in order

  LogCubit({
    required this.userId,
    required Stream<SessionStatus> sessions,
    required SessionStatus current,
    required this.store,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _last = current,
       super(const []) {
    _subscription = sessions.listen(_onStatus);
  }

  // A line from another feature (alerts, autopilot)
  void note(LogLevel level, String text) => _add(LogEntry(_now(), level, text));

  void _onStatus(SessionStatus status) {
    final entry = describeChange(_last, status, _now());
    _last = status;
    if (entry != null) _add(entry);
  }

  void _add(LogEntry entry) {
    if (isClosed) return;
    _writing = _writing.then((_) => store.append(userId, entry));
    final lines = [...state, entry];
    emit(
      lines.length > maxShown ? lines.sublist(lines.length - maxShown) : lines,
    );
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await _writing;
    return super.close();
  }
}
