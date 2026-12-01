import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../data/models/read_requests.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/social.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

// Sends one in-game request; false when the session is not in the game
typedef SendRequest = bool Function(int opcode, Uint8List params);

// The mail box: counts from META, and the newest mails / notices read on request
class MailTab extends StatefulWidget {
  final AccountStateCubit numbers;
  final GameTables tables;
  final SendRequest send;

  const MailTab({
    super.key,
    required this.numbers,
    required this.tables,
    required this.send,
  });

  @override
  State<MailTab> createState() => _MailTabState();
}

class _MailTabState extends State<MailTab> {
  int? _open; // mail id whose content shows

  void _ask(int opcode, List<MailMeta>? box, String what) {
    final ids = ReadRequests.newest([
      for (final m in box ?? const <MailMeta>[]) m.id,
    ]);
    final messenger = ScaffoldMessenger.of(context);
    if (ids.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text('Hộp $what trống.')));
      return;
    }
    final sent = widget.send(opcode, ReadRequests.ids(ids));
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Đã xin ${ids.length} $what mới nhất.'
              : 'Phiên chưa vào game: bấm Khởi động trước.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: widget.numbers,
      builder: (context, state) {
        final s = state.social;
        if (s.mails == null && s.notices == null && s.received.isEmpty) {
          return const WaitingForData('Khởi động để xem thư.');
        }
        final opened = s.received.where((m) => m.id == _open).firstOrNull;
        return DataPage(
          tiles: [
            StatTile('Thư chưa đọc', _unread(s.mails), Icons.mail_rounded),
            StatTile(
              'Thông báo chưa đọc',
              _unread(s.notices),
              Icons.notifications_rounded,
            ),
          ],
          wideCards: [
            Wrap(
              spacing: Gap.s,
              runSpacing: Gap.s,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () =>
                      _ask(ReadRequests.mailInfoOpcode, s.mails, 'thư'),
                  icon: const Icon(Icons.mark_email_read_rounded, size: 18),
                  label: const Text('Đọc 10 thư mới nhất'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _ask(
                    ReadRequests.noticeInfoOpcode,
                    s.notices,
                    'thông báo',
                  ),
                  icon: const Icon(
                    Icons.notifications_active_rounded,
                    size: 18,
                  ),
                  label: const Text('Đọc 10 thông báo mới nhất'),
                ),
              ],
            ),
            DataCard(
              title: 'Thư đã nhận nội dung',
              trailing: const DataHint('bấm một dòng để xem nội dung'),
              child: GridTable(
                columns: const [
                  GridColumn('Tiêu đề', flex: 4),
                  GridColumn('Người gửi', flex: 2),
                  GridColumn('Lúc', width: 100, numeric: true),
                ],
                rows: [
                  for (final m in s.received)
                    GridRow(
                      [
                        m.title,
                        m.sender.isEmpty ? 'Hệ thống' : m.sender,
                        shortDateTime(m.at),
                      ],
                      tint: m.id == _open
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      onTap: () =>
                          setState(() => _open = _open == m.id ? null : m.id),
                    ),
                ],
                empty: 'Chưa đọc thư nào: bấm "Đọc 10 thư mới nhất".',
              ),
            ),
            if (opened != null)
              DataCard(
                title: opened.title,
                child: SelectableText(_plain(opened.content)),
              ),
            DataCard(
              title: 'Thông báo đã nhận',
              child: GridTable(
                columns: const [
                  GridColumn('Loại', flex: 4),
                  GridColumn('Đã đọc', width: 70),
                  GridColumn('Lúc', width: 100, numeric: true),
                ],
                rows: [
                  for (final n in s.noticesReceived)
                    GridRow([
                      AccountStateTexts.notice(widget.tables, n.kind),
                      n.isRead ? 'rồi' : 'chưa',
                      shortDateTime(n.at),
                    ]),
                ],
                empty: 'Chưa đọc thông báo nào. Nội dung từng loại chưa giải, chỉ có loại và giờ.',
              ),
            ),
          ],
        );
      },
    );
  }

  static String _unread(List<MailMeta>? box) => box == null
      ? notRead
      : '${box.where((m) => !m.isRead).length} / ${box.length}';

  // The game's link markup "*title[…]*kind[n]*URL-…-END*" is dropped from what is shown
  static String _plain(String content) =>
      content.replaceAll(RegExp(r'\*title\[.*?END\*', dotAll: true), '').trim();
}
