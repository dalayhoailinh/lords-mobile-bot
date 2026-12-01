import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/session_status.dart';
import '../session_texts.dart';

// A pill: coloured dot (spinner while connecting) + state name
class SessionBadge extends StatelessWidget {
  static const _dot = 8.0;
  static const _tintAlpha = 0.14;
  static const _padV = 6.0;

  final SessionStatus status;

  const SessionBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = StatusColors.of(context);
    final color = switch (status) {
      SessionStopped() => colors.offline,
      SessionConnecting() => colors.busy,
      SessionInGame() => colors.online,
      SessionEnded() => colors.failed,
      SessionWaiting() => colors.busy,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: _padV),
      decoration: BoxDecoration(
        color: color.withValues(alpha: _tintAlpha),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: _dot,
            child: status is SessionConnecting
                ? CircularProgressIndicator(strokeWidth: 2, color: color)
                : DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
          ),
          const SizedBox(width: Gap.s),
          Text(
            SessionTexts.label(status),
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
