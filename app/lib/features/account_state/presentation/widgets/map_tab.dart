import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/utils/coordinates.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/world.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import '../../data/models/map_packets.dart';
import '../../data/models/read_requests.dart';
import 'data_parts.dart';
import 'mail_tab.dart';

enum MapPart { map, reports }

// Marches, the watch tower and the prison; or the reports
class MapTab extends StatelessWidget {
  final MapPart part;
  final AccountStateCubit numbers;
  final GameTables tables;
  final SendRequest? send; // the reports part can ask for report bodies

  const MapTab({
    super.key,
    required this.part,
    required this.numbers,
    required this.tables,
    this.send,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final map = state.map;
        if (map == const MapState()) {
          return const WaitingForData('Khởi động để xem bản đồ.');
        }
        final marches = map.marches;
        final prison = map.prison;
        final meta = map.reportMeta;
        final unread = meta?.where((r) => !r.isRead).length;
        final perKind = <int, int>{};
        for (final r in meta ?? const <ReportMeta>[]) {
          perKind[r.kind] = (perKind[r.kind] ?? 0) + 1;
        }
        final executed = map.executedUntil;
        return switch (part) {
          MapPart.map => DataPage(
            tiles: [
              StatTile(
                'Đạo quân ngoài thành',
                marches == null ? notRead : '${marches.length}',
                Icons.directions_walk_rounded,
              ),
              StatTile(
                'Địch đang tới',
                '${map.watchLines.length}',
                Icons.warning_amber_rounded,
                warn: map.watchLines.isNotEmpty,
              ),
              StatTile(
                'Tù binh',
                prison == null ? notRead : '${prison.prisoners}',
                Icons.lock_rounded,
              ),
            ],
            cards: [
              DataCard(
                title: 'Đạo quân',
                child: GridTable(
                  columns: const [
                    GridColumn('Ô', width: 36, numeric: true),
                    GridColumn('Việc', flex: 3),
                    GridColumn('Đích', flex: 2),
                    GridColumn('Lính', flex: 2, numeric: true),
                    GridColumn('Xong lúc', flex: 2, numeric: true),
                  ],
                  rows: [
                    for (final m in marches ?? const <March>[])
                      GridRow([
                        '${m.slot}',
                        AccountStateTexts.marchKind(m.kind),
                        tileText(m.zone, m.point),
                        thousands(m.troops),
                        shortDateTime(m.endsAt),
                      ]),
                  ],
                  empty: marches == null
                      ? 'Chưa nhận gói đạo quân.'
                      : 'Không có đạo quân nào ngoài thành.',
                ),
              ),
              DataCard(
                title: 'Tháp canh',
                child: GridTable(
                  columns: const [
                    GridColumn('Đang tới', flex: 3),
                    GridColumn('Tới lúc', flex: 2, numeric: true),
                  ],
                  rows: [
                    for (final line in map.watchLines)
                      GridRow([
                        AccountStateTexts.watchKind(line.kind),
                        clockTime(line.arrivesAt),
                      ]),
                  ],
                  empty: 'Không có đạo quân nào đang tới thành.',
                ),
              ),
              DataCard(
                title: 'Nhà tù',
                child: GridTable(
                  columns: const [
                    GridColumn('Mục', flex: 3),
                    GridColumn('Giá trị', flex: 2, numeric: true),
                  ],
                  rows: [
                    GridRow([
                      'Tù binh đang giữ',
                      prison == null ? notRead : '${prison.prisoners}',
                    ]),
                    GridRow([
                      'Cấp tù binh cao nhất',
                      prison == null ? notRead : '${prison.highestLevel}',
                    ]),
                    if (executed != null)
                      GridRow([
                        'Lãnh chúa bị hành quyết',
                        executed.isBefore(DateTime.now())
                            ? 'đã hết hạn'
                            : 'về ${shortDateTime(executed)}',
                      ]),
                  ],
                ),
              ),
            ],
            wideCards: [
              _ScanCard(
                state: state,
                send: send,
                onScan: () => _scan(context, state),
              ),
            ],
          ),
          MapPart.reports => DataPage(
            tiles: [
              StatTile(
                'Báo cáo chưa đọc',
                unread == null ? notRead : '$unread / ${meta!.length}',
                Icons.description_rounded,
              ),
            ],
            cards: [
              DataCard(
                title: 'Hộp báo cáo',
                child: GridTable(
                  columns: const [
                    GridColumn('Loại', flex: 3),
                    GridColumn('Số', flex: 2, numeric: true),
                  ],
                  rows: [
                    for (final kind in perKind.keys.toList()..sort())
                      GridRow([
                        AccountStateTexts.reportKind(kind),
                        '${perKind[kind]}',
                      ]),
                  ],
                  empty: meta == null
                      ? 'Chưa nhận danh sách báo cáo.'
                      : 'Trống.',
                ),
              ),
            ],
            wideCards: [
              if (send case final send?)
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      final ids = ReadRequests.newest([
                        for (final r in meta ?? const <ReportMeta>[]) r.id,
                      ]);
                      final ok =
                          ids.isNotEmpty &&
                          send(
                            ReadRequests.reportInfoOpcode,
                            ReadRequests.ids(ids),
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Đã xin ${ids.length} báo cáo mới nhất.'
                                : ids.isEmpty
                                ? 'Hộp báo cáo trống.'
                                : 'Phiên chưa vào game: bấm Khởi động trước.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Đọc 10 báo cáo mới nhất'),
                  ),
                ),
              DataCard(
                title: 'Báo cáo mới nhận trong phiên',
                child: GridTable(
                  columns: const [
                    GridColumn('Loại', width: 90),
                    GridColumn('Ai / gì', flex: 4),
                    GridColumn('Nơi', flex: 2),
                    GridColumn('Kết quả', flex: 2),
                    GridColumn('Lúc', width: 100, numeric: true),
                  ],
                  rows: [for (final r in map.reports) _report(r)],
                  empty: 'Chưa có báo cáo mới.',
                ),
              ),
            ],
          ),
        };
      },
    );
  }

  // REQUEST_MAPDATA for the 2 x 2 zones around the castle, versions 0: the server sends them whole
  void _scan(BuildContext context, AccountState state) {
    final zone = state.castleZone;
    final point = state.castlePoint;
    final send = this.send;
    if (send == null) return;
    final messenger = ScaffoldMessenger.of(context);
    if (zone == null || point == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Chưa biết vị trí thành (ROLEINFO chưa đọc được).'),
        ),
      );
      return;
    }
    final zones = MapPackets.zonesAround(zone, point);
    final ok = send(
      MapPackets.requestOpcode,
      MapPackets.request([for (final z in zones) (z, 0)]),
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã xin ${zones.length} vùng quanh thành.'
              : 'Phiên chưa vào game: bấm Khởi động trước.',
        ),
      ),
    );
  }

  GridRow _report(ReportSummary r) {
    final place = tileText(r.zone, r.point);
    final at = shortDateTime(r.at);
    return switch (r.kind) {
      ReportKind.scout => GridRow(['Do thám', r.lord, place, '', at]),
      ReportKind.combat => GridRow([
        'Trận',
        '${r.lord} đánh ${r.defender}',
        place,
        AccountStateTexts.combatResult(r.result),
        at,
      ]),
      ReportKind.monster => GridRow([
        'Quái',
        AccountStateTexts.monster(tables, r.monsterId),
        place,
        r.monsterLevel == null ? '' : 'cấp ${r.monsterLevel}',
        at,
      ]),
    };
  }
}

