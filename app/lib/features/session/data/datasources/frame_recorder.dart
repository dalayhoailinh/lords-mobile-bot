import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';

// captures/live_<start>.tsv: seconds, opcode, payload hex per line;
// frames from the login server (5999) end with a 4th column: login
class FrameRecorder {
  static final _stamp = DateFormat('yyyyMMdd_HHmmss');
  static const _maxSameSecond = 99;

  final File file;
  final IOSink _sink;
  final _clock = Stopwatch()..start();

  FrameRecorder._(this.file, this._sink);

  // Same second: _2, _3 ...
  static Future<FrameRecorder> create(Directory captures, DateTime now) async {
    await captures.create(recursive: true);
    final stem = 'live_${_stamp.format(now)}';
    for (var n = 1; n <= _maxSameSecond; n++) {
      final file = File(
        '${captures.path}${Platform.pathSeparator}$stem${n == 1 ? '' : '_$n'}.tsv',
      );
      try {
        await file.create(exclusive: true);
        return FrameRecorder._(file, file.openWrite(mode: FileMode.append));
      } on PathExistsException {
        continue;
      }
    }
    throw FileSystemException(
      'no free recording name',
      '${captures.path}/$stem',
    );
  }

  void record(int opcode, Uint8List payload, {bool fromLogin = false}) {
    final seconds =
        (_clock.elapsedMicroseconds / Duration.microsecondsPerSecond)
            .toStringAsFixed(3);
    final source = fromLogin ? '\tlogin' : '';
    _sink.writeln('$seconds\t$opcode\t${_hex(payload)}$source');
  }

  Future<void> close() => _sink.close();

  static String _hex(Uint8List bytes) {
    final out = StringBuffer();
    for (final b in bytes) {
      out.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return out.toString();
  }
}
