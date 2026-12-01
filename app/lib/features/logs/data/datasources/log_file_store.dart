import 'dart:developer' as developer;
import 'dart:io';

import 'package:intl/intl.dart';

import '../../domain/entities/log_entry.dart';
import '../../domain/repositories/log_store.dart';

// local/logs/<user id>/<yyyy-MM-dd>.log: "HH:mm:ss [level] text" per line
class LogFileStore implements LogStore {
  static final _day = DateFormat('yyyy-MM-dd');
  static final _clock = DateFormat('HH:mm:ss');
  static const _levelNames = {
    LogLevel.info: 'Thông tin',
    LogLevel.warning: 'Cảnh báo',
    LogLevel.error: 'Lỗi',
  };

  final Directory folder;

  const LogFileStore(this.folder);

  File fileFor(int userId, DateTime day) => File(
    [
      folder.path,
      '$userId',
      '${_day.format(day)}.log',
    ].join(Platform.pathSeparator),
  );

  static String line(LogEntry entry) =>
      '${_clock.format(entry.time)} [${_levelNames[entry.level]}] ${entry.text}';

  @override
  Future<void> append(int userId, LogEntry entry) async {
    try {
      final file = fileFor(userId, entry.time);
      await file.parent.create(recursive: true);
      await file.writeAsString(
        '${line(entry)}\n',
        mode: FileMode.append,
        flush: true,
      );
    } on FileSystemException catch (e) {
      developer.log('log not written', name: 'logs', error: e);
    }
  }
}
