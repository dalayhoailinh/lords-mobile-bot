import 'package:flutter/material.dart';

import '../../domain/entities/session_status.dart';

class SessionButton extends StatelessWidget {
  final SessionStatus status;
  final VoidCallback onStart;
  final VoidCallback onStop;

  const SessionButton({
    super.key,
    required this.status,
    required this.onStart,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) => switch (status) {
    SessionConnecting() ||
    SessionInGame() ||
    SessionWaiting() => OutlinedButton.icon(
      onPressed: onStop,
      icon: const Icon(Icons.stop_rounded),
      label: const Text('Dừng'),
    ),
    SessionEnded() => FilledButton.tonalIcon(
      onPressed: onStart,
      icon: const Icon(Icons.replay_rounded),
      label: const Text('Thử lại'),
    ),
    SessionStopped() => FilledButton.icon(
      onPressed: onStart,
      icon: const Icon(Icons.play_arrow_rounded),
      label: const Text('Khởi động'),
    ),
  };
}
