import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/alert.dart';
import '../alert_texts.dart';
import '../cubit/alert_cubit.dart';

// Current alerts in red; nothing at all when there are none
class AlertsPanel extends StatelessWidget {
  final AlertCubit alerts;

  const AlertsPanel({super.key, required this.alerts});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AlertCubit, AlertsState>(
      bloc: alerts,
      builder: (context, state) {
        if (state.active.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: Gap.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final alert in state.active) AlertLine(alert)],
          ),
        );
      },
    );
  }
}

class AlertLine extends StatelessWidget {
  final Alert alert;

  const AlertLine(this.alert, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: Gap.xs),
      padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: Gap.s),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: Gap.s),
          Expanded(
            child: Text(
              AlertTexts.message(alert),
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
