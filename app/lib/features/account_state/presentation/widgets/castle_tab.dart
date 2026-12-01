import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

// Buildings and the two build queues
class CastleTab extends StatelessWidget {
  static const _castle = 8;
  static const _academy = 10;
  static const _queueNames = ['Hàng 1', 'Hàng 2 (thuê)'];

  final AccountStateCubit numbers;
  final GameTables tables;

  const CastleTab({super.key, required this.numbers, required this.tables});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final buildings = state.buildings;
        if (buildings == null) {
          return const WaitingForData('Khởi động để xem công trình.');
        }
        final sorted = [...buildings]
          ..sort((a, b) {
            final byKind = a.buildId.compareTo(b.buildId);
            if (byKind != 0) return byKind;
            final byX = a.x.compareTo(b.x);
            return byX != 0 ? byX : a.y.compareTo(b.y);
          });
        final queues = state.buildQueues;
        final busy = {
          for (final q in queues)
            if (q.isBusy) (q.x, q.y): q,
        };
        final tint = Theme.of(context).colorScheme.primaryContainer;
        int? level(int id) {
          int? best;
          for (final b in buildings) {
            if (b.buildId == id && (best == null || b.level > best)) {
              best = b.level;
            }
          }
          return best;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Gap.l),
              child: StatStrip([
                StatTile(
                  'Lâu đài',
                  'Cấp ${level(_castle) ?? notRead}',
                  Icons.castle_rounded,
                ),
                StatTile(
                  'Học viện',
                  'Cấp ${level(_academy) ?? notRead}',
                  Icons.school_rounded,
                ),
                StatTile(
                  'Công trình',
                  '${buildings.length}',
                  Icons.apartment_rounded,
                ),
                StatTile(
                  'Hàng xây đang chạy',
                  queues.isEmpty
                      ? '0 / 2'
                      : '${busy.length} / ${queues.length}',
                  Icons.construction_rounded,
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.l),
              child: DataCard(
                title: 'Hàng xây',
                child: queues.isEmpty
                    ? const DataHint(
                        'Server chỉ gửi hàng xây khi có việc đang chạy: chưa nhận nghĩa là cả hai hàng rảnh.',
                      )
                    : GridTable(
                        columns: const [
                          GridColumn('Hàng', width: 120),
                          GridColumn('Công trình', flex: 3),
                          GridColumn('Vị trí', width: 90),
                          GridColumn('Việc', flex: 3),
                        ],
                        rows: [
                          for (var i = 0; i < queues.length; i++)
                            GridRow([
                              i < _queueNames.length
                                  ? _queueNames[i]
                                  : 'Hàng ${i + 1}',
                              queues[i].isBusy
                                  ? AccountStateTexts.building(
                                      tables,
                                      queues[i].buildId,
                                    )
                                  : 'Rảnh',
                              queues[i].isBusy
                                  ? '${queues[i].x}, ${queues[i].y}'
                                  : '',
                              queues[i].isBusy
                                  ? AccountStateTexts.queue(queues[i])
                                  : '',
                            ]),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: Gap.l),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
                child: LazyGridCard(
                  title: 'Công trình',
                  trailing: DataHint('${buildings.length} nhà'),

                  columns: const [
                    GridColumn('Tên', flex: 3),
                    GridColumn('Mã', width: 60, numeric: true),
                    GridColumn('Vị trí', width: 90),
                    GridColumn('Cấp', width: 60, numeric: true),
                    GridColumn('Đang làm', flex: 3),
                  ],
                  rows: [
                    for (final b in sorted)
                      GridRow([
                        AccountStateTexts.building(tables, b.buildId),
                        '${b.buildId}',
                        '${b.x}, ${b.y}',
                        '${b.level}',
                        switch (busy[(b.x, b.y)]) {
                          final q? => AccountStateTexts.queue(q),
                          null => '',
                        },
                      ], tint: busy.containsKey((b.x, b.y)) ? tint : null),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
