import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

enum GrowthPart { research, talents, heroes }

// Research, talents or heroes
class GrowthTab extends StatelessWidget {
  final GrowthPart part;
  final AccountStateCubit numbers;
  final GameTables tables;

  const GrowthTab({
    super.key,
    required this.part,
    required this.numbers,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) => switch (part) {
        GrowthPart.research => _research(state),
        GrowthPart.talents => _talents(state),
        GrowthPart.heroes => _heroes(state),
      },
    );
  }

  Widget _research(AccountState state) {
    final research = state.research;
    if (research == null) {
      return const WaitingForData('Khởi động để xem nghiên cứu.');
    }
    final byGroup = <int, List<int>>{};
    for (final id in research.levels.keys) {
      byGroup.putIfAbsent(tables.researchKinds[id] ?? 0, () => []).add(id);
    }
    final groups = byGroup.keys.toList()..sort();
    final total = research.levels.values.fold(0, (a, b) => a + b);
    return DataPage(
      tiles: [
        StatTile(
          'Đang nghiên cứu',
          research.isBusy
              ? AccountStateTexts.research(tables, research.runningId)
              : 'Trống',
          Icons.science_rounded,
        ),
        StatTile(
          'Xong lúc',
          research.isBusy
              ? '${shortDateTime(research.endsAt)} · cấp ${research.targetLevel}'
              : notRead,
          Icons.schedule_rounded,
        ),
        StatTile('Mục đã học', '${research.levels.length}', Icons.list_rounded),
        StatTile('Tổng cấp', thousands(total), Icons.trending_up_rounded),
      ],
      cards: [
        for (final group in groups)
          DataCard(
            title: AccountStateTexts.researchGroup(tables, group),
            trailing: DataHint('${byGroup[group]!.length} mục'),
            child: GridTable(
              columns: const [
                GridColumn('Nghiên cứu', flex: 4),
                GridColumn('Cấp', width: 70, numeric: true),
              ],
              rows: [
                for (final id in byGroup[group]!..sort())
                  GridRow([
                    AccountStateTexts.research(tables, id),
                    AccountStateTexts.levelOf(
                      research.levels[id]!,
                      tables.researchMaxLevels[id],
                    ),
                  ]),
              ],
            ),
          ),
      ],
    );
  }

  Widget _talents(AccountState state) {
    final talents = state.talents;
    if (talents == null) {
      return const WaitingForData('Khởi động để xem thiên phú.');
    }
    final ids = talents.levels.keys.toList()..sort();
    final total = talents.levels.values.fold(0, (a, b) => a + b);
    return DataPage(
      tiles: [
        StatTile(
          'Điểm chưa dùng',
          thousands(talents.unspent),
          Icons.stars_rounded,
        ),
        StatTile('Thiên phú đã học', '${ids.length}', Icons.list_rounded),
        StatTile('Tổng cấp', thousands(total), Icons.trending_up_rounded),
      ],
      wideCards: [
        DataCard(
          title: 'Thiên phú',
          child: GridTable(
            columns: const [
              GridColumn('Thiên phú', flex: 4),
              GridColumn('Cấp', width: 80, numeric: true),
            ],
            rows: [
              for (final id in ids)
                GridRow([
                  AccountStateTexts.talent(tables, id),
                  AccountStateTexts.levelOf(
                    talents.levels[id]!,
                    tables.talentMaxLevels[id],
                  ),
                ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _heroes(AccountState state) {
    final heroes = state.heroes;
    if (heroes == null) {
      return const WaitingForData('Khởi động để xem anh hùng.');
    }
    final sorted = [...heroes]
      ..sort((a, b) {
        final byLevel = b.level.compareTo(a.level);
        return byLevel != 0 ? byLevel : b.star.compareTo(a.star);
      });
    final defenders = state.defenders;
    return DataPage(
      tiles: [
        StatTile('Anh hùng', '${heroes.length}', Icons.person_rounded),
        StatTile(
          'Cấp cao nhất',
          sorted.isEmpty ? notRead : '${sorted.first.level}',
          Icons.trending_up_rounded,
        ),
        StatTile(
          'Thủ thành',
          defenders == null ? notRead : '${defenders.length}',
          Icons.shield_moon_rounded,
        ),
      ],
      wideCards: [
        DataCard(
          title: 'Thủ thành',
          child: defenders == null
              ? const DataHint('Chưa nhận gói thủ thành.')
              : defenders.isEmpty
              ? const DataHint('Chưa đặt anh hùng nào.')
              : DataHint(
                  [
                    for (final id in defenders)
                      AccountStateTexts.hero(tables, id),
                  ].join(' · '),
                ),
        ),
        DataCard(
          title: 'Anh hùng',
          child: GridTable(
            columns: const [
              GridColumn('Anh hùng', flex: 4),
              GridColumn('Cấp', width: 60, numeric: true),
              GridColumn('Sao', width: 60, numeric: true),
              GridColumn('Bậc', width: 60, numeric: true),
              GridColumn('Đồ', width: 60, numeric: true),
              GridColumn('Kỹ năng', width: 110, numeric: true),
            ],
            rows: [
              for (final hero in sorted)
                GridRow([
                  AccountStateTexts.hero(tables, hero.heroId),
                  '${hero.level}',
                  '${hero.star}',
                  '${hero.enhance}',
                  '${hero.equipped}/6',
                  hero.skills.join(' / '),
                ]),
            ],
          ),
        ),
      ],
    );
  }
}
