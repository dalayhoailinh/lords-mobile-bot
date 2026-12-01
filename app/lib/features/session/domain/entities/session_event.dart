import 'dart:typed_data';

import 'session_status.dart';

// What a running session hands out: its status, and every packet the server sends
sealed class SessionEvent {
  const SessionEvent();
}

final class StatusChanged extends SessionEvent {
  final SessionStatus status;

  const StatusChanged(this.status);
}

final class ServerPacket extends SessionEvent {
  final int opcode;
  final Uint8List payload;

  const ServerPacket(this.opcode, this.payload);
}