// Resource tiles around the castle from the last scans, nearest first
class _ScanCard extends StatelessWidget {
  static const _shown = 60;

  final AccountState state;
  final SendRequest? send;
  final VoidCallback onScan;

  const _ScanCard({
    required this.state,
    required this.send,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    final zone = state.castleZone;
    final point = state.castlePoint;
    final home = zone == null || point == null ? null : tileXY(zone, point);
    int distance(MapTile t) {
      if (home == null) return 0;
      final (x, y) = tileXY(t.zone, t.point);
      return (x - home.$1).abs() + (y - home.$2).abs();
    }

    final mines = [
      for (final t in state.map.tiles.values)
        if (MapPackets.resourceKinds.contains(t.kind)) t,
    ]..sort((a, b) => distance(a).compareTo(distance(b)));
    return DataCard(
      title: 'Mỏ quanh thành',
      trailing: send == null
          ? null
          : FilledButton.tonalIcon(
              onPressed: onScan,
              icon: const Icon(Icons.radar_rounded, size: 18),
              label: const Text('Quét 4 vùng quanh thành'),
            ),
      child: GridTable(
        columns: const [
          GridColumn('Loại', flex: 2),
          GridColumn('Cấp', width: 50, numeric: true),
          GridColumn('Toạ độ', width: 110),
          GridColumn('Còn', flex: 2, numeric: true),
          GridColumn('Người đang thu', flex: 3),
        ],
        rows: [
          for (final t in mines.take(_shown))
            GridRow([
              AccountStateTexts.pointKind(t.kind),
              '${t.level ?? ''}',
              tileText(t.zone, t.point),
              thousands(t.left),
              t.gatherer.isEmpty
                  ? ''
                  : t.gathererTag.isEmpty
                  ? t.gatherer
                  : '[${t.gathererTag}] ${t.gatherer}',
            ]),
        ],
        empty: 'Chưa quét. Quét là app gửi REQUEST_MAPDATA một lần, như game khi mở bản đồ.',
      ),
    );
  }
}
