import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/log_entry.dart';
import '../cubit/log_cubit.dart';

// Newest line at the bottom
class LogView extends StatelessWidget {
  final LogCubit log;

  const LogView({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LogCubit, List<LogEntry>>(
      bloc: log,
      builder: (context, lines) {
        if (lines.isEmpty) {
          final theme = Theme.of(context);
          return Center(
            child: Text(
              'Chưa có dòng log nào: bấm Khởi động.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }
        // reverse: newest stays in view without a scroll controller
        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.all(Gap.l),
          itemCount: lines.length,
          itemBuilder: (context, i) =>
              _LogLine(entry: lines[lines.length - 1 - i]),
        );
      },
    );
  }
}

class _LogLine extends StatelessWidget {
  final LogEntry entry;

  const _LogLine({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = StatusColors.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final (label, color) = switch (entry.level) {
      LogLevel.info => ('Thông tin', muted),
      LogLevel.warning => ('Cảnh báo', status.busy),
      LogLevel.error => ('Lỗi', status.failed),
    };
    // One text run, so a narrow window wraps the line instead of overflowing
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
      child: SelectableText.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${clockTime(entry.time)}  ',
              style: TextStyle(color: muted),
            ),
            TextSpan(
              text: '$label  ',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
            TextSpan(text: entry.text),
          ],
        ),
        style: theme.textTheme.bodyMedium,
      ),
    );
  }
}
