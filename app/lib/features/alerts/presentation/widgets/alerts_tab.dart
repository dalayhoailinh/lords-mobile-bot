import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/format.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../alert_texts.dart';
import '../cubit/alert_cubit.dart';

// Every alert raised since the app started, newest first
class AlertsTab extends StatelessWidget {
  final AlertCubit alerts;

  const AlertsTab({super.key, required this.alerts});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AlertCubit, AlertsState>(
      bloc: alerts,
      builder: (context, state) => DataPage(
        tiles: [
          StatTile(
            'Đang có',
            '${state.active.length}',
            Icons.warning_amber_rounded,
            warn: state.active.isNotEmpty,
          ),
          StatTile('Đã báo', '${state.history.length}', Icons.history_rounded),
        ],
        wideCards: [
          DataCard(
            title: 'Lịch sử cảnh báo',
            child: GridTable(
              columns: const [
                GridColumn('Lúc', width: 110),
                GridColumn('Cảnh báo', flex: 5),
                GridColumn('Còn', width: 90),
              ],
              rows: [
                for (final alert in state.history)
                  GridRow(
                    [
                      shortDateTime(alert.raisedAt),
                      AlertTexts.message(alert),
                      state.active.contains(alert) ? 'đang có' : '',
                    ],
                    tint: state.active.contains(alert)
                        ? Theme.of(context).colorScheme.errorContainer
                        : null,
                  ),
              ],
              empty: 'Chưa có cảnh báo nào từ lúc mở app.',
            ),
          ),
        ],
      ),
    );
  }
}
