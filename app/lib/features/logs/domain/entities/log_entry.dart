import 'package:equatable/equatable.dart';

enum LogLevel { info, warning, error }

class LogEntry extends Equatable {
  final DateTime time;
  final LogLevel level;
  final String text;

  const LogEntry(this.time, this.level, this.text);

  @override
  List<Object?> get props => [time, level, text];
}
