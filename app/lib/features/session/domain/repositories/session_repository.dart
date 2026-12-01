import 'dart:typed_data';

import '../entities/session_event.dart';

abstract interface class SessionRepository {
  // Listen to log in, cancel to close; ends after a SessionEnded
  Stream<SessionEvent> connect(int userId);

  // An in-game request on that account's running session; false when none is in the game
  bool send(int userId, int opcode, Uint8List params);
}
