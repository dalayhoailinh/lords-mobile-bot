import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/social.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import '../../data/models/read_requests.dart';
import 'data_parts.dart';
import 'mail_tab.dart';

enum SocialPart { guild, treasury }

// Guild or treasury
class SocialTab extends StatelessWidget {
  static const _thirtyDays = 3; // the deposit kind of the real sample

  final SocialPart part;
  final AccountStateCubit numbers;
  final SendRequest? send; // the guild part can ask for the member list

  const SocialTab({
    super.key,
    required this.part,
    required this.numbers,
    this.send,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final s = state.social;
        if (s == const SocialState()) {
          return const WaitingForData('Khởi động để xem bang, Kho Báu.');
        }
        final guild = s.guild;
        final crypt = s.crypt;
        final deposited = crypt?.depositedAt;
        final members = s.members;
        final helps = s.helps;
        return switch (part) {
          SocialPart.guild => DataPage(
            tiles: [
              StatTile('Bang', _guildName(s), Icons.groups_2_rounded),
              StatTile('Xu bang', thousands(s.guildCoins), Icons.toll_rounded),
            ],
            cards: [
              DataCard(
                title: 'Bang',
                child: GridTable(
                  columns: const [
                    GridColumn('Mục', flex: 2),
                    GridColumn('Giá trị', flex: 3, numeric: true),
                  ],
                  rows: [
                    GridRow(['Tên', _guildName(s)]),
                    if (guild != null) ...[
                      GridRow(['Trưởng bang', guild.leader]),
                      GridRow(['Thành viên', '${guild.memberCount}']),
                      GridRow(['Lực chiến', thousands(guild.power)]),
                    ],
                    GridRow(['Xu bang', thousands(s.guildCoins)]),
                  ],
                ),
              ),
            ],
            wideCards: [
              if (send case final send? when (s.guildId ?? 0) != 0)
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      final ok = send(
                        ReadRequests.allianceMembersOpcode,
                        ReadRequests.allianceMembers(),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Đã xin danh sách thành viên.'
                                : 'Phiên chưa vào game: bấm Khởi động trước.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Tải danh sách thành viên'),
                  ),
                ),
              DataCard(
                title: 'Thành viên bang',
                child: GridTable(
                  columns: const [
                    GridColumn('Tên', flex: 3),
                    GridColumn('Chức', flex: 2),
                    GridColumn('Lực chiến', flex: 2, numeric: true),
                    GridColumn('Đã giết', flex: 2, numeric: true),
                  ],
                  rows: [
                    for (final m in members ?? const <GuildMember>[])
                      GridRow([
                        m.name,
                        AccountStateTexts.guildRank(m.rank),
                        thousands(m.power),
                        thousands(m.kills),
                      ]),
                  ],
                  empty: 'Server chưa gửi danh sách thành viên.',
                ),
              ),
              DataCard(
                title: 'Xin giúp đỡ',
                child: GridTable(
                  columns: const [
                    GridColumn('Người xin', flex: 3),
                    GridColumn('Việc', flex: 2),
                    GridColumn('Cấp', width: 60, numeric: true),
                    GridColumn('Đã giúp', width: 90, numeric: true),
                  ],
                  rows: [
                    for (final h in helps ?? const <HelpRequest>[])
                      GridRow([
                        h.player,
                        AccountStateTexts.helpKind(h.kind),
                        '${h.level}',
                        '${h.helped} / ${h.helpMax}',
                      ]),
                  ],
                  empty: helps == null
                      ? 'Server chưa gửi danh sách xin giúp.'
                      : 'Không ai đang xin giúp.',
                ),
              ),
            ],
          ),
          SocialPart.treasury => DataPage(
            tiles: [
              StatTile(
                'Ngọc ở Kho Báu',
                thousands(crypt?.gems),
                Icons.savings_rounded,
              ),
            ],
            cards: [
              DataCard(
                title: 'Kho Báu',
                child: GridTable(
                  columns: const [
                    GridColumn('Mục', flex: 2),
                    GridColumn('Giá trị', flex: 3, numeric: true),
                  ],
                  rows: [
                    GridRow(['Ngọc đang gửi', thousands(crypt?.gems)]),
                    if (deposited != null) ...[
                      GridRow(['Gửi lúc', shortDateTime(deposited)]),
                      GridRow([
                        crypt!.kind == _thirtyDays
                            ? 'Gói 30 ngày, đáo hạn'
                            : 'Gói loại ${crypt.kind}',
                        crypt.kind == _thirtyDays
                            ? shortDateTime(
                                deposited.add(const Duration(days: 30)),
                              )
                            : notRead,
                      ]),
                    ],
                  ],
                  empty: 'Chưa nhận gói Kho Báu.',
                ),
              ),
            ],
          ),
        };
      },
    );
  }

  static String _guildName(SocialState s) {
    final guild = s.guild;
    return switch (s.guildId) {
      null => notRead,
      0 => 'Chưa vào bang',
      final id when guild == null => 'Mã $id',
      _ => guild.tag.isEmpty ? guild.name : '[${guild.tag}] ${guild.name}',
    };
  }
}
