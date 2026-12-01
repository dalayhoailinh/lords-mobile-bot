import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/army.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

// Troops in the castle, training, hospital, wall, traps, shelter
class ArmyTab extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const ArmyTab({super.key, required this.numbers, required this.tables});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final army = state.army;
        if (army == const ArmyState()) {
          return const WaitingForData('Khởi động để xem quân đội.');
        }
        final soldiers = army.soldiers;
        final training = army.training;
        final hospital = army.hospital;
        final wall = army.wall;
        return DataPage(
          tiles: [
            StatTile(
              'Lính trong thành',
              _total(soldiers),
              Icons.groups_rounded,
            ),
            StatTile(
              'Đang luyện',
              training == null
                  ? notRead
                  : training.isBusy
                  ? thousands(training.quantity)
                  : 'Trống',
              Icons.fitness_center_rounded,
            ),
            StatTile(
              'Bị thương',
              _total(hospital?.injured),
              Icons.healing_rounded,
            ),
            StatTile(
              'Tường',
              wall == null
                  ? notRead
                  : '${thousands(wall.now)} / ${thousands(wall.max)}',
              Icons.fort_rounded,
            ),
            StatTile('Bẫy', thousands(army.traps), Icons.hardware_rounded),
            StatTile(
              'Trú ẩn',
              thousands(army.sheltered),
              Icons.night_shelter_rounded,
            ),
          ],
          cards: [
            DataCard(
              title: 'Lính trong thành',
              child: soldiers == null
                  ? const DataHint('Chưa nhận gói lính.')
                  : _troops(soldiers),
            ),
            DataCard(
              title: 'Bệnh xá',
              child: hospital == null
                  ? const DataHint('Chưa nhận gói bệnh xá.')
                  : _hospital(hospital),
            ),
            DataCard(
              title: 'Hàng luyện',
              child: GridTable(
                columns: const [
                  GridColumn('Lính', flex: 3),
                  GridColumn('Số lượng', flex: 2, numeric: true),
                  GridColumn('Xong lúc', flex: 2, numeric: true),
                ],
                rows: [
                  if (training != null && training.isBusy)
                    GridRow([
                      AccountStateTexts.soldier(
                        tables,
                        training.kind,
                        training.tier,
                      ),
                      thousands(training.quantity),
                      shortDateTime(training.endsAt),
                    ]),
                ],
                empty: training == null
                    ? 'Chưa nhận gói hàng luyện.'
                    : 'Trống.',
              ),
            ),
            DataCard(
              title: 'Phòng thủ',
              child: GridTable(
                columns: const [
                  GridColumn('Mục', flex: 3),
                  GridColumn('Giá trị', flex: 2, numeric: true),
                ],
                rows: [
                  GridRow([
                    'Độ bền tường',
                    wall == null
                        ? notRead
                        : '${thousands(wall.now)} / ${thousands(wall.max)}',
                  ]),
                  GridRow(['Bẫy', thousands(army.traps)]),
                  GridRow(['Bẫy hỏng', thousands(army.trapsDamaged)]),
                  GridRow(['Bẫy đang sửa', thousands(army.trapsRepairing)]),
                  GridRow(['Lính trú ẩn', thousands(army.sheltered)]),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static String _total(SoldierGrid? grid) => grid == null
      ? notRead
      : thousands(grid.values.fold<int>(0, (a, b) => a + b));

  static List<(int, int)> _cells(Iterable<(int, int)> keys) =>
      keys.toSet().toList()..sort((a, b) {
        final byKind = a.$1.compareTo(b.$1);
        return byKind != 0 ? byKind : a.$2.compareTo(b.$2);
      });

  Widget _troops(SoldierGrid grid) => GridTable(
    columns: const [
      GridColumn('Lính', flex: 3),
      GridColumn('Loại', flex: 2),
      GridColumn('Bậc', width: 50, numeric: true),
      GridColumn('Số lượng', flex: 2, numeric: true),
    ],
    rows: [
      for (final (kind, tier) in _cells(grid.keys))
        GridRow([
          AccountStateTexts.soldier(tables, kind, tier),
          AccountStateTexts.troopKind(kind),
          '$tier',
          thousands(grid[(kind, tier)]),
        ]),
    ],
    empty: 'Không có lính trong thành.',
  );

  Widget _hospital(Hospital hospital) {
    final ends = hospital.healingEndsAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridTable(
          columns: const [
            GridColumn('Lính', flex: 3),
            GridColumn('Bị thương', flex: 2, numeric: true),
            GridColumn('Đang chữa', flex: 2, numeric: true),
          ],
          rows: [
            for (final (kind, tier) in _cells([
              ...hospital.injured.keys,
              ...hospital.healing.keys,
            ]))
              GridRow([
                AccountStateTexts.soldier(tables, kind, tier),
                thousands(hospital.injured[(kind, tier)] ?? 0),
                thousands(hospital.healing[(kind, tier)] ?? 0),
              ]),
          ],
          empty: 'Không có lính bị thương.',
        ),
        if (ends != null) ...[
          const SizedBox(height: 6),
          DataHint('Chữa xong lúc ${shortDateTime(ends)}'),
        ],
      ],
    );
  }
}
