import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// The footer of any tab with edits that count only after Lưu: pair it with a cubit that keeps
// a saved value and a draft (see SettingsCubit); the buttons are off while nothing changed.
class SaveBar extends StatelessWidget {
  final bool dirty;
  final VoidCallback onSave;
  final VoidCallback onDiscard;

  const SaveBar({
    super.key,
    required this.dirty,
    required this.onSave,
    required this.onDiscard,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.m),
        child: Row(
          children: [
            Expanded(
              child: Text(
                dirty ? 'Có thay đổi chưa lưu.' : 'Đã lưu.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: dirty
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton(
              onPressed: dirty ? onDiscard : null,
              child: const Text('Bỏ thay đổi'),
            ),
            const SizedBox(width: Gap.s),
            FilledButton.icon(
              onPressed: dirty ? onSave : null,
              icon: const Icon(Icons.save_rounded),
              label: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }
}

// A tab body above a SaveBar
class WithSaveBar extends StatelessWidget {
  final Widget body;
  final bool dirty;
  final VoidCallback onSave;
  final VoidCallback onDiscard;

  const WithSaveBar({
    super.key,
    required this.body,
    required this.dirty,
    required this.onSave,
    required this.onDiscard,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: body),
      SaveBar(dirty: dirty, onSave: onSave, onDiscard: onDiscard),
    ],
  );
}
