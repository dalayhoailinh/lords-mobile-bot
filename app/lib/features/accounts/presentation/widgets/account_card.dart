import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../alerts/presentation/widgets/alerts_panel.dart';
import '../../../role/domain/entities/lord.dart';
import '../../../session/domain/entities/session_status.dart';
import '../../../session/presentation/cubit/session_cubit.dart';
import '../../../session/presentation/session_texts.dart';
import '../../../session/presentation/widgets/session_badge.dart';
import '../../../session/presentation/widgets/session_button.dart';
import '../../domain/entities/account.dart';
import '../account_runtimes.dart';
import '../pages/account_page.dart';

// A click opens the account's page
class AccountCard extends StatelessWidget {
  static const width = 360.0;

  final Account account;

  const AccountCard({super.key, required this.account});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AccountPage(account: account),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Gap.l),
            child: AccountSummary(account: account),
          ),
        ),
      ),
    );
  }
}

// Lord, numbers, session badge and button
class AccountSummary extends StatelessWidget {
  final Account account;

  const AccountSummary({super.key, required this.account});

  @override
  Widget build(BuildContext context) {
    final runtime = RepositoryProvider.of<AccountRuntimes>(context)
        .of(account.userId);
    final session = runtime.session;
    return BlocBuilder<SessionCubit, SessionStatus>(
      bloc: session,
      builder: (context, status) {
        // Live ROLEINFO beats any recording
        final lord =
            (status is SessionInGame ? status.lord : null) ?? account.lord;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _Header(lord: lord, status: status),
            const SizedBox(height: Gap.l),
            _Stats(lord: lord, numbers: runtime.numbers),
            AlertsPanel(alerts: runtime.alerts),
            if (status is SessionEnded) ...[
              const SizedBox(height: Gap.m),
              _EndNotice(text: SessionTexts.endReason(status)),
            ],
            if (status is SessionWaiting) ...[
              const SizedBox(height: Gap.m),
              _EndNotice(
                text:
                    '${SessionTexts.endReason(status.ended)} ${SessionTexts.retry(status)}.',
              ),
            ],
            const SizedBox(height: Gap.l),
            _Footer(
              line: _footerLine(account, status),
              button: SessionButton(
                status: status,
                onStart: session.start,
                onStop: session.stop,
              ),
            ),
          ],
        );
      },
    );
  }

  static String _footerLine(Account account, SessionStatus status) {
    final id = 'IGG ${account.maskedId}';
    return switch (status) {
      SessionConnecting(:final step) => '$id · ${SessionTexts.step(step)}',
      SessionInGame(:final since, :final lastHeartbeat) =>
        '$id · vào lúc ${clockTime(since)}'
            '${lastHeartbeat == null ? '' : ' · nhịp ${clockTime(lastHeartbeat)}'}',
      SessionWaiting() => '$id · ${SessionTexts.retry(status)}',
      SessionStopped() ||
      SessionEnded() => '$id · dữ liệu ${shortDateTime(account.recordedAt)}',
    };
  }
}

class _Header extends StatelessWidget {
  final Lord? lord;
  final SessionStatus status;

  const _Header({required this.lord, required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lord = this.lord;
    final kingdom = lord?.kingdom;
    return Row(
      children: [
        _Crest(name: lord?.name),
        const SizedBox(width: Gap.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lord?.name ?? 'Chưa có dữ liệu',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                lord == null
                    ? 'Khởi động để đọc lãnh chúa'
                    : [
                        'Cấp ${lord.level}',
                        if (kingdom != null) 'K$kingdom',
                      ].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: Gap.s),
        SessionBadge(status: status),
      ],
    );
  }
}

// The lord's initial
class _Crest extends StatelessWidget {
  static const _size = 44.0;

  final String? name;

  const _Crest({required this.name});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = this.name;
    return CircleAvatar(
      radius: _size / 2,
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      child: name == null || name.isEmpty
          ? const Icon(Icons.person_outline_rounded)
          : Text(
              name.characters.first.toUpperCase(),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
    );
  }
}

// Live numbers beat the lord's numbers at login
class _Stats extends StatelessWidget {
  final Lord? lord;
  final AccountStateCubit numbers;

  const _Stats({required this.lord, required this.numbers});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) => Row(
        children: [
          Expanded(
            child: _Stat(
              icon: Icons.bolt_rounded,
              label: 'Sức mạnh',
              value: thousands(state.power ?? lord?.power),
            ),
          ),
          const SizedBox(width: Gap.m),
          Expanded(
            child: _Stat(
              icon: Icons.diamond_outlined,
              label: 'Ngọc',
              value: thousands(state.gems ?? lord?.gems),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _Stat({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(Gap.m),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(Radii.tile),
      ),
      child: Row(
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: Gap.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EndNotice extends StatelessWidget {
  final String text;

  const _EndNotice({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(Gap.m),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(Radii.tile),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: theme.textTheme.bodyMedium?.fontSize,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: Gap.s),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final String line;
  final Widget button;

  const _Footer({required this.line, required this.button});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            line,
            maxLines: 2,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: Gap.s),
        button,
      ],
    );
  }
}
