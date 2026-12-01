import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../cubit/accounts_cubit.dart';
import '../widgets/account_card.dart';

class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.xl, Gap.xl, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Header(),
              const SizedBox(height: Gap.xl),
              Expanded(
                child: BlocBuilder<AccountsCubit, AccountsState>(
                  builder: (context, state) => switch (state) {
                    AccountsLoading() => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    AccountsFailed(:final message) => _Message(
                      icon: Icons.error_outline_rounded,
                      text: message,
                      isError: true,
                    ),
                    AccountsLoaded(:final accounts) when accounts.isEmpty =>
                      const _Message(
                        icon: Icons.person_add_alt_rounded,
                        text: 'Chưa có tài khoản nào: chạy record_game.cmd rồi vào game một lần.',
                      ),
                    AccountsLoaded(:final accounts) => SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: Gap.xl),
                      child: Wrap(
                        spacing: Gap.l,
                        runSpacing: Gap.l,
                        children: [
                          for (final account in accounts)
                            AccountCard(
                              key: ValueKey(account.userId),
                              account: account,
                            ),
                        ],
                      ),
                    ),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = context.select<AccountsCubit, int?>(
      (cubit) => switch (cubit.state) {
        AccountsLoaded(:final accounts) => accounts.length,
        _ => null,
      },
    );
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tài khoản',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                count == null ? 'Đang đọc…' : '$count tài khoản',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Đọc lại',
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => context.read<AccountsCubit>().load(),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.text,
    this.isError = false,
  });

  static const _iconSize = 40.0;

  final IconData icon;
  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isError
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: _iconSize, color: color),
          const SizedBox(height: Gap.m),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
