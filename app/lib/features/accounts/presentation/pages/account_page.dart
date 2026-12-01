import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../account_state/presentation/widgets/account_state_panel.dart';
import '../../../account_state/presentation/widgets/army_tab.dart';
import '../../../account_state/presentation/widgets/bag_tab.dart';
import '../../../account_state/presentation/widgets/castle_tab.dart';
import '../../../account_state/presentation/widgets/growth_tab.dart';
import '../../../account_state/presentation/widgets/mail_tab.dart';
import '../../../account_state/presentation/widgets/map_tab.dart';
import '../../../account_state/presentation/widgets/social_tab.dart';
import '../../../alerts/presentation/widgets/alerts_tab.dart';
import '../../../logs/presentation/widgets/log_view.dart';
import '../../../settings/presentation/widgets/settings_tab.dart';
import '../../domain/entities/account.dart';
import '../account_runtimes.dart';
import '../widgets/account_card.dart';

// Summary on the left, tabs on the right
class AccountPage extends StatelessWidget {
  static const _sidebarWidth = 340.0;

  final Account account;

  const AccountPage({super.key, required this.account});

  @override
  Widget build(BuildContext context) {
    final runtime = RepositoryProvider.of<AccountRuntimes>(context)
        .of(account.userId);
    final tables = RepositoryProvider.of<GameTables>(context);
    final numbers = runtime.numbers;
    return Scaffold(
      appBar: AppBar(
        title: Text(account.lord?.name ?? 'IGG ${account.maskedId}'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.xl, 0, Gap.xl, Gap.xl),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _sidebarWidth,
              child: Card(
                // Scrolls with the wheel on a short window, without a scroll bar
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Gap.l),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AccountSummary(account: account),
                        AccountStatePanel(numbers: numbers),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Gap.l),
            Expanded(
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: AccountTabs(
                  tabs: [
                    AccountTab(
                      'Công trình',
                      Icons.apartment_rounded,
                      CastleTab(numbers: numbers, tables: tables),
                    ),
                    AccountTab(
                      'Túi đồ',
                      Icons.inventory_2_rounded,
                      BagTab(numbers: numbers, tables: tables),
                    ),
                    AccountTab(
                      'Quân đội',
                      Icons.groups_rounded,
                      ArmyTab(numbers: numbers, tables: tables),
                    ),
                    AccountTab(
                      'Nghiên cứu',
                      Icons.science_rounded,
                      GrowthTab(
                        part: GrowthPart.research,
                        numbers: numbers,
                        tables: tables,
                      ),
                    ),
                    AccountTab(
                      'Thiên phú',
                      Icons.stars_rounded,
                      GrowthTab(
                        part: GrowthPart.talents,
                        numbers: numbers,
                        tables: tables,
                      ),
                    ),
                    AccountTab(
                      'Anh hùng',
                      Icons.person_rounded,
                      GrowthTab(
                        part: GrowthPart.heroes,
                        numbers: numbers,
                        tables: tables,
                      ),
                    ),
                    AccountTab(
                      'Bản đồ',
                      Icons.map_rounded,
                      MapTab(
                        part: MapPart.map,
                        numbers: numbers,
                        tables: tables,
                        send: runtime.session.send,
                      ),
                    ),
                    AccountTab(
                      'Báo cáo',
                      Icons.description_rounded,
                      MapTab(
                        part: MapPart.reports,
                        numbers: numbers,
                        tables: tables,
                        send: runtime.session.send,
                      ),
                    ),
                    AccountTab(
                      'Thư',
                      Icons.mail_rounded,
                      MailTab(
                        numbers: numbers,
                        tables: tables,
                        send: runtime.session.send,
                      ),
                    ),
                    AccountTab(
                      'Bang',
                      Icons.groups_2_rounded,
                      SocialTab(
                        part: SocialPart.guild,
                        numbers: numbers,
                        send: runtime.session.send,
                      ),
                    ),
                    AccountTab(
                      'Kho Báu',
                      Icons.savings_rounded,
                      SocialTab(part: SocialPart.treasury, numbers: numbers),
                    ),
                    AccountTab(
                      'Cảnh báo',
                      Icons.warning_amber_rounded,
                      AlertsTab(alerts: runtime.alerts),
                    ),
                    AccountTab(
                      'Cài đặt',
                      Icons.tune_rounded,
                      SettingsTab(settings: runtime.settings, tables: tables),
                    ),
                    AccountTab(
                      'Log',
                      Icons.receipt_long_rounded,
                      LogView(log: runtime.log),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountTab {
  final String name;
  final IconData icon;
  final Widget body;

  const AccountTab(this.name, this.icon, this.body);
}

// Every tab visible at once as buttons that wrap to a second row; the chosen one shows below.
// A body is built the first time its tab is opened (14 tables at once made opening the page stall),
// then stays alive (IndexedStack): a filter or a scroll position survives switching.
class AccountTabs extends StatefulWidget {
  final List<AccountTab> tabs;

  const AccountTabs({super.key, required this.tabs});

  @override
  State<AccountTabs> createState() => _AccountTabsState();
}

class _AccountTabsState extends State<AccountTabs> {
  var _index = 0;
  final _opened = {0};

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(Gap.m),
          child: Wrap(
            spacing: Gap.xs,
            runSpacing: Gap.xs,
            children: [
              for (var i = 0; i < widget.tabs.length; i++)
                _TabButton(
                  tab: widget.tabs[i],
                  selected: i == _index,
                  onTap: () => setState(() {
                    _index = i;
                    _opened.add(i);
                  }),
                ),
            ],
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant),
        Expanded(
          child: IndexedStack(
            index: _index,
            sizing: StackFit.expand,
            children: [
              for (var i = 0; i < widget.tabs.length; i++)
                _opened.contains(i) ? widget.tabs[i].body : const SizedBox(),
            ],
          ),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  final AccountTab tab;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;
    return Material(
      color: selected ? scheme.primaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.pill),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(tab.icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                tab.name,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
