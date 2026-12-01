import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class _BagRow {
  static const unknownKind = 1 << 20; // sorts after every real kind

  final int id;
  final int kind;
  final String group;
  final String name;
  final int quantity;

  const _BagRow(this.id, this.kind, this.group, this.name, this.quantity);
}

// Bag items by group, kept up to date as items are used or received
class BagTab extends StatefulWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const BagTab({super.key, required this.numbers, required this.tables});

  @override
  State<BagTab> createState() => _BagTabState();
}

class _BagTabState extends State<BagTab> {
  String _group = AccountStateTexts.allGroups;

  List<_BagRow> _rows(Map<int, int> bag) {
    final tables = widget.tables;
    return [
      for (final MapEntry(key: id, value: quantity) in bag.entries)
        _BagRow(
          id,
          tables.itemKinds[id] ?? _BagRow.unknownKind,
          AccountStateTexts.group(tables, id),
          AccountStateTexts.item(tables, id),
          quantity,
        ),
    ]..sort((a, b) {
      final byKind = a.kind.compareTo(b.kind);
      return byKind != 0 ? byKind : a.name.compareTo(b.name);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: widget.numbers,
      builder: (context, state) {
        final bag = state.bag;
        if (bag == null) {
          return const WaitingForData('Khởi động để xem túi đồ.');
        }
        final rows = _rows(bag);
        final groups = [
          AccountStateTexts.allGroups,
          ...{for (final row in rows) row.group},
        ];
        final group = groups.contains(_group)
            ? _group
            : AccountStateTexts.allGroups;
        final shown = [
          for (final row in rows)
            if (group == AccountStateTexts.allGroups || row.group == group) row,
        ];
        final total = rows.fold(0, (sum, r) => sum + r.quantity);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Gap.l),
              child: StatStrip([
                StatTile(
                  'Loại đồ',
                  '${rows.length}',
                  Icons.inventory_2_rounded,
                ),
                StatTile(
                  'Tổng số món',
                  thousands(total),
                  Icons.numbers_rounded,
                ),
                StatTile(
                  'Nhóm',
                  '${groups.length - 1}',
                  Icons.category_rounded,
                ),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
                child: LazyGridCard(
                  title: group == AccountStateTexts.allGroups
                      ? 'Túi đồ'
                      : group,
                  trailing: _GroupPicker(
                    groups: groups,
                    value: group,
                    onChanged: (value) => setState(() => _group = value),
                  ),
                  columns: const [
                    GridColumn('Tên', flex: 4),
                    GridColumn('Nhóm', flex: 2),
                    GridColumn('Mã', width: 70, numeric: true),
                    GridColumn('Số lượng', width: 110, numeric: true),
                  ],
                  rows: [
                    for (final row in shown)
                      GridRow([
                        row.name,
                        row.group,
                        '${row.id}',
                        thousands(row.quantity),
                      ]),
                  ],
                  empty: 'Túi trống.',
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GroupPicker extends StatelessWidget {
  final List<String> groups;
  final String value;
  final ValueChanged<String> onChanged;

  const _GroupPicker({
    required this.groups,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => CompactDropdown<String>(
    value: value,
    width: 190,
    entries: [for (final name in groups) (name, name)],
    onChanged: onChanged,
  );
}
