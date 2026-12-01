import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/save_bar.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../../autopilot/domain/auto_planner.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import '../settings_texts.dart';

// This account's settings: edits count only after Lưu
class SettingsTab extends StatelessWidget {
  final SettingsCubit settings;
  final GameTables tables;

  const SettingsTab({super.key, required this.settings, required this.tables});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      bloc: settings,
      builder: (context, state) {
        final s = state.draft;
        Widget flag(BoolSetting setting) => _FlagCell(
          label: SettingsTexts.flag(setting),
          value: s.flag(setting),
          onChanged: (value) => settings.setFlag(setting, value),
        );
        Widget number(IntSetting setting) => _NumberCell(
          setting: setting,
          value: s.number(setting),
          onChanged: (value) => settings.setNumber(setting, value),
        );
        return WithSaveBar(
          dirty: state.isDirty,
          onSave: settings.save,
          onDiscard: settings.discard,
          body: DataPage(
            cards: [
              _Section(
                title: 'Kết nối và cảnh báo',
                note:
                    'Bị thiết bị khác đăng nhập rồi app nối lại thì app giành lại phiên: '
                    'muốn chơi tay thì bấm Dừng trước.',
                cells: [
                  flag(BoolSetting.autoReconnect),
                  number(IntSetting.reconnectSeconds),
                  number(IntSetting.otherLoginSeconds),
                  number(IntSetting.shieldWarnMinutes),
                ],
              ),
              _Section(
                title: 'Tự động',
                note:
                    'Không dùng ngọc, không mua gì: chỉ dùng đồ có sẵn trong túi, '
                    'rút quân và xin bang giúp.',
                cells: [flag(BoolSetting.sendActions)],
              ),
              _Section(
                title: 'Khiên',
                cells: [
                  flag(BoolSetting.shieldOnAttack),
                  flag(BoolSetting.shieldOnScout),
                  flag(BoolSetting.shieldOnRally),
                  flag(BoolSetting.alwaysShield),
                  flag(BoolSetting.longerShield),
                  flag(BoolSetting.noShieldWithPrisoner),
                  number(IntSetting.shieldRedeployMinutes),
                  number(IntSetting.shieldRandomMinutes),
                  _ShieldPicker(
                    tables: tables,
                    value: s.number(IntSetting.preferredShield),
                    onChanged: (id) =>
                        settings.setNumber(IntSetting.preferredShield, id),
                  ),
                ],
              ),
              _Section(
                title: 'Chống do thám',
                cells: [
                  flag(BoolSetting.antiOnScout),
                  flag(BoolSetting.alwaysAnti),
                  flag(BoolSetting.longerAnti),
                  number(IntSetting.antiRedeployMinutes),
                ],
              ),
              _Section(
                title: 'Rút quân, bang, túi đồ',
                cells: [
                  flag(BoolSetting.recallOnAttack),
                  flag(BoolSetting.recallOnScout),
                  flag(BoolSetting.requestHelp),
                  flag(BoolSetting.useVip),
                  flag(BoolSetting.openChests),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// A card of small cells that wrap: three to a row when the area is wide, one when narrow
class _Section extends StatelessWidget {
  static const cellWidth = 245.0;

  final String title;
  final String? note;
  final List<Widget> cells;

  const _Section({required this.title, required this.cells, this.note});

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    return DataCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Gap.l,
            runSpacing: Gap.xs,
            children: [
              for (final cell in cells)
                SizedBox(
                  width: cell is _ShieldPicker
                      ? cellWidth * 2 + Gap.l
                      : cellWidth,
                  child: cell,
                ),
            ],
          ),
          if (note != null) ...[const SizedBox(height: Gap.s), DataHint(note)],
        ],
      ),
    );
  }
}

class _FlagCell extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _FlagCell({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(6),
    onTap: () => onChanged(!value),
    child: Row(
      children: [
        Checkbox(
          value: value,
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onChanged: (v) => onChanged(v ?? false),
        ),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    ),
  );
}

class _NumberCell extends StatefulWidget {
  final IntSetting setting;
  final int value;
  final ValueChanged<int> onChanged;

  const _NumberCell({
    required this.setting,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_NumberCell> createState() => _NumberCellState();
}

class _NumberCellState extends State<_NumberCell> {
  late final _controller = TextEditingController(text: '${widget.value}');

  @override
  void didUpdateWidget(_NumberCell old) {
    super.didUpdateWidget(old);
    // The file was read after the field was built: show the saved value
    final typed = int.tryParse(_controller.text);
    if (typed != widget.value) _controller.text = '${widget.value}';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final setting = widget.setting;
    return Tooltip(
      message: '${setting.min}–${setting.max}',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                SettingsTexts.number(setting),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: Gap.s),
            SizedBox(
              width: 64,
              child: TextField(
                controller: _controller,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: Gap.s,
                    vertical: 6,
                  ),
                ),
                onChanged: (text) {
                  final value = int.tryParse(text);
                  if (value != null) widget.onChanged(value);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Every shield item of the game, shortest first; "none" = pick by length
class _ShieldPicker extends StatelessWidget {
  final GameTables tables;
  final int value;
  final ValueChanged<int> onChanged;

  const _ShieldPicker({
    required this.tables,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final shields =
        [
          for (final MapEntry(key: id, value: e) in tables.itemEffects.entries)
            if (e.kind == AutoPlanner.kindProtection &&
                e.effect == AutoPlanner.effectShield)
              (id, e.value),
        ]..sort((a, b) {
          final byLength = a.$2.compareTo(b.$2);
          return byLength != 0 ? byLength : a.$1.compareTo(b.$1);
        });
    final ids = {0, for (final (id, _) in shields) id};
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(SettingsTexts.number(IntSetting.preferredShield)),
          ),
          CompactDropdown<int>(
            value: ids.contains(value) ? value : 0,
            width: 200,
            entries: [
              (0, 'Không chọn'),
              for (final (id, _) in shields)
                (id, AccountStateTexts.item(tables, id)),
            ],
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
